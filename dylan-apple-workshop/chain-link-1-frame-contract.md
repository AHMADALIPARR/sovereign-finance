# [CHAIN_LINK_1 :: DYLAN_BEAM_FRAME_GATE] — Result (re-run after prune)

Target: Dylan • Apple Recreation (BEAM nodes = 3; Frame Pump -> HUD state).
Source of truth: staged `DylanFrame.swift`, `DylanClient.swift`,
`AgentUIState.swift`, `DylanOpHeld.swift`
in `~/workspace/.scratch/swift-workshop-staging/`.
Allowed opcodes ONLY: {0x01, 0x0A, 0x0F, 0x11}.

## Verdict: PASS (zero REJECT[E_BAD_FRAME])

Re-run after the prune (2026-12-01 ~03:12 PST). `DylanOp` now holds exactly
the four allowed opcodes. The five removed opcodes are saved in
`DylanOpHeld.swift` (HELD, out of the frame buffer) and appear nowhere else
in the Swift frame/HUD files.

## Frame Contract Table (allowed opcodes)

| Opcode | Hex | BEAM Source | State Effect | Invariant |
|---|---|---|---|---|
| hello | 0x01 | node 0..2 | Node handshake / active BEAM node registration (max 3 nodes) | Magic `DYLA` (0x44 0x59 0x4C 0x41); 16-byte agentID; 26-byte header + CRC-32 big-endian; `DylanFrame.decode` rejects bad magic, short data, CRC mismatch. `AgentUIState.apply` registers agentID -> node index 0..<3; ignored once all 3 slots are occupied |
| updateAvatarPos | 0x0A | node 0..2 | Target avatar coordinate/delta update into spring state (`state.avatarTarget`) | Payload is a point: 2 floats, 8 bytes (`DylanPayload.point`); `apply` looks up the bound node index and ignores frames from unregistered IDs; applied on @MainActor with spring response 0.35 / damping 0.86 |
| congestion | 0x0F | node 0..2 | Backpressure / frame-rate throttle indicator on HUD | Payload is 1 byte (level); `DylanClient.congestion(_:)` builds it; CRC-checked on decode. `apply` looks up the bound node index, ignores unregistered IDs, and throttles `canvasOpacity` (level 0 -> 1.0, level 255 -> 0.4) |
| retireAgent | 0x11 | node 0..2 | Clean removal / deactivation of agent slot from HUD state | agentID identifies the slot to remove; CRC-checked on decode. `apply` releases the node slot, its stored position, and its congestion level |

## Held opcodes (saved, NOT in the buffer)

`DylanOpHeld.swift` — `setTitle` 0x0B, `setAgentCount` 0x0C,
`drawWindowFrame` 0x0D, `synthesizeGlass` 0x0E, `spawnAgent` 0x10.
Preserved so they are not lost. NOT part of the frame pipeline:
`DylanFrame.decode` never yields them as `DylanOp`, `AgentUIState.apply`
ignores any frame whose raw op byte is not a `DylanOp` case, and no code in
the frame buffer references `DylanOpHeld`. Re-admitting any of them requires
expanding the chain's allowed set and re-running Link 1.

## Prior run (superseded)

First run (~03:09 PST) HALTED: the five opcodes above were still in
`DylanOp` and each emitted REJECT[E_BAD_FRAME]. The prune resolved all five.
That HALT is superseded by this PASS; the five REJECT lines are retained in
the git history of this file's earlier revision only.

## Gaps closed by this run

- `AgentUIState` + `apply(_ frame: DylanFrame)` now exist
  (`AgentUIState.swift`, @MainActor). Link 2 can bind.
- BEAM node ID 0..2 is now an explicit binding: agentID -> node index 0..<3,
  registered on hello, looked up on updateAvatarPos/congestion, released on
  retireAgent (see `AgentUIState.swift`).

## Note

Swift cannot compile on this host (no swiftc on Linux). Verification is by
source audit only: enum contents, grep for held hex values (only
`DylanOpHeld.swift`), and dangling-reference check (none). No compile was
run; no compile is claimed.
