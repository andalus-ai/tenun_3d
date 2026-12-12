// lib/src/widget/generic_chart_3d_widget.dart
import 'package:flutter/material.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

/// Generic chart widget that works with any Chart3DConfig
class GenericChart3DWidget<T extends Chart3DConfig> extends StatefulWidget {
  const GenericChart3DWidget({
    super.key,
    required this.config,
    required this.compiler,
    this.onItemTap,
  });

  final T config;
  final ChartCompiler<T> compiler;
  final ValueChanged<String>? onItemTap;

  @override
  State<GenericChart3DWidget<T>> createState() =>
      _GenericChart3DWidgetState<T>();
}

class _GenericChart3DWidgetState<T extends Chart3DConfig>
    extends State<GenericChart3DWidget<T>> {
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
  void didUpdateWidget(covariant GenericChart3DWidget<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config != widget.config ||
        oldWidget.compiler != widget.compiler) {
      _prepare();
    }
  }

  Future<void> _prepare() async {
    try {
      final context = CompileContext(
        geometryCache: GeometryCache.shared,
        lighting: LightingConfig.defaultSetup(),
        camera: OrbitCamera.defaultPosition(),
        renderSettings: const RenderSettings(
          enableAnimations: true,
          instancingEnabled: true,
        ),
      );

      final scene = widget.compiler.compile(widget.config, context);
      _sceneRadius = _calculateSceneRadius(scene);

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
    // Now we can access camera directly from the config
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
          child: Flutter3DViewer(
            key: ValueKey(_modelUrl),
            controller: _controller,
            src: _modelUrl!,
            activeGestureInterceptor: true,
            onLoad: (_) => _applyCamera(),
            onError: (err) =>
                setState(() => _error = 'Viewer failed to load model: $err'),
          ),
        ),
        _buildLegend(),
      ],
    );
  }

  Widget _buildLegend() {
    final entries = widget.config.legendEntries;
    final colors = widget.config.legendColors;

    if (entries.isEmpty) return const SizedBox.shrink();

    return Chart3DLegend(
      entries: entries,
      onTap: widget.onItemTap,
      colors: colors,
    );
  }
}
