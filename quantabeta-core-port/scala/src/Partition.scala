// Port of crates/ramanujan-ops/src/partition.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
package quantabeta.ramanujan

import quantabeta.core.Features

object Partition {
  def partitionNumbers(n: Int): Vector[BigInt] = Features.partitionNumbers(n)

  /** p(5k+4) = 0 (mod 5) for k in 0..=maxK */
  def verifyRamanujanCongruence5(maxK: Int): Boolean = {
    val p = partitionNumbers(5 * maxK + 4)
    (0 to maxK).forall(k => p(5 * k + 4) % 5 == 0)
  }

  /** p(7k+5) = 0 (mod 7) for k in 0..=maxK */
  def verifyRamanujanCongruence7(maxK: Int): Boolean = {
    val p = partitionNumbers(7 * maxK + 5)
    (0 to maxK).forall(k => p(7 * k + 5) % 7 == 0)
  }

  /** Exact state count p(n). */
  def complexityInvariant(n: Int): BigInt = partitionNumbers(n)(n)
}
