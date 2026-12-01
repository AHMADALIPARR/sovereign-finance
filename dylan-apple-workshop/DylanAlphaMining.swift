// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.

import Foundation

/// Financial alpha mining on the Dylan frame protocol.
///
/// Alpha is excess return over a benchmark, as an exact rational
/// (numerator / denominator, denominator != 0). No floats. No
/// stochastic approximation. The mining protocol reuses ONLY the four
/// gated Dylan opcodes; the five held opcodes stay out of the frame
/// buffer.
///
/// Opcode mapping (gated set {0x01, 0x0A, 0x0F, 0x11}):
///   0x01 hello          — register a mining agent (strategy) on a BEAM node.
///   0x0A updateAvatarPos — report / update the agent's alpha estimate.
///   0x0F congestion     — throttle: shed the lowest-alpha reports.
///   0x11 retireAgent    — retire an agent whose alpha is <= 0.
///
/// The held opcode 0x10 spawnAgent is NOT used. Registration goes
/// through 0x01 hello. Re-admitting 0x10 requires expanding the
/// chain's allowed set and re-running Link 1.

/// Exact rational alpha: numerator / denominator, denominator != 0.
/// Sign lives on the numerator. Zero alpha is 0/1.
public struct AlphaRational: Equatable, Sendable {
    public let numerator: Int64
    public let denominator: Int64

    public init?(numerator: Int64, denominator: Int64) {
        guard denominator != 0 else { return nil }
        // Normalize sign onto the numerator.
        if denominator < 0 {
            self.numerator = -numerator
            self.denominator = -denominator
        } else {
            self.numerator = numerator
            self.denominator = denominator
        }
    }

    public static let zero = AlphaRational(numerator: 0, denominator: 1)!

    /// Positive alpha only. Zero or negative alpha is not mined.
    public var isPositive: Bool { numerator > 0 }

    /// Compare two alphas exactly, by cross-multiplication.
    /// a/b < c/d  iff  a*d < c*b  (denominators are positive).
    public static func < (lhs: AlphaRational, rhs: AlphaRational) -> Bool {
        // Cross-multiply in Int64. Callers keep magnitudes small enough
        // that the products do not overflow; see AlphaMiner.admit.
        lhs.numerator * rhs.denominator < rhs.numerator * lhs.denominator
    }
}

/// Alpha payload: 16 bytes, big-endian, matching the frame's
/// big-endian convention (payload length and CRC are big-endian).
/// Bytes 0..<8: numerator (Int64, big-endian).
/// Bytes 8..<16: denominator (Int64, big-endian).
public enum AlphaPayload {
    public static let size = 16

    public static func encode(_ alpha: AlphaRational) -> Data {
        var data = Data(capacity: size)
        data.append(contentsOf: withUnsafeBytes(of: alpha.numerator.bigEndian, Array.init))
        data.append(contentsOf: withUnsafeBytes(of: alpha.denominator.bigEndian, Array.init))
        return data
    }

    public static func decode(_ data: Data) -> AlphaRational? {
        guard data.count == size else { return nil }
        let num = data.subdata(in: 0..<8).withUnsafeBytes { $0.load(as: Int64.self).bigEndian }
        let den = data.subdata(in: 8..<16).withUnsafeBytes { $0.load(as: Int64.self).bigEndian }
        return AlphaRational(numerator: num, denominator: den)
    }
}

/// A mining agent: one strategy, one 16-byte agentID, one BEAM node.
public struct AlphaAgent: Sendable {
    public let agentID: Data
    public let node: Int
    public var alpha: AlphaRational
}

/// The miner. Holds at most one agent per BEAM node (0..2), mirroring
/// the AgentUIState node registry. Admission rule: an agent is admitted
/// only with a valid rational alpha; it is retired when its alpha is
/// <= 0. Congestion sheds the lowest-alpha report first.
public struct AlphaMiner: Sendable {
    public private(set) var agents: [Data: AlphaAgent] = [:]
    public private(set) var retiredCount: Int = 0
    public private(set) var shedCount: Int = 0

    public init() {}

    /// 0x01 hello: register a mining agent. Ignored when all 3 node
    /// slots are occupied, or when the agentID is already registered.
    /// Returns the node index, or nil when not admitted.
    public mutating func register(agentID: Data, alpha: AlphaRational) -> Int? {
        guard agentID.count == 16 else { return nil }
        guard agents[agentID] == nil else { return nil }
        guard agents.count < 3 else { return nil }
        let node = (0..<3).first { n in !agents.values.contains { $0.node == n } }!
        agents[agentID] = AlphaAgent(agentID: agentID, node: node, alpha: alpha)
        return node
    }

    /// 0x0A updateAvatarPos: update the agent's alpha estimate from a
    /// 16-byte AlphaPayload. Ignored when the agent is unregistered or
    /// the payload does not decode to a valid rational.
    /// Returns true when the alpha was updated.
    public mutating func report(agentID: Data, payload: Data) -> Bool {
        guard var agent = agents[agentID] else { return false }
        guard let alpha = AlphaPayload.decode(payload) else { return false }
        agent.alpha = alpha
        agents[agentID] = agent
        return true
    }

    /// 0x0F congestion: shed the lowest-alpha report. Removes the
    /// agent with the smallest alpha from the mine. Returns the shed
    /// agentID, or nil when the mine is empty.
    public mutating func shed() -> Data? {
        guard let lowest = agents.values.min(by: { $0.alpha < $1.alpha }) else { return nil }
        agents.removeValue(forKey: lowest.agentID)
        shedCount += 1
        return lowest.agentID
    }

    /// 0x11 retireAgent: retire an agent. The agent is removed and
    /// counted. Callers retire when the agent's alpha is <= 0.
    /// Returns true when an agent was retired.
    public mutating func retire(agentID: Data) -> Bool {
        guard agents.removeValue(forKey: agentID) != nil else { return false }
        retiredCount += 1
        return true
    }

    /// Mining invariant: every admitted agent has a valid rational
    /// alpha (denominator != 0, enforced by AlphaRational). Agents
    /// with alpha <= 0 are retired, not mined.
    public var mined: [AlphaAgent] {
        agents.values.filter { $0.alpha.isPositive }.sorted { $0.alpha < $1.alpha }
    }
}
