# Tenun 3D example gallery

This directory contains the runnable gallery in `lib/main.dart`. It exercises
the JSON chart registry and the 3D viewer on a real Flutter platform target.

## Workspace checkout

The package currently uses sibling path dependencies for its 3D core packages.
Check out the repositories side by side:

```text
workspace/
  tenun_3d/
  tenun_3d_core/
  lite_3d_core/
```

The `tenun_3d` root package resolves those paths from its own `pubspec.yaml`.
Keep these repositories on mutually compatible revisions.

## Run

From this directory, generate the platform runner folders once (or keep your
app's existing platform folders), then resolve and run:

```sh
flutter create --platforms android,ios,web,macos .
flutter pub get
flutter run -d <device-id>
```

List available devices with `flutter devices`. For web, run with a supported
browser device and verify that the package's `model_viewer.min.js` asset is
loaded. Follow the platform setup section in the root README before launching.

## What to exercise

The gallery includes grouped bars, static bars, pie, donut, heatmap, globe,
line, scatter, flat map, waterfall, radar, area, and streamgraph examples.
Open each chart, wait for the model to load, navigate back, and open another
chart. Repeat this cycle to exercise viewer mount/unmount behavior.

This gallery is an interactive smoke-test surface, not an automated native
resource-leak test. Record device, OS version, Flutter version, browser/WebView
version where applicable, and observed failures when running the platform
matrix in `docs/testing/3d-platform-verification.md`.
