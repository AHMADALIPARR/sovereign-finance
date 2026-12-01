-- Port of crates/ramanujan-ops/src/partition.rs
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- Exact integer computation via Euler pentagonal recurrence.
-- Invariant: p(5k+4) = 0 (mod 5) - Ramanujan congruence, checkable.
module RamanujanOps.Partition
  ( partitionNumbers
  , verifyRamanujanCongruence5
  , verifyRamanujanCongruence7
  , complexityInvariant
  ) where

import QuantaBeta.Core.Features (partitionNumbers)

-- | p(5k+4) = 0 (mod 5) for k in 0..=maxK.
verifyRamanujanCongruence5 :: Int -> Bool
verifyRamanujanCongruence5 maxK =
  let p = partitionNumbers (5 * maxK + 4)
  in all (\k -> (p !! (5 * k + 4)) `rem` 5 == 0) [0 .. maxK]

-- | p(7k+5) = 0 (mod 7) for k in 0..=maxK.
verifyRamanujanCongruence7 :: Int -> Bool
verifyRamanujanCongruence7 maxK =
  let p = partitionNumbers (7 * maxK + 5)
  in all (\k -> (p !! (7 * k + 5)) `rem` 7 == 0) [0 .. maxK]

-- | Exact state count p(n).
complexityInvariant :: Int -> Integer
complexityInvariant n = last (partitionNumbers n)
