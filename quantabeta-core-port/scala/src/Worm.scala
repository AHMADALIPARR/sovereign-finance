// Port of crates/quantabeta-core/src/worm.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Layer 6: Bifrost WORM factor registry. SHA-256 chain.
package quantabeta.core

import quantabeta.RustFmt

final case class FactorArtifact(
  factorId: String,
  arithmeticInvariant: String,
  proofHash: String,
  codeHash: String,
  sharpeLow: String,
  sharpeHigh: String,
  pnl: String,
  entropySignature: String,
  operator: String,
  timestamp: Long,
  previousSeal: Option[String],
  seal: String
)

object FactorArtifact {
  private[core] def content(a: FactorArtifact, prev: String): String =
    Seq(a.factorId, a.arithmeticInvariant, a.proofHash, a.codeHash, a.pnl,
      a.entropySignature, a.operator, a.timestamp.toString, prev).mkString("|")

  /** FactorArtifact::new - timestamp is SystemTime::now() in UNIX seconds. */
  def apply(factorId: String, arithmeticInvariant: String, proofHash: String, codeHash: String,
            sharpeLow: String, sharpeHigh: String, pnl: String, entropySignature: String,
            operator: String, previousSeal: Option[String]): FactorArtifact = {
    val ts = System.currentTimeMillis() / 1000
    val a0 = FactorArtifact(factorId, arithmeticInvariant, proofHash, codeHash, sharpeLow,
      sharpeHigh, pnl, entropySignature, operator, ts, previousSeal, "")
    a0.copy(seal = RustFmt.sha256Hex(content(a0, previousSeal.getOrElse("GENESIS"))))
  }
}

/** Append-only WORM ledger for alpha factors. */
final class FactorLedger {
  private val buf = scala.collection.mutable.ArrayBuffer.empty[FactorArtifact]

  def append(artifact: FactorArtifact): FactorArtifact = {
    val a = buf.lastOption match {
      case Some(last) =>
        val linked = artifact.copy(previousSeal = Some(last.seal))
        linked.copy(seal = RustFmt.sha256Hex(FactorArtifact.content(linked, last.seal)))
      case None => artifact
    }
    buf += a
    buf.last
  }

  def verifyChain: Boolean =
    (1 until buf.length).forall(i => buf(i).previousSeal.contains(buf(i - 1).seal))

  def len: Int = buf.length
  def entries: Seq[FactorArtifact] = buf.toSeq
}
