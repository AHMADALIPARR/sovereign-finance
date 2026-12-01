// Port of crates/ramanujan-ops/src/hecke.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Hecke operators T_n on q-expansions. Exact integer coefficients.
module quantabeta

import math.big

pub struct ModularForm {
pub:
	level  u32
	weight u32
	coeffs []big.Integer
}

pub fn (f ModularForm) prec() int {
	return f.coeffs.len
}

pub struct HeckeOperator {
pub:
	index  u64
	weight u32
}

// T_n(f) has a_m = sum_{d | gcd(n,m)} d^(k-1) * a_{nm/d^2}
pub fn (op HeckeOperator) apply(f ModularForm, prec int) ModularForm {
	n := op.index
	k := op.weight
	if k == 0 {
		panic('attempt to subtract with overflow')
	}
	mut result := []big.Integer{len: prec, init: bi(0)}
	for m in 0 .. prec {
		g := hecke_gcd(n, u64(m))
		mut coeff := bi(0)
		for d in hecke_divisors(g) {
			idx := n * u64(m) / (d * d)
			if idx < u64(f.prec()) {
				coeff = coeff + big.integer_from_u64(d).pow(k - 1) * f.coeffs[int(idx)]
			}
		}
		result[m] = coeff
	}
	return ModularForm{f.level, f.weight, result}
}

// Deligne bound check: |a_p| <= 2 * p^((k-1)/2)
pub fn deligne_bound_holds(a_p big.Integer, p u64, k u32) bool {
	if k == 0 {
		panic('attempt to subtract with overflow')
	}
	exp := (k - 1) / 2
	bound := bi(2) * big.integer_from_u64(p).pow(exp)
	return !(bound < a_p.abs())
}

fn hecke_gcd(a u64, b u64) u64 {
	return if b == 0 { a } else { hecke_gcd(b, a % b) }
}

fn hecke_divisors(n u64) []u64 {
	mut divs := []u64{}
	mut i := u64(1)
	for i * i <= n {
		if n % i == 0 {
			divs << i
			if i != n / i {
				divs << n / i
			}
		}
		i++
	}
	return divs
}
