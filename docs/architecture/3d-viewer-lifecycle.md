# 3D viewer lifecycle

The standard 3D chart widgets use a shared `Chart3DViewer` wrapper around
`Flutter3DViewer`. This keeps lifecycle policy out of individual chart
families while preserving chart-specific scene generation and camera setup.

## Animation gates

Animations run only when all applicable gates allow them:

1. Platform reduced-motion preference is not enabled.
2. The nearest Flutter `TickerMode` is enabled.
3. An optional host-provided `visibilityListenable` is true.

A missing host visibility signal is treated as visible, preserving existing
embedding behavior. Hosts using slivers, tabs, or custom viewports can provide
their own visibility signal without adding a visibility-detection dependency.

## Controller behavior

When inactive, the wrapper calls `pauseRotation()` and `pauseAnimation()`.
When active, it applies the chart's configured auto-rotation and entrance
animation options. It intentionally does not call `stopRotation()`, because
that API resets orientation rather than preserving the current camera state.

The chart widget remains the owner of `Flutter3DController`; the wrapper owns
only its `Chart3DVisibilityBinding` and removes its listeners on disposal.

## Scope

The initial integration covers Bar, Line, Area, and Pie 3D chart widgets.
Other chart families should adopt the same wrapper as their lifecycle work is
scheduled. Visibility state is runtime-only and is not part of chart JSON.
