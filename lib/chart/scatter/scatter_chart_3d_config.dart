import 'package:flutter/widgets.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';
import 'package:tenun_3d_core/utils/color_scale.dart';
import 'package:tenun_core/tenun_core.dart';

import 'scatter_chart_3d_widget.dart';

/// One point in a [Scatter3DChartConfig]: three independent numeric axes,
/// plus an optional fourth (`value`, mapped to marker size *and* color)
/// and an optional label.
class ScatterPoint3D {
  const ScatterPoint3D({
    required this.x,
    required this.y,
    required this.z,
    this.value,
    this.label,
  });

  final double x;
  final double y;
  final double z;
  final double? value;
  final String? label;
}

/// A `renderer: "3d"` scatter plot — the chart type that has no real 2D
/// equivalent in the same way the others do, since it can show three
/// independent continuous axes at once (plus a fourth and fifth via
/// marker size and color), rather than approximating a 3rd axis with a
/// discrete series row like `bar3d`/`line3d` do. Points are spheres
/// (`MeshBuilder.sphere`); each axis is independently normalized into a
/// display cube so, say, a `z` range of 0-1000000 next to an `x` range of
/// 0-1 doesn't collapse the chart onto a single plane.
///
/// JSON shape — `points`, not `series`/`xAxis`, for the same reason as
/// `geo3d`: continuous (x, y, z) triples don't fit Tenun's category/series
/// model.
/// ```json
/// {
///   "type": "scatter3d",
///   "points": [
///     { "x": 5.1, "y": 3.5, "z": 1.4, "value": 0, "label": "setosa" },
///     { "x": 7.0, "y": 3.2, "z": 4.7, "value": 1, "label": "versicolor" }
///   ],
///   "camera": { "preset": "isometric", "orbit": true },
///   "scatter": { "dropLines": true }
/// }
/// ```
class Scatter3DChartConfig extends BaseChartConfig {
  Scatter3DChartConfig({
    required this.points,
    CameraSpec? camera,
    this.extent = 3.0,
    this.baseRadius = 0.06,
    this.maxRadiusBoost = 0.14,
    this.dropLines = true,
    this.autoRotate = false,
    this.entranceAnimation = true,
    this.colorScale = ColorScale.heat,
    this.singleColor = const [0.23, 0.51, 0.96, 1.0],
    super.title,
    super.legend,
  }) : camera = camera ?? CameraSpec.isometric(),
       // Continuous (x, y, z) triples don't fit Tenun's category/series
       // shape, so `series` is intentionally empty — see the class doc.
       super(type: ChartType.custom, series: const []);

  factory Scatter3DChartConfig.fromJson(Map<String, dynamic> json) {
    final pointsJson = (json['points'] as List?) ?? const [];
    final points = pointsJson
        .whereType<Map<String, dynamic>>()
        .map(
          (p) => ScatterPoint3D(
            x: (p['x'] as num?)?.toDouble() ?? 0,
            y: (p['y'] as num?)?.toDouble() ?? 0,
            z: (p['z'] as num?)?.toDouble() ?? 0,
            value: (p['value'] as num?)?.toDouble(),
            label: p['label'] as String?,
          ),
        )
        .toList(growable: false);

    final scatterJson = json['scatter'] as Map<String, dynamic>?;

    return Scatter3DChartConfig(
      points: points,
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      dropLines: scatterJson?['dropLines'] != false,
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  final List<ScatterPoint3D> points;
  final CameraSpec camera;

  /// Half-extent (in model units) each axis is normalized into.
  final double extent;
  final double baseRadius;
  final double maxRadiusBoost;

  /// Thin vertical tubes from each point down to the ground plane —
  /// the classic "lollipop" technique for judging depth/height in a 3D
  /// scatter, where perspective alone makes it easy to misjudge how high
  /// a point actually sits.
  final bool dropLines;
  final bool autoRotate;
  final bool entranceAnimation;

  /// Used when a point has a `value` (maps its normalized value to a
  /// color). Points without a `value` fall back to [singleColor].
  final ColorScale colorScale;
  final List<double> singleColor;

  @override
  Widget buildChart() => Scatter3DChartWidget(config: this);
}
