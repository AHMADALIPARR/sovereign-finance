# [CHAIN_LINK_1 :: DYLAN_BEAM_FRAME_GATE] — Result

Target: Dylan • Apple Recreation (BEAM nodes = 3; Frame Pump -> HUD state).
Source of truth: staged `DylanFrame.swift`, `DylanClient.swift`, `AppleRecreationView.swift`
in `~/workspace/.scratch/swift-workshop-staging/`.
Allowed opcodes ONLY: {0x01, 0x0A, 0x0F, 0x11}.

## Frame Contract Table (allowed opcodes)

| Opcode | Hex | BEAM Source | State Effect | Invariant |
|---|---|---|---|---|
| hello | 0x01 | node 0..2 | Node handshake / active BEAM node registration (max 3 nodes) | Magic `DYLA` (0x44 0x59 0x4C 0x41); 16-byte agentID; 26-byte header + CRC-32 big-endian; `DylanFrame.decode` rejects bad magic, short data, CRC mismatch |
| updateAvatarPos | 0x0A | node 0..2 | Target avatar coordinate/delta update into spring state (`state.avatarTarget`) | Payload is a point: 2 floats, 8 bytes (`DylanPayload.point`); applied on @MainActor with spring response 0.35 / damping 0.86 |
| congestion | 0x0F | node 0..2 | Backpressure / frame-rate throttle indicator on HUD | Payload is 1 byte (level); `DylanClient.congestion(_:)` builds it; CRC-checked on decode |
| retireAgent | 0x11 | node 0..2 | Clean removal / deactivation of agent slot from HUD state | agentID identifies the slot to remove; CRC-checked on decode |

## REJECT — opcodes outside the gate (Link 1 rule 2)

The staged `DylanFrame.swift` defines five additional opcodes that are NOT in the
allowed set {0x01, 0x0A, 0x0F, 0x11}. Each is an unrecognized opcode under this chain.

- REJECT[E_BAD_FRAME]: opcode 0x0B (setTitle) not in allowed set {0x01, 0x0A, 0x0F, 0x11}
- REJECT[E_BAD_FRAME]: opcode 0x0C (setAgentCount) not in allowed set {0x01, 0x0A, 0x0F, 0x11}
- REJECT[E_BAD_FRAME]: opcode 0x0D (drawWindowFrame) not in allowed set {0x01, 0x0A, 0x0F, 0x11}
- REJECT[E_BAD_FRAME]: opcode 0x0E (synthesizeGlass) not in allowed set {0x01, 0x0A, 0x0F, 0x11}
- REJECT[E_BAD_FRAME]: opcode 0x10 (spawnAgent) not in allowed set {0x01, 0x0A, 0x0F, 0x11}

Per the chain ("How to Run It"): HALT downstream code generation. Links 2–4 did NOT run.

## Gaps noted (do not unblock the gate on their own)

- `AgentUIState` and `state.apply(frame)` are referenced by `AppleRecreationView.swift`
  but are NOT defined in any staged file. Link 2 cannot bind state transitions until
  `AgentUIState` exists. This is a missing-input gap, not a Link 1 pass.
- BEAM source node ID (0..2) is not an explicit field in `DylanFrame`; the frame
  carries a 16-byte `agentID`. The contract table above maps agentID to node 0..2
  by convention only. A node-ID derivation rule is still missing.
- Observed (pre-check only, NOT a Link 2–4 pass): spring response 0.35 / damping 0.86
  present in `AppleRecreationView.swift` (2 sites); particle count 65,536, `bgra8Unorm`,
  `preferredFramesPerSecond = 120` present; `.hudWindow` + behind-window blending present.

## What unblocks Links 2–4 (user decision)

- Option A: strip the five opcodes (0x0B, 0x0C, 0x0D, 0x0E, 0x10) from
  `DylanFrame.swift` and every use, so the code matches the 4-opcode gate; then
  re-run Link 1.
- Option B: expand the chain's allowed set to the full nine opcodes and re-run Link 1.
- Either way, `AgentUIState` + `state.apply(frame)` must be supplied before Link 2 can bind.
