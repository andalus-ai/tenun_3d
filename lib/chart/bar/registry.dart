import 'package:tenun_core/tenun_core.dart';

import 'bar_chart_3d_config.dart';

/// Registration for the `"bar3d"` chart type, ready to hand to
/// [ChartRegistry.register] — exactly the pattern documented in
/// tenun_core's "Extending Tenun (Custom Charts)" guide.
final ChartRegistration bar3dChartRegistration = ChartRegistration(
  type: ChartType.custom,
  typeString: 'bar3d',
  fromJson: (json) => Bar3DChartConfig.fromJson(json),
  description:
      '3D bar chart rendered as a glTF scene via flutter_3d_controller.',
  tags: const ['custom', '3d', 'bar'],
);
