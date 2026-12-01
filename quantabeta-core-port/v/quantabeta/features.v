// Port of crates/quantabeta-core/src/features.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Layer 1: Symbolic Feature Algebra. All arithmetic is exact rational.
module quantabeta

import math.big

pub struct LogReturn {}

pub struct PartitionVol {
pub:
	window int
}

pub struct HeckeCorr {
pub:
	level u32
}

pub struct Compose {
pub:
	a FeatureExpr
	b FeatureExpr
}

// AST node for symbolic feature expressions
pub type FeatureExpr = Compose | HeckeCorr | LogReturn | PartitionVol

pub struct FeatureMeta {
pub:
	arity            int
	complexity       u32
	algebraic_degree u32
}

pub struct SymbolicFeature {
pub:
	expr     FeatureExpr
	metadata FeatureMeta
}

// p(0)..p(n) by Euler's pentagonal recurrence, exact integers
pub fn partition_numbers(n int) []big.Integer {
	mut p := []big.Integer{len: n + 1, init: bi(0)}
	p[0] = bi(1)
	for i in 1 .. n + 1 {
		mut sum := bi(0)
		mut k := i64(1)
		for {
			g_pos := (k * (3 * k - 1)) / 2
			g_neg := (k * (3 * k + 1)) / 2
			if g_pos > i64(i) {
				break
			}
			sign := if k % 2 == 1 { bi(1) } else { bi(-1) }
			sum = sum + sign * p[i - int(g_pos)]
			if g_neg <= i64(i) {
				sum = sum + sign * p[i - int(g_neg)]
			}
			k++
		}
		p[i] = sum
	}
	return p
}

// Ramanujan partition volatility per sliding window, exact Rational
pub fn compute_partition_volatility(returns []Rational, window int) []Rational {
	if returns.len < window {
		return []Rational{}
	}
	if window == 0 {
		panic('window size must be non-zero')
	}
	cache := partition_numbers(window + 10)
	mut out := []Rational{}
	for s in 0 .. returns.len - window + 1 {
		mut freq := map[int]int{}
		for j in s .. s + window {
			scaled := returns[j] * rat_int(bi(10000))
			n := scaled.num.abs()
			b := (n % bi(window)).int()
			freq[b] = freq[b] + 1
		}
		p_total := cache[window]
		if p_total.signum == 0 {
			out << rzero()
			continue
		}
		mut entropy := rzero()
		for _, f in freq {
			entropy = entropy + rat(cache[if f < window { f } else { window }], p_total)
		}
		out << entropy
	}
	return out
}

// <T_n(a), b> / len as exact Rational
pub fn hecke_cross_correlation(series_a []Rational, series_b []Rational, level u32) Rational {
	n := int(level)
	len := if series_a.len < series_b.len { series_a.len } else { series_b.len }
	if len < n {
		return rzero()
	}
	mut dot := rzero()
	for m in 0 .. len {
		nm := m * n
		a := if nm < len { series_a[nm] } else { rzero() }
		dot = dot + a * series_b[m]
	}
	return dot / rat_int(bi(len))
}
