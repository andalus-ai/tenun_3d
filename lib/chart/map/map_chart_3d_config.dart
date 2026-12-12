import 'package:flutter/widgets.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';
import 'package:tenun_3d_core/utils/color_scale.dart';
import 'package:tenun_core/tenun_core.dart';

import '../geo/geo_chart_3d_config.dart';
import 'map_chart_3d_widget.dart';

/// A `renderer: "3d"` flat map — an equirectangular projection (the same
/// lat/lng-to-flat-rectangle mapping most world map images use) with a
/// reference graticule and one vertical marker bar per data point. The
/// flat counterpart to `geo3d`'s globe: same [GeoPoint] data, same
/// "**not** a choropleth" scope caveat (see [GeoPoint]'s import site —
/// this reuses `geo3d`'s point type rather than duplicating it), but
/// viewed the way most people actually picture "a map" — from above,
/// not as a spinning sphere.
///
/// Markers are plain vertical bars (unlike `geo3d`'s radially-tilted
/// pins), so — unlike that chart when it first shipped — they never
/// needed a rotation workaround to animate: a flat map's "up" is always
/// world Y, the same as every other extruded chart here.
///
/// JSON shape:
/// ```json
/// {
///   "type": "map3d",
///   "points": [
///     { "lat": 37.77, "lng": -122.42, "value": 85, "label": "San Francisco" },
///     { "lat": 51.51, "lng": -0.13, "value": 62, "label": "London" }
///   ],
///   "camera": { "preset": "top" },
///   "map": { "gridStep": 30 }
/// }
/// ```
class Map3DChartConfig extends BaseChartConfig {
  Map3DChartConfig({
    required this.points,
    CameraSpec? camera,
    this.mapWidth = 4.0,
    this.mapDepth = 2.0,
    this.gridStepDeg = 30,
    this.markerFootprint = 0.08,
    this.maxMarkerHeight = 1.1,
    this.autoRotate = false,
    this.entranceAnimation = true,
    this.markerColorScale = ColorScale.heat,
    this.baseColor = const [0.93, 0.93, 0.95, 1.0],
    this.gridColor = const [0.65, 0.65, 0.68, 1.0],
    this.axisColor = const [0.35, 0.35, 0.4, 1.0],
    super.title,
    super.legend,
  }) : camera = camera ?? CameraSpec.top(),
       // Same reasoning as geo3d: lat/lng/value points don't fit Tenun's
       // category/series shape, so `series` is intentionally empty.
       super(type: ChartType.custom, series: const []);

  factory Map3DChartConfig.fromJson(Map<String, dynamic> json) {
    final pointsJson = (json['points'] as List?) ?? const [];
    final points = pointsJson
        .whereType<Map<String, dynamic>>()
        .map(
          (p) => GeoPoint(
            lat: (p['lat'] as num?)?.toDouble() ?? 0,
            lng: (p['lng'] as num?)?.toDouble() ?? 0,
            value: (p['value'] as num?)?.toDouble() ?? 0,
            label: p['label'] as String?,
          ),
        )
        .toList(growable: false);

    final mapJson = json['map'] as Map<String, dynamic>?;

    return Map3DChartConfig(
      points: points,
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      mapWidth: (mapJson?['width'] as num?)?.toDouble() ?? 4.0,
      mapDepth: (mapJson?['depth'] as num?)?.toDouble() ?? 2.0,
      gridStepDeg: (mapJson?['gridStep'] as num?)?.toDouble() ?? 30,
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] == true,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  final List<GeoPoint> points;
  final CameraSpec camera;

  /// X extent, representing the full -180..180 longitude range.
  final double mapWidth;

  /// Z extent, representing the full -90..90 latitude range.
  final double mapDepth;

  /// Degrees between graticule lines (e.g. `30` draws a line every 30°
  /// of latitude and longitude). The equator and prime meridian are
  /// always drawn, in [axisColor], regardless of this step.
  final double gridStepDeg;
  final double markerFootprint;
  final double maxMarkerHeight;
  final bool autoRotate;
  final bool entranceAnimation;
  final ColorScale markerColorScale;
  final List<double> baseColor;
  final List<double> gridColor;
  final List<double> axisColor;

  @override
  Widget buildChart() => Map3DChartWidget(config: this);
}
