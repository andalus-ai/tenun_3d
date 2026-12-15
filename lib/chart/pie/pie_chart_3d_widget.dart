import 'package:flutter/material.dart';
import '../../viewer/chart_3d_viewer.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:tenun_3d_core/legend/chart_3d_legend.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'pie_chart_3d_config.dart';

/// Renders a [Pie3DChartConfig]. Same pipeline as [Bar3DChartWidget]
/// (scene -> GLB -> loopback host -> `Flutter3DViewer`), only the mesh
/// generator differs: [MeshBuilder.pieSlice] instead of
/// [MeshBuilder.cuboid]. See that widget's doc comment for the
/// underlying viewer's actual capabilities/limitations (no in-scene
/// picking, orbit-only camera) — everything there applies here too.
class Pie3DChartWidget extends StatefulWidget {
  const Pie3DChartWidget({super.key, required this.config, this.onSliceTap, this.visibilityListenable});

  final Pie3DChartConfig config;
  /// Optional host-provided visibility gate for offscreen/sliver embedding.
  final ValueListenable<bool>? visibilityListenable;
  final ValueChanged<String>? onSliceTap;

  @override
  State<Pie3DChartWidget> createState() => _Pie3DChartWidgetState();
}

class _Pie3DChartWidgetState extends State<Pie3DChartWidget> {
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
  void didUpdateWidget(covariant Pie3DChartWidget oldWidget) {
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
    if (widget.config.autoRotate) {
      _controller.startRotation(rotationSpeed: 12);
    }
    if (widget.config.entranceAnimation) {
      _controller.playAnimation(animationName: 'growIn', loopCount: 1);
    }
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
            entranceAnimation: widget.config.entranceAnimation,
            activeGestureInterceptor: true,
            onLoad: (_) => _applyCamera(),
            onError: (err) =>
                setState(() => _error = 'Viewer failed to load model: $err'),
          ),
        ),
        Chart3DLegend(
          entries: widget.config.categories,
          onTap: widget.onSliceTap,
          colors: widget.config.sliceColors,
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

_SceneBuildResult _buildScene(Pie3DChartConfig c) {
  final values = c.series.isNotEmpty
      ? (c.series.first.data ?? const [])
      : const [];
  final magnitudes = <double>[
    for (var i = 0; i < c.categories.length; i++)
      if (i < values.length && values[i] is num)
        (values[i] as num).abs().toDouble()
      else
        0.0,
  ];
  final total = magnitudes.fold<double>(0, (sum, v) => sum + v);

  final innerRadius =
      c.outerRadius * c.innerRadiusRatio.clamp(0.0, 0.95).toDouble();
  final nodes = <Node3D>[];

  // A thin closed ring as the chart's base plate, sized just past the
  // outer edge of the slices — the pie/donut equivalent of the bar
  // chart's ground plane.
  const baseThickness = 0.03;
  final base = MeshBuilder.pieSlice(
    startAngleDeg: 0,
    endAngleDeg: 360,
    outerRadius: c.outerRadius * 1.05,
    height: baseThickness,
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

  if (total > 0) {
    var cumulativeDeg = c.startAngleDeg;
    for (var i = 0; i < c.categories.length; i++) {
      final sweep = magnitudes[i] / total * 360.0;
      final start = cumulativeDeg;
      final end = cumulativeDeg + sweep;
      cumulativeDeg = end;

      // Shrink symmetrically for the visual gap, but never invert a
      // slice that's already thinner than the gap itself.
      final maxHalfGap = (sweep / 2 - 0.01)
          .clamp(0.0, double.infinity)
          .toDouble();
      final halfGap = (c.gapDeg / 2).clamp(0.0, maxHalfGap).toDouble();
      final mesh = MeshBuilder.pieSlice(
        startAngleDeg: start + halfGap,
        endAngleDeg: end - halfGap,
        outerRadius: c.outerRadius,
        innerRadius: innerRadius,
        height: c.thickness,
      );
      nodes.add(
        Node3D(
          name: 'slice_${c.categories[i]}',
          mesh: mesh,
          material: Material3D(
            baseColor: c.sliceColors[i % c.sliceColors.length],
          ),
          datumId: c.categories[i],
          seriesId: c.series.isNotEmpty ? c.series.first.name : null,
          animatable: c.entranceAnimation,
        ),
      );
    }
  }

  final sceneRadius = c.outerRadius * 1.6;
  return _SceneBuildResult(Scene3D(nodes: nodes, name: 'pie3d'), sceneRadius);
}
