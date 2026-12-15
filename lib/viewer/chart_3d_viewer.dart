import 'package:flutter/material.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';

import 'chart_3d_viewer_lifecycle_coordinator.dart';
import 'flutter_3d_controller_lifecycle_adapter.dart';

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
  late Flutter3DControllerLifecycleAdapter _controllerAdapter;
  late Chart3DViewerLifecycleCoordinator _lifecycle;

  @override
  void initState() {
    super.initState();
    _createLifecycle();
  }

  void _createLifecycle() {
    _controllerAdapter = Flutter3DControllerLifecycleAdapter(widget.controller);
    _lifecycle = Chart3DViewerLifecycleCoordinator(
      controller: _controllerAdapter,
      autoRotate: widget.autoRotate,
      rotationSpeed: widget.rotationSpeed,
      entranceAnimation: widget.entranceAnimation,
      animationName: widget.animationName,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerMode = TickerMode.getNotifier(context);
    _updateBinding();
  }

  @override
  void didUpdateWidget(covariant Chart3DViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final modelChanged = oldWidget.src != widget.src ||
        oldWidget.controller != widget.controller;
    if (modelChanged) {
      _lifecycle.resetModel();
      if (oldWidget.controller != widget.controller) {
        // The binding callback captures the coordinator instance, so rebuild
        // the binding when its controller/coordinator is replaced.
        _binding?.dispose();
        _binding = null;
        _lifecycle.dispose();
        _createLifecycle();
      }
    }
    _lifecycle.updateOptions(
      autoRotate: widget.autoRotate,
      rotationSpeed: widget.rotationSpeed,
      entranceAnimation: widget.entranceAnimation,
      animationName: widget.animationName,
    );

    if (modelChanged ||
        oldWidget.visibilityListenable != widget.visibilityListenable) {
      _updateBinding();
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
        onChanged: _lifecycle.setActive,
      );
    } else {
      current.update(
        visibility: widget.visibilityListenable,
        tickerMode: _tickerMode,
        animationsEnabled: enabled,
      );
    }
    _lifecycle.setActive(_binding?.isActive ?? false);
  }

  void _handleLoad(String url) {
    _lifecycle.onModelLoaded();
    widget.onLoad?.call(url);
  }

  void _handleError(String error) {
    _lifecycle.onModelError();
    widget.onError?.call(error);
  }

  @override
  void dispose() {
    _binding?.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Flutter3DViewer(
    key: ValueKey((widget.src, widget.controller)),
    controller: widget.controller,
    src: widget.src,
    activeGestureInterceptor: widget.activeGestureInterceptor,
    onLoad: _handleLoad,
    onError: _handleError,
  );
}
