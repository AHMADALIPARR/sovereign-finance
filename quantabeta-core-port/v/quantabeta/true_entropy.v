// Port of crates/true-entropy/src/lib.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// H(P) = log2(N) - (1/N) * sum(c_i * log2(c_i)) at prec_bits with MPFR-style rounding.
module quantabeta

import math.big

fn positives(counts []big.Integer) ([]big.Integer, big.Integer) {
	mut ts := []big.Integer{}
	mut total := bi(0)
	for c in counts {
		if c.signum > 0 {
			ts << c
			total = total + c
		}
	}
	return ts, total
}

// point estimate, round-to-nearest throughout
pub fn shannon_entropy_exact(counts []big.Integer, p int) Rational {
	terms, total := positives(counts)
	if terms.len == 0 || total.signum == 0 {
		return rzero()
	}
	mut sum_c_log_c := rzero()
	for c in terms {
		fc := mpfr_of_integer(p, c)
		log_c := mpfr_log2(p, .nearest, fc)
		sum_c_log_c = mpfr_add(p, sum_c_log_c, mpfr_mul(p, fc, log_c))
	}
	f_total := mpfr_of_integer(p, total)
	n_log_n := mpfr_mul(p, mpfr_log2(p, .nearest, f_total), f_total)
	return mpfr_div(p, mpfr_sub(p, n_log_n, sum_c_log_c), f_total)
}

fn sum_with(terms []big.Integer, p int, mode Round) Rational {
	mut acc := rzero()
	for c in terms {
		fc := mpfr_of_integer(p, c)
		acc = mpfr_add(p, acc, mpfr_mul(p, fc, mpfr_log2(p, mode, fc)))
	}
	return acc
}

// [L, U]: log2 rounded Up / Down as in the source; other operations nearest
pub fn shannon_entropy_interval(counts []big.Integer, p int) (Rational, Rational) {
	terms, total := positives(counts)
	if terms.len == 0 {
		return rzero(), rzero()
	}
	f_total := mpfr_of_integer(p, total)
	sum_hi := sum_with(terms, p, .up)
	n_log_n_lo := mpfr_mul(p, mpfr_log2(p, .down, f_total), f_total)
	h_lo := mpfr_div(p, mpfr_sub(p, n_log_n_lo, sum_hi), f_total)
	sum_lo := sum_with(terms, p, .down)
	n_log_n_hi := mpfr_mul(p, mpfr_log2(p, .up, f_total), f_total)
	h_hi := mpfr_div(p, mpfr_sub(p, n_log_n_hi, sum_lo), f_total)
	return h_lo, h_hi
}

// symbolic representation: coeff * log2(base)
pub struct SymLog2 {
pub:
	coeff Rational
	base  big.Integer
}

// H = log2(N) + sum(-c_i/N * log2(c_i)); no evaluation, no rounding
pub fn shannon_entropy_symbolic(counts []big.Integer) []SymLog2 {
	terms, total := positives(counts)
	if terms.len == 0 {
		return []SymLog2{}
	}
	mut out := [SymLog2{rat(bi(1), total), total}]
	for c in terms {
		out << SymLog2{rat(c.neg(), total), c}
	}
	return out
}
