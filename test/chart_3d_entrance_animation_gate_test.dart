import 'package:flutter_test/flutter_test.dart';
import 'package:tenun_3d/viewer/chart_3d_entrance_animation_gate.dart';

void main() {
  group('Chart3DEntranceAnimationGate', () {
    test('claims the entrance animation only once', () {
      final gate = Chart3DEntranceAnimationGate();

      expect(gate.hasStarted, isFalse);
      expect(gate.claimStart(), isTrue);
      expect(gate.hasStarted, isTrue);
      expect(gate.claimStart(), isFalse);
      expect(gate.claimStart(), isFalse);
    });

    test('does not claim while inactive until caller becomes eligible', () {
      final gate = Chart3DEntranceAnimationGate();
      var shouldPlay = false;

      if (shouldPlay) gate.claimStart();
      expect(gate.hasStarted, isFalse);

      shouldPlay = true;
      if (shouldPlay) expect(gate.claimStart(), isTrue);
      expect(gate.claimStart(), isFalse);
    });

    test('reset allows a replacement model to play once', () {
      final gate = Chart3DEntranceAnimationGate();

      expect(gate.claimStart(), isTrue);
      gate.reset();

      expect(gate.hasStarted, isFalse);
      expect(gate.claimStart(), isTrue);
      expect(gate.claimStart(), isFalse);
    });
  });
}
