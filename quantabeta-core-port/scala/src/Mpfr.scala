// MPFR-style binary floating point for the port of crates/true-entropy (rug::Float).
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Values are exact Rationals representable in p significand bits; each operation is
// computed exactly then rounded once. log2 is correctly rounded (Ziv loop over
// rigorous fixed-point bounds).
package quantabeta.entropy

import quantabeta.Rational

enum Round { case Nearest, Up, Down }

object Mpfr {
  private def pow2(e: Int): Rational =
    if (e >= 0) Rational(BigInt(1) << e) else Rational(BigInt(1), BigInt(1) << -e)

  private def floorLog2(a: Rational): Int = {
    val e0 = a.num.bitLength - a.den.bitLength
    if (a >= pow2(e0)) e0 else e0 - 1
  }

  def roundTo(p: Int, mode: Round, x: Rational): Rational = {
    if (x.isZero) return Rational.zero
    val s = x.signum
    val a = x.abs
    val k = p - 1 - floorLog2(a)
    val scaled = a * pow2(k)
    val (q, r) = scaled.num /% scaled.den
    val den = scaled.den
    val q2 = mode match {
      case Round.Nearest => if (r * 2 > den || (r * 2 == den && q.testBit(0))) q + 1 else q
      case Round.Up      => if (r > 0 && s > 0) q + 1 else q
      case Round.Down    => if (r > 0 && s < 0) q + 1 else q
    }
    val v = Rational(q2) / pow2(k)
    if (s < 0) -v else v
  }

  def fromInteger(p: Int, c: BigInt): Rational = roundTo(p, Round.Nearest, Rational(c))
  def add(p: Int, a: Rational, b: Rational): Rational = roundTo(p, Round.Nearest, a + b)
  def sub(p: Int, a: Rational, b: Rational): Rational = roundTo(p, Round.Nearest, a - b)
  def mul(p: Int, a: Rational, b: Rational): Rational = roundTo(p, Round.Nearest, a * b)
  def div(p: Int, a: Rational, b: Rational): Rational = roundTo(p, Round.Nearest, a / b)

  /** lo <= log2 c <= hi for integer c >= 1, with b fractional bits. */
  def log2Bounds(c: BigInt, b: Int): (Rational, Rational) = {
    require(c >= 1, "log2Bounds: c < 1")
    val e = c.bitLength - 1
    if (c == (BigInt(1) << e)) return (Rational(e), Rational(e))
    val f = b + 32
    val two = BigInt(1) << (f + 1)
    def ceilShift(v: BigInt, s: Int): BigInt = -((-v) >> s)
    def bits(x0: BigInt, sq: BigInt => BigInt, halve: BigInt => BigInt): BigInt = {
      var x = x0; var acc = BigInt(0); var i = 0
      while (i < b) {
        val y = sq(x)
        if (y >= two) { x = halve(y); acc = acc * 2 + 1 } else { x = y; acc = acc * 2 }
        i += 1
      }
      acc
    }
    val lo = bits((c << f) >> e, v => (v * v) >> f, v => v >> 1)
    val hi = bits(ceilShift(c << f, e), v => ceilShift(v * v, f), v => ceilShift(v, 1))
    val scale = BigInt(1) << b
    (Rational(e) + Rational(lo, scale), Rational(e) + Rational(hi + 1, scale))
  }

  /** Correctly rounded log2 of a positive integer value. */
  def log2(p: Int, mode: Round, x: Rational): Rational = {
    require(x.den == 1 && x.num > 0, "log2: only positive integers are needed here")
    var b = p + 16
    while (true) {
      val (lo, hi) = log2Bounds(x.num, b)
      val rl = roundTo(p, mode, lo)
      val rh = roundTo(p, mode, hi)
      if (rl == rh) return rl
      b *= 2
    }
    Rational.zero
  }

  /** Rational -> Double, round to nearest (53 bits), normal range. */
  def toDouble(x: Rational): Double = {
    if (x.isZero) return 0.0
    val r = roundTo(53, Round.Nearest, x)
    val k = r.den.bitLength - 1
    java.lang.Math.scalb(r.num.toDouble, -k)
  }
}
