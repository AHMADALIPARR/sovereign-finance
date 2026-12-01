// MPFR-style binary floating point for the port of crates/true-entropy (rug::Float).
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Values are exact Rationals representable in p significand bits; each operation is
// computed exactly then rounded once. log2 is correctly rounded (Ziv loop over
// rigorous fixed-point bounds).
module quantabeta

import math
import math.big

pub enum Round {
	nearest
	up
	down
}

fn pow2i(e int) big.Integer {
	return bi(1).left_shift(u32(e))
}

fn pow2(e int) Rational {
	if e >= 0 {
		return rat_int(pow2i(e))
	}
	return rat(bi(1), pow2i(-e))
}

fn floor_log2(a Rational) int {
	e0 := a.num.bit_len() - a.den.bit_len()
	if !(a < pow2(e0)) {
		return e0
	}
	return e0 - 1
}

pub fn round_to(p int, mode Round, x Rational) Rational {
	if x.is_zero() {
		return rzero()
	}
	s := x.sign()
	a := x.abs()
	k := p - 1 - floor_log2(a)
	scaled := a * pow2(k)
	den := scaled.den
	q, r := scaled.num.div_mod(den)
	r2 := r * bi(2)
	mut q2 := q
	match mode {
		.nearest {
			if den < r2 || (r2 == den && q.is_odd()) {
				q2 = q + bi(1)
			}
		}
		.up {
			if r.signum > 0 && s > 0 {
				q2 = q + bi(1)
			}
		}
		.down {
			if r.signum > 0 && s < 0 {
				q2 = q + bi(1)
			}
		}
	}
	v := rat_int(q2) / pow2(k)
	return if s < 0 { v.neg() } else { v }
}

pub fn mpfr_of_integer(p int, c big.Integer) Rational {
	return round_to(p, .nearest, rat_int(c))
}

pub fn mpfr_add(p int, a Rational, b Rational) Rational {
	return round_to(p, .nearest, a + b)
}

pub fn mpfr_sub(p int, a Rational, b Rational) Rational {
	return round_to(p, .nearest, a - b)
}

pub fn mpfr_mul(p int, a Rational, b Rational) Rational {
	return round_to(p, .nearest, a * b)
}

pub fn mpfr_div(p int, a Rational, b Rational) Rational {
	return round_to(p, .nearest, a / b)
}

fn ceil_shift(v big.Integer, s int) big.Integer {
	q := v.right_shift(u32(s))
	if q.left_shift(u32(s)) == v {
		return q
	}
	return q + bi(1)
}

fn log2_bits(x0 big.Integer, b int, f int, up bool) big.Integer {
	two := pow2i(f + 1)
	mut x := x0
	mut acc := bi(0)
	for _ in 0 .. b {
		sq := x * x
		y := if up { ceil_shift(sq, f) } else { sq.right_shift(u32(f)) }
		if !(y < two) {
			x = if up { ceil_shift(y, 1) } else { y.right_shift(1) }
			acc = acc * bi(2) + bi(1)
		} else {
			x = y
			acc = acc * bi(2)
		}
	}
	return acc
}

// lo <= log2 c <= hi for integer c >= 1, with b fractional bits
pub fn log2_bounds(c big.Integer, b int) (Rational, Rational) {
	if c < bi(1) {
		panic('log2_bounds: c < 1')
	}
	e := c.bit_len() - 1
	if c == pow2i(e) {
		return rat_int(bi(e)), rat_int(bi(e))
	}
	f := b + 32
	lo := log2_bits(c.left_shift(u32(f)).right_shift(u32(e)), b, f, false)
	hi := log2_bits(ceil_shift(c.left_shift(u32(f)), e), b, f, true)
	scale := pow2i(b)
	return rat_int(bi(e)) + rat(lo, scale), rat_int(bi(e)) + rat(hi + bi(1), scale)
}

// correctly rounded log2 of a positive integer value
pub fn mpfr_log2(p int, mode Round, x Rational) Rational {
	if x.den != bi(1) || x.num.signum <= 0 {
		panic('log2: only positive integers are needed here')
	}
	mut b := p + 16
	for {
		lo, hi := log2_bounds(x.num, b)
		rl := round_to(p, mode, lo)
		rh := round_to(p, mode, hi)
		if rl == rh {
			return rl
		}
		b *= 2
	}
	return rzero()
}

// Rational -> f64, round to nearest (53 bits), normal range
pub fn rational_to_f64(x Rational) f64 {
	if x.is_zero() {
		return 0.0
	}
	r := round_to(53, .nearest, x)
	k := r.den.bit_len() - 1
	return math.ldexp(r.num.str().f64(), -k)
}
