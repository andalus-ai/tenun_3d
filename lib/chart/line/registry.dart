import 'package:tenun_core/tenun_core.dart';

import 'line_chart_3d_config.dart';

/// Registration for the `"line3d"` chart type, ready to hand to
/// [ChartRegistry.register] — exactly the pattern documented in
/// tenun_core's "Extending Tenun (Custom Charts)" guide.
final ChartRegistration line3dChartRegistration = ChartRegistration(
  type: ChartType.custom,
  typeString: 'line3d',
  fromJson: (json) => Line3DChartConfig.fromJson(json),
  description: '3D line chart ',
  tags: const ['custom', '3d', 'line'],
);
