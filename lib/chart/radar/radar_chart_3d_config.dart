import 'package:flutter/widgets.dart';
import 'package:tenun_core/tenun_core.dart';

import 'package:lite_3d_core/lite_3d_core.dart';
import 'radar_chart_3d_widget.dart';

/// A `renderer: "3d"` radar/spider chart — the standard scorecard and
/// competitive-comparison visualization for business (balanced
/// scorecards, product comparisons) and education (skills/rubric
/// assessments) alike. One filled, outlined polygon per series, floating
/// at its own slight height above the axis plane so overlapping series
/// stay visually separable instead of fighting over the same surface.
///
/// Each axis (`indicator`) is normalized independently against its own
/// maximum across every series — the standard radar convention, since
/// axes often carry different units/scales (e.g. "top speed" and
/// "comfort rating" have nothing in common numerically).
///
/// Built entirely from [MeshBuilder.fan] (the polygon fill) and
/// [MeshBuilder.tubeSegment] (the polygon outline, the axis spokes, and
/// the concentric reference rings) — no new mesh geometry beyond what
/// `line3d`/`area3d` already needed.
///
/// JSON shape:
/// ```json
/// {
///   "type": "radar3d",
///   "indicators": ["Speed", "Reliability", "Comfort", "Efficiency", "Safety"],
///   "series": [
///     { "name": "Model A", "data": [80, 90, 70, 85, 95] },
///     { "name": "Model B", "data": [70, 75, 90, 80, 85] }
///   ],
///   "camera": { "preset": "isometric", "orbit": true },
///   "radar": { "rings": 4 }
/// }
/// ```
class Radar3DChartConfig extends BaseChartConfig {
  Radar3DChartConfig({
    required List<Series> series,
    required this.indicators,
    CameraSpec? camera,
    this.chartRadius = 1.8,
    this.ringCount = 4,
    this.layerGap = 0.05,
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
  }) : camera = camera ?? CameraSpec.isometric(),
       super(
         type: ChartType.custom,
         series: series,
         title: title,
         legend: legend,
       );

  factory Radar3DChartConfig.fromJson(Map<String, dynamic> json) {
    final seriesJson = (json['series'] as List?) ?? const [];
    final seriesList = seriesJson
        .map((s) => Series.fromJson(s as Object?))
        .toList(growable: false);

    final rawIndicators =
        json['indicators'] as List? ??
        (json['xAxis'] as Map<String, dynamic>?)?['data'] as List? ??
        json['categories'] as List?;
    final indicators =
        rawIndicators?.map((e) => e.toString()).toList(growable: false) ??
        List<String>.generate(
          seriesList.isNotEmpty ? (seriesList.first.data?.length ?? 0) : 0,
          (i) => 'Axis ${i + 1}',
        );

    final radarJson = json['radar'] as Map<String, dynamic>?;

    return Radar3DChartConfig(
      series: seriesList,
      indicators: indicators,
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      chartRadius: (radarJson?['chartRadius'] as num?)?.toDouble() ?? 1.8,
      ringCount: (radarJson?['rings'] as num?)?.toInt() ?? 4,
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  final List<String> indicators;
  final CameraSpec camera;
  final double chartRadius;
  final int ringCount;

  /// Vertical separation between stacked series, so overlapping polygons
  /// don't z-fight when two series have similar values.
  final double layerGap;
  final bool autoRotate;
  final bool entranceAnimation;
  final List<List<double>> seriesColors;

  @override
  Widget buildChart() => Radar3DChartWidget(config: this);
}
