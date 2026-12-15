import 'package:flutter/material.dart';
import '../../viewer/chart_3d_viewer.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'waterfall_chart_3d_config.dart';

/// Renders a [Waterfall3DChartConfig]. Same GLB/hosting/camera/legend
/// pipeline as the other chart widgets — see [Bar3DChartWidget]'s doc
/// comment for the viewer's shared capabilities/limitations. Every bar
/// here is a plain vertical [MeshBuilder.cuboid] (no rotation needed,
/// same as `bar3d`) — what makes it a waterfall instead of a bar chart is
/// entirely in [_buildScene]'s bookkeeping of running totals, not the
/// geometry.
class Waterfall3DChartWidget extends StatefulWidget {
  const Waterfall3DChartWidget({
    super.key,
    required this.config,
    this.onCategoryTap,
    this.visibilityListenable,
  });

  final Waterfall3DChartConfig config;
  /// Optional host visibility signal for offscreen chart lifecycle.
  final ValueListenable<bool>? visibilityListenable;
  final ValueChanged<String>? onCategoryTap;

  @override
  State<Waterfall3DChartWidget> createState() => _Waterfall3DChartWidgetState();
}

class _Waterfall3DChartWidgetState extends State<Waterfall3DChartWidget> {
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
  void didUpdateWidget(covariant Waterfall3DChartWidget oldWidget) {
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
          entries: widget.config.categories,
          onTap: widget.onCategoryTap,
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

/// One resolved bar's data-space (unscaled) extent, plus what kind it is
/// — computed first, independent of pixel/model scale, so the min/max
/// across every bar can be found before any geometry is built.
class _ResolvedStep {
  const _ResolvedStep({
    required this.dataBottom,
    required this.dataTop,
    required this.isTotal,
    required this.isIncrease,
    required this.runningAfter,
  });
  final double dataBottom;
  final double dataTop;
  final bool isTotal;
  final bool isIncrease;
  final double runningAfter;
}

List<_ResolvedStep> _resolveSteps(Waterfall3DChartConfig c) {
  final data = c.series.isNotEmpty
      ? (c.series.first.data ?? const [])
      : const [];
  final steps = <_ResolvedStep>[];
  var running = 0.0;

  for (var i = 0; i < c.categories.length; i++) {
    final raw = i < data.length && data[i] is num
        ? (data[i] as num).toDouble()
        : 0.0;
    if (c.totalIndices.contains(i)) {
      final newRunning = raw;
      steps.add(
        _ResolvedStep(
          dataBottom: 0,
          dataTop: newRunning,
          isTotal: true,
          isIncrease: newRunning >= 0,
          runningAfter: newRunning,
        ),
      );
      running = newRunning;
    } else {
      final newRunning = running + raw;
      steps.add(
        _ResolvedStep(
          dataBottom: running < newRunning ? running : newRunning,
          dataTop: running < newRunning ? newRunning : running,
          isTotal: false,
          isIncrease: raw >= 0,
          runningAfter: newRunning,
        ),
      );
      running = newRunning;
    }
  }
  return steps;
}

_SceneBuildResult _buildScene(Waterfall3DChartConfig c) {
  final steps = _resolveSteps(c);
  final categoryCount = c.categories.length;
  final spacing = c.barSize + c.gap;
  final totalWidth = categoryCount * spacing;

  var minData = 0.0;
  var maxData = 0.0;
  for (final s in steps) {
    if (s.dataBottom < minData) minData = s.dataBottom;
    if (s.dataTop > maxData) maxData = s.dataTop;
  }
  final dataRange = maxData - minData;
  final heightScale = dataRange > 0 ? c.desiredMaxHeight / dataRange : 1.0;
  final yOffset = -minData * heightScale;

  final nodes = <Node3D>[];

  const groundThickness = 0.05;
  final ground = MeshBuilder.groundPlane(
    width: totalWidth + c.gap,
    depth: c.barSize + c.gap,
    thickness: groundThickness,
  );
  nodes.add(
    Node3D(
      name: 'ground',
      mesh: ground,
      material: const Material3D(
        baseColor: [0.88, 0.88, 0.91, 1.0],
        roughness: 0.95,
        metallic: 0.0,
      ),
      translation: const Vec3(0, -groundThickness, 0),
      animatable: false,
    ),
  );

  // Reference line at the data-space zero, only worth drawing separately
  // from the ground when some cumulative value actually dips negative
  // (otherwise it would sit exactly on the ground plane already).
  if (minData < 0) {
    nodes.add(
      Node3D(
        name: 'zero_line',
        mesh: MeshBuilder.cuboid(
          sizeX: totalWidth + c.gap,
          sizeY: 0.006,
          sizeZ: c.barSize + c.gap,
        ),
        material: const Material3D(
          baseColor: [0.4, 0.4, 0.45, 0.5],
          opacity: 0.5,
        ),
        translation: Vec3(0, yOffset, 0),
        animatable: false,
      ),
    );
  }

  for (var i = 0; i < steps.length; i++) {
    final step = steps[i];
    final x = i * spacing - totalWidth / 2 + spacing / 2;
    final barBottom = step.dataBottom * heightScale + yOffset;
    final barHeight = (step.dataTop - step.dataBottom) * heightScale;
    final color = step.isTotal
        ? c.totalColor
        : (step.isIncrease ? c.increaseColor : c.decreaseColor);

    nodes.add(
      Node3D(
        name: 'bar_${c.categories[i]}',
        mesh: MeshBuilder.cuboid(
          sizeX: c.barSize,
          sizeY: barHeight <= 0 ? 0.01 : barHeight,
          sizeZ: c.barSize,
        ),
        material: Material3D(baseColor: color),
        translation: Vec3(x, barBottom, 0),
        datumId: c.categories[i],
        animatable: c.entranceAnimation,
      ),
    );

    if (c.showConnectors && i < steps.length - 1) {
      final connectorY = step.runningAfter * heightScale + yOffset;
      final nextX = (i + 1) * spacing - totalWidth / 2 + spacing / 2;
      final connectorSpan = nextX - c.barSize / 2 - (x + c.barSize / 2);
      if (connectorSpan > 0) {
        nodes.add(
          Node3D(
            name: 'connector_$i',
            mesh: MeshBuilder.cuboid(
              sizeX: connectorSpan,
              sizeY: 0.012,
              sizeZ: 0.012,
            ),
            material: const Material3D(baseColor: [0.55, 0.55, 0.58, 1.0]),
            translation: Vec3(
              x + c.barSize / 2 + connectorSpan / 2,
              connectorY,
              0,
            ),
            animatable: false,
          ),
        );
      }
    }
  }

  final sceneRadius =
      [totalWidth, c.desiredMaxHeight].reduce((a, b) => a > b ? a : b) * 0.85;

  return _SceneBuildResult(
    Scene3D(nodes: nodes, name: 'waterfall3d'),
    sceneRadius,
  );
}
