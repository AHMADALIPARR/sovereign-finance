// Port of lean/Quantabeta/Validation.lean (computable parts; propositions are in ../coq)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
package quantabeta.lean

import quantabeta.Rational

/** A compiled factor signal: rational value bounded in [-1, 1] */
final case class Factor private (signal: Rational)
object Factor {
  def make(s: Rational): Option[Factor] =
    if (Rational(-1) <= s && s <= Rational.one) Some(new Factor(s)) else None
}

/** Market tick: rational price, positive */
final case class Tick private (price: Rational)
object Tick {
  def make(p: Rational): Option[Tick] = if (Rational.zero < p) Some(new Tick(p)) else None
}

/** Entropy-bounded noise: perturbation magnitude bounded by epsilon */
final case class EntropyBoundedNoise private (epsilon: Rational)
object EntropyBoundedNoise {
  def make(e: Rational): Option[EntropyBoundedNoise] =
    if (Rational.zero < e) Some(new EntropyBoundedNoise(e)) else None
}

object Validation {
  /** zipWith over ticks and (ticks.tail ++ [price 0]), summed with foldl. */
  def pnl(f: Factor, ticks: Seq[Tick]): Rational = {
    val prices = ticks.map(_.price)
    val shifted = prices.drop(1) :+ Rational.zero
    prices.zip(shifted).map { case (a, b) => f.signal * (b - a) }.foldLeft(Rational.zero)(_ + _)
  }

  /** 1 + 1618033988749895/10^15 */
  val phi: Rational = Rational.one + Rational(BigInt("1618033988749895"), BigInt("1000000000000000"))
}
