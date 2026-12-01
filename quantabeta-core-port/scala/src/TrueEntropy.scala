// Port of crates/true-entropy/src/lib.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// H(P) = log2(N) - (1/N) * sum(c_i * log2(c_i)) at prec_bits with MPFR-style rounding.
package quantabeta.entropy

import quantabeta.Rational

final case class SymLog2(coeff: Rational, base: BigInt)

object TrueEntropy {
  private def positives(counts: Seq[BigInt]): (Seq[BigInt], BigInt) = {
    val ts = counts.filter(_ > 0)
    (ts, ts.foldLeft(BigInt(0))(_ + _))
  }

  /** Point estimate, round-to-nearest throughout. */
  def shannonEntropyExact(counts: Seq[BigInt], precBits: Int): Rational = {
    val (terms, total) = positives(counts)
    if (terms.isEmpty || total == 0) return Rational.zero
    val p = precBits
    var sumCLogC = Rational.zero
    for (c <- terms) {
      val fc = Mpfr.fromInteger(p, c)
      val logC = Mpfr.log2(p, Round.Nearest, fc)
      sumCLogC = Mpfr.add(p, sumCLogC, Mpfr.mul(p, fc, logC))
    }
    val fTotal = Mpfr.fromInteger(p, total)
    val nLogN = Mpfr.mul(p, Mpfr.log2(p, Round.Nearest, fTotal), fTotal)
    Mpfr.div(p, Mpfr.sub(p, nLogN, sumCLogC), fTotal)
  }

  /** [L, U]: log2 rounded Up / Down as in the source; other operations nearest. */
  def shannonEntropyInterval(counts: Seq[BigInt], precBits: Int): (Rational, Rational) = {
    val (terms, total) = positives(counts)
    if (terms.isEmpty) return (Rational.zero, Rational.zero)
    val p = precBits
    def sumWith(mode: Round): Rational = terms.foldLeft(Rational.zero) { (acc, c) =>
      val fc = Mpfr.fromInteger(p, c)
      Mpfr.add(p, acc, Mpfr.mul(p, fc, Mpfr.log2(p, mode, fc)))
    }
    val fTotal = Mpfr.fromInteger(p, total)
    val sumHi = sumWith(Round.Up)
    val nLogNLo = Mpfr.mul(p, Mpfr.log2(p, Round.Down, fTotal), fTotal)
    val hLo = Mpfr.div(p, Mpfr.sub(p, nLogNLo, sumHi), fTotal)
    val sumLo = sumWith(Round.Down)
    val nLogNHi = Mpfr.mul(p, Mpfr.log2(p, Round.Up, fTotal), fTotal)
    val hHi = Mpfr.div(p, Mpfr.sub(p, nLogNHi, sumLo), fTotal)
    (hLo, hHi)
  }

  /** H = log2(N) + sum(-c_i/N * log2(c_i)); no evaluation, no rounding. */
  def shannonEntropySymbolic(counts: Seq[BigInt]): Vector[SymLog2] = {
    val (terms, total) = positives(counts)
    if (terms.isEmpty) return Vector.empty
    SymLog2(Rational(BigInt(1), total), total) +: terms.map(c => SymLog2(Rational(-c, total), c)).toVector
  }
}
