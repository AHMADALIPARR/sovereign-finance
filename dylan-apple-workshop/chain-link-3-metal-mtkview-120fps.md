# [CHAIN_LINK_3 :: METAL_MTKVIEW_120FPS_GATE] — Result

Target: MTKView, 65,536 particles, 120 fps (8.333 ms/frame), bgra8Unorm.
Input: Verified Link 1 + Link 2 contracts (both PASS).

## Verdict: FAIL_GATE_3 — HALT. Link 4 did NOT run.

## Rule 1 — PASS

- Particle buffer capacity locked to exactly 65,536 elements:
  `let count = 65_536` (`AppleRecreationView.swift:102`) and
  `particles = device.makeBuffer(length: count * 48, options: .storageModeShared)`.
- MTKView configured for bgra8Unorm: `view.colorPixelFormat = .bgra8Unorm`
  (`AppleRecreationView.swift:131`).
- 120 fps: `view.preferredFramesPerSecond = 120`
  (`AppleRecreationView.swift:135`).

## Rule 2 — FAIL

`AvatarRenderer.draw(in:)` does NOT drive particle/avatar updates from
Dylan frames. It only creates a command buffer, presents the drawable, and
commits:

```swift
func draw(in view: MTKView) {
    guard let buf = queue.makeCommandBuffer(),
          let drawable = view.currentDrawable else { return }
    buf.present(drawable)
    buf.commit()
}
```

It never reads `state.avatarTarget` (or any `AgentUIState` field), never
writes to the `particles` buffer, and never dispatches a compute or render
pass. There are zero per-frame heap allocations on the hot path, but only
because there is no per-frame particle update at all — the requirement to
*drive* updates from Dylan frames is unimplemented, not satisfied.

## Rule 3 — FAIL

No deterministic frame-step / sub-step shedding exists in the render path
under 0x0F (congestion). Congestion is handled only in `AgentUIState`
(`canvasOpacity` throttle, Link 2). The Metal renderer has no shedding
logic, no frame-time budget check, and no sub-step path that keeps frame
time bounded inside the 8.333 ms budget.

## Rule 4 — PASS

- Zero external dependencies: imports are only CoreGraphics, Foundation,
  MetalKit, SwiftUI (system frameworks).
- Zero `// TODO` stubs in the Swift frame/HUD files (grep: none).
- Zero invented Metal helper APIs: only standard MTKView / MTLDevice /
  MTLCommandQueue.

## What unblocks Link 3 (user decision)

Implement the render hot path in `AvatarRenderer`:
- A compute kernel (or render pass) that writes `state.avatarTarget` into
  the 65,536-particle buffer each frame, with no per-frame heap allocation.
- A congestion shed: when the bound node's congestion level is high,
  deterministically reduce the per-frame particle step count (frame-step /
  sub-step shedding) so frame time stays inside the 8.333 ms budget instead
  of stalling the main actor.

This is new Metal implementation work, not a gate fix. It was NOT written
here — it needs the user's order.
