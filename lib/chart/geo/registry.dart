import 'package:tenun_core/tenun_core.dart';

import 'geo_chart_3d_config.dart';

/// Registration for the `"geo3d"` chart type, ready to hand to
/// [ChartRegistry.register] — exactly the pattern documented in
/// tenun_core's "Extending Tenun (Custom Charts)" guide.
final ChartRegistration geo3dChartRegistration = ChartRegistration(
  type: ChartType.custom,
  typeString: 'geo3d',
  fromJson: (json) => Geo3DChartConfig.fromJson(json),
  description: '3D geo chart ',
  tags: const ['custom', '3d', 'geo'],
);
