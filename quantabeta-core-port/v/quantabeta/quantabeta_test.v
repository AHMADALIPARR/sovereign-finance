// Ports of the #[cfg(test)] modules in crates/*, the plunit tests in
// logic/factor_synthesis.pl, and theorem phi_approx_property in
// lean/Quantabeta/Validation.lean.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
module quantabeta

import math.big

fn test_features_partition_numbers_known_values() {
	p := partition_numbers(10)
	assert p[0] == bi(1)
	assert p[1] == bi(1)
	assert p[2] == bi(2)
	assert p[3] == bi(3)
	assert p[4] == bi(5)
	assert p[5] == bi(7)
	assert p[10] == bi(42)
}

fn test_features_partition_volatility_deterministic() {
	r1 := [ri(1, 100), ri(2, 100), ri(3, 100), ri(4, 100)]
	v1 := compute_partition_volatility(r1, 3)
	v2 := compute_partition_volatility(r1, 3)
	assert v1.len == v2.len
	for i in 0 .. v1.len {
		assert v1[i] == v2[i]
	}
}

fn test_backtest_deterministic() {
	mut ticks := []Tick{}
	for i in 0 .. 5 {
		ticks << Tick{bi(100 + i), bi(1000), u64(i)}
	}
	signals := [i8(1), 1, -1, 0, 1]
	mut bt1 := new_backtest(1)
	mut bt2 := new_backtest(1)
	r1 := bt1.run(ticks, signals)
	r2 := bt2.run(ticks, signals)
	assert r1.pnl == r2.pnl
	assert r1.audit_hash == r2.audit_hash
}

fn test_worm_chain_integrity() {
	mut ledger := new_factor_ledger()
	ledger.append(new_factor_artifact('QB-HECKE-VOL-0001', 'Hecke_T11_Weight2', '0xproof1',
		'0xcode1', '1.82', '1.91', '4523000', '0xentropy1', 'Ahmad_Ali_Parr', none))
	ledger.append(new_factor_artifact('QB-PARTITION-VOL-0002', 'Ramanujan_p5k4_Congruence',
		'0xproof2', '0xcode2', '1.65', '1.73', '3100000', '0xentropy2', 'Ahmad_Ali_Parr', none))
	assert ledger.verify_chain()
	assert ledger.len() == 2
}

fn test_partition_oeis_a000041() {
	p := partition_numbers(20)
	expected := [1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42, 56, 77, 101, 135, 176, 231, 297, 385, 490, 627]
	assert p.len == expected.len
	for i, e in expected {
		assert p[i] == bi(e), 'p(${i}) mismatch'
	}
}

fn test_partition_ramanujan_congruence_5() {
	assert verify_ramanujan_congruence_5(10)
}

fn test_partition_ramanujan_congruence_7() {
	assert verify_ramanujan_congruence_7(5)
}

fn test_hecke_t2_identity() {
	mut coeffs := []big.Integer{}
	for i in 0 .. 10 {
		coeffs << bi(i)
	}
	f := ModularForm{1, 12, coeffs}
	t1 := HeckeOperator{1, 12}
	result := t1.apply(f, 10)
	for i in 0 .. 10 {
		assert result.coeffs[i] == coeffs[i]
	}
}

fn test_hecke_deligne_bound() {
	assert deligne_bound_holds(bi(24), 2, 12)
}

fn test_qseries_q_integer_at_1() {
	assert q_integer(5, rone()) == ri(5, 1)
}

fn test_qseries_q_pochhammer_n0() {
	assert q_pochhammer(rone(), ri(1, 2), 0) == rone()
}

fn test_qseries_rogers_ramanujan_small_q() {
	assert rogers_ramanujan_check(ri(1, 10), 20)
}

fn test_true_entropy_uniform_entropy() {
	h := shannon_entropy_exact([bi(1), bi(1)], 256)
	assert (h - rone()).abs() < rat(bi(1), bi(10).pow(10))
}

fn test_true_entropy_certain_entropy() {
	h := shannon_entropy_exact([bi(1), bi(0)], 256)
	assert h.abs() < rat(bi(1), bi(10).pow(10))
}

fn test_true_entropy_interval_contains_point() {
	counts := [bi(3), bi(1), bi(2), bi(4)]
	h_point := shannon_entropy_exact(counts, 256)
	h_lo, h_hi := shannon_entropy_interval(counts, 256)
	assert !(h_point < h_lo)
	assert !(h_hi < h_point)
}

fn test_true_entropy_symbolic_terms_count() {
	assert shannon_entropy_symbolic([bi(1), bi(2), bi(3)]).len == 4
}

fn test_factor_synthesis_hecke_synthesis() {
	f := synthesize_factor(SynthInvariant{.hecke_corr, 11, 2}) or { panic('no factor') }
	assert f.ast == SynthAst{'hecke', 11, 2}
}

fn test_factor_synthesis_partition_synthesis() {
	f := synthesize_factor(SynthInvariant{.partition_vol, 20, 0}) or { panic('no factor') }
	assert f.ast == SynthAst{'partition', 20, 0}
}

fn test_validation_phi_approx_property() {
	assert rone() < phi()
}
