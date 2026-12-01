// Port of logic/entropy.pl
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// bifrost_call(rust_entropy, ...) is served by the true-entropy port at 256 bits.
// ledge_audit/2 is not defined in the source repository; no audit record is written.
module quantabeta

import math.big

pub struct BridgeEntropy {
pub:
	entropy Rational
	lo      Rational
	hi      Rational
}

// entropy(+Counts, -Entropy, -[Lo, Hi]); none when the guards fail
pub fn bridge_entropy(counts []big.Integer) ?BridgeEntropy {
	mut total := bi(0)
	for c in counts {
		if c.signum < 0 {
			return none
		}
		total = total + c
	}
	if total.signum <= 0 {
		return none
	}
	lo, hi := shannon_entropy_interval(counts, 256)
	return BridgeEntropy{shannon_entropy_exact(counts, 256), lo, hi}
}

pub struct TermCN {
pub:
	c big.Integer
	n big.Integer
}

// entropy_symbolic(+Counts, -Terms): term(C, N) for every positive C
pub fn bridge_entropy_symbolic(counts []big.Integer) ?[]TermCN {
	mut n := bi(0)
	for c in counts {
		n = n + c
	}
	if n.signum <= 0 {
		return none
	}
	return counts.filter(it.signum > 0).map(TermCN{it, n})
}

pub fn entropy_coherent(counts []big.Integer, max_entropy Rational) bool {
	e := bridge_entropy(counts) or { return false }
	return e.entropy < max_entropy
}

// partition_term(+I, +Ps, -PI) with Ps newest-first, as passed by partition_fill/4
pub fn pl_partition_term(i int, ps []big.Integer) big.Integer {
	if i == 0 {
		return bi(1)
	}
	mut s := bi(0)
	for neg in [false, true] {
		for k in 1 .. i + 1 {
			pg := if neg { k * (3 * k + 1) / 2 } else { k * (3 * k - 1) / 2 }
			idx := i - pg
			if pg <= i && idx >= 0 && idx < ps.len {
				sign := if (k + 1) % 2 == 0 { bi(1) } else { bi(-1) }
				s = s + sign * ps[idx]
			}
		}
	}
	return s
}

// partition_numbers/2 exactly as the clauses compute it: partition_term/3 reads
// nth0(I - Penta, Acc) with Acc newest-first
pub fn pl_partition_numbers(n int) []big.Integer {
	mut acc := []big.Integer{}
	for i in 0 .. n + 1 {
		acc.insert(0, pl_partition_term(i, acc))
	}
	return acc.reverse()
}

pub fn pl_partition_entropy(n int) ?BridgeEntropy {
	return bridge_entropy(pl_partition_numbers(n))
}
