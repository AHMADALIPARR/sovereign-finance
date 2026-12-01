// Port of crates/ramanujan-ops/src/partition.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
module quantabeta

import math.big

// p(5k+4) = 0 (mod 5) for k in 0..=max_k
pub fn verify_ramanujan_congruence_5(max_k int) bool {
	p := partition_numbers(5 * max_k + 4)
	for k in 0 .. max_k + 1 {
		if (p[5 * k + 4] % bi(5)).signum != 0 {
			return false
		}
	}
	return true
}

// p(7k+5) = 0 (mod 7) for k in 0..=max_k
pub fn verify_ramanujan_congruence_7(max_k int) bool {
	p := partition_numbers(7 * max_k + 5)
	for k in 0 .. max_k + 1 {
		if (p[7 * k + 5] % bi(7)).signum != 0 {
			return false
		}
	}
	return true
}

// exact state count p(n)
pub fn complexity_invariant(n int) big.Integer {
	return partition_numbers(n)[n]
}
