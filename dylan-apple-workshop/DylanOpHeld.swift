// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.

import Foundation

/// HELD opcodes — saved, NOT in the frame buffer.
///
/// These five opcodes were removed from `DylanOp` (DylanFrame.swift) by the
/// [CHAIN_LINK_1 :: DYLAN_BEAM_FRAME_GATE] gate, which locks the BEAM-to-HUD
/// protocol to {0x01 hello, 0x0A updateAvatarPos, 0x0F congestion,
/// 0x11 retireAgent}. They are preserved here so they are not lost, but they
/// are NOT part of the frame pipeline: `DylanFrame.decode` never yields them,
/// `AgentUIState.apply` never handles them, and no code in the frame buffer
/// references this enum. Re-admitting any of them requires expanding the
/// chain's allowed set and re-running Link 1.
public enum DylanOpHeld: UInt8, Sendable {
    case setTitle = 0x0B
    case setAgentCount = 0x0C
    case drawWindowFrame = 0x0D
    case synthesizeGlass = 0x0E
    case spawnAgent = 0x10
}
