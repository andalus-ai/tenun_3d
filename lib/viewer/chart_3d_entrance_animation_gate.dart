/// Tracks the one-shot entrance animation for the currently loaded model.
///
/// Visibility changes must not claim the entrance animation a second time.
/// Reset this gate only when the viewer's source or controller is replaced.
class Chart3DEntranceAnimationGate {
  bool _started = false;

  bool get hasStarted => _started;

  /// Returns true exactly once, when the caller first becomes eligible to play.
  bool claimStart() {
    if (_started) return false;
    _started = true;
    return true;
  }

  void reset() => _started = false;
}
