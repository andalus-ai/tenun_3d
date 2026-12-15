# 3D viewer lifecycle

All implemented 3D chart widgets use the shared `Chart3DViewer` wrapper
around `Flutter3DViewer`. Chart families own scene generation, configuration,
camera setup, and their `Flutter3DController`; the wrapper owns lifecycle
gating and its listener binding.

## Animation gates

Animations run only when all applicable gates allow them:

1. Platform reduced-motion preference is not enabled.
2. The nearest Flutter `TickerMode` is enabled.
3. An optional host-provided `visibilityListenable` is true.

The shared `Chart3DVisibilityBinding` combines these into one active signal.
A missing host visibility signal is treated as visible. Hosts using slivers,
tabs, or custom viewports can provide their own signal without adding a
visibility-detection dependency.

## Integrated chart families

The lifecycle wrapper is integrated into Bar, Line, Area, Pie, Geo, Heatmap,
Map, Scatter, Waterfall, Radar, and Streamgraph widgets. Radar and Streamgraph
are direct widget implementations and are not yet part of the package-wide
chart registry; lifecycle integration does not imply registry support.

## Lifecycle coordinator and controller port

`Chart3DViewerLifecycleCoordinator` owns lifecycle decisions and talks to a
small `Chart3DViewerControllerPort`. The production adapter delegates to the
chart-owned `Flutter3DController`; tests use a fake port and do not load the
native 3D engine or invoke platform channels. Neither adapter nor coordinator
owns or disposes the actual controller.

The coordinator waits for model load before issuing controller calls. When
inactive it pauses rotation and animation. When active it applies auto-rotation
and starts the entrance animation at most once per loaded model. Visibility or
TickerMode changes never issue a second play command. A source/controller
replacement resets the model lifecycle.

The controller's pause API preserves the current frame, but this wrapper does
not assume that calling `playAnimation()` is a frame-accurate resume operation.
After a lifecycle pause the entrance animation is not restarted. Frame-accurate
resume requires an explicit controller resume API and is not claimed here.

The wrapper intentionally does not call `stopRotation()`, because that API
resets orientation rather than preserving the current camera state. Runtime
visibility state is not serialized into chart configuration JSON.

## Host integration

Pass a stable `ValueListenable<bool>` to `visibilityListenable` when the host
knows whether a chart is visible. Dispose that signal at the host's ownership
boundary. No automatic visibility detector or additional package dependency
is required.
