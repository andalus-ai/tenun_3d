import 'package:tenun_core/tenun_core.dart';

import 'waterfall_chart_3d_config.dart';

/// Registration for the `"waterfall3d"` chart type, ready to hand to
/// [ChartRegistry.register] — exactly the pattern documented in
/// tenun_core's "Extending Tenun (Custom Charts)" guide.
final ChartRegistration waterfall3dChartRegistration = ChartRegistration(
  type: ChartType.custom,
  typeString: 'waterfall3d',
  fromJson: (json) => Waterfall3DChartConfig.fromJson(json),
  description: '3D waterfall chart ',
  tags: const ['custom', '3d', 'waterfall'],
);
