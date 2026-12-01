// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.

import Foundation
import CoreGraphics

/// @MainActor HUD state for the Dylan • Apple Recreation view.
///
/// Bound by [CHAIN_LINK_2 :: SWIFTUI_HUD_MAINACTOR_GATE]: every mutation
/// from an incoming Dylan frame runs on @MainActor, and the view animates
/// those mutations with `.spring(response: 0.35, dampingFraction: 0.86)`
/// (applied by the caller in `AppleRecreationView.pump()` via
/// `withAnimation`, and by the `.animation` modifier on `avatarTarget.x`).
///
/// BEAM node binding: frames carry a 16-byte agentID, not a raw node byte.
/// `apply` registers agentID -> BEAM node index 0..<3 on 0x01 (hello), looks
/// up the bound index on 0x0A (updateAvatarPos) and 0x0F (congestion), and
/// releases the slot on 0x11 (retireAgent). Frames from unregistered IDs are
/// ignored once all 3 node slots are occupied. A frame whose raw op byte is
/// not a `DylanOp` case (including any of the five held opcodes, kept in
/// `DylanOpHeld`) is ignored by `apply`.
@MainActor
public struct AgentUIState {
    /// Target avatar position (most recently updated bound node).
    public var avatarTarget: CGPoint = .zero
    /// Canvas opacity. Congestion throttles it (visible backpressure indicator):
    /// level 0 -> 1.0, level 255 -> 0.4.
    public var canvasOpacity: Double = 1.0
    /// Header title.
    public var windowTitle: String = "Dylan"
    /// Number of bound BEAM nodes (0..3).
    public var activeAgentsCount: Int { nodes.count }

    /// agentID -> BEAM node index (0..<3). Max 3 entries.
    private var nodes: [Data: Int] = [:]
    /// BEAM node index -> avatar position.
    private var positions: [Int: CGPoint] = [:]
    /// BEAM node index -> last congestion level (0..255).
    private var congestionLevels: [Int: UInt8] = [:]

    public init() {}

    public mutating func apply(_ frame: DylanFrame) {
        guard let op = DylanOp(rawValue: frame.op) else { return }
        switch op {
        case .hello:
            register(frame.agentID)
        case .updateAvatarPos:
            guard let node = nodes[frame.agentID] else { return }
            guard let point = DylanPayload.point(frame.payload) else { return }
            let target = CGPoint(x: CGFloat(point.0), y: CGFloat(point.1))
            positions[node] = target
            avatarTarget = target
        case .congestion:
            guard let node = nodes[frame.agentID] else { return }
            guard let level = frame.payload.first else { return }
            congestionLevels[node] = level
            canvasOpacity = 1.0 - (Double(level) / 255.0) * 0.6
        case .retireAgent:
            release(frame.agentID)
        }
    }

    private mutating func register(_ agentID: Data) {
        if nodes[agentID] != nil { return }
        guard nodes.count < 3 else { return }
        let used = Set(nodes.values)
        guard let index = (0..<3).first(where: { !used.contains($0) }) else { return }
        nodes[agentID] = index
    }

    private mutating func release(_ agentID: Data) {
        guard let index = nodes.removeValue(forKey: agentID) else { return }
        positions.removeValue(forKey: index)
        congestionLevels.removeValue(forKey: index)
        if positions.isEmpty {
            avatarTarget = .zero
            canvasOpacity = 1.0
        } else if let lowest = positions.keys.min(), let target = positions[lowest] {
            avatarTarget = target
        }
    }
}
