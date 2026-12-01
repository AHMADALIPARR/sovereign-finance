# [CHAIN_LINK_2 :: SWIFTUI_HUD_MAINACTOR_GATE] — Result

Target Stack: Swift + SwiftUI + Metal (.hudWindow material, behind-window
blending, @MainActor HUD state).
Input: Verified Frame Contract Table from Link 1 (PASS, zero REJECT).
Mandatory Spring Constants: response = 0.35, damping = 0.86.

## Verdict: PASS

## Rule 1 — @MainActor + spring

- `AgentUIState` is `@MainActor` (`AgentUIState.swift:22`). Every mutation
  from an incoming Dylan frame (`apply`) runs on @MainActor.
- `AppleRecreationView.pump()` is `@MainActor` and wraps `state.apply(frame)`
  in `withAnimation(.spring(response: 0.35, dampingFraction: 0.86))`
  (`AppleRecreationView.swift:69`).
- The `.animation` modifier on the avatar target uses the same spring:
  `.spring(response: 0.35, dampingFraction: 0.86)`, value `state.avatarTarget.x`
  (`AppleRecreationView.swift:44`).
- No other spring constants appear in the Swift frame/HUD files.

## Rule 2 — .hudWindow material + behind-window blending

- `VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)`
  (`AppleRecreationView.swift:20`). No opaque fill, no generic card styling
  replaces it.

## Rule 3 — opcode bindings (all four, concrete state transitions)

| Opcode | Binding in `AgentUIState.apply` |
|---|---|
| 0x01 hello | `register(frame.agentID)` — agentID -> node index 0..<3; `guard nodes.count < 3` enforces max 3 nodes; ignored once all 3 slots are occupied |
| 0x0A updateAvatarPos | Looks up the bound node index (`nodes[frame.agentID]`; ignored if unregistered); decodes the point payload (`DylanPayload.point`, 2 floats); stores it per-node (`positions[node]`) and mirrors it to `avatarTarget` (the spring-animated value) |
| 0x0F congestion | Looks up the bound node index; ignored if unregistered; stores the 1-byte level (`congestionLevels[node]`) and throttles `canvasOpacity` as the visible backpressure indicator (level 0 -> 1.0, level 255 -> 0.4) |
| 0x11 retireAgent | `release(frame.agentID)` — removes the node slot, its stored position, and its congestion level; falls back `avatarTarget` to the lowest remaining node (or `.zero` / opacity 1.0 when empty) |

## Rule 4 — no FAIL_GATE_2

All four opcodes have a concrete state transition; @MainActor and the
spring constants hold. No FAIL_GATE_2.

## Note

Swift cannot compile on this host (no swiftc on Linux). Verification is by
source audit only. No compile was run; no compile is claimed.
