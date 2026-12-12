import 'package:flutter/widgets.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_core/tenun_core.dart';

import 'line_chart_3d_widget.dart';

/// A `renderer: "3d"` line chart — one polyline per series, floating
/// above a category/series grid (same X = category, Z = series layout
/// as [Bar3DChartConfig], so a `bar3d` spec and a `line3d` spec for the
/// same data sit on directly comparable axes). Each segment between
/// consecutive points is a `MeshBuilder.tubeSegment`, with a small
/// sphere marker at every data point — the architecture note's "Line:
/// Polyline -> Tube Mesh", plus point markers for readability.
///
/// JSON shape — identical to `bar3d`'s:
/// ```json
/// {
///   "type": "line3d",
///   "xAxis": { "data": ["Jan", "Feb", "Mar", "Apr", "May"] },
///   "series": [
///     { "name": "2024", "data": [12, 18, 15, 22, 30] },
///     { "name": "2025", "data": [16, 20, 24, 21, 35] }
///   ],
///   "camera": { "preset": "isometric", "orbit": true },
///   "line": { "tubeRadius": 0.05, "markerRadius": 0.09 }
/// }
/// ```
class Line3DChartConfig extends BaseChartConfig {
  Line3DChartConfig({
    required super.series,
    required this.categories,
    CameraSpec? camera,
    this.categorySpacing = 0.9,
    this.rowSpacing = 0.9,
    this.desiredMaxHeight = 3.0,
    this.tubeRadius = 0.05,
    this.markerRadius = 0.09,
    this.autoRotate = false,
    this.entranceAnimation = true,
    this.lineColors = const [
      [0.23, 0.51, 0.96, 1.0], // blue
      [0.96, 0.42, 0.27, 1.0], // orange
      [0.20, 0.73, 0.51, 1.0], // green
      [0.85, 0.65, 0.13, 1.0], // amber
    ],
    super.title,
    super.legend,
  }) : camera = camera ?? CameraSpec.perspective(),
       super(type: ChartType.custom);

  factory Line3DChartConfig.fromJson(Map<String, dynamic> json) {
    final seriesJson = (json['series'] as List?) ?? const [];
    final seriesList = seriesJson
        .map((s) => Series.fromJson(s as Object?))
        .toList(growable: false);

    final rawCategories =
        (json['xAxis'] as Map<String, dynamic>?)?['data'] as List? ??
        json['categories'] as List?;
    final categories =
        rawCategories?.map((e) => e.toString()).toList(growable: false) ??
        List<String>.generate(
          seriesList.isNotEmpty ? (seriesList.first.data?.length ?? 0) : 0,
          (i) => '#${i + 1}',
        );

    final lineJson = json['line'] as Map<String, dynamic>?;

    return Line3DChartConfig(
      series: seriesList,
      categories: categories,
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      tubeRadius: (lineJson?['tubeRadius'] as num?)?.toDouble() ?? 0.05,
      markerRadius: (lineJson?['markerRadius'] as num?)?.toDouble() ?? 0.09,
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  final List<String> categories;
  final CameraSpec camera;

  /// Spacing between consecutive categories (X) / series rows (Z).
  final double categorySpacing;
  final double rowSpacing;
  final double desiredMaxHeight;
  final double tubeRadius;
  final double markerRadius;
  final bool autoRotate;
  final bool entranceAnimation;
  final List<List<double>> lineColors;

  @override
  Widget buildChart() => Line3DChartWidget(config: this);
}
