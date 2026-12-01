// Exact rational arithmetic over BigInt (stand-in for rug::Rational / Haskell Rational).
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
package quantabeta

final class Rational private (val num: BigInt, val den: BigInt) extends Ordered[Rational] {
  def +(o: Rational): Rational = Rational(num * o.den + o.num * den, den * o.den)
  def -(o: Rational): Rational = Rational(num * o.den - o.num * den, den * o.den)
  def *(o: Rational): Rational = Rational(num * o.num, den * o.den)
  def /(o: Rational): Rational = {
    if (o.num == 0) throw new ArithmeticException("division by zero")
    Rational(num * o.den, den * o.num)
  }
  def unary_- : Rational = new Rational(-num, den)
  def abs: Rational = if (num < 0) -this else this
  def signum: Int = num.signum
  def isZero: Boolean = num == 0
  def compare(o: Rational): Int = (num * o.den).compare(o.num * den)
  override def equals(x: Any): Boolean = x match {
    case r: Rational => num == r.num && den == r.den
    case _ => false
  }
  override def hashCode: Int = (num, den).hashCode
  /** rug::Rational Display: "num" when den == 1, else "num/den". */
  override def toString: String = if (den == 1) num.toString else s"$num/$den"
}

object Rational {
  def apply(n: BigInt, d: BigInt): Rational = {
    if (d == 0) throw new ArithmeticException("division by zero")
    val g = n.gcd(d)
    val s = if (d < 0) -1 else 1
    new Rational(n / g * s, d / g * s)
  }
  def apply(n: BigInt): Rational = new Rational(n, 1)
  val zero: Rational = Rational(0)
  val one: Rational = Rational(1)
  def sum(xs: Iterable[Rational]): Rational = xs.foldLeft(zero)(_ + _)
}
