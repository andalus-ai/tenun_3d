import 'package:flutter/widgets.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_core/tenun_core.dart';
import 'waterfall_chart_3d_widget.dart';

/// A `renderer: "3d"` waterfall chart — the standard "how did we get from
/// this total to that total" visualization for revenue bridges, budget
/// variance, and profit & loss walks. The chart type enterprise BI tools
/// (Power BI, Tableau) treat as a first-class visual specifically because
/// finance and ops reporting runs on it, more than any other chart added
/// to this package so far.
///
/// Each category is either a **total** (an absolute value, drawn as a
/// solid bar from the shared zero baseline) or a **delta** (drawn
/// floating from the running total before it to the running total
/// after), colored by [increaseColor] or [decreaseColor]. By default,
/// only the first and last categories are totals — the common "starting
/// total, several changes, ending total" shape — but [totalIndices] can
/// mark any category as a total, e.g. a quarterly subtotal partway
/// through a yearly walk.
///
/// JSON shape:
/// ```json
/// {
///   "type": "waterfall3d",
///   "xAxis": { "data": ["Starting revenue", "New sales", "Upsells", "Churn", "Refunds", "Ending revenue"] },
///   "series": [ { "data": [100000, 42000, 18000, -21000, -6000, 133000] } ],
///   "waterfall": { "totalIndices": [0, 5] }
/// }
/// ```
/// (`totalIndices: [0, 5]` above is also the default for a 6-category
/// spec, so it didn't strictly need stating — shown for clarity.)
class Waterfall3DChartConfig extends BaseChartConfig {
  Waterfall3DChartConfig({
    required super.series,
    required this.categories,
    Set<int>? totalIndices,
    CameraSpec? camera,
    this.barSize = 0.6,
    this.gap = 0.35,
    this.desiredMaxHeight = 3.0,
    this.showConnectors = true,
    this.autoRotate = false,
    this.entranceAnimation = true,
    this.increaseColor = const [0.20, 0.73, 0.51, 1.0], // green
    this.decreaseColor = const [0.90, 0.30, 0.24, 1.0], // red
    this.totalColor = const [0.30, 0.45, 0.75, 1.0], // blue-gray
    super.title,
    super.legend,
  }) : totalIndices =
           totalIndices ??
           {0, if (categories.isNotEmpty) categories.length - 1},
       camera = camera ?? CameraSpec.perspective(),
       super(type: ChartType.custom);

  factory Waterfall3DChartConfig.fromJson(Map<String, dynamic> json) {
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

    final waterfallJson = json['waterfall'] as Map<String, dynamic>?;
    final totalIndicesJson = waterfallJson?['totalIndices'] as List?;

    return Waterfall3DChartConfig(
      series: seriesList,
      categories: categories,
      totalIndices: totalIndicesJson?.map((e) => (e as num).toInt()).toSet(),
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      barSize: (waterfallJson?['barSize'] as num?)?.toDouble() ?? 0.6,
      gap: (waterfallJson?['gap'] as num?)?.toDouble() ?? 0.35,
      showConnectors: waterfallJson?['showConnectors'] != false,
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  final List<String> categories;

  /// Indices treated as absolute totals rather than deltas. Defaults to
  /// `{0, categories.length - 1}` — first and last.
  final Set<int> totalIndices;
  final CameraSpec camera;
  final double barSize;
  final double gap;
  final double desiredMaxHeight;

  /// Thin horizontal connectors between each bar's ending level and the
  /// next bar's starting level — the visual thread that makes a
  /// waterfall read as one continuous walk instead of separate bars.
  final bool showConnectors;
  final bool autoRotate;
  final bool entranceAnimation;
  final List<double> increaseColor;
  final List<double> decreaseColor;
  final List<double> totalColor;

  @override
  Widget buildChart() => Waterfall3DChartWidget(config: this);
}
