// Port of crates/quantabeta-core/src/features.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Layer 1: Symbolic Feature Algebra. All arithmetic is exact rational.
package quantabeta.core

import quantabeta.Rational

/** AST node for symbolic feature expressions */
enum FeatureExpr {
  case LogReturn
  case PartitionVol(window: Int)
  case HeckeCorr(level: Long)
  case Compose(a: FeatureExpr, b: FeatureExpr)
}

final case class FeatureMeta(arity: Int, complexity: Long, algebraicDegree: Long)
final case class SymbolicFeature(expr: FeatureExpr, metadata: FeatureMeta)

object Features {
  /** p(0)..p(n) by Euler's pentagonal recurrence, exact BigInt. */
  def partitionNumbers(n: Int): Vector[BigInt] = {
    val p = Array.fill[BigInt](n + 1)(BigInt(0))
    p(0) = BigInt(1)
    for (i <- 1 to n) {
      var sum = BigInt(0)
      var k = 1L
      var done = false
      while (!done) {
        val gPos = (k * (3 * k - 1)) / 2
        val gNeg = (k * (3 * k + 1)) / 2
        if (gPos > i) done = true
        else {
          val sign = if (k % 2 == 1) 1 else -1
          sum += sign * p(i - gPos.toInt)
          if (gNeg <= i) sum += sign * p(i - gNeg.toInt)
          k += 1
        }
      }
      p(i) = sum
    }
    p.toVector
  }

  /** Ramanujan partition volatility per sliding window, exact Rational. */
  def computePartitionVolatility(returns: Seq[Rational], window: Int): Vector[Rational] = {
    if (returns.length < window) return Vector.empty
    if (window == 0) throw new IllegalArgumentException("window size must be non-zero")
    val cache = partitionNumbers(window + 10)
    returns.sliding(window).filter(_.length == window).map { w =>
      val buckets = w.map { r =>
        val scaled = r * Rational(10000)
        val n = scaled.num.abs
        (n % BigInt(window)).toInt
      }
      val freq = scala.collection.mutable.HashMap.empty[Int, Int]
      buckets.foreach(b => freq(b) = freq.getOrElse(b, 0) + 1)
      val pTotal = cache(window)
      if (pTotal == 0) Rational.zero
      else freq.values.foldLeft(Rational.zero) { (acc, f) =>
        acc + Rational(cache(math.min(f, window)), pTotal)
      }
    }.toVector
  }

  /** <T_n(a), b> / len as exact Rational. */
  def heckeCrossCorrelation(seriesA: Seq[Rational], seriesB: Seq[Rational], level: Long): Rational = {
    val n = level.toInt
    val len = math.min(seriesA.length, seriesB.length)
    if (len < n) return Rational.zero
    val tNA = (0 until len).map { m =>
      val nm = m.toLong * n
      if (nm < len) seriesA(nm.toInt) else Rational.zero
    }
    val dot = tNA.zip(seriesB).map { case (a, b) => a * b }.foldLeft(Rational.zero)(_ + _)
    dot / Rational(len)
  }
}
