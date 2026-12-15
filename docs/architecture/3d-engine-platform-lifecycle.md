# 3D engine platform and resource lifecycle

## Supported platform posture

Tenun 3D delegates rendering and embedded-view management to
`flutter_3d_controller`. Its published compatibility notes currently identify
Android, iOS, and Web as stable, macOS as beta, and Windows as not yet supported.
Tenun must not broaden those guarantees.

| Platform | Upstream status | Integration notes |
| --- | --- | --- |
| Android | Stable | App needs network permission for remote models and the loopback model server; upstream documents minimum SDK 21. |
| iOS | Stable | Upstream documents the embedded-views preview opt-in. Validate gesture handling on real devices. |
| Web | Stable | App entry page must load the package's `model_viewer.min.js` asset. Remote model hosts must allow CORS. |
| macOS | Beta | Outgoing network access is required for remote/loopback loading; upstream documents additional WebView transparency setup and notes rare issues. |
| Windows | Not supported by upstream | Do not claim Tenun 3D support until the dependency provides a supported implementation. |

These are upstream integration requirements, not automatic configuration
performed by Tenun. Consult the dependency's current installation guide before
shipping platform-specific applications.

## Load lifecycle

- `onLoad` is the only success signal that marks a model ready for lifecycle
  commands.
- `onError` is forwarded to the chart host after the coordinator clears its
  loaded and one-shot entrance state.
- A later successful retry can start the configured entrance animation once.
- A source or controller replacement starts a new model lifecycle.
- Visibility, TickerMode, and reduced-motion gates only affect a successfully
  loaded model.

The wrapper intentionally does not infer load success from widget creation,
progress callbacks, or controller construction.

## Ownership and cleanup

The chart widget creates and owns its `Flutter3DController`. The Tenun viewer
wrapper owns only its visibility binding and lifecycle coordinator. The
underlying `flutter_3d_controller` plugin owns its embedded platform view,
WebView/model-viewer resources, and plugin-side cleanup.

Tenun detaches its own listeners and stops issuing lifecycle commands after
dispose. It does not call an undocumented controller `dispose` method or
claim to directly release native WebView/engine resources. The upstream 2.3.0
changelog records a fix to clear its loaded state when the viewer widget is
disposed; that is plugin behavior, not a Tenun-owned cleanup guarantee.

## Failure and retry behavior

A failed model load clears Tenun's loaded state and entrance-animation gate.
If the plugin reports an error after a prior successful load, Tenun pauses
rotation and animation before forwarding the error. The host remains responsible
for presenting the error, deciding whether to retry, and replacing the model
source when appropriate.

## Verification requirements

Before declaring a platform release-ready, run the example and lifecycle tests
on that target. At minimum verify:

1. First load, successful load, and failed load callbacks.
2. Retry after failure and replacement of a loaded model.
3. Repeated mount/unmount and route/tab visibility changes.
4. No controller calls before successful load or after wrapper disposal.
5. Android and iOS gesture behavior on physical devices; Web asset loading and
   CORS; macOS WebView/network behavior where beta support is accepted.

Unit tests using the fake controller validate Tenun's lifecycle decisions only.
They do not prove native plugin resource cleanup or cross-platform rendering.
