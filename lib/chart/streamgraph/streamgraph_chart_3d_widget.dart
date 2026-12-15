import 'package:flutter/material.dart';
import '../../viewer/chart_3d_viewer.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';

import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'streamgraph_chart_3d_config.dart';

/// Renders a [Streamgraph3DChartConfig]. Same GLB/hosting/camera/legend
/// pipeline as the other chart widgets — see [Bar3DChartWidget]'s doc
/// comment for the viewer's shared capabilities/limitations.
///
/// Deliberately has no ground plane, unlike every other chart in this
/// package: a streamgraph's baseline moves (it's centered per category,
/// not anchored at zero), so a flat reference plane at `y = 0` wouldn't
/// consistently mean anything and would just visually clutter the flow.
class Streamgraph3DChartWidget extends StatefulWidget {
  const Streamgraph3DChartWidget({
    super.key,
    required this.config,
    this.onCategoryTap,
    this.visibilityListenable,
  });

  final Streamgraph3DChartConfig config;
  /// Optional host visibility signal for offscreen chart lifecycle.
  final ValueListenable<bool>? visibilityListenable;
  final ValueChanged<String>? onCategoryTap;

  @override
  State<Streamgraph3DChartWidget> createState() =>
      _Streamgraph3DChartWidgetState();
}

class _Streamgraph3DChartWidgetState extends State<Streamgraph3DChartWidget> {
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
  void didUpdateWidget(covariant Streamgraph3DChartWidget oldWidget) {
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

_SceneBuildResult _buildScene(Streamgraph3DChartConfig c) {
  final categoryCount = c.categories.length;
  final totalWidth = categoryCount * c.categorySpacing;

  // Raw (unscaled) per-category values, clamped at 0 -- a streamgraph
  // stacks magnitudes, and a negative input would invert part of the
  // stack rather than meaning anything sensible here.
  final valuesByCategory = List<List<double>>.generate(categoryCount, (ci) {
    return [
      for (final s in c.series)
        if (ci < (s.data?.length ?? 0) && s.data![ci] is num)
          ((s.data![ci] as num).toDouble())
              .clamp(0.0, double.infinity)
              .toDouble()
        else
          0.0,
    ];
  });

  var maxTotal = 0.0;
  for (final row in valuesByCategory) {
    final total = row.fold<double>(0, (sum, v) => sum + v);
    if (total > maxTotal) maxTotal = total;
  }
  if (maxTotal == 0) maxTotal = 1;
  final heightScale = c.desiredMaxHeight / maxTotal;

  final nodes = <Node3D>[];
  final seriesCount = c.series.length;

  for (var si = 0; si < seriesCount; si++) {
    final series = c.series[si];
    final color = c.seriesColors[si % c.seriesColors.length];
    final seriesName = series.name ?? 'series_$si';

    final topPoints = <Vec3>[];
    final bottomPoints = <Vec3>[];
    for (var ci = 0; ci < categoryCount; ci++) {
      final row = valuesByCategory[ci];
      final total = row.fold<double>(0, (sum, v) => sum + v);
      var cumulative = -0.5 * total;
      for (var s = 0; s < si; s++) {
        cumulative += row[s];
      }
      final bottom = cumulative;
      final top = cumulative + row[si];
      final x = ci * c.categorySpacing - totalWidth / 2 + c.categorySpacing / 2;
      bottomPoints.add(Vec3(x, bottom * heightScale, 0));
      topPoints.add(Vec3(x, top * heightScale, 0));
    }

    if (topPoints.length >= 2) {
      nodes.add(
        Node3D(
          name: '${seriesName}_band',
          mesh: MeshBuilder.ribbonStrip(
            topPoints: topPoints,
            bottomPoints: bottomPoints,
          ),
          material: Material3D(
            baseColor: color,
            opacity: c.fillOpacity,
            doubleSided: true,
          ),
          seriesId: seriesName,
          animatable: c.entranceAnimation,
        ),
      );
    }
  }

  final sceneRadius =
      [totalWidth, c.desiredMaxHeight].reduce((a, b) => a > b ? a : b) * 0.85;

  return _SceneBuildResult(
    Scene3D(nodes: nodes, name: 'streamgraph3d'),
    sceneRadius,
  );
}
