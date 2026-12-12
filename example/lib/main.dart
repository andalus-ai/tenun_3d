import 'package:flutter/material.dart';
import 'package:tenun_core/tenun_core.dart';
import 'package:tenun_3d/tenun_3d.dart';

void main() {
  // One-time registration — same call shape as any other custom Tenun
  // chart type (see tenun_core's "Extending Tenun" guide). Registers
  // bar3d, pie3d, heatmap3d, geo3d, line3d, scatter3d, map3d,
  // waterfall3d, radar3d, area3d, and streamgraph3d.
  register3DCharts();
  runApp(const Tenun3DExampleApp());
}

class Tenun3DExampleApp extends StatelessWidget {
  const Tenun3DExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tenun 3D examples',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const _ExampleGallery(),
    );
  }
}

/// One entry in the example list: a title, a one-line note on what it's
/// demonstrating, and the exact Tenun JSON spec that produces it.
class _Example {
  const _Example(this.title, this.subtitle, this.json);
  final String title;
  final String subtitle;
  final Map<String, dynamic> json;
}

final _examples = <_Example>[
  _Example(
    'Grouped bars',
    'Two series -> two rows of bars along Z, entrance animation on load',
    {
      'type': 'bar3d',
      'xAxis': {
        'data': ['Jan', 'Feb', 'Mar', 'Apr', 'May'],
      },
      'series': [
        {
          'name': 'Revenue',
          'data': [120, 180, 260, 320, 410],
        },
        {
          'name': 'Cost',
          'data': [80, 95, 140, 150, 190],
        },
      ],
      'camera': {'preset': 'isometric', 'orbit': true},
      'bar': {'size': 0.6, 'gap': 0.35},
    },
  ),
  _Example(
    'Single series, top-down camera',
    'camera.preset: "top" — reads almost like a heatmap grid from above',
    {
      'type': 'bar3d',
      'xAxis': {
        'data': ['Q1', 'Q2', 'Q3', 'Q4'],
      },
      'series': [
        {
          'name': 'Signups',
          'data': [340, 512, 480, 610],
        },
      ],
      'camera': {'preset': 'top'},
      'animation': {'enabled': false},
    },
  ),
  _Example(
    'Pie3D',
    'One series of parts-of-a-whole -> wedges swept proportionally',
    {
      'type': 'pie3d',
      'xAxis': {
        'data': ['Chrome', 'Safari', 'Edge', 'Other'],
      },
      'series': [
        {
          'data': [58, 19, 12, 11],
        },
      ],
      'camera': {'preset': 'top', 'orbit': false},
      'pie': {'gap': 2.0},
    },
  ),
  _Example(
    'Donut3D, auto-orbiting',
    'pie.innerRadiusRatio > 0 + camera.orbit -> a slowly-spinning donut',
    {
      'type': 'pie3d',
      'xAxis': {
        'data': ['Engineering', 'Sales', 'Support', 'Marketing'],
      },
      'series': [
        {
          'data': [42, 23, 15, 20],
        },
      ],
      'camera': {'preset': 'isometric', 'orbit': true},
      'pie': {'innerRadiusRatio': 0.55, 'thickness': 0.5, 'gap': 2.5},
    },
  ),
  _Example(
    'Heatmap3D',
    'Rows = series, columns = xAxis -> a color + height grid, viewed from above',
    {
      'type': 'heatmap3d',
      'xAxis': {
        'data': ['9am', '12pm', '3pm', '6pm', '9pm'],
      },
      'series': [
        {
          'name': 'Mon',
          'data': [2, 8, 5, 9, 3],
        },
        {
          'name': 'Tue',
          'data': [1, 6, 7, 8, 4],
        },
        {
          'name': 'Wed',
          'data': [3, 9, 6, 10, 5],
        },
        {
          'name': 'Thu',
          'data': [2, 7, 8, 9, 6],
        },
      ],
      'camera': {'preset': 'top'},
    },
  ),
  _Example(
    'Geo3D',
    'A globe with radial markers at lat/lng -> length + color both encode value',
    {
      'type': 'geo3d',
      'points': [
        {'lat': 37.77, 'lng': -122.42, 'value': 85, 'label': 'San Francisco'},
        {'lat': 51.51, 'lng': -0.13, 'value': 62, 'label': 'London'},
        {'lat': 35.68, 'lng': 139.69, 'value': 94, 'label': 'Tokyo'},
        {'lat': -33.87, 'lng': 151.21, 'value': 48, 'label': 'Sydney'},
        {'lat': -23.55, 'lng': -46.63, 'value': 57, 'label': 'São Paulo'},
        {'lat': 28.61, 'lng': 77.21, 'value': 71, 'label': 'Delhi'},
      ],
      'camera': {'preset': 'isometric', 'orbit': true},
    },
  ),
  _Example(
    'Line3D',
    'One polyline per series (tube segments + sphere markers), same grid as bar3d',
    {
      'type': 'line3d',
      'xAxis': {
        'data': ['Jan', 'Feb', 'Mar', 'Apr', 'May'],
      },
      'series': [
        {
          'name': '2024',
          'data': [12, 18, 15, 22, 30],
        },
        {
          'name': '2025',
          'data': [16, 20, 24, 21, 35],
        },
      ],
      'camera': {'preset': 'isometric', 'orbit': true},
    },
  ),
  _Example(
    'Scatter3D',
    'Three independent continuous axes at once, plus size + color from a 4th value',
    {
      'type': 'scatter3d',
      'points': [
        {'x': 5.1, 'y': 3.5, 'z': 1.4, 'value': 0, 'label': 'setosa'},
        {'x': 4.9, 'y': 3.0, 'z': 1.4, 'value': 0, 'label': 'setosa'},
        {'x': 7.0, 'y': 3.2, 'z': 4.7, 'value': 1, 'label': 'versicolor'},
        {'x': 6.4, 'y': 3.2, 'z': 4.5, 'value': 1, 'label': 'versicolor'},
        {'x': 6.3, 'y': 3.3, 'z': 6.0, 'value': 2, 'label': 'virginica'},
        {'x': 5.8, 'y': 2.7, 'z': 5.1, 'value': 2, 'label': 'virginica'},
      ],
      'camera': {'preset': 'isometric', 'orbit': true},
    },
  ),
  _Example(
    'Map3D',
    'The flat counterpart to Geo3D — equirectangular projection, viewed from above',
    {
      'type': 'map3d',
      'points': [
        {'lat': 37.77, 'lng': -122.42, 'value': 85, 'label': 'San Francisco'},
        {'lat': 51.51, 'lng': -0.13, 'value': 62, 'label': 'London'},
        {'lat': 35.68, 'lng': 139.69, 'value': 94, 'label': 'Tokyo'},
        {'lat': -33.87, 'lng': 151.21, 'value': 48, 'label': 'Sydney'},
        {'lat': -23.55, 'lng': -46.63, 'value': 57, 'label': 'São Paulo'},
        {'lat': 28.61, 'lng': 77.21, 'value': 71, 'label': 'Delhi'},
      ],
      'camera': {'preset': 'top'},
      'map': {'gridStep': 30},
    },
  ),
  _Example(
    'Waterfall3D',
    'A revenue bridge — starting total, deltas colored by direction, ending total',
    {
      'type': 'waterfall3d',
      'xAxis': {
        'data': ['Starting revenue', 'New sales', 'Upsells', 'Churn', 'Refunds', 'Ending revenue'],
      },
      'series': [
        {
          'data': [100000, 42000, 18000, -21000, -6000, 133000],
        },
      ],
      'camera': {'preset': 'perspective'},
    },
  ),
  _Example(
    'Radar3D',
    'A scorecard — two products across five metrics, each axis normalized independently',
    {
      'type': 'radar3d',
      'indicators': ['Speed', 'Reliability', 'Comfort', 'Efficiency', 'Safety'],
      'series': [
        {
          'name': 'Model A',
          'data': [80, 90, 70, 85, 95],
        },
        {
          'name': 'Model B',
          'data': [70, 75, 90, 80, 85],
        },
      ],
      'camera': {'preset': 'isometric', 'orbit': true},
    },
  ),
  _Example(
    'Area3D',
    'A filled ribbon under each series line — same grid as bar3d and line3d',
    {
      'type': 'area3d',
      'xAxis': {
        'data': ['Jan', 'Feb', 'Mar', 'Apr', 'May'],
      },
      'series': [
        {
          'name': '2024',
          'data': [12, 18, 15, 22, 30],
        },
        {
          'name': '2025',
          'data': [16, 20, 24, 21, 35],
        },
      ],
      'camera': {'preset': 'isometric'},
    },
  ),
  _Example(
    'Streamgraph3D',
    'Stacked, baseline-centered ribbons — the organic "flowing river" look',
    {
      'type': 'streamgraph3d',
      'xAxis': {
        'data': ['2019', '2020', '2021', '2022', '2023'],
      },
      'series': [
        {
          'name': 'Product A',
          'data': [12, 18, 22, 20, 28],
        },
        {
          'name': 'Product B',
          'data': [8, 14, 16, 24, 30],
        },
        {
          'name': 'Product C',
          'data': [20, 16, 12, 18, 22],
        },
      ],
      'camera': {'preset': 'perspective'},
    },
  ),
];

class _ExampleGallery extends StatelessWidget {
  const _ExampleGallery();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tenun 3D examples')),
      body: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _examples.length,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final example = _examples[i];
          return Card(
            child: ListTile(
              title: Text(example.title),
              subtitle: Text(example.subtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => _ExamplePage(example: example)),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ExamplePage extends StatelessWidget {
  const _ExamplePage({required this.example});
  final _Example example;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(example.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: TenunChartFromJson(jsonConfig: example.json),
        ),
      ),
    );
  }
}
