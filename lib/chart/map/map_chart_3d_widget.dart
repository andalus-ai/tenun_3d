import 'package:flutter/material.dart';
import '../../viewer/chart_3d_viewer.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:lite_3d_core/lite_3d_core.dart';

import 'package:tenun_3d_core/legend/chart_3d_legend.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'map_chart_3d_config.dart';

/// Renders a [Map3DChartConfig]. Same GLB/hosting/camera/legend pipeline
/// as the other chart widgets — see [Bar3DChartWidget]'s doc comment for
/// the viewer's shared capabilities/limitations. Unlike `geo3d`, nothing
/// here needs [MeshBuilder.radialPin]/[Node3D.rotation]: an equirectangular
/// map's markers and graticule lines are all axis-aligned rectangles
/// (`MeshBuilder.cuboid` with the right `sizeX`/`sizeY`/`sizeZ`), so the
/// "growIn" animation applies to every data node with no extra work.
class Map3DChartWidget extends StatefulWidget {
  const Map3DChartWidget({super.key, required this.config, this.onPointTap, this.visibilityListenable});

  final Map3DChartConfig config;
  /// Optional host visibility signal for offscreen chart lifecycle.
  final ValueListenable<bool>? visibilityListenable;
  final ValueChanged<String>? onPointTap;

  @override
  State<Map3DChartWidget> createState() => _Map3DChartWidgetState();
}

class _Map3DChartWidgetState extends State<Map3DChartWidget> {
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
  void didUpdateWidget(covariant Map3DChartWidget oldWidget) {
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
            rotationSpeed: 10,
            entranceAnimation: widget.config.entranceAnimation,
            activeGestureInterceptor: true,
            onLoad: (_) => _applyCamera(),
            onError: (err) =>
                setState(() => _error = 'Viewer failed to load model: $err'),
          ),
        ),
        Chart3DLegend(
          entries: [
            for (var i = 0; i < widget.config.points.length; i++)
              widget.config.points[i].label ?? '#${i + 1}',
          ],
          onTap: widget.onPointTap,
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

/// Equirectangular projection: linear in both axes, matching the
/// convention almost every flat world map image uses. `lng` spans the
/// full X extent, `lat` spans the full Z extent.
double _lngToX(double lng, double mapWidth) => (lng / 180.0) * (mapWidth / 2);
double _latToZ(double lat, double mapDepth) => -(lat / 90.0) * (mapDepth / 2);

_SceneBuildResult _buildScene(Map3DChartConfig c) {
  final nodes = <Node3D>[];
  const baseThickness = 0.02;
  const lineHeight = 0.008;
  const gridThickness = 0.006;
  const axisThickness = 0.016;

  final base = MeshBuilder.groundPlane(
    width: c.mapWidth,
    depth: c.mapDepth,
    thickness: baseThickness,
  );
  nodes.add(
    Node3D(
      name: 'base',
      mesh: base,
      material: Material3D(
        baseColor: c.baseColor,
        roughness: 0.95,
        metallic: 0.0,
      ),
      translation: const Vec3(0, -baseThickness, 0),
      animatable: false,
    ),
  );

  // Graticule: a line every `gridStepDeg`, plus the equator/meridian
  // always drawn (thicker, in axisColor) regardless of whether the step
  // would already land on them.
  for (var lng = -180.0; lng <= 180.0 + 1e-6; lng += c.gridStepDeg) {
    final x = _lngToX(lng, c.mapWidth);
    nodes.add(
      Node3D(
        name: 'meridian_$lng',
        mesh: MeshBuilder.cuboid(
          sizeX: gridThickness,
          sizeY: lineHeight,
          sizeZ: c.mapDepth,
        ),
        material: Material3D(baseColor: c.gridColor, roughness: 0.8),
        translation: Vec3(x, 0, 0),
        animatable: false,
      ),
    );
  }
  for (var lat = -90.0; lat <= 90.0 + 1e-6; lat += c.gridStepDeg) {
    final z = _latToZ(lat, c.mapDepth);
    nodes.add(
      Node3D(
        name: 'parallel_$lat',
        mesh: MeshBuilder.cuboid(
          sizeX: c.mapWidth,
          sizeY: lineHeight,
          sizeZ: gridThickness,
        ),
        material: Material3D(baseColor: c.gridColor, roughness: 0.8),
        translation: Vec3(0, 0, z),
        animatable: false,
      ),
    );
  }
  nodes.add(
    Node3D(
      name: 'prime_meridian',
      mesh: MeshBuilder.cuboid(
        sizeX: axisThickness,
        sizeY: lineHeight,
        sizeZ: c.mapDepth,
      ),
      material: Material3D(baseColor: c.axisColor, roughness: 0.7),
      translation: const Vec3(0, 0, 0),
      animatable: false,
    ),
  );
  nodes.add(
    Node3D(
      name: 'equator',
      mesh: MeshBuilder.cuboid(
        sizeX: c.mapWidth,
        sizeY: lineHeight,
        sizeZ: axisThickness,
      ),
      material: Material3D(baseColor: c.axisColor, roughness: 0.7),
      translation: const Vec3(0, 0, 0),
      animatable: false,
    ),
  );

  if (c.points.isNotEmpty) {
    var minValue = double.infinity;
    var maxValue = double.negativeInfinity;
    for (final p in c.points) {
      if (p.value < minValue) minValue = p.value;
      if (p.value > maxValue) maxValue = p.value;
    }
    final hasRange = maxValue > minValue;

    for (var i = 0; i < c.points.length; i++) {
      final point = c.points[i];
      final t = hasRange
          ? (point.value - minValue) / (maxValue - minValue)
          : 0.5;
      final x = _lngToX(point.lng, c.mapWidth);
      final z = _latToZ(point.lat, c.mapDepth);
      final height = 0.05 + t * c.maxMarkerHeight;
      final color = c.markerColorScale.colorAt(t);

      nodes.add(
        Node3D(
          name: 'marker_${point.label ?? '#${i + 1}'}',
          mesh: MeshBuilder.cuboid(
            sizeX: c.markerFootprint,
            sizeY: height,
            sizeZ: c.markerFootprint,
          ),
          material: Material3D(baseColor: color),
          translation: Vec3(x, 0, z),
          datumId: point.label ?? '#${i + 1}',
          animatable: c.entranceAnimation,
        ),
      );
    }
  }

  final sceneRadius =
      (c.mapWidth > c.mapDepth ? c.mapWidth : c.mapDepth) * 0.75;
  return _SceneBuildResult(Scene3D(nodes: nodes, name: 'map3d'), sceneRadius);
}
