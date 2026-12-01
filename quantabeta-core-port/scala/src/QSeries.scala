// Port of crates/ramanujan-ops/src/qseries.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// q-Series and Rogers-Ramanujan identities. Exact Rational.
package quantabeta.ramanujan

import quantabeta.Rational

object QSeries {
  /** [n]_q = (q^n - q^(-n)) / (q - q^(-1)) */
  def qInteger(n: Long, q: Rational): Rational = {
    if (q == Rational.one) return Rational(n)
    val qN = qPower(q, n)
    val qNeg = qPower(q, -n)
    val num = qN - qNeg
    val den = q - qPower(q, -1)
    if (den == Rational.zero) Rational(n) else num / den
  }

  def qPower(q: Rational, n: Long): Rational = {
    if (n == 0) return Rational.one
    var r = Rational.one
    if (n > 0) { var i = 0L; while (i < n) { r = r * q; i += 1 } }
    else { var i = 0L; while (i < -n) { r = r / q; i += 1 } }
    r
  }

  /** (a; q)_n = prod_{k=0}^{n-1} (1 - a*q^k) */
  def qPochhammer(a: Rational, q: Rational, n: Long): Rational = {
    var result = Rational.one
    var k = 0L
    while (k < n) { result = result * (Rational.one - a * qPower(q, k)); k += 1 }
    result
  }

  /** Rogers-Ramanujan first identity check up to order prec. */
  def rogersRamanujanCheck(q: Rational, prec: Long): Boolean = {
    var lhs = Rational.zero
    var n = 0L
    while (n * n < prec) {
      val qN2 = qPower(q, n * n)
      val poch = qPochhammer(q, q, n)
      if (poch != Rational.zero) lhs = lhs + qN2 / poch
      n += 1
    }
    var rhs = Rational.one
    var k = 0L
    while (5 * k + 4 < prec) {
      val q1 = Rational.one - qPower(q, 5 * k + 1)
      val q4 = Rational.one - qPower(q, 5 * k + 4)
      if (q1 != Rational.zero && q4 != Rational.zero) rhs = rhs / (q1 * q4)
      k += 1
    }
    (lhs - rhs).abs < Rational(1, 1000000)
  }
}
