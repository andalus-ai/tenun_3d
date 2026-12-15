import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../viewer/chart_3d_viewer.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';
//import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'geo_chart_3d_config.dart';

/// Renders a [Geo3DChartConfig]. Same GLB/hosting/camera/legend pipeline
/// as the other chart widgets — see [Bar3DChartWidget]'s doc comment for
/// the viewer's shared capabilities/limitations.
///
/// Markers are built by [MeshBuilder.radialPin], which returns an
/// upright, unrotated mesh plus a [Node3D] rotation that tilts it to
/// point away from the globe — as opposed to baking that tilt into the
/// mesh's vertex data. That's what lets markers use the shared "growIn"
/// entrance animation correctly: glTF applies a node's scale in local
/// space *before* rotation, so scaling local Y still extrudes the post
/// along its own long axis no matter which way rotation then points it.
class Geo3DChartWidget extends StatefulWidget {
  const Geo3DChartWidget({super.key, required this.config, this.onPointTap, this.visibilityListenable});

  final Geo3DChartConfig config;
  /// Optional host visibility signal for offscreen chart lifecycle.
  final ValueListenable<bool>? visibilityListenable;
  final ValueChanged<String>? onPointTap;

  @override
  State<Geo3DChartWidget> createState() => _Geo3DChartWidgetState();
}

class _Geo3DChartWidgetState extends State<Geo3DChartWidget> {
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
  void didUpdateWidget(covariant Geo3DChartWidget oldWidget) {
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
            rotationSpeed: 8,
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

/// Converts geographic coordinates to the same (radius, latitude,
/// longitude) parametrization [MeshBuilder.sphere] uses internally, so a
/// marker always sits exactly on the globe's actual surface rather than
/// an approximation of it.
Vec3 _latLngToPosition(double latDeg, double lngDeg, double radius) {
  final phi = (90 - latDeg) * math.pi / 180.0; // colatitude: 0 at north pole
  final theta = lngDeg * math.pi / 180.0;
  final ringRadius = math.sin(phi) * radius;
  return Vec3(
    math.cos(theta) * ringRadius,
    math.cos(phi) * radius,
    math.sin(theta) * ringRadius,
  );
}

_SceneBuildResult _buildScene(Geo3DChartConfig c) {
  final nodes = <Node3D>[];

  nodes.add(
    Node3D(
      name: 'globe',
      mesh: MeshBuilder.sphere(radius: c.globeRadius),
      material: Material3D(
        baseColor: c.oceanColor,
        roughness: 0.75,
        metallic: 0.05,
      ),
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
      final surfacePoint = _latLngToPosition(
        point.lat,
        point.lng,
        c.globeRadius,
      );
      final outwardNormal = surfacePoint.normalized();
      final length = 0.05 + t * c.maxMarkerLength;
      final color = c.markerColorScale.colorAt(t);

      final oriented = MeshBuilder.radialPin(
        surfacePoint: surfacePoint,
        outwardNormal: outwardNormal,
        length: length,
        width: c.markerWidth,
      );
      nodes.add(
        Node3D(
          name: 'marker_${point.label ?? '#${i + 1}'}',
          mesh: oriented.mesh,
          translation: oriented.translation,
          rotation: oriented.rotation,
          material: Material3D(baseColor: color),
          datumId: point.label ?? '#${i + 1}',
          animatable: c.entranceAnimation,
        ),
      );
    }
  }

  final sceneRadius = c.globeRadius * 1.8;
  return _SceneBuildResult(Scene3D(nodes: nodes, name: 'geo3d'), sceneRadius);
}
