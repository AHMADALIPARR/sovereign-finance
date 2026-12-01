// Port of haskell/src/Verified/Entropy.hs (as fixed in Entropy_checked.hs)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
module quantabeta

import math.big

pub struct HsSymLog2 {
pub:
	coeff Rational
	base  big.Integer
}

pub struct SymbolicEntropy {
pub:
	terms []HsSymLog2
}

fn ln2_lo() Rational {
	return ri(6931471805599453, 10000000000000000)
}

fn ln2_hi() Rational {
	return ri(6931471805599454, 10000000000000000)
}

// exact symbolic entropy from integer counts
pub fn hs_entropy(counts []big.Integer) SymbolicEntropy {
	cs := counts.filter(it.signum > 0)
	mut n := bi(0)
	for c in cs {
		n = n + c
	}
	mut terms := [HsSymLog2{rat(bi(1), n), n}]
	for c in cs {
		terms << HsSymLog2{rat(c, n).neg(), c}
	}
	return SymbolicEntropy{terms}
}

pub fn ln_rational(n big.Integer, prec int) (Rational, Rational) {
	if n == bi(1) {
		return rzero(), rzero()
	}
	if n == bi(2) {
		return ln2_lo(), ln2_hi()
	}
	if !n.is_odd() {
		l, h := ln_rational(n / bi(2), prec)
		l2, h2 := ln_rational(bi(2), prec)
		return l + l2, h + h2
	}
	l, h := ln_rational(n - bi(1), prec)
	two_n := bi(2) * n
	delta_lo := rat(bi(2), two_n - bi(1) + bi(1))
	delta_hi := rat(bi(2), two_n - bi(1) - bi(0))
	return l + delta_lo, h + delta_hi
}

pub fn log2_interval(n big.Integer, prec int) (Rational, Rational) {
	if n.signum <= 0 {
		panic('log2Interval: non-positive argument')
	}
	if n == bi(1) {
		return rzero(), rzero()
	}
	l, h := ln_rational(n, prec)
	return l / ln2_hi(), h / ln2_lo()
}

pub fn serialize_entropy(e SymbolicEntropy) string {
	scale := bi(10).pow(15)
	parts := e.terms.map('(' + (it.coeff * rat_int(scale)).floor().str() + '/' + scale.str() +
		')*log2(' + it.base.str() + ')')
	return 'H = ' + parts.join(' ')
}

// Euler pentagonal partition numbers, the list-comprehension form of the source
pub fn hs_partition_numbers(n int) []big.Integer {
	mut ps := []big.Integer{len: n + 1, init: bi(0)}
	ps[0] = bi(1)
	for i in 1 .. n + 1 {
		mut s := bi(0)
		for k in 1 .. i + 1 {
			g := fdiv(i64(k) * (3 * i64(k) - 1), 2)
			if g <= i {
				j := i64(i) - g
				v := if j < 0 { bi(0) } else { ps[int(j)] }
				s = s + (if k % 2 != 0 { bi(1) } else { bi(-1) }) * v
			}
		}
		for k in 1 .. i + 1 {
			g := fdiv(-i64(k) * (-3 * i64(k) - 1), 2)
			if g <= i {
				j := i64(i) - g
				v := if j < 0 { bi(0) } else { ps[int(j)] }
				s = s + (if k % 2 != 0 { bi(1) } else { bi(-1) }) * v
			}
		}
		ps[i] = s
	}
	return ps
}

pub fn partition_entropy(n int) SymbolicEntropy {
	return hs_entropy(hs_partition_numbers(n))
}
