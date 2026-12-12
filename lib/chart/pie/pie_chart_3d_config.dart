import 'package:flutter/widgets.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_core/tenun_core.dart';
import 'pie_chart_3d_widget.dart';

/// A `renderer: "3d"` pie/donut chart — the second chart type built on
/// top of the same scene/GLB/hosting pipeline as [Bar3DChartConfig],
/// which is the whole point of the "3D as a renderer, not a widget"
/// approach: adding a chart type is a new mesh generator + a new config
/// + a new registration, not a new pipeline.
///
/// JSON shape:
/// ```json
/// {
///   "type": "pie3d",
///   "xAxis": { "data": ["Chrome", "Safari", "Edge", "Other"] },
///   "series": [ { "data": [58, 19, 12, 11] } ],
///   "camera": { "preset": "top", "orbit": false },
///   "pie": { "innerRadiusRatio": 0.55, "gap": 1.5 }
/// }
/// ```
/// A single series is expected (pie charts show parts of one whole) —
/// if more than one is given, only `series.first` is used.
class Pie3DChartConfig extends BaseChartConfig {
  Pie3DChartConfig({
    required List<Series> series,
    required this.categories,
    CameraSpec? camera,
    this.outerRadius = 1.5,
    this.innerRadiusRatio = 0.0,
    this.thickness = 0.4,
    this.gapDeg = 1.5,
    this.startAngleDeg = -90,
    this.autoRotate = false,
    this.entranceAnimation = true,
    this.sliceColors = const [
      [0.23, 0.51, 0.96, 1.0], // blue
      [0.96, 0.42, 0.27, 1.0], // orange
      [0.20, 0.73, 0.51, 1.0], // green
      [0.85, 0.65, 0.13, 1.0], // amber
      [0.58, 0.35, 0.88, 1.0], // purple
      [0.90, 0.30, 0.55, 1.0], // pink
    ],
    TitlesData? title,
    ChartLegend? legend,
  }) : camera = camera ?? CameraSpec.top(),
       super(
         type: ChartType.custom,
         series: series,
         title: title,
         legend: legend,
       );

  factory Pie3DChartConfig.fromJson(Map<String, dynamic> json) {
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

    final pieJson = json['pie'] as Map<String, dynamic>?;

    return Pie3DChartConfig(
      series: seriesList,
      categories: categories,
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      outerRadius: (pieJson?['outerRadius'] as num?)?.toDouble() ?? 1.5,
      innerRadiusRatio:
          (pieJson?['innerRadiusRatio'] as num?)?.toDouble() ?? 0.0,
      thickness: (pieJson?['thickness'] as num?)?.toDouble() ?? 0.4,
      gapDeg: (pieJson?['gap'] as num?)?.toDouble() ?? 1.5,
      startAngleDeg: (pieJson?['startAngle'] as num?)?.toDouble() ?? -90,
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  final List<String> categories;
  final CameraSpec camera;
  final double outerRadius;

  /// 0 for a solid pie, e.g. 0.5-0.7 for a donut (as a fraction of
  /// [outerRadius]).
  final double innerRadiusRatio;

  /// Extrusion height (Y) of every slice.
  final double thickness;

  /// Visual gap between adjacent slices, in degrees (shrinks each
  /// slice's sweep symmetrically — the 3D equivalent of Tenun's own
  /// `paddedPie` chart type).
  final double gapDeg;
  final double startAngleDeg;
  final bool autoRotate;
  final bool entranceAnimation;
  final List<List<double>> sliceColors;

  @override
  Widget buildChart() => Pie3DChartWidget(config: this);
}
