import 'package:tenun_core/tenun_core.dart';

import '../chart/bar/registry.dart';
import '../chart/geo/registry.dart';
import '../chart/heatmap/registry.dart';
import '../chart/line/registry.dart';
import '../chart/map/registry.dart';
import '../chart/pie/registry.dart';
import '../chart/scatter/registry.dart';
import '../chart/waterfall/registry.dart';

/// Convenience for registering every chart this package ships (currently
/// just `bar3d`) in one call.
void register3DCharts() {
  ChartRegistry.register(bar3dChartRegistration);
  ChartRegistry.register(map3dChartRegistration);
  ChartRegistry.register(geo3dChartRegistration);
  ChartRegistry.register(heatmap3dChartRegistration);
  ChartRegistry.register(line3dChartRegistration);
  ChartRegistry.register(scatter3dChartRegistration);
  ChartRegistry.register(pie3dChartRegistration);
  ChartRegistry.register(waterfall3dChartRegistration);
}
