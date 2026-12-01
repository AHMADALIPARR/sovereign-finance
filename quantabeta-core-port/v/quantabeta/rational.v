// Exact rationals over math.big (stand-in for rug::Rational / Haskell Rational).
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
module quantabeta

import math.big

pub struct Rational {
pub:
	num big.Integer
	den big.Integer
}

pub fn bi(i i64) big.Integer {
	return big.integer_from_i64(i)
}

pub fn rat(n big.Integer, d big.Integer) Rational {
	if d.signum == 0 {
		panic('division by zero')
	}
	g := n.abs().gcd(d.abs())
	mut nn := n / g
	mut dd := d / g
	if dd.signum < 0 {
		nn = nn.neg()
		dd = dd.neg()
	}
	return Rational{nn, dd}
}

pub fn rat_int(n big.Integer) Rational {
	return Rational{n, bi(1)}
}

pub fn ri(n i64, d i64) Rational {
	return rat(bi(n), bi(d))
}

pub fn rzero() Rational {
	return rat_int(bi(0))
}

pub fn rone() Rational {
	return rat_int(bi(1))
}

pub fn (a Rational) + (b Rational) Rational {
	return rat(a.num * b.den + b.num * a.den, a.den * b.den)
}

pub fn (a Rational) - (b Rational) Rational {
	return rat(a.num * b.den - b.num * a.den, a.den * b.den)
}

pub fn (a Rational) * (b Rational) Rational {
	return rat(a.num * b.num, a.den * b.den)
}

pub fn (a Rational) / (b Rational) Rational {
	if b.num.signum == 0 {
		panic('division by zero')
	}
	return rat(a.num * b.den, a.den * b.num)
}

pub fn (a Rational) == (b Rational) bool {
	return a.num == b.num && a.den == b.den
}

pub fn (a Rational) < (b Rational) bool {
	return a.num * b.den < b.num * a.den
}

pub fn (a Rational) neg() Rational {
	return Rational{a.num.neg(), a.den}
}

pub fn (a Rational) abs() Rational {
	return Rational{a.num.abs(), a.den}
}

pub fn (a Rational) sign() int {
	return a.num.signum
}

pub fn (a Rational) is_zero() bool {
	return a.num.signum == 0
}

// floor of a rational
pub fn (a Rational) floor() big.Integer {
	q, r := a.num.div_mod(a.den)
	if r.signum < 0 {
		return q - bi(1)
	}
	return q
}

// rug::Rational Display: "num" when den == 1, else "num/den"
pub fn (a Rational) str() string {
	if a.den == bi(1) {
		return a.num.str()
	}
	return '${a.num.str()}/${a.den.str()}'
}

pub fn rsum(xs []Rational) Rational {
	mut acc := rzero()
	for x in xs {
		acc = acc + x
	}
	return acc
}
