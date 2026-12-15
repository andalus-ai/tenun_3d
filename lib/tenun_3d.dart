/// 3D chart rendering for `tenun_core`, following the "3D as another
/// renderer, not another widget" architecture: a `ChartSpec` still flows
/// through Tenun's normal JSON pipeline, only the renderer at the end
/// differs (scene graph -> glTF/GLB -> `flutter_3d_controller`, instead
/// of Canvas).
///
/// Usage:
/// ```dart
/// import 'package:tenun_core/tenun_core.dart';
/// import 'package:tenun_3d/tenun_3d.dart';
///
/// void main() {
///   ChartRegistry.register(bar3dChartRegistration);
///   runApp(const MyApp());
/// }
/// ```
/// then anywhere Tenun accepts a JSON chart payload:
/// ```dart
/// TenunChartFromJson(json: {
///   'type': 'bar3d',
///   'xAxis': {'data': ['Jan', 'Feb', 'Mar', 'Apr']},
///   'series': [
///     {'name': 'Revenue', 'data': [120, 180, 260, 320]},
///   ],
///   'camera': {'preset': 'isometric', 'orbit': true},
/// });
/// ```
library;

export 'chart/bar/bar_chart_3d_config.dart';
export 'chart/bar/bar_chart_3d_widget.dart' show Bar3DChartWidget;
export 'chart/geo/geo_chart_3d_config.dart';
export 'chart/geo/geo_chart_3d_widget.dart' show Geo3DChartWidget;
export 'chart/heatmap/heatmap_chart_3d_config.dart';
export 'chart/heatmap/heatmap_chart_3d_widget.dart' show Heatmap3DChartWidget;
export 'chart/line/line_chart_3d_config.dart';
export 'chart/line/line_chart_3d_widget.dart' show Line3DChartWidget;
export 'chart/map/map_chart_3d_config.dart';
export 'chart/map/map_chart_3d_widget.dart' show Map3DChartWidget;
export 'chart/pie/pie_chart_3d_config.dart';
export 'chart/pie/pie_chart_3d_widget.dart' show Pie3DChartWidget;
export 'chart/scatter/scatter_chart_3d_config.dart';
export 'chart/scatter/scatter_chart_3d_widget.dart' show Scatter3DChartWidget;
export 'chart/waterfall/waterfall_chart_3d_config.dart';
export 'chart/waterfall/waterfall_chart_3d_widget.dart'
    show Waterfall3DChartWidget;
export 'registry/registries.dart' show register3DCharts;
export 'viewer/chart_3d_viewer.dart' show Chart3DViewer;
