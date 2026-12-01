// Ports of the #[cfg(test)] modules in crates/*, the plunit tests in
// logic/factor_synthesis.pl, and theorem phi_approx_property in
// lean/Quantabeta/Validation.lean.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
package quantabeta

import quantabeta.core.*
import quantabeta.ramanujan.*
import quantabeta.entropy.TrueEntropy
import quantabeta.logic.{FactorSynthesis, Invariant, Ast}
import quantabeta.lean.Validation

class QuantaBetaSuite extends munit.FunSuite {
  test("features::test_partition_numbers_known_values") {
    val p = Features.partitionNumbers(10)
    assertEquals(Seq(0, 1, 2, 3, 4, 5, 10).map(p(_)), Seq[BigInt](1, 1, 2, 3, 5, 7, 42))
  }
  test("features::test_partition_volatility_deterministic") {
    val r1 = Seq(Rational(1, 100), Rational(2, 100), Rational(3, 100), Rational(4, 100))
    assertEquals(Features.computePartitionVolatility(r1, 3), Features.computePartitionVolatility(r1, 3))
  }
  test("backtest::test_backtest_deterministic") {
    val ticks = (0 until 5).map(i => Tick(BigInt(100 + i), BigInt(1000), i.toLong))
    val signals = Seq[Byte](1, 1, -1, 0, 1)
    val r1 = new DeterministicBacktest(1).run(ticks, signals)
    val r2 = new DeterministicBacktest(1).run(ticks, signals)
    assertEquals(r1.pnl, r2.pnl)
    assertEquals(r1.auditHash, r2.auditHash)
  }
  test("worm::test_worm_chain_integrity") {
    val ledger = new FactorLedger()
    ledger.append(FactorArtifact("QB-HECKE-VOL-0001", "Hecke_T11_Weight2",
      "0xproof1", "0xcode1", "1.82", "1.91", "4523000", "0xentropy1", "Ahmad_Ali_Parr", None))
    ledger.append(FactorArtifact("QB-PARTITION-VOL-0002", "Ramanujan_p5k4_Congruence",
      "0xproof2", "0xcode2", "1.65", "1.73", "3100000", "0xentropy2", "Ahmad_Ali_Parr", None))
    assert(ledger.verifyChain)
    assertEquals(ledger.len, 2)
  }
  test("partition::test_oeis_a000041") {
    val expected = Seq(1,1,2,3,5,7,11,15,22,30,42,56,77,101,135,176,231,297,385,490,627).map(BigInt(_))
    assertEquals(Partition.partitionNumbers(20).toSeq, expected)
  }
  test("partition::test_ramanujan_congruence_5") { assert(Partition.verifyRamanujanCongruence5(10)) }
  test("partition::test_ramanujan_congruence_7") { assert(Partition.verifyRamanujanCongruence7(5)) }
  test("hecke::test_hecke_t2_identity") {
    val coeffs = (0 until 10).map(BigInt(_)).toVector
    val f = ModularForm(1, 12, coeffs)
    val result = HeckeOperator(1, 12).apply(f, 10)
    for (i <- 0 until 10) assertEquals(result.coeffs(i), coeffs(i))
  }
  test("hecke::test_deligne_bound") { assert(Hecke.deligneBoundHolds(BigInt(24), 2, 12)) }
  test("qseries::test_q_integer_at_1") {
    assertEquals(QSeries.qInteger(5, Rational(1)), Rational(5))
  }
  test("qseries::test_q_pochhammer_n0") {
    assertEquals(QSeries.qPochhammer(Rational(1), Rational(1, 2), 0), Rational(1))
  }
  test("qseries::test_rogers_ramanujan_small_q") {
    assert(QSeries.rogersRamanujanCheck(Rational(1, 10), 20))
  }
  test("true_entropy::test_uniform_entropy") {
    val h = TrueEntropy.shannonEntropyExact(Seq[BigInt](1, 1), 256)
    assert((h - Rational(1)).abs < Rational(1, BigInt(10).pow(10)))
  }
  test("true_entropy::test_certain_entropy") {
    val h = TrueEntropy.shannonEntropyExact(Seq[BigInt](1, 0), 256)
    assert(h.abs < Rational(1, BigInt(10).pow(10)))
  }
  test("true_entropy::test_interval_contains_point") {
    val counts = Seq[BigInt](3, 1, 2, 4)
    val hPoint = TrueEntropy.shannonEntropyExact(counts, 256)
    val (hLo, hHi) = TrueEntropy.shannonEntropyInterval(counts, 256)
    assert(hLo <= hPoint)
    assert(hPoint <= hHi)
  }
  test("true_entropy::test_symbolic_terms_count") {
    assertEquals(TrueEntropy.shannonEntropySymbolic(Seq[BigInt](1, 2, 3)).length, 4)
  }
  test("factor_synthesis.pl::hecke_synthesis") {
    assertEquals(FactorSynthesis.synthesizeFactor(Invariant.HeckeCorr(11, 2)).map(_.ast), Some(Ast("hecke", 11, 2)))
  }
  test("factor_synthesis.pl::partition_synthesis") {
    assertEquals(FactorSynthesis.synthesizeFactor(Invariant.PartitionVol(20)).map(_.ast), Some(Ast("partition", 20, 0)))
  }
  test("Validation.lean::phi_approx_property") { assert(Validation.phi > Rational(1)) }
}
