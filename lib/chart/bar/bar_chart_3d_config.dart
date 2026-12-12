import 'package:flutter/widgets.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_core/tenun_core.dart';

import 'bar_chart_3d_widget.dart';

/// A `renderer: "3d"` bar chart, plugged into Tenun the same way the
/// package's own "Extending Tenun (Custom Charts)" guide describes:
/// subclass [BaseChartConfig], tag it with [ChartType.custom], and
/// override [buildChart]. Everything 3D-specific (camera, bar sizing,
/// auto-rotate) lives on this config rather than bolted onto
/// [BaseChartConfig] itself, so it stays additive to tenun_core.
///
/// JSON shape (mirrors the rest of Tenun's JSON-driven configs):
/// ```json
/// {
///   "type": "bar3d",
///   "xAxis": { "data": ["Jan", "Feb", "Mar", "Apr"] },
///   "series": [
///     { "name": "Revenue", "data": [120, 180, 260, 320] },
///     { "name": "Cost",    "data": [80, 95, 140, 150] }
///   ],
///   "camera": { "preset": "isometric", "orbit": true },
///   "bar": { "size": 0.6, "gap": 0.4 }
/// }
/// ```
class Bar3DChartConfig extends BaseChartConfig {
  Bar3DChartConfig({
    required super.series,
    required this.categories,
    CameraSpec? camera,
    this.barSize = 0.6,
    this.gap = 0.4,
    this.desiredMaxHeight = 3.0,
    this.autoRotate = false,
    this.barColors = const [
      [0.23, 0.51, 0.96, 1.0], // blue
      [0.96, 0.42, 0.27, 1.0], // orange
      [0.20, 0.73, 0.51, 1.0], // green
      [0.85, 0.65, 0.13, 1.0], // amber
    ],
    super.title,
    super.legend,
  }) : camera = camera ?? CameraSpec.perspective(),
       super(type: ChartType.custom);

  /// Factory used by [ChartRegistry] (see `register3DCharts()` in
  /// `tenun_3d.dart`) so `bar3d` becomes a normal JSON-driven chart type
  /// alongside Tenun's built-ins.
  factory Bar3DChartConfig.fromJson(Map<String, dynamic> json) {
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

    final barJson = json['bar'] as Map<String, dynamic>?;

    return Bar3DChartConfig(
      series: seriesList,
      categories: categories,
      camera: CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      barSize: (barJson?['size'] as num?)?.toDouble() ?? 0.6,
      gap: (barJson?['gap'] as num?)?.toDouble() ?? 0.4,
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
    );
  }

  final List<String> categories;
  final CameraSpec camera;

  /// Footprint of a single bar in model units (X/Z extent). Height is
  /// derived from the data, scaled so the tallest bar hits
  /// [desiredMaxHeight].
  final double barSize;
  final double gap;
  final double desiredMaxHeight;
  final bool autoRotate;
  final List<List<double>> barColors;

  @override
  Widget buildChart() => Bar3DChartWidget(config: this);
}
