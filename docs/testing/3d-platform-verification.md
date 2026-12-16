# 3D platform verification matrix

## Purpose and evidence levels

This matrix distinguishes three kinds of evidence:

1. **Coordinator unit tests** exercise Tenun's lifecycle state machine with a
   fake controller. They do not load a 3D engine.
2. **Example smoke tests** exercise the real plugin, model loading, rendering,
   navigation, and platform integration on a selected target.
3. **Native lifecycle/resource verification** requires platform-specific
   instrumentation or profiling. A passing widget/unit test is not evidence
   that WebView, platform-view, GPU, or native model resources are released.

Do not mark a platform verified based only on level 1.

## Platform matrix

| Target | Upstream dependency status | Setup before run | Required smoke checks |
| --- | --- | --- | --- |
| Android | Stable | Internet permission; cleartext traffic for the loopback model server; confirm minimum SDK against dependency docs. | First load, render, rotate, back/navigation, repeated open/close, failed URL and retry. |
| iOS | Stable | Enable the embedded-views preview setting required by the dependency. | First load, render, gestures, navigation, repeated open/close, failed URL and retry. |
| Web (Chrome) | Stable | Include the dependency's `model_viewer.min.js` asset in the app page; ensure model URL/CORS policy permits loading. | Asset fetch, model load, render, browser back/navigation, repeated mount/unmount, failed URL and retry. |
| macOS | Beta | Configure outgoing network access and WebView transparency per upstream docs. | First load, render, window resize, route changes, repeated open/close, failed URL and retry. |
| Windows | Not supported upstream | Do not schedule as a supported release target until the dependency adds support. | Track as blocked; do not infer support from Flutter desktop compilation. |

Upstream support and setup can change. Re-check the dependency's installation
guide and changelog when upgrading `flutter_3d_controller`.

## Repeatable smoke procedure

For each supported target:

1. Record target device/OS, Flutter version, dependency lockfile revision,
   browser/WebView version, and date.
2. Launch the example gallery and open every chart family at least once.
3. Wait for the model success callback; verify visible geometry and expected
   camera behavior.
4. Navigate away while the chart is visible, then reopen it. Repeat at least
   ten times to expose obvious stale-view or stale-listener behavior.
5. Hide/show the chart using host visibility where the embedding app supports
   it; verify rotation pauses and resumes without resetting the camera.
6. Trigger a controlled invalid model URL in a dedicated test harness; verify
   the error callback, then retry with a valid URL.
7. Verify reduced-motion behavior and disabled `TickerMode`.
8. On mobile, verify touch gestures and app background/foreground transitions.
   On web/desktop, verify browser/window resize and route/tab transitions.
9. Capture logs and resource observations. For native leak claims, use platform
   profilers and compare repeated mount/unmount cycles; attach evidence to the
   release report.

## Pass criteria

- No crash, uncaught platform-channel error, or permanently blank viewer during
  the smoke procedure.
- Successful loads render and invoke the success callback.
- Failed loads reach the host error callback; a later successful retry works.
- No Tenun lifecycle controller commands occur before successful load or after
  wrapper disposal (covered by coordinator tests).
- Visibility, `TickerMode`, and reduced-motion gates behave as documented.
- Any platform-specific setup or known upstream limitation is recorded.

A platform is **not verified** until its run record contains the environment,
procedure results, and evidence. Do not replace missing results with a green
status inferred from another platform.

## Run record template

Copy this section into the release/CI artifact for each target:

- Target / OS:
- Device or browser:
- Flutter version:
- `flutter_3d_controller` resolved version:
- Commit:
- Date:
- Gallery chart families exercised:
- Load success / error / retry:
- Repeated mount/unmount cycles:
- Visibility / TickerMode / reduced motion:
- Gestures / resize / background-foreground:
- Logs or profiler evidence:
- Known failures / upstream issues:
- Result: not run / blocked / passed / failed
