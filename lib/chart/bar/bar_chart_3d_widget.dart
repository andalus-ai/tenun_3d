import 'package:flutter/material.dart';
import '../../viewer/chart_3d_viewer.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:lite_3d_core/camera/orbit_camera.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'bar_chart_3d_config.dart';

// lib/src/chart/bar/bar_chart_3d_widget.dart
import 'package:flutter/material.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'bar_chart_3d_config.dart';

/// Renders a [Bar3DChartConfig] using the new compiler architecture.
///
/// This widget now uses the [BarChartCompiler] to build the scene,
/// providing better separation of concerns, caching, and performance
/// optimizations.
class Bar3DChartWidget extends StatefulWidget {
  const Bar3DChartWidget({
    super.key,
    required this.config,
    this.onCategoryTap,
    this.compiler,
    this.visibilityListenable,
  });

  final Bar3DChartConfig config;
  /// Optional host-provided visibility gate for offscreen/sliver embedding.
  final ValueListenable<bool>? visibilityListenable;
  final ValueChanged<String>? onCategoryTap;

  /// Optional custom compiler (defaults to [BarChartCompiler])
  final BarChartCompiler? compiler;

  @override
  State<Bar3DChartWidget> createState() => _Bar3DChartWidgetState();
}

class _Bar3DChartWidgetState extends State<Bar3DChartWidget> {
  final Flutter3DController _controller = Flutter3DController();
  final LocalModelServer _server = LocalModelServer();

  String? _modelUrl;
  String? _error;
  double _sceneRadius = 1;

  // Cache the compiler instance
  late final BarChartCompiler _compiler;

  @override
  void initState() {
    super.initState();
    _compiler = widget.compiler ?? const BarChartCompiler();
    _prepare();
  }

  @override
  void didUpdateWidget(covariant Bar3DChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.config, widget.config) ||
        oldWidget.compiler != widget.compiler) {
      _compiler = widget.compiler ?? const BarChartCompiler();
      _prepare();
    }
  }

  Future<void> _prepare() async {
    try {
      // Create compilation context with shared resources
      final context = CompileContext(
        geometryCache: GeometryCache.shared,
        lighting: LightingConfig.defaultSetup(),
        camera: OrbitCamera.defaultPosition(),
        renderSettings: const RenderSettings(
          enableAnimations: true,
          instancingEnabled: true,
        ),
      );

      // Compile the chart using the compiler
      final scene = _compiler.compile(widget.config, context);

      // Calculate scene radius for camera
      _sceneRadius = _calculateSceneRadius(scene);

      // Export to GLB
      final bytes = GlbWriter.build(scene);
      final url = await _server.serve(bytes);

      if (!mounted) return;
      setState(() {
        _modelUrl = url;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not build 3D chart: $e');
    }
  }

  double _calculateSceneRadius(Scene3D scene) {
    final (min, max) = scene.boundingBox;
    final center = Vec3(
      (min.x + max.x) / 2,
      (min.y + max.y) / 2,
      (min.z + max.z) / 2,
    );
    final dx = max.x - center.x;
    final dy = max.y - center.y;
    final dz = max.z - center.z;
    return (dx * dx + dy * dy + dz * dz).sqrt();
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

    // Play entrance animation if available
    _controller.playAnimation(animationName: 'growIn', loopCount: 1);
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
            entranceAnimation: true,
            activeGestureInterceptor: true,
            onLoad: (_) => _applyCamera(),
            onError: (err) =>
                setState(() => _error = 'Viewer failed to load model: $err'),
          ),
        ),
        _CategoryLegend(config: widget.config, onTap: widget.onCategoryTap),
      ],
    );
  }
}

/// Stand-in for in-scene selection (see class doc on [Bar3DChartWidget]
/// for why): a plain row of tappable category labels underneath the 3D
/// viewport, so chart consumers still get a `ChartSelectionEvent`-style
/// callback without relying on picking the underlying viewer doesn't
/// support.
class _CategoryLegend extends StatelessWidget {
  const _CategoryLegend({required this.config, required this.onTap});

  final Bar3DChartConfig config;
  final ValueChanged<String>? onTap;

  @override
  Widget build(BuildContext context) {
    if (config.categories.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final category in config.categories)
            ActionChip(
              label: Text(category),
              onPressed: onTap == null ? null : () => onTap!(category),
            ),
        ],
      ),
    );
  }
}
