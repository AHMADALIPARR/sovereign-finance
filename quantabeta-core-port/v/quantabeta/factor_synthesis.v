// Port of logic/factor_synthesis.pl
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// term_hash/2 is SWI-Prolog's internal term hash, so bifrost_manifest takes the hash.
module quantabeta

pub enum InvariantKind {
	hecke_corr
	partition_vol
	ramanujan_congruence
}

pub struct SynthInvariant {
pub:
	kind InvariantKind
	a    i64
	b    i64
}

pub struct SynthAst {
pub:
	kind string
	a    i64
	b    i64
}

pub struct SynthFactor {
pub:
	ast       SynthAst
	rust_code string
	invariant SynthInvariant
}

pub fn invariant_to_ast(i SynthInvariant) SynthAst {
	return match i.kind {
		.hecke_corr { SynthAst{'hecke', i.a, i.b} }
		.partition_vol { SynthAst{'partition', i.a, 0} }
		.ramanujan_congruence { SynthAst{'congruence', i.a, i.b} }
	}
}

// rust_feature//1, generation direction
pub fn rust_feature(ast SynthAst) ?string {
	match ast.kind {
		'hecke' {
			return 'pub fn factor_hecke_${ast.a}(series: &[Rational]) -> Rational {\n' +
				'    hecke_cross_correlation(series, series, ${ast.a})\n' + '}\n'
		}
		'partition' {
			return 'pub fn factor_partition_vol_${ast.a}(returns: &[Rational]) -> Vec<Rational> {\n' +
				'    compute_partition_volatility(returns, ${ast.a})\n' + '}\n'
		}
		'congruence' {
			m := ast.a
			r := ast.b
			return '// Ramanujan congruence: p(${m}k+${r}) ≡ 0 mod ${m}\n' +
				'pub fn factor_ramanujan_congruence(n: u64) -> bool {\n' +
				'    let p = partition_numbers(n as usize);\n' +
				'    let target = (n % ${m} == ${r}) as u64;\n' +
				'    (p[n as usize].clone() % Integer::from(${m})).is_zero() || target == 0\n' + '}\n'
		}
		else {
			return none
		}
	}
}

pub fn synthesize_factor(i SynthInvariant) ?SynthFactor {
	a := invariant_to_ast(i)
	code := rust_feature(a)?
	return SynthFactor{a, code, i}
}

pub fn show_synth_invariant(i SynthInvariant) string {
	return match i.kind {
		.hecke_corr { 'hecke_corr(${i.a},${i.b})' }
		.partition_vol { 'partition_vol(${i.a})' }
		.ramanujan_congruence { 'ramanujan_congruence(${i.a},${i.b})' }
	}
}

// bifrost_manifest/2 with the hash supplied by the caller; atom_length counts characters
pub fn bifrost_manifest(f SynthFactor, hash string) string {
	return '{"factor_id":"QB-${hash}","invariant":"${show_synth_invariant(f.invariant)}","code_hash":"${hash}","code_len":${f.rust_code.runes().len}}'
}
