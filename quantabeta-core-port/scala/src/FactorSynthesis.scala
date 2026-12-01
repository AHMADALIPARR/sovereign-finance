// Port of logic/factor_synthesis.pl
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// term_hash/2 is SWI-Prolog's internal term hash, so bifrostManifest takes the hash.
package quantabeta.logic

enum Invariant {
  case HeckeCorr(level: BigInt, weight: BigInt)
  case PartitionVol(window: BigInt)
  case RamanujanCongruence(mod: BigInt, residue: BigInt)
}

final case class Ast(kind: String, a: BigInt, b: BigInt) {
  override def toString: String = s"ast($kind,$a,$b)"
}

final case class Factor(ast: Ast, rustCode: String, invariant: Invariant)

object FactorSynthesis {
  import Invariant.*

  def invariantToAst(i: Invariant): Ast = i match {
    case HeckeCorr(l, w) => Ast("hecke", l, w)
    case PartitionVol(w) => Ast("partition", w, 0)
    case RamanujanCongruence(m, r) => Ast("congruence", m, r)
  }

  /** rust_feature//1, generation direction. */
  def rustFeature(ast: Ast): Option[String] = ast match {
    case Ast("hecke", l, _) => Some(
      s"pub fn factor_hecke_$l(series: &[Rational]) -> Rational {\n" +
      s"    hecke_cross_correlation(series, series, $l)\n" +
      "}\n")
    case Ast("partition", w, _) => Some(
      s"pub fn factor_partition_vol_$w(returns: &[Rational]) -> Vec<Rational> {\n" +
      s"    compute_partition_volatility(returns, $w)\n" +
      "}\n")
    case Ast("congruence", m, r) => Some(
      s"// Ramanujan congruence: p(${m}k+$r) \u2261 0 mod $m\n" +
      "pub fn factor_ramanujan_congruence(n: u64) -> bool {\n" +
      "    let p = partition_numbers(n as usize);\n" +
      s"    let target = (n % $m == $r) as u64;\n" +
      s"    (p[n as usize].clone() % Integer::from($m)).is_zero() || target == 0\n" +
      "}\n")
    case _ => None
  }

  def synthesizeFactor(i: Invariant): Option[Factor] = {
    val a = invariantToAst(i)
    rustFeature(a).map(code => Factor(a, code, i))
  }

  def showInvariant(i: Invariant): String = i match {
    case HeckeCorr(l, w) => s"hecke_corr($l,$w)"
    case PartitionVol(w) => s"partition_vol($w)"
    case RamanujanCongruence(m, r) => s"ramanujan_congruence($m,$r)"
  }

  /** bifrost_manifest/2 with the hash supplied by the caller. */
  def bifrostManifest(f: Factor, hash: String): String =
    s"""{"factor_id":"QB-$hash","invariant":"${showInvariant(f.invariant)}","code_hash":"$hash","code_len":${f.rustCode.codePointCount(0, f.rustCode.length)}}"""
}
