// Port of crates/ramanujan-ops/src/hecke.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Hecke operators T_n on q-expansions. Exact BigInt coefficients.
package quantabeta.ramanujan

final case class ModularForm(level: Long, weight: Long, coeffs: Vector[BigInt]) {
  def prec: Int = coeffs.length
}

final case class HeckeOperator(index: Long, weight: Long) {
  /** T_n(f) has a_m = sum_{d | gcd(n,m)} d^(k-1) * a_{nm/d^2} */
  def apply(f: ModularForm, prec: Int): ModularForm = {
    val n = index
    if (weight == 0) throw new ArithmeticException("attempt to subtract with overflow")
    val kMinus1 = (weight - 1).toInt
    val result = (0 until prec).map { m =>
      val g = Hecke.gcd(n, m.toLong)
      var coeff = BigInt(0)
      for (d <- Hecke.divisors(g)) {
        val idx = n * m / (d * d)
        if (idx < f.prec) coeff += BigInt(d).pow(kMinus1) * f.coeffs(idx.toInt)
      }
      coeff
    }.toVector
    ModularForm(f.level, f.weight, result)
  }
}

object Hecke {
  /** Deligne bound check: |a_p| <= 2 * p^((k-1)/2) */
  def deligneBoundHolds(aP: BigInt, p: Long, k: Long): Boolean = {
    if (k == 0) throw new ArithmeticException("attempt to subtract with overflow")
    val exp = ((k - 1) / 2).toInt
    aP.abs <= BigInt(2) * BigInt(p).pow(exp)
  }

  def gcd(a: Long, b: Long): Long = if (b == 0) a else gcd(b, java.lang.Long.remainderUnsigned(a, b))

  def divisors(n: Long): Vector[Long] = {
    val divs = Vector.newBuilder[Long]
    var i = 1L
    while (i * i <= n) {
      if (n % i == 0) {
        divs += i
        if (i != n / i) divs += n / i
      }
      i += 1
    }
    divs.result()
  }
}
