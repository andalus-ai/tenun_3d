import 'package:flutter/widgets.dart';
import 'package:tenun_core/tenun_core.dart';

import 'package:lite_3d_core/lite_3d_core.dart';
import 'area_chart_3d_widget.dart';

/// A `renderer: "3d"` area chart — a [MeshBuilder.ribbonStrip] filling
/// the space between each series' line and the ground, over the same
/// category/series grid `bar3d`/`line3d` use. Not stacked — each series
/// keeps its own row along Z, so ribbons never overlap. For the stacked,
/// baseline-centered version, see `streamgraph3d`, which reuses this
/// same ribbon primitive with different height/baseline math.
///
/// JSON shape — identical to `line3d`'s:
/// ```json
/// {
///   "type": "area3d",
///   "xAxis": { "data": ["Jan", "Feb", "Mar", "Apr", "May"] },
///   "series": [
///     { "name": "2024", "data": [12, 18, 15, 22, 30] },
///     { "name": "2025", "data": [16, 20, 24, 21, 35] }
///   ],
///   "camera": { "preset": "isometric", "orbit": true }
/// }
/// ```
class Area3DChartConfig extends BaseChartConfig {
  Area3DChartConfig({
    required List<Series> series,
    required this.categories,
    CameraSpec? camera,
    this.categorySpacing = 0.9,
    this.rowSpacing = 1.1,
    this.desiredMaxHeight = 3.0,
    this.markerRadius = 0.07,
    this.fillOpacity = 0.55,
    this.autoRotate = false,
    this.entranceAnimation = true,
    this.seriesColors = const [
      [0.23, 0.51, 0.96, 1.0],
      [0.96, 0.42, 0.27, 1.0],
      [0.20, 0.73, 0.51, 1.0],
      [0.85, 0.65, 0.13, 1.0],
    ],
    TitlesData? title,
    ChartLegend? legend,
  }) : camera = camera ?? CameraSpec.perspective(),
       super(
         type: ChartType.custom,
         series: series,
         title: title,
         legend: legend,
       );

  factory Area3DChartConfig.fromJson(Map<String, dynamic> json) {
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

    final areaJson = json['area'] as Map<String, dynamic>?;

    return Area3DChartConfig(
      series: seriesList,
      categories: categories,
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      fillOpacity: (areaJson?['opacity'] as num?)?.toDouble() ?? 0.55,
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  final List<String> categories;
  final CameraSpec camera;
  final double categorySpacing;
  final double rowSpacing;
  final double desiredMaxHeight;
  final double markerRadius;
  final double fillOpacity;
  final bool autoRotate;
  final bool entranceAnimation;
  final List<List<double>> seriesColors;

  @override
  Widget buildChart() => Area3DChartWidget(config: this);
}
