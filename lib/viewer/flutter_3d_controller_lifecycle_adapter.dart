import 'package:flutter_3d_controller/flutter_3d_controller.dart';

import 'chart_3d_viewer_lifecycle_coordinator.dart';

/// Adapts the package controller to the lifecycle coordinator's small port.
class Flutter3DControllerLifecycleAdapter
    implements Chart3DViewerControllerPort {
  Flutter3DControllerLifecycleAdapter(this.controller);

  final Flutter3DController controller;

  @override
  void pauseRotation() => controller.pauseRotation();

  @override
  void startRotation({required double rotationSpeed}) =>
      controller.startRotation(rotationSpeed: rotationSpeed);

  @override
  void pauseAnimation() => controller.pauseAnimation();

  @override
  void playAnimation({required String animationName, required int loopCount}) =>
      controller.playAnimation(
        animationName: animationName,
        loopCount: loopCount,
      );
}
