import 'package:flutter/widgets.dart';
import 'package:tenun_core/tenun_core.dart';

import 'package:lite_3d_core/lite_3d_core.dart';
import 'streamgraph_chart_3d_widget.dart';

/// A `renderer: "3d"` streamgraph — [MeshBuilder.ribbonStrip] again, but
/// stacked and centered on a moving baseline instead of anchored to the
/// ground the way `area3d` is, which is what gives it the organic
/// "flowing river" look instead of reading as a bar-chart-shaped fill.
///
/// At each category, `baseline = -0.5 * (sum of every series' value at
/// that category)`, and each series occupies its own band from the
/// running total up to that. This is the simple centered-baseline
/// version of the technique — real streamgraph implementations often
/// also reorder series (e.g. "inside-out", largest in the middle) to
/// minimize how much the bands wiggle relative to each other; this one
/// keeps series in the order given, which is a real simplification
/// worth being upfront about rather than silently deciding it away.
///
/// JSON shape — identical to `area3d`'s:
/// ```json
/// {
///   "type": "streamgraph3d",
///   "xAxis": { "data": ["2019", "2020", "2021", "2022", "2023"] },
///   "series": [
///     { "name": "Product A", "data": [12, 18, 22, 20, 28] },
///     { "name": "Product B", "data": [8, 14, 16, 24, 30] },
///     { "name": "Product C", "data": [20, 16, 12, 18, 22] }
///   ],
///   "camera": { "preset": "perspective" }
/// }
/// ```
class Streamgraph3DChartConfig extends BaseChartConfig {
  Streamgraph3DChartConfig({
    required List<Series> series,
    required this.categories,
    CameraSpec? camera,
    this.categorySpacing = 0.9,
    this.desiredMaxHeight = 3.0,
    this.fillOpacity = 0.85,
    this.autoRotate = false,
    this.entranceAnimation = true,
    this.seriesColors = const [
      [0.23, 0.51, 0.96, 1.0],
      [0.96, 0.42, 0.27, 1.0],
      [0.20, 0.73, 0.51, 1.0],
      [0.85, 0.65, 0.13, 1.0],
      [0.58, 0.35, 0.88, 1.0],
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

  factory Streamgraph3DChartConfig.fromJson(Map<String, dynamic> json) {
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

    return Streamgraph3DChartConfig(
      series: seriesList,
      categories: categories,
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  final List<String> categories;
  final CameraSpec camera;
  final double categorySpacing;
  final double desiredMaxHeight;
  final double fillOpacity;
  final bool autoRotate;
  final bool entranceAnimation;
  final List<List<double>> seriesColors;

  @override
  Widget buildChart() => Streamgraph3DChartWidget(config: this);
}
