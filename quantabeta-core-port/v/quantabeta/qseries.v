// Port of crates/ramanujan-ops/src/qseries.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// q-Series and Rogers-Ramanujan identities. Exact Rational.
module quantabeta

// [n]_q = (q^n - q^(-n)) / (q - q^(-1))
pub fn q_integer(n u32, q Rational) Rational {
	if q == rone() {
		return rat_int(bi(n))
	}
	q_n := q_power(q, i64(n))
	q_neg := q_power(q, -i64(n))
	num := q_n - q_neg
	den := q - q_power(q, -1)
	if den == rzero() {
		return rat_int(bi(n))
	}
	return num / den
}

// q^n by repeated multiplication / division
pub fn q_power(q Rational, n i64) Rational {
	if n == 0 {
		return rone()
	}
	mut r := rone()
	if n > 0 {
		for _ in 0 .. n {
			r = r * q
		}
	} else {
		for _ in 0 .. -n {
			r = r / q
		}
	}
	return r
}

// (a; q)_n = prod_{k=0}^{n-1} (1 - a*q^k)
pub fn q_pochhammer(a Rational, q Rational, n u32) Rational {
	mut result := rone()
	for k in 0 .. n {
		result = result * (rone() - a * q_power(q, i64(k)))
	}
	return result
}

// Rogers-Ramanujan first identity check up to order prec
pub fn rogers_ramanujan_check(q Rational, prec u32) bool {
	mut lhs := rzero()
	mut n := u32(0)
	for n * n < prec {
		q_n2 := q_power(q, i64(n * n))
		poch := q_pochhammer(q, q, n)
		if poch != rzero() {
			lhs = lhs + q_n2 / poch
		}
		n++
	}
	mut rhs := rone()
	mut k := u32(0)
	for 5 * k + 4 < prec {
		q1 := rone() - q_power(q, i64(5 * k + 1))
		q4 := rone() - q_power(q, i64(5 * k + 4))
		if q1 != rzero() && q4 != rzero() {
			rhs = rhs / (q1 * q4)
		}
		k++
	}
	return (lhs - rhs).abs() < ri(1, 1000000)
}
