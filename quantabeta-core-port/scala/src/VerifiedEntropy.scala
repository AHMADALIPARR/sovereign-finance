// Port of haskell/src/Verified/Entropy.hs (as fixed in Entropy_checked.hs)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
package quantabeta.haskell

import quantabeta.Rational

final case class HsSymLog2(coeff: Rational, base: BigInt)
final case class SymbolicEntropy(terms: Vector[HsSymLog2])

object VerifiedEntropy {
  private val ln2Lo = Rational(BigInt("6931471805599453"), BigInt("10000000000000000"))
  private val ln2Hi = Rational(BigInt("6931471805599454"), BigInt("10000000000000000"))

  /** Exact symbolic entropy from integer counts. */
  def entropy(counts: Seq[BigInt]): SymbolicEntropy = {
    val cs = counts.filter(_ > 0)
    val n = cs.foldLeft(BigInt(0))(_ + _)
    val positiveTerm = HsSymLog2(Rational(BigInt(1), n), n)
    SymbolicEntropy(positiveTerm +: cs.map(c => HsSymLog2(-Rational(c, n), c)).toVector)
  }

  def log2Interval(n: BigInt, prec: Int): (Rational, Rational) = {
    if (n <= 0) throw new IllegalArgumentException("log2Interval: non-positive argument")
    if (n == 1) return (Rational.zero, Rational.zero)
    val (l, h) = lnRational(n, prec)
    (l / ln2Hi, h / ln2Lo)
  }

  def lnRational(n: BigInt, prec: Int): (Rational, Rational) = {
    if (n == 1) (Rational.zero, Rational.zero)
    else if (n == 2) (ln2Lo, ln2Hi)
    else if (n % 2 == 0) {
      val (l, h) = lnRational(n / 2, prec)
      val (l2, h2) = lnRational(BigInt(2), prec)
      (l + l2, h + h2)
    } else {
      val (l, h) = lnRational(n - 1, prec)
      val deltaLo = Rational(BigInt(2), 2 * n - 1 + 1)
      val deltaHi = Rational(BigInt(2), 2 * n - 1 - 0)
      (l + deltaLo, h + deltaHi)
    }
  }

  private def floorR(r: Rational): BigInt = {
    val (q, m) = r.num /% r.den
    if (m < 0) q - 1 else q
  }

  def serializeEntropy(e: SymbolicEntropy): String =
    "H = " + e.terms.map { t =>
      "(" + floorR(t.coeff * Rational(BigInt(10).pow(15))).toString + "/" + BigInt(10).pow(15).toString +
        ")*log2(" + t.base.toString + ")"
    }.mkString(" ")

  def partitionEntropy(n: Int): SymbolicEntropy = entropy(partitionNumbers(n))

  /** Euler pentagonal partition numbers, the list-comprehension form of the source. */
  def partitionNumbers(n: Int): Vector[BigInt] = {
    val ps = scala.collection.mutable.ArrayBuffer[BigInt](BigInt(1))
    def penta(k: Long): Long = Math.floorDiv(k * (3 * k - 1), 2L)
    def sign(k: Long): BigInt = if (Math.floorMod(k, 2L) == 1) 1 else -1
    def safeIdx(j: Long): BigInt = if (j < 0) 0 else ps(j.toInt)
    for (i <- 1 to n) {
      val a = (1L to i).filter(k => penta(k) <= i).map(k => sign(k) * safeIdx(i - penta(k))).foldLeft(BigInt(0))(_ + _)
      val b = (1L to i).filter(k => penta(-k) <= i).map(k => sign(-k) * safeIdx(i - penta(-k))).foldLeft(BigInt(0))(_ + _)
      ps += a + b
    }
    ps.take(n + 1).toVector
  }
}
