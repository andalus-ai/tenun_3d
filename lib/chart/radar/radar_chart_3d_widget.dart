import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../viewer/chart_3d_viewer.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';

import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';
import 'radar_chart_3d_config.dart';

/// Renders a [Radar3DChartConfig]. Same GLB/hosting/camera/legend
/// pipeline as the other chart widgets — see [Bar3DChartWidget]'s doc
/// comment for the viewer's shared capabilities/limitations. Every
/// series polygon is a [MeshBuilder.fan] fill plus [MeshBuilder
/// .tubeSegment] outline segments — both animate on load, the outline
/// because each segment grows along its own length (real per-segment
/// rotation, same mechanism `line3d` uses) and the fill because, being a
/// flat shape with no meaningful X/Z growth to animate, it rises from
/// the axis plane up to its resting height instead — a different but
/// still deliberate effect, not a broken one.
class Radar3DChartWidget extends StatefulWidget {
  const Radar3DChartWidget({super.key, required this.config, this.onAxisTap, this.visibilityListenable});

  final Radar3DChartConfig config;
  /// Optional host visibility signal for offscreen chart lifecycle.
  final ValueListenable<bool>? visibilityListenable;
  final ValueChanged<String>? onAxisTap;

  @override
  State<Radar3DChartWidget> createState() => _Radar3DChartWidgetState();
}

class _Radar3DChartWidgetState extends State<Radar3DChartWidget> {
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
  void didUpdateWidget(covariant Radar3DChartWidget oldWidget) {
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
          entries: widget.config.indicators,
          onTap: widget.onAxisTap,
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

_SceneBuildResult _buildScene(Radar3DChartConfig c) {
  final n = c.indicators.length;
  final nodes = <Node3D>[];
  if (n < 3) {
    // A radar chart needs at least 3 axes to form a polygon; bail out
    // to an empty (but valid) scene rather than produce degenerate
    // zero-area geometry.
    return _SceneBuildResult(
      Scene3D(nodes: nodes, name: 'radar3d'),
      c.chartRadius,
    );
  }

  final directions = List<Vec3>.generate(n, (i) {
    final angle = 2 * math.pi * i / n;
    return Vec3(math.cos(angle), 0, math.sin(angle));
  });

  // Each axis is normalized independently against its own max across
  // every series — different metrics rarely share a scale.
  final axisMax = List<double>.filled(n, 0);
  for (final s in c.series) {
    final data = s.data ?? const [];
    for (var i = 0; i < n; i++) {
      if (i < data.length && data[i] is num) {
        final v = (data[i] as num).toDouble();
        if (v > axisMax[i]) axisMax[i] = v;
      }
    }
  }
  for (var i = 0; i < n; i++) {
    if (axisMax[i] <= 0) axisMax[i] = 1;
  }

  const axisThickness = 0.012;
  const ringThickness = 0.008;

  for (var i = 0; i < n; i++) {
    final oriented = MeshBuilder.tubeSegment(
      from: Vec3.zero,
      to: directions[i] * c.chartRadius,
      radius: axisThickness,
    );
    nodes.add(
      Node3D(
        name: 'axis_${c.indicators[i]}',
        mesh: oriented.mesh,
        translation: oriented.translation,
        rotation: oriented.rotation,
        material: const Material3D(baseColor: [0.6, 0.6, 0.63, 1.0]),
        animatable: false,
      ),
    );
  }

  for (var ring = 1; ring <= c.ringCount; ring++) {
    final ringRadius = c.chartRadius * ring / c.ringCount;
    for (var i = 0; i < n; i++) {
      final from = directions[i] * ringRadius;
      final to = directions[(i + 1) % n] * ringRadius;
      final oriented = MeshBuilder.tubeSegment(
        from: from,
        to: to,
        radius: ringThickness,
      );
      nodes.add(
        Node3D(
          name: 'ring_${ring}_$i',
          mesh: oriented.mesh,
          translation: oriented.translation,
          rotation: oriented.rotation,
          material: const Material3D(baseColor: [0.8, 0.8, 0.83, 1.0]),
          animatable: false,
        ),
      );
    }
  }

  for (var si = 0; si < c.series.length; si++) {
    final series = c.series[si];
    final data = series.data ?? const [];
    final color = c.seriesColors[si % c.seriesColors.length];
    final layerY = 0.02 + si * c.layerGap;
    final seriesName = series.name ?? 'series_$si';

    final rim = List<Vec3>.generate(n, (i) {
      final raw = i < data.length && data[i] is num
          ? (data[i] as num).toDouble()
          : 0.0;
      final t = (raw / axisMax[i]).clamp(0.0, 1.0).toDouble();
      final d = directions[i] * (t * c.chartRadius);
      return Vec3(d.x, layerY, d.z);
    });

    nodes.add(
      Node3D(
        name: '${seriesName}_fill',
        mesh: MeshBuilder.fan(
          center: Vec3(0, layerY, 0),
          rim: rim,
          closed: true,
        ),
        material: Material3D(baseColor: color, opacity: 0.4, doubleSided: true),
        seriesId: seriesName,
        animatable: c.entranceAnimation,
      ),
    );

    for (var i = 0; i < n; i++) {
      final oriented = MeshBuilder.tubeSegment(
        from: rim[i],
        to: rim[(i + 1) % n],
        radius: axisThickness * 0.8,
      );
      nodes.add(
        Node3D(
          name: '${seriesName}_outline_$i',
          mesh: oriented.mesh,
          translation: oriented.translation,
          rotation: oriented.rotation,
          material: Material3D(baseColor: color),
          seriesId: seriesName,
          datumId: c.indicators[i],
          animatable: c.entranceAnimation,
        ),
      );
    }
  }

  return _SceneBuildResult(
    Scene3D(nodes: nodes, name: 'radar3d'),
    c.chartRadius * 1.6,
  );
}
