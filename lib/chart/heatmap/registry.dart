import 'package:tenun_core/tenun_core.dart';

import 'heatmap_chart_3d_config.dart';

/// Registration for the `"heatmap3d"` chart type, ready to hand to
/// [ChartRegistry.register] — exactly the pattern documented in
/// tenun_core's "Extending Tenun (Custom Charts)" guide.
final ChartRegistration heatmap3dChartRegistration = ChartRegistration(
  type: ChartType.custom,
  typeString: 'heatmap3d',
  fromJson: (json) => Heatmap3DChartConfig.fromJson(json),
  description: '3D heatmap chart ',
  tags: const ['custom', '3d', 'heatmap'],
);
