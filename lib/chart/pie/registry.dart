import 'package:tenun_core/tenun_core.dart';

import 'pie_chart_3d_config.dart';

/// Registration for the `"pie3d"` chart type, ready to hand to
/// [ChartRegistry.register] — exactly the pattern documented in
/// tenun_core's "Extending Tenun (Custom Charts)" guide.
final ChartRegistration pie3dChartRegistration = ChartRegistration(
  type: ChartType.custom,
  typeString: 'pie3d',
  fromJson: (json) => Pie3DChartConfig.fromJson(json),
  description: '3D pie chart ',
  tags: const ['custom', '3d', 'pie'],
);
