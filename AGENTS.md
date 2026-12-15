# Agent guidance

## 3D viewer lifecycle

- Use `Chart3DViewer` from `lib/viewer/chart_3d_viewer.dart` for chart-owned `Flutter3DViewer` instances.
- Keep the viewer/controller lifecycle centralized; chart widgets should only configure camera and chart-specific animation options.
- Preserve the existing default visual behavior unless reduced motion, `TickerMode`, or an optional host `visibilityListenable` disables animation.
- Treat host visibility as an optional `ValueListenable<bool>`; do not add an automatic visibility detector dependency.
- Pause with the controller's state-preserving pause APIs. Do not use `stopRotation()` when hiding a chart because it resets camera orientation.
- Keep controller ownership in the chart widget. `Chart3DViewer` owns only its lifecycle binding and must detach listeners on dispose.
- Do not serialize runtime visibility/listenable state into chart configuration JSON.
- Every implemented 3D chart family must expose an optional `visibilityListenable` and pass it to `Chart3DViewer`.
- The entrance animation is one-shot per loaded model. Do not call `playAnimation()` again on visibility or `TickerMode` resume unless the controller API explicitly guarantees frame-accurate resume.
- Reset model-loaded and entrance-animation state when the source or controller is replaced.
- Keep reduced-motion behavior and TickerMode gating consistent across all 3D chart families.
