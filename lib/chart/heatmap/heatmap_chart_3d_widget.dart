import 'package:flutter/material.dart';
import '../../viewer/chart_3d_viewer.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/legend/chart_3d_legend.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'heatmap_chart_3d_config.dart';

/// Renders a [Heatmap3DChartConfig]. Same pipeline as the bar/pie
/// widgets; the only real difference is that every cell's color comes
/// from [Heatmap3DChartConfig.colorScale] evaluated at that cell's
/// normalized value, rather than one fixed color per series/category.
/// See [Bar3DChartWidget]'s doc comment for the underlying viewer's
/// shared capabilities/limitations (no in-scene picking, orbit-only
/// camera) — everything there applies here too.
class Heatmap3DChartWidget extends StatefulWidget {
  const Heatmap3DChartWidget({super.key, required this.config, this.onRowTap, this.visibilityListenable});

  final Heatmap3DChartConfig config;
  /// Optional host visibility signal for offscreen chart lifecycle.
  final ValueListenable<bool>? visibilityListenable;
  final ValueChanged<String>? onRowTap;

  @override
  State<Heatmap3DChartWidget> createState() => _Heatmap3DChartWidgetState();
}

class _Heatmap3DChartWidgetState extends State<Heatmap3DChartWidget> {
  final Flutter3DController _controller = Flutter3DController();
  final LocalModelServer _server = LocalModelServer();

  String? _modelUrl;
  String? _error;
  double _sceneRadius = 1;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(covariant Heatmap3DChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.config, widget.config)) {
      _prepare();
    }
  }

  Future<void> _prepare() async {
    try {
      final built = _buildScene(widget.config);
      final bytes = GlbWriter.build(built.scene);
      final url = await _server.serve(bytes);
      if (!mounted) return;
      setState(() {
        _sceneRadius = built.sceneRadius;
        _modelUrl = url;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not build 3D chart: $e');
    }
  }

  @override
  void dispose() {
    _server.dispose();
    super.dispose();
  }

  void _applyCamera() {
    final camera = widget.config.camera;
    _controller.setCameraOrbit(
      camera.orbitTheta,
      camera.orbitPhi,
      camera.radiusFor(_sceneRadius),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
        ),
      );
    }
    if (_modelUrl == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        Expanded(
          child: Chart3DViewer(
            key: ValueKey(_modelUrl),
            controller: _controller,
            src: _modelUrl!,
            visibilityListenable: widget.visibilityListenable,
            autoRotate: widget.config.autoRotate,
            rotationSpeed: 12,
            entranceAnimation: widget.config.entranceAnimation,
            activeGestureInterceptor: true,
            onLoad: (_) => _applyCamera(),
            onError: (err) =>
                setState(() => _error = 'Viewer failed to load model: $err'),
          ),
        ),
        Chart3DLegend(
          entries: [for (final s in widget.config.series) s.name ?? ''],
          onTap: widget.onRowTap,
        ),
      ],
    );
  }
}

class _SceneBuildResult {
  const _SceneBuildResult(this.scene, this.sceneRadius);
  final Scene3D scene;
  final double sceneRadius;
}

_SceneBuildResult _buildScene(Heatmap3DChartConfig c) {
  final rowCount = c.series.length;
  final colCount = c.columns.length;
  final spacing = c.cellSize + c.gap;
  final totalWidth = colCount * spacing;
  final totalDepth = rowCount * spacing;

  var minValue = double.infinity;
  var maxValue = double.negativeInfinity;
  for (final row in c.series) {
    for (final v in (row.data ?? const [])) {
      if (v is num) {
        final d = v.toDouble();
        if (d < minValue) minValue = d;
        if (d > maxValue) maxValue = d;
      }
    }
  }
  final hasRange = maxValue > minValue;

  final nodes = <Node3D>[];

  const baseThickness = 0.03;
  const flatCellThickness = 0.15;
  final base = MeshBuilder.groundPlane(
    width: totalWidth + c.gap,
    depth: totalDepth + c.gap,
    thickness: baseThickness,
  );
  nodes.add(
    Node3D(
      name: 'base',
      mesh: base,
      material: const Material3D(
        baseColor: [0.9, 0.9, 0.92, 1.0],
        roughness: 0.95,
        metallic: 0.0,
      ),
      translation: const Vec3(0, -baseThickness, 0),
      animatable: false,
    ),
  );

  for (var r = 0; r < rowCount; r++) {
    final row = c.series[r];
    final data = row.data ?? const [];
    for (var col = 0; col < colCount; col++) {
      final raw = col < data.length && data[col] is num
          ? (data[col] as num).toDouble()
          : 0.0;
      final t = hasRange ? (raw - minValue) / (maxValue - minValue) : 0.5;
      final color = c.colorScale.colorAt(t);
      final cellHeight = c.extrude
          ? (0.05 + t * c.maxHeight)
          : flatCellThickness;

      final mesh = MeshBuilder.cuboid(
        sizeX: c.cellSize,
        sizeY: cellHeight,
        sizeZ: c.cellSize,
      );
      final x = col * spacing - totalWidth / 2 + spacing / 2;
      final z = r * spacing - totalDepth / 2 + spacing / 2;
      nodes.add(
        Node3D(
          name: '${row.name ?? 'row_$r'}_${c.columns[col]}',
          mesh: mesh,
          material: Material3D(baseColor: color),
          translation: Vec3(x, 0, z),
          datumId: c.columns[col],
          seriesId: row.name ?? 'row_$r',
          animatable: c.entranceAnimation && c.extrude,
        ),
      );
    }
  }

  final sceneRadius =
      [totalWidth, totalDepth, c.maxHeight].reduce((a, b) => a > b ? a : b) *
      0.85;
  return _SceneBuildResult(
    Scene3D(nodes: nodes, name: 'heatmap3d'),
    sceneRadius,
  );
}
