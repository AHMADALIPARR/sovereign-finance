// Port of lean/Quantabeta/Validation.lean (computable parts; propositions are in ../coq)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
module quantabeta

import math.big

// A compiled factor signal: rational value bounded in [-1, 1]
pub struct LeanFactor {
pub:
	signal Rational
}

pub fn make_lean_factor(s Rational) ?LeanFactor {
	if !(s < ri(-1, 1)) && !(rone() < s) {
		return LeanFactor{s}
	}
	return none
}

// Market tick: rational price, positive
pub struct LeanTick {
pub:
	price Rational
}

pub fn make_lean_tick(p Rational) ?LeanTick {
	if rzero() < p {
		return LeanTick{p}
	}
	return none
}

// Entropy-bounded noise: perturbation magnitude bounded by epsilon
pub struct EntropyBoundedNoise {
pub:
	epsilon Rational
}

pub fn make_noise(e Rational) ?EntropyBoundedNoise {
	if rzero() < e {
		return EntropyBoundedNoise{e}
	}
	return none
}

// zipWith over ticks and (ticks.tail ++ [price 0]), summed with foldl
pub fn lean_pnl(f LeanFactor, ticks []LeanTick) Rational {
	prices := ticks.map(it.price)
	mut shifted := if prices.len > 0 { prices[1..].clone() } else { []Rational{} }
	shifted << rzero()
	mut acc := rzero()
	for i in 0 .. prices.len {
		acc = acc + f.signal * (shifted[i] - prices[i])
	}
	return acc
}

// 1 + 1618033988749895/10^15
pub fn phi() Rational {
	return rone() + rat(big.integer_from_i64(1618033988749895), big.integer_from_i64(1000000000000000))
}
