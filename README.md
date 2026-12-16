# tenun_3d

3D chart rendering for [`tenun_core`](https://pub.dev/packages/tenun_core), built the way the architecture
note described it: **3D is another renderer, not another widget.** `bar3d`, `pie3d`, `heatmap3d`,
`geo3d`, `map3d`, `line3d`, `scatter3d`, `waterfall3d`, `radar3d`, `area3d`, and `streamgraph3d` are all registered into Tenun's normal
`ChartRegistry` / JSON pipeline exactly like any other chart type — the only thing that changes is what
happens after layout.

```
ChartSpec (JSON)
      │
      ▼
*ChartConfig            (extend tenun_core's BaseChartConfig — see "Extending Tenun")
      │
      ▼
Scene3D                     (lib/src/scene) — nodes: ground/globe/map + one mesh per data point
      │
      ▼
GlbWriter                   (lib/src/gltf) — hand-rolled glTF 2.0 binary (.glb), no external 3D deps,
      │                        including a baked "growIn" entrance animation
      ▼
LocalModelServer             (lib/src/hosting) — serves the bytes over loopback HTTP
      │
      ▼
Flutter3DViewer / Flutter3DController   (flutter_3d_controller, backed by <model-viewer>)
```

## What's implemented

- **`bar3d`** — multi-series grouped 3D bars.
- **`pie3d`** — pie *or* donut (`pie.innerRadiusRatio`), extruded circular sectors.
- **`heatmap3d`** — a grid of cells colored by value via a `ColorScale`, optionally also extruded by
  value.
- **`geo3d`** — a globe (`MeshBuilder.sphere`) with radial value markers at lat/lng coordinates. Scope,
  stated plainly: a schematic globe with data markers, not a choropleth map — no country/region border
  data is bundled.
- **`map3d`** — the flat counterpart to `geo3d`: an equirectangular projection with a lat/lng graticule
  (a line every `map.gridStep` degrees, plus an always-drawn equator/prime meridian) and vertical value
  markers, viewed from above by default. Same [`GeoPoint`] data as `geo3d` — reused, not duplicated.
- **`line3d`** — one polyline per series, over the same category/series grid as `bar3d`, connected with
  tube segments and sphere point markers.
- **`scatter3d`** — three independent continuous axes at once (`x`, `y`, `z`, each normalized on its own
  scale into the display cube), plus an optional 4th value mapped to marker size *and* color, and
  optional "drop line" tubes down to the ground plate for depth judgement.
- **`radar3d`** — multi-series radar scorecards rendered as 3D spokes and value surfaces.
- **`area3d`** — filled 3D ribbons under each series line.
- **`streamgraph3d`** — stacked, baseline-centered 3D ribbons for flowing multi-series data.
- **`waterfall3d`** — the enterprise/finance-reporting chart: cumulative/floating bars for revenue
  bridges, budget variance, and profit & loss walks. Categories are either **totals** (absolute values,
  anchored to a shared zero baseline) or **deltas** (floating from the running total before to the
  running total after, colored by increase/decrease), connected by thin reference lines so the sequence
  reads as one continuous walk. Defaults to the common "starting total, several changes, ending total"
  shape, but any category can be marked a total (e.g. a quarterly subtotal).
- **A real glTF/GLB writer** (`GlbWriter`) — positions/normals/indices packed into one binary buffer per
  the GLB container spec, each node its own mesh + PBR material. No third-party glTF package — just
  `dart:convert` + `dart:typed_data`.
- **Per-node rotation** (`Node3D.rotation`, a glTF quaternion). Originally this package only supported
  translation, and meshes that needed tilting (`geo3d`'s markers, `line3d`'s tube segments) baked the
  rotation directly into their vertex data — which meant they *couldn't* use the shared entrance
  animation, since scaling a baked mesh's node scales world space, not the mesh's own orientation. Adding
  real rotation (`MeshBuilder.quaternionFromUp`, converted from an orthonormal basis via the standard
  branch-on-trace method, and checked by hand against a known 90°-about-X case) fixed that: those meshes
  are now generated upright and tilted into place by the node instead, so glTF's local-space-then-rotate
  TRS order does the right thing and every chart's data nodes animate correctly. `MeshBuilder.transformed`
  (bake-into-vertices) is kept as an alternative for cases where minimizing node/draw-call count matters
  more than independent animation.
- **A baked "growIn" entrance animation**, now covering every chart's data nodes without exception —
  real glTF keyframes (`scale.y`: 0 → 1 → a small overshoot → 1), played once via
  `controller.playAnimation(animationName: 'growIn')`.
- **Camera presets** (`perspective` / `isometric` / `top`) mapped onto `flutter_3d_controller`'s real API,
  radius scaled to each scene's own bounding size.
- **Auto-orbit**, on by default for `geo3d` (spinning globe), off by default elsewhere.
- **A shared tap-to-select legend** (`Chart3DLegend`) used by all seven chart widgets.
- **Shared geometry utilities**: `Vec3` vector math, `MeshBuilder.transformed()`, `MeshBuilder
  .quaternionFromUp()`, and the `_perpendicularBasis()` "pick any axis perpendicular to this direction"
  trick they both build on.

## Deliberately *not* implemented (and why)

- **In-scene picking/tap-to-select.** `flutter_3d_controller` wraps Google's `<model-viewer>`, which does
  not expose raycasting or per-mesh hit-testing. Every chart widget renders a row of tappable chips below
  the viewport instead (`Chart3DLegend`).
- **Studio/HDRI lighting, per-material textures.** `<model-viewer>` applies its own default environment
  lighting; the Dart-side controller doesn't expose the `lighting: { preset: studio }` / HDRI knobs from
  the original architecture note.
- **Country-shape geo/map rendering (choropleth).** Would need bundled boundary data (real GeoJSON) and
  is a materially bigger, license-encumbered addition — a texture-on-the-sphere (or texture-on-the-plane,
  for `map3d`) problem, not a mesh-generation one.

## Platform setup

`flutter_3d_controller` is a transitive dependency, so its install steps apply to any app using this
package:

- **Android**: add `<uses-permission android:name="android.permission.INTERNET"/>` and
  `android:usesCleartextTraffic="true"` — required both by the viewer itself and by this package's
  loopback HTTP server (`http://127.0.0.1:...`, not HTTPS).
- **iOS**: set `io.flutter.embedded_views_preview` to `true` in `Info.plist`.
- **Web**: load `assets/packages/flutter_3d_controller/assets/model_viewer.min.js` in `web/index.html`.

See `flutter_3d_controller`'s own docs for the full details.

## Usage

```dart
import 'package:tenun_core/tenun_core.dart';
import 'package:tenun_3d/tenun_3d.dart';

void main() {
  register3DCharts(); // bar3d, pie3d, heatmap3d, geo3d, line3d, scatter3d, map3d, waterfall3d
  runApp(const MyApp());
}
```

```dart
// Flat map, viewed from above
TenunChartFromJson(
  jsonConfig: {
    'type': 'map3d',
    'points': [
      {'lat': 37.77, 'lng': -122.42, 'value': 85, 'label': 'San Francisco'},
      {'lat': 35.68, 'lng': 139.69, 'value': 94, 'label': 'Tokyo'},
    ],
    'camera': {'preset': 'top'},
    'map': {'gridStep': 30},
  },
)
```

```dart
// Globe, auto-orbiting — same point data, different projection
TenunChartFromJson(
  jsonConfig: {
    'type': 'geo3d',
    'points': [
      {'lat': 37.77, 'lng': -122.42, 'value': 85, 'label': 'San Francisco'},
      {'lat': 35.68, 'lng': 139.69, 'value': 94, 'label': 'Tokyo'},
    ],
    'camera': {'preset': 'isometric', 'orbit': true},
  },
)
```

`example/lib/main.dart` is a gallery covering all implemented chart families. See [`example/README.md`](example/README.md) for workspace checkout and run instructions, and [`docs/testing/3d-platform-verification.md`](docs/testing/3d-platform-verification.md) for the platform smoke matrix.

## Files

```
lib/
  tenun_3d.dart                        barrel + register3DCharts()
  src/
    scene/vec_3d.dart             Vec3 (+ vector math), MeshData, Material3D,
                                        Node3D (translation + rotation), Scene3D
    scene/mesh_builder.dart            cuboid, groundPlane, pieSlice, sphere, transformed,
                                        quaternionFromUp, radialPin, tubeSegment, OrientedMesh
    gltf/glb_writer.dart               Scene3D -> .glb bytes, incl. baked "growIn" animation
    camera/camera_preset.dart          preset -> orbit angles
    hosting/local_model_server.dart    loopback HTTP server for generated .glb bytes
    chart/color_scale.dart             ColorScale — value -> gradient color
    chart/chart_3d_legend.dart         Chart3DLegend — shared tap-to-select substitute
    chart/bar_chart_3d_config.dart     Bar3DChartConfig
    chart/bar_chart_3d_widget.dart     Bar3DChartWidget
    chart/pie_chart_3d_config.dart     Pie3DChartConfig
    chart/pie_chart_3d_widget.dart     Pie3DChartWidget
    chart/heatmap_chart_3d_config.dart Heatmap3DChartConfig
    chart/heatmap_chart_3d_widget.dart Heatmap3DChartWidget
    chart/geo_chart_3d_config.dart     Geo3DChartConfig, GeoPoint
    chart/geo_chart_3d_widget.dart     Geo3DChartWidget
    chart/map_chart_3d_config.dart     Map3DChartConfig (reuses GeoPoint)
    chart/map_chart_3d_widget.dart     Map3DChartWidget
    chart/line_chart_3d_config.dart    Line3DChartConfig
    chart/line_chart_3d_widget.dart    Line3DChartWidget
    chart/scatter_chart_3d_config.dart Scatter3DChartConfig, ScatterPoint3D
    chart/scatter_chart_3d_widget.dart Scatter3DChartWidget
    chart/waterfall_chart_3d_config.dart Waterfall3DChartConfig
    chart/waterfall_chart_3d_widget.dart Waterfall3DChartWidget
example/pubspec.yaml                   runnable Flutter example package
example/README.md                      workspace and run instructions
example/lib/main.dart                  runnable gallery (12 chart examples)
```
