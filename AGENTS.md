# Agent guidance

## 3D viewer lifecycle

- Use `Chart3DViewer` from `lib/viewer/chart_3d_viewer.dart` for chart-owned `Flutter3DViewer` instances.
- Keep the viewer/controller lifecycle centralized; chart widgets should only configure camera and chart-specific animation options.
- Lifecycle decisions belong in `Chart3DViewerLifecycleCoordinator`; keep the controller port minimal and test lifecycle behavior with a fake rather than requiring a native 3D engine.
- Preserve the existing default visual behavior unless reduced motion, `TickerMode`, or an optional host `visibilityListenable` disables animation.
- Treat host visibility as an optional `ValueListenable<bool>`; do not add an automatic visibility detector dependency.
- Pause with the controller's state-preserving pause APIs. Do not use `stopRotation()` when hiding a chart because it resets camera orientation.
- Keep controller ownership in the chart widget. The adapter/coordinator must never dispose the chart-owned controller; do not invent a plugin disposal call unless the upstream API documents one.
- Forward both successful model loads and load errors through `Chart3DViewer`; a failed load must clear coordinator loaded/entrance state before the host error callback runs.
- Reset model-loaded and entrance-animation state when the source or controller is replaced, and after a failed load so retries can initialize cleanly.
- Do not serialize runtime visibility/listenable state into chart configuration JSON.
- Every implemented 3D chart family must expose an optional `visibilityListenable` and pass it to `Chart3DViewer`.
- The entrance animation is one-shot per successful load. Do not call `playAnimation()` again on visibility or `TickerMode` resume unless the controller API explicitly guarantees frame-accurate resume.
- Keep reduced-motion behavior and TickerMode gating consistent across all 3D chart families.
- Treat upstream platform support as Android/iOS/Web stable and macOS beta; do not advertise Windows support until the dependency ships it.

## 3D platform verification

- Keep `example/lib/main.dart` runnable from the `example/` package; update its `pubspec.yaml` when adding direct imports.
- The example currently relies on sibling checkouts for `tenun_3d_core` and `lite_3d_core` through the root package's path dependencies. Document this workspace requirement; do not silently replace local package dependencies with arbitrary hosted versions.
- Keep the platform smoke procedure in `docs/testing/3d-platform-verification.md` synchronized with upstream dependency support.
- Separate fake-controller unit-test evidence from real plugin/platform smoke-test evidence. Never claim native cleanup or platform verification based only on coordinator tests.
- Record per-platform environment and results; unsupported targets remain blocked, not passed.
