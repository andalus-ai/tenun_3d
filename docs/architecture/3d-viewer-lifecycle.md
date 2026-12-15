# 3D viewer lifecycle

All implemented 3D chart widgets use the shared `Chart3DViewer` wrapper
around `Flutter3DViewer`. Chart families own scene generation, configuration,
camera setup, and their `Flutter3DController`; the wrapper owns only lifecycle
gating and its listener binding.

## Animation gates

Animations run only when all applicable gates allow them:

1. Platform reduced-motion preference is not enabled.
2. The nearest Flutter `TickerMode` is enabled.
3. An optional host-provided `visibilityListenable` is true.

A missing host visibility signal is treated as visible, preserving existing
embedding behavior. Hosts using slivers, tabs, or custom viewports can provide
their own visibility signal without adding a visibility-detection dependency.

## Integrated chart families

The lifecycle wrapper is integrated into Bar, Line, Area, Pie, Geo, Heatmap,
Map, Scatter, Waterfall, Radar, and Streamgraph widgets.

Radar and Streamgraph currently expose direct widget implementations but are
not yet part of the package-wide chart registry. Their lifecycle integration
does not imply registry support.

## Controller behavior

When inactive, the wrapper calls `pauseRotation()` and `pauseAnimation()`.
When active, it applies the configured auto-rotation option. The entrance
animation is a one-shot per loaded model: the wrapper starts it at most once,
and visibility or `TickerMode` transitions never issue another play command.
The one-shot gate resets when the model source or controller is replaced.

The controller's pause API preserves the current frame, but this wrapper does
not assume that calling `playAnimation()` is a frame-accurate resume operation.
Consequently, after a lifecycle pause the entrance animation is not restarted.
Frame-accurate resume requires a controller API with explicit resume semantics
and is intentionally not claimed by this integration.

The wrapper intentionally does not call `stopRotation()`, because that API
resets orientation rather than preserving the current camera state.

The chart widget remains the owner of `Flutter3DController`; the wrapper owns
only its `Chart3DVisibilityBinding` and removes its listeners on disposal.
Visibility state is runtime-only and is not part of chart JSON.

## Host integration

Pass a `ValueListenable<bool>` to `visibilityListenable` when the host knows
whether a chart is visible. Keep the signal stable where possible and dispose
it at the host's ownership boundary. No automatic visibility detector or
additional package dependency is required.
