import 'package:flutter/widgets.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';
import 'package:tenun_3d_core/utils/color_scale.dart';
import 'package:tenun_core/tenun_core.dart';

import 'heatmap_chart_3d_widget.dart';

/// A `renderer: "3d"` heatmap — a grid of cells colored by value (and,
/// unless disabled, also extruded by value, so it doubles as a bar-grid
/// "cityscape" chart). The third chart type on the same pipeline as
/// [Bar3DChartConfig]/[Pie3DChartConfig]: a new mesh arrangement (still
/// just `MeshBuilder.cuboid`, actually — a heatmap is a bar3d grid with
/// its color driven by a continuous [ColorScale] instead of one fixed
/// color per series) plumbed through the same config/widget/registration
/// shape.
///
/// JSON shape — rows are series, columns are `xAxis.data`:
/// ```json
/// {
///   "type": "heatmap3d",
///   "xAxis": { "data": ["9am", "12pm", "3pm", "6pm", "9pm"] },
///   "series": [
///     { "name": "Mon", "data": [2, 8, 5, 9, 3] },
///     { "name": "Tue", "data": [1, 6, 7, 8, 4] },
///     { "name": "Wed", "data": [3, 9, 6, 10, 5] }
///   ],
///   "camera": { "preset": "top" },
///   "heatmap": { "extrude": true }
/// }
/// ```
class Heatmap3DChartConfig extends BaseChartConfig {
  Heatmap3DChartConfig({
    required super.series,
    required this.columns,
    CameraSpec? camera,
    this.cellSize = 0.5,
    this.gap = 0.08,
    this.extrude = true,
    this.maxHeight = 2.0,
    this.autoRotate = false,
    this.entranceAnimation = true,
    this.colorScale = ColorScale.heat,
    super.title,
    super.legend,
  }) : camera = camera ?? CameraSpec.top(),
       super(type: ChartType.custom);

  factory Heatmap3DChartConfig.fromJson(Map<String, dynamic> json) {
    final seriesJson = (json['series'] as List?) ?? const [];
    final seriesList = seriesJson
        .map((s) => Series.fromJson(s as Object?))
        .toList(growable: false);

    final rawColumns =
        (json['xAxis'] as Map<String, dynamic>?)?['data'] as List? ??
        json['columns'] as List?;
    final columns =
        rawColumns?.map((e) => e.toString()).toList(growable: false) ??
        List<String>.generate(
          seriesList.isNotEmpty ? (seriesList.first.data?.length ?? 0) : 0,
          (i) => 'Col ${i + 1}',
        );

    final heatmapJson = json['heatmap'] as Map<String, dynamic>?;

    return Heatmap3DChartConfig(
      series: seriesList,
      columns: columns,
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      cellSize: (heatmapJson?['cellSize'] as num?)?.toDouble() ?? 0.5,
      gap: (heatmapJson?['gap'] as num?)?.toDouble() ?? 0.08,
      extrude: heatmapJson?['extrude'] != false,
      maxHeight: (heatmapJson?['maxHeight'] as num?)?.toDouble() ?? 2.0,
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  /// Column labels (X axis). Row labels come from each `Series.name`.
  final List<String> columns;
  final CameraSpec camera;
  final double cellSize;
  final double gap;

  /// If `true` (default), cell height also encodes value, on top of
  /// color — a "cityscape" heatmap. If `false`, every cell is a flat
  /// tile of uniform height and only color carries the value, closer to
  /// a conventional 2D heatmap rendered in a 3D scene.
  final bool extrude;
  final double maxHeight;
  final bool autoRotate;
  final bool entranceAnimation;
  final ColorScale colorScale;

  @override
  Widget buildChart() => Heatmap3DChartWidget(config: this);
}
