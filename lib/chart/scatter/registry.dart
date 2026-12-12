import 'package:tenun_core/tenun_core.dart';

import 'scatter_chart_3d_config.dart';

/// Registration for the `"scatter3d"` chart type, ready to hand to
/// [ChartRegistry.register] — exactly the pattern documented in
/// tenun_core's "Extending Tenun (Custom Charts)" guide.
final ChartRegistration scatter3dChartRegistration = ChartRegistration(
  type: ChartType.custom,
  typeString: 'scatter3d',
  fromJson: (json) => Scatter3DChartConfig.fromJson(json),
  description: '3D scatter chart ',
  tags: const ['custom', '3d', 'scatter'],
);
