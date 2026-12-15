import 'package:flutter/material.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

/// Lifecycle-aware wrapper around [Flutter3DViewer].
///
/// Host visibility is optional. Animation is also gated by Flutter's
/// [TickerMode] and the platform reduced-motion accessibility setting.
/// The supplied controller remains owned by the chart widget.
class Chart3DViewer extends StatefulWidget {
  const Chart3DViewer({
    super.key,
    required this.controller,
    required this.src,
    this.visibilityListenable,
    this.autoRotate = false,
    this.rotationSpeed = 12,
    this.entranceAnimation = false,
    this.animationName = 'growIn',
    this.onLoad,
    this.onError,
    this.activeGestureInterceptor = true,
  });

  final Flutter3DController controller;
  final String src;
  final ValueListenable<bool>? visibilityListenable;
  final bool autoRotate;
  final double rotationSpeed;
  final bool entranceAnimation;
  final String animationName;
  final ValueChanged<String>? onLoad;
  final ValueChanged<String>? onError;
  final bool activeGestureInterceptor;

  @override
  State<Chart3DViewer> createState() => _Chart3DViewerState();
}

class _Chart3DViewerState extends State<Chart3DViewer> {
  Chart3DVisibilityBinding? _binding;
  ValueListenable<bool>? _tickerMode;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerMode = TickerMode.getNotifier(context);
    _updateBinding();
  }

  @override
  void didUpdateWidget(covariant Chart3DViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visibilityListenable != widget.visibilityListenable ||
        oldWidget.controller != widget.controller ||
        oldWidget.autoRotate != widget.autoRotate ||
        oldWidget.entranceAnimation != widget.entranceAnimation) {
      _updateBinding();
      if (_loaded) _applyLifecycle(_binding?.isActive ?? false);
    }
  }

  void _updateBinding() {
    final enabled = !MediaQuery.disableAnimationsOf(context);
    final current = _binding;
    if (current == null) {
      _binding = Chart3DVisibilityBinding(
        visibility: widget.visibilityListenable,
        tickerMode: _tickerMode,
        animationsEnabled: enabled,
        onChanged: _applyLifecycle,
      );
    } else {
      current.update(
        visibility: widget.visibilityListenable,
        tickerMode: _tickerMode,
        animationsEnabled: enabled,
      );
    }
  }

  void _handleLoad(String url) {
    _loaded = true;
    widget.onLoad?.call(url);
    _applyLifecycle(_binding?.isActive ?? false);
  }

  void _applyLifecycle(bool active) {
    if (!_loaded) return;
    if (!active) {
      // Pause APIs preserve the current camera orientation and animation frame.
      widget.controller.pauseRotation();
      widget.controller.pauseAnimation();
      return;
    }
    if (widget.autoRotate) {
      widget.controller.startRotation(rotationSpeed: widget.rotationSpeed);
    } else {
      widget.controller.pauseRotation();
    }
    if (widget.entranceAnimation) {
      widget.controller.playAnimation(
        animationName: widget.animationName,
        loopCount: 1,
      );
    } else {
      widget.controller.pauseAnimation();
    }
  }

  @override
  void dispose() {
    _binding?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Flutter3DViewer(
    key: ValueKey(widget.src),
    controller: widget.controller,
    src: widget.src,
    activeGestureInterceptor: widget.activeGestureInterceptor,
    onLoad: _handleLoad,
    onError: widget.onError,
  );
}
