import 'package:tenun_core/tenun_core.dart';

import 'map_chart_3d_config.dart';

/// Registration for the `"map3d"` chart type, ready to hand to
/// [ChartRegistry.register] — exactly the pattern documented in
/// tenun_core's "Extending Tenun (Custom Charts)" guide.
final ChartRegistration map3dChartRegistration = ChartRegistration(
  type: ChartType.custom,
  typeString: 'map3d',
  fromJson: (json) => Map3DChartConfig.fromJson(json),
  description: '3D map chart ',
  tags: const ['custom', '3d', 'map'],
);
