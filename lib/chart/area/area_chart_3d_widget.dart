import 'package:flutter/material.dart';
import '../../viewer/chart_3d_viewer.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'area_chart_3d_config.dart';
import 'package:lite_3d_core/lite_3d_core.dart';

/// Renders an [Area3DChartConfig]. Same GLB/hosting/camera/legend
/// pipeline as the other chart widgets — see [Bar3DChartWidget]'s doc
/// comment for the viewer's shared capabilities/limitations.
///
/// The fill (`MeshBuilder.ribbonStrip`) is built with its final absolute
/// shape already baked into vertex positions (no node translation/
/// rotation needed, since — unlike a `geo3d` marker — nothing about it
/// is tilted off-axis). That happens to make its "growIn" entrance
/// animation especially fitting: scaling the node's local Y toward zero
/// collapses every vertex toward `y = 0` — the bottom edge is already
/// there, so only the top edge visibly moves — which reads as the whole
/// area rising up from the ground, closer to how area charts usually
/// animate in than the generic "scale from a floating anchor" effect
/// bars/slices get.
class Area3DChartWidget extends StatefulWidget {
  const Area3DChartWidget({
    super.key,
    required this.config,
    this.onCategoryTap,
    this.visibilityListenable,
  });

  final Area3DChartConfig config;
  /// Optional host-provided visibility gate for offscreen/sliver embedding.
  final ValueListenable<bool>? visibilityListenable;
  final ValueChanged<String>? onCategoryTap;

  @override
  State<Area3DChartWidget> createState() => _Area3DChartWidgetState();
}

class _Area3DChartWidgetState extends State<Area3DChartWidget> {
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
  void didUpdateWidget(covariant Area3DChartWidget oldWidget) {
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

_SceneBuildResult _buildScene(Area3DChartConfig c) {
  final categoryCount = c.categories.length;
  final seriesCount = c.series.isEmpty ? 1 : c.series.length;
  final totalWidth = categoryCount * c.categorySpacing;
  final totalDepth = seriesCount * c.rowSpacing;

  var maxAbsValue = 0.0;
  for (final s in c.series) {
    for (final v in (s.data ?? const [])) {
      if (v is num && v.abs() > maxAbsValue) maxAbsValue = v.abs().toDouble();
    }
  }
  if (maxAbsValue == 0) maxAbsValue = 1;
  final heightScale = c.desiredMaxHeight / maxAbsValue;

  final nodes = <Node3D>[];

  const groundThickness = 0.05;
  final ground = MeshBuilder.groundPlane(
    width: totalWidth + c.categorySpacing,
    depth: totalDepth + c.rowSpacing,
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

  for (var si = 0; si < c.series.length; si++) {
    final series = c.series[si];
    final data = series.data ?? const [];
    final color = c.seriesColors[si % c.seriesColors.length];
    final z = si * c.rowSpacing - totalDepth / 2 + c.rowSpacing / 2;
    final seriesName = series.name ?? 'series_$si';

    final topPoints = <Vec3>[
      for (var ci = 0; ci < categoryCount; ci++)
        Vec3(
          ci * c.categorySpacing - totalWidth / 2 + c.categorySpacing / 2,
          ci < data.length && data[ci] is num
              ? (data[ci] as num).toDouble() * heightScale
              : 0.0,
          z,
        ),
    ];
    final bottomPoints = <Vec3>[for (final p in topPoints) Vec3(p.x, 0, p.z)];

    if (topPoints.length >= 2) {
      nodes.add(
        Node3D(
          name: '${seriesName}_fill',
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

      for (var i = 0; i < topPoints.length - 1; i++) {
        final oriented = MeshBuilder.tubeSegment(
          from: topPoints[i],
          to: topPoints[i + 1],
          radius: 0.035,
        );
        nodes.add(
          Node3D(
            name: '${seriesName}_edge_$i',
            mesh: oriented.mesh,
            translation: oriented.translation,
            rotation: oriented.rotation,
            material: Material3D(baseColor: color),
            seriesId: seriesName,
            animatable: c.entranceAnimation,
          ),
        );
      }
    }

    for (var ci = 0; ci < topPoints.length; ci++) {
      nodes.add(
        Node3D(
          name: '${seriesName}_marker_$ci',
          mesh: MeshBuilder.sphere(
            radius: c.markerRadius,
            stacks: 10,
            slices: 14,
          ),
          material: Material3D(baseColor: color, roughness: 0.4),
          translation: topPoints[ci],
          datumId: c.categories[ci],
          seriesId: seriesName,
          animatable: c.entranceAnimation,
        ),
      );
    }
  }

  final sceneRadius =
      [
        totalWidth,
        totalDepth,
        c.desiredMaxHeight,
      ].reduce((a, b) => a > b ? a : b) *
      0.9;

  return _SceneBuildResult(Scene3D(nodes: nodes, name: 'area3d'), sceneRadius);
}
