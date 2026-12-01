// Port of haskell/src/Quantabeta/InvariantSearch.hs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Layer 2: Arithmetic Invariant Search. Haskell Int is 64-bit, so Long here.
package quantabeta.haskell

import quantabeta.Rational
import quantabeta.entropy.Mpfr

enum InvariantExpr {
  case HeckeCorr(level: Long, weight: Long)
  case PartitionVol(window: Long)
  case RamanujanCong(modulus: Long, residue: Long)
  case Compose(a: InvariantExpr, b: InvariantExpr)
}

object InvariantSearch {
  import InvariantExpr.*

  def wellTyped(e: InvariantExpr): Boolean = e match {
    case HeckeCorr(level, weight) => level > 0 && weight > 0 && Math.floorMod(weight, 2L) == 0
    case PartitionVol(window) => window > 0 && window <= 252
    case RamanujanCong(modulus, residue) => Seq(5L, 7L, 11L, 13L).contains(modulus) && residue < modulus
    case Compose(a, b) => wellTyped(a) && wellTyped(b)
  }

  /** Ramanujan partition congruences over a list of p-values. */
  def ramanujanCongruence(m: Long, r: Long, pValues: Seq[Long]): Boolean = {
    val upper = Math.floorDiv(pValues.length - r - 1, m)
    (0L to upper).forall { k =>
      val idx = m * k + r
      if (idx < 0 || idx >= pValues.length) throw new IndexOutOfBoundsException("Prelude.!!: index out of range")
      Math.floorMod(pValues(idx.toInt), m) == 0
    }
  }

  /** |a_p| <= 2 * p^((k-1)/2) */
  def deligneBound(p: Long, k: Long, aP: Rational): Boolean = {
    val e = Math.floorDiv(k - 1, 2L)
    if (e < 0) throw new ArithmeticException("Negative exponent")
    aP.abs <= Rational(BigInt(2) * BigInt(p).pow(e.toInt))
  }

  /** IC > 0, with the Double sqrt / division used by the source. */
  def icPositive(signals: Seq[Rational], returns: Seq[Rational]): Boolean = {
    val n = Rational(signals.length)
    val meanS = Rational.sum(signals) / n
    val meanR = Rational.sum(returns) / n
    val num = Rational.sum(signals.zip(returns).map { case (s, r) => (s - meanS) * (r - meanR) })
    val denS = math.sqrt(Mpfr.toDouble(Rational.sum(signals.map(s => (s - meanS) * (s - meanS))) / n))
    val denR = math.sqrt(Mpfr.toDouble(Rational.sum(returns.map(r => (r - meanR) * (r - meanR))) / n))
    val ic = if (denS * denR == 0) 0.0 else Mpfr.toDouble(num) / (denS * denR)
    ic > 0
  }

  val candidateInvariants: Vector[InvariantExpr] =
    (for (l <- Vector(2L, 3, 5, 7, 11, 13, 17, 19); w <- Vector(2L, 4, 6, 8)) yield HeckeCorr(l, w)) ++
    Vector(5L, 10, 20, 63, 126, 252).map(PartitionVol(_)) ++
    (for (m <- Vector(5L, 7, 11); r <- Vector(m - 1)) yield RamanujanCong(m, r))

  def searchInvariants(features: Seq[InvariantExpr]): Vector[InvariantExpr] =
    (features ++ candidateInvariants).distinct.filter(wellTyped).toVector

  def scoreInvariant(e: InvariantExpr): Long = e match {
    case HeckeCorr(level, weight) => level + weight
    case PartitionVol(window) => window
    case RamanujanCong(modulus, _) => modulus
    case Compose(a, b) => scoreInvariant(a) + scoreInvariant(b) + 1
  }

  def rankInvariants(xs: Seq[InvariantExpr]): Vector[InvariantExpr] = xs.sortBy(scoreInvariant).toVector

  /** Haskell derived Show (showsPrec) for InvariantExpr. */
  def showsPrec(d: Int, e: InvariantExpr): String = {
    def paren(b: Boolean, s: String) = if (b) s"($s)" else s
    e match {
      case HeckeCorr(l, w) => paren(d >= 11, s"HeckeCorr {level = $l, weight = $w}")
      case PartitionVol(w) => paren(d >= 11, s"PartitionVol {window = $w}")
      case RamanujanCong(m, r) => paren(d >= 11, s"RamanujanCong {modulus = $m, residue = $r}")
      case Compose(a, b) => paren(d >= 11, s"Compose ${showsPrec(11, a)} ${showsPrec(11, b)}")
    }
  }
  def show(e: InvariantExpr): String = showsPrec(0, e)

  def toSGMLClaim(inv: InvariantExpr): String =
    Seq("<claim>",
      "  <source>" + show(inv) + "</source>",
      "  <invariant_type>" + invariantType(inv) + "</invariant_type>",
      "  <actor>quantabeta-invariant-search</actor>",
      "</claim>").map(_ + "\n").mkString

  def invariantType(e: InvariantExpr): String = e match {
    case _: HeckeCorr => "hecke-eigenvalue-correlation"
    case _: PartitionVol => "ramanujan-partition-volatility"
    case _: RamanujanCong => "ramanujan-congruence"
    case _: Compose => "composed"
  }
}
