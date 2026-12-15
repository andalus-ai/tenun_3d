import 'package:flutter_test/flutter_test.dart';
import 'package:tenun_3d/viewer/chart_3d_viewer_lifecycle_coordinator.dart';

class _FakeController implements Chart3DViewerControllerPort {
  final List<String> calls = [];

  @override
  void pauseRotation() => calls.add('pauseRotation');

  @override
  void startRotation({required double rotationSpeed}) =>
      calls.add('startRotation:$rotationSpeed');

  @override
  void pauseAnimation() => calls.add('pauseAnimation');

  @override
  void playAnimation({required String animationName, required int loopCount}) =>
      calls.add('playAnimation:$animationName:$loopCount');
}

Chart3DViewerLifecycleCoordinator _coordinator(
  _FakeController controller, {
  bool autoRotate = true,
  bool entranceAnimation = true,
}) => Chart3DViewerLifecycleCoordinator(
  controller: controller,
  autoRotate: autoRotate,
  rotationSpeed: 18,
  entranceAnimation: entranceAnimation,
  animationName: 'growIn',
);

void main() {
  group('Chart3DViewerLifecycleCoordinator', () {
    test('does not issue controller calls before model load', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake);

      lifecycle.setActive(true);

      expect(fake.calls, isEmpty);
    });

    test('starts rotation and entrance animation after active load', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake)..setActive(true);

      lifecycle.onModelLoaded();

      expect(fake.calls, [
        'startRotation:18.0',
        'playAnimation:growIn:1',
      ]);
    });

    test('pauses while inactive and never replays entrance on resume', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake)..setActive(true);
      lifecycle.onModelLoaded();

      lifecycle.setActive(false);
      lifecycle.setActive(true);

      expect(fake.calls.where((call) => call.startsWith('playAnimation')), hasLength(1));
      expect(fake.calls, contains('pauseAnimation'));
      expect(fake.calls.last, 'startRotation:18.0');
    });

    test('hidden model pauses when it finishes loading', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake);

      lifecycle.onModelLoaded();

      expect(fake.calls, ['pauseRotation', 'pauseAnimation']);
      expect(lifecycle.hasStartedEntranceAnimation, isFalse);
    });

    test('reduced motion or TickerMode gate remains caller-controlled', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake);

      lifecycle.setActive(false);
      lifecycle.onModelLoaded();
      expect(fake.calls, ['pauseRotation', 'pauseAnimation']);

      lifecycle.setActive(true);
      expect(fake.calls.last, 'playAnimation:growIn:1');
    });

    test('model load error clears loaded and entrance state', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake)..setActive(true);
      lifecycle.onModelLoaded();
      lifecycle.onModelError();

      expect(lifecycle.isLoaded, isFalse);
      expect(lifecycle.hasStartedEntranceAnimation, isFalse);
      expect(fake.calls.sublist(fake.calls.length - 2), [
        'pauseRotation',
        'pauseAnimation',
      ]);
    });

    test('failed load can retry and starts entrance once after success', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake)..setActive(true);
      lifecycle.onModelLoaded();
      lifecycle.onModelError();
      lifecycle.onModelLoaded();

      expect(fake.calls.where((call) => call.startsWith('playAnimation')), hasLength(2));
      expect(lifecycle.isLoaded, isTrue);
    });

    test('error before first load does not call an uninitialized controller', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake);

      lifecycle.onModelError();

      expect(fake.calls, isEmpty);
      expect(lifecycle.isLoaded, isFalse);
    });

    test('replacement model resets load and one-shot state', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake)..setActive(true);
      lifecycle.onModelLoaded();
      lifecycle.resetModel();
      expect(lifecycle.isLoaded, isFalse);
      expect(fake.calls.sublist(fake.calls.length - 2), [
        'pauseRotation',
        'pauseAnimation',
      ]);
      lifecycle.onModelLoaded();

      expect(fake.calls.where((call) => call.startsWith('playAnimation')), hasLength(2));
    });

    test('option changes update rotation without replaying entrance', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake)..setActive(true);
      lifecycle.onModelLoaded();
      lifecycle.updateOptions(
        autoRotate: true,
        rotationSpeed: 24,
        entranceAnimation: true,
        animationName: 'fadeIn',
      );

      expect(fake.calls.last, 'startRotation:24.0');
      expect(fake.calls.where((call) => call.startsWith('playAnimation')), hasLength(1));
    });

    test('dispose makes later lifecycle notifications inert', () {
      final fake = _FakeController();
      final lifecycle = _coordinator(fake)..setActive(true);
      lifecycle.onModelLoaded();
      final countAtDispose = fake.calls.length;
      lifecycle.dispose();
      lifecycle.setActive(false);
      lifecycle.resetModel();
      lifecycle.onModelLoaded();
      lifecycle.onModelError();

      expect(fake.calls, hasLength(countAtDispose));
    });
  });
}
