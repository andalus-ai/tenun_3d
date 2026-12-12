import 'package:flutter/widgets.dart';
import 'package:lite_3d_core/lite_3d_core.dart';
import 'package:tenun_3d_core/tenun_3d_core.dart';
import 'package:tenun_3d_core/utils/color_scale.dart';
import 'package:tenun_core/tenun_core.dart';
import 'geo_chart_3d_widget.dart';

/// One value at a location: the geo chart's unit of data.
class GeoPoint {
  const GeoPoint({
    required this.lat,
    required this.lng,
    required this.value,
    this.label,
  });

  /// Degrees, -90 (south pole) to +90 (north pole).
  final double lat;

  /// Degrees, typically -180 to 180.
  final double lng;
  final double value;
  final String? label;
}

/// A `renderer: "3d"` globe with radial markers at lat/lng coordinates,
/// sized/colored by value — the fourth chart type on the same pipeline
/// as the others, built from [MeshBuilder.sphere] (the globe) and
/// [MeshBuilder.radialPin] (each marker, oriented via a [Node3D]
/// rotation rather than baked vertex data, so it can still use the
/// shared "growIn" entrance animation).
///
/// **Scope, stated plainly:** this is a schematic globe with data
/// markers, *not* a choropleth map — there's no country/region border
/// data bundled (that would mean shipping and parsing real GeoJSON
/// boundary data, a much larger and license-encumbered undertaking).
/// If you need actual country shapes, render them as a texture on the
/// sphere rather than as separate meshes — out of scope here. For a flat
/// map instead of a globe, see `map3d` (`Map3DChartConfig`).
///
/// JSON shape — note `points`, not `series`, since lat/lng/value data
/// doesn't fit Tenun's category/series model:
/// ```json
/// {
///   "type": "geo3d",
///   "points": [
///     { "lat": 37.77, "lng": -122.42, "value": 85, "label": "San Francisco" },
///     { "lat": 51.51, "lng": -0.13, "value": 62, "label": "London" },
///     { "lat": 35.68, "lng": 139.69, "value": 94, "label": "Tokyo" }
///   ],
///   "camera": { "preset": "isometric", "orbit": true }
/// }
/// ```
class Geo3DChartConfig extends BaseChartConfig {
  Geo3DChartConfig({
    required this.points,
    CameraSpec? camera,
    this.globeRadius = 1.5,
    this.markerWidth = 0.045,
    this.maxMarkerLength = 0.7,
    this.autoRotate = true,
    this.entranceAnimation = true,
    this.oceanColor = const [0.15, 0.35, 0.55, 1.0],
    this.markerColorScale = ColorScale.heat,
    super.title,
    super.legend,
  }) : camera = camera ?? CameraSpec.isometric(autoOrbit: true),
       // Geo data doesn't fit Tenun's category/series shape, so `series`
       // is intentionally empty here — see the class doc for why.
       super(type: ChartType.custom, series: const []);

  factory Geo3DChartConfig.fromJson(Map<String, dynamic> json) {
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

    return Geo3DChartConfig(
      points: points,
      camera: json['camera'] == null
          ? null
          : CameraSpec.fromJson(json['camera'] as Map<String, dynamic>?),
      autoRotate: (json['camera'] as Map<String, dynamic>?)?['orbit'] != false,
      entranceAnimation:
          (json['animation'] as Map<String, dynamic>?)?['enabled'] != false,
    );
  }

  final List<GeoPoint> points;
  final CameraSpec camera;
  final double globeRadius;
  final double markerWidth;
  final double maxMarkerLength;
  final bool autoRotate;
  final bool entranceAnimation;
  final List<double> oceanColor;
  final ColorScale markerColorScale;

  @override
  Widget buildChart() => Geo3DChartWidget(config: this);
}
