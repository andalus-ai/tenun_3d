/// Minimal controller surface used by the shared 3D viewer lifecycle.
///
/// Keeping this boundary small lets lifecycle behavior be tested without
/// loading a native 3D engine or invoking platform channels.
abstract interface class Chart3DViewerControllerPort {
  void pauseRotation();
  void startRotation({required double rotationSpeed});
  void pauseAnimation();
  void playAnimation({required String animationName, required int loopCount});
}

/// Coordinates lifecycle gates and one-shot entrance animation behavior.
///
/// The coordinator never owns or disposes the supplied controller port.
class Chart3DViewerLifecycleCoordinator {
  Chart3DViewerLifecycleCoordinator({
    required Chart3DViewerControllerPort controller,
    bool autoRotate = false,
    double rotationSpeed = 12,
    bool entranceAnimation = false,
    String animationName = 'growIn',
  }) : _controller = controller,
       _autoRotate = autoRotate,
       _rotationSpeed = rotationSpeed,
       _entranceAnimation = entranceAnimation,
       _animationName = animationName;

  final Chart3DViewerControllerPort _controller;
  bool _autoRotate;
  double _rotationSpeed;
  bool _entranceAnimation;
  String _animationName;
  bool _loaded = false;
  bool _active = false;
  bool _entranceStarted = false;
  bool _disposed = false;

  bool get isLoaded => _loaded;
  bool get isActive => _active;
  bool get hasStartedEntranceAnimation => _entranceStarted;

  void updateOptions({
    required bool autoRotate,
    required double rotationSpeed,
    required bool entranceAnimation,
    required String animationName,
  }) {
    if (_disposed) return;
    final optionsChanged = _autoRotate != autoRotate ||
        _rotationSpeed != rotationSpeed ||
        _entranceAnimation != entranceAnimation ||
        _animationName != animationName;
    _autoRotate = autoRotate;
    _rotationSpeed = rotationSpeed;
    _entranceAnimation = entranceAnimation;
    _animationName = animationName;
    if (_loaded && _active && optionsChanged) _apply();
  }

  /// Marks the current model as loaded and applies the current active gate.
  void onModelLoaded() {
    if (_disposed) return;
    _loaded = true;
    _apply();
  }

  /// Marks the current load as failed and prevents stale lifecycle commands.
  ///
  /// The controller remains owned by the chart widget and the underlying
  /// viewer plugin. This method only pauses a previously loaded model and
  /// resets the one-shot gate so a later successful retry can start cleanly.
  void onModelError() {
    if (_disposed) return;
    if (_loaded) {
      _controller.pauseRotation();
      _controller.pauseAnimation();
    }
    _loaded = false;
    _entranceStarted = false;
  }

  /// Updates the combined visibility/TickerMode/reduced-motion gate.
  void setActive(bool active) {
    if (_disposed || _active == active) return;
    _active = active;
    if (_loaded) _apply();
  }

  /// Starts a fresh lifecycle for a replacement source or controller.
  void resetModel() {
    if (_disposed) return;
    if (_loaded) {
      _controller.pauseRotation();
      _controller.pauseAnimation();
    }
    _loaded = false;
    _entranceStarted = false;
  }

  void _apply() {
    if (!_active) {
      _controller.pauseRotation();
      _controller.pauseAnimation();
      return;
    }
    _applyRotation();
    if (_entranceAnimation && !_entranceStarted) {
      // Claim before invoking the platform controller to avoid duplicate calls
      // if a synchronous lifecycle notification arrives during the call.
      _entranceStarted = true;
      _controller.playAnimation(
        animationName: _animationName,
        loopCount: 1,
      );
    } else if (!_entranceAnimation) {
      _controller.pauseAnimation();
    }
  }

  void _applyRotation() {
    if (_autoRotate) {
      _controller.startRotation(rotationSpeed: _rotationSpeed);
    } else {
      _controller.pauseRotation();
    }
  }

  /// Detaches the coordinator from future lifecycle changes without disposing
  /// the chart-owned controller.
  void dispose() {
    _disposed = true;
  }
}
