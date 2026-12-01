// Port of haskell/src/Quantabeta/InvariantSearch.hs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Layer 2: Arithmetic Invariant Search. Haskell Int is 64-bit, so i64 here.
module quantabeta

import math

pub struct InvHeckeCorr {
pub:
	level  i64
	weight i64
}

pub struct InvPartitionVol {
pub:
	window i64
}

pub struct InvRamanujanCong {
pub:
	modulus i64
	residue i64
}

pub struct InvCompose {
pub:
	a InvariantExpr
	b InvariantExpr
}

pub type InvariantExpr = InvCompose | InvHeckeCorr | InvPartitionVol | InvRamanujanCong

fn fdiv(a i64, b i64) i64 {
	q := a / b
	if a % b != 0 && ((a < 0) != (b < 0)) {
		return q - 1
	}
	return q
}

fn fmod(a i64, b i64) i64 {
	return a - b * fdiv(a, b)
}

pub fn well_typed(e InvariantExpr) bool {
	return match e {
		InvHeckeCorr { e.level > 0 && e.weight > 0 && fmod(e.weight, 2) == 0 }
		InvPartitionVol { e.window > 0 && e.window <= 252 }
		InvRamanujanCong { e.modulus in [i64(5), 7, 11, 13] && e.residue < e.modulus }
		InvCompose { well_typed(e.a) && well_typed(e.b) }
	}
}

// Ramanujan partition congruences over a list of p-values
pub fn ramanujan_congruence(m i64, r i64, p_values []i64) bool {
	upper := fdiv(i64(p_values.len) - r - 1, m)
	mut k := i64(0)
	for k <= upper {
		idx := m * k + r
		if idx < 0 || idx >= p_values.len {
			panic('Prelude.!!: index out of range')
		}
		if fmod(p_values[int(idx)], m) != 0 {
			return false
		}
		k++
	}
	return true
}

// |a_p| <= 2 * p^((k-1)/2)
pub fn deligne_bound(p i64, k i64, a_p Rational) bool {
	e := fdiv(k - 1, 2)
	if e < 0 {
		panic('Negative exponent')
	}
	bound := rat_int(bi(2) * bi(p).pow(u32(e)))
	return !(bound < a_p.abs())
}

// IC > 0, with the Double sqrt / division used by the source
pub fn ic_positive(signals []Rational, returns []Rational) bool {
	n := rat_int(bi(signals.len))
	mean_s := rsum(signals) / n
	mean_r := rsum(returns) / n
	mut num := rzero()
	pairs := if signals.len < returns.len { signals.len } else { returns.len }
	for i in 0 .. pairs {
		num = num + (signals[i] - mean_s) * (returns[i] - mean_r)
	}
	mut ss := rzero()
	for s in signals {
		ss = ss + (s - mean_s) * (s - mean_s)
	}
	mut sr := rzero()
	for r in returns {
		sr = sr + (r - mean_r) * (r - mean_r)
	}
	den_s := math.sqrt(rational_to_f64(ss / n))
	den_r := math.sqrt(rational_to_f64(sr / n))
	ic := if den_s * den_r == 0 { 0.0 } else { rational_to_f64(num) / (den_s * den_r) }
	return ic > 0
}

pub fn candidate_invariants() []InvariantExpr {
	mut out := []InvariantExpr{}
	for l in [i64(2), 3, 5, 7, 11, 13, 17, 19] {
		for w in [i64(2), 4, 6, 8] {
			out << InvHeckeCorr{l, w}
		}
	}
	for w in [i64(5), 10, 20, 63, 126, 252] {
		out << InvPartitionVol{w}
	}
	for m in [i64(5), 7, 11] {
		out << InvRamanujanCong{m, m - 1}
	}
	return out
}

pub fn inv_equal(a InvariantExpr, b InvariantExpr) bool {
	return show_invariant_expr(a) == show_invariant_expr(b)
}

pub fn search_invariants(features []InvariantExpr) []InvariantExpr {
	mut seen := []InvariantExpr{}
	mut all := features.clone()
	all << candidate_invariants()
	for x in all {
		if !seen.any(inv_equal(it, x)) {
			seen << x
		}
	}
	return seen.filter(well_typed(it))
}

pub fn score_invariant(e InvariantExpr) i64 {
	return match e {
		InvHeckeCorr { e.level + e.weight }
		InvPartitionVol { e.window }
		InvRamanujanCong { e.modulus }
		InvCompose { score_invariant(e.a) + score_invariant(e.b) + 1 }
	}
}

// stable sort by score (insertion sort keeps equal elements in order)
pub fn rank_invariants(xs []InvariantExpr) []InvariantExpr {
	mut out := []InvariantExpr{}
	for x in xs {
		s := score_invariant(x)
		mut pos := out.len
		for pos > 0 && score_invariant(out[pos - 1]) > s {
			pos--
		}
		out.insert(pos, x)
	}
	return out
}

// Haskell derived Show (showsPrec)
pub fn shows_prec(d int, e InvariantExpr) string {
	s := match e {
		InvHeckeCorr { 'HeckeCorr {level = ${e.level}, weight = ${e.weight}}' }
		InvPartitionVol { 'PartitionVol {window = ${e.window}}' }
		InvRamanujanCong { 'RamanujanCong {modulus = ${e.modulus}, residue = ${e.residue}}' }
		InvCompose { 'Compose ${shows_prec(11, e.a)} ${shows_prec(11, e.b)}' }
	}
	return if d >= 11 { '(${s})' } else { s }
}

pub fn show_invariant_expr(e InvariantExpr) string {
	return shows_prec(0, e)
}

pub fn invariant_type(e InvariantExpr) string {
	return match e {
		InvHeckeCorr { 'hecke-eigenvalue-correlation' }
		InvPartitionVol { 'ramanujan-partition-volatility' }
		InvRamanujanCong { 'ramanujan-congruence' }
		InvCompose { 'composed' }
	}
}

pub fn to_sgml_claim(inv InvariantExpr) string {
	lines := ['<claim>', '  <source>' + show_invariant_expr(inv) + '</source>',
		'  <invariant_type>' + invariant_type(inv) + '</invariant_type>',
		'  <actor>quantabeta-invariant-search</actor>', '</claim>']
	return lines.map(it + '\n').join('')
}
