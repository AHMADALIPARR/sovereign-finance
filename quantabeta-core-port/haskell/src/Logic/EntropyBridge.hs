-- Port of logic/entropy.pl
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- Entropy orchestration. bifrost_call(rust_entropy, ...) is served by the
-- TrueEntropy port at 256-bit precision. ledge_audit/2 is not defined in the
-- source repository, so no audit record is written here.
module Logic.EntropyBridge
  ( entropy
  , entropySymbolic
  , entropyCoherent
  , partitionEntropy
  , partitionNumbers
  , partitionTerm
  ) where

import TrueEntropy (shannonEntropyExact, shannonEntropyInterval)

-- | entropy(+Counts, -Entropy, -[Lo, Hi]); fails (Nothing) when the guards fail.
entropy :: [Integer] -> Maybe (Rational, (Rational, Rational))
entropy counts
  | any (< 0) counts = Nothing
  | sum counts <= 0 = Nothing
  | otherwise = Just (shannonEntropyExact counts 256, shannonEntropyInterval counts 256)

-- | entropy_symbolic(+Counts, -Terms): term(C, N) for every positive C.
entropySymbolic :: [Integer] -> Maybe [(Integer, Integer)]
entropySymbolic counts
  | n > 0 = Just [ (c, n) | c <- counts, c > 0 ]
  | otherwise = Nothing
  where n = sum counts

-- | entropy_coherent(+Counts, +MaxEntropy)
entropyCoherent :: [Integer] -> Rational -> Bool
entropyCoherent counts maxE = case entropy counts of
  Just (e, _) -> e < maxE
  Nothing -> False

-- | partition_entropy(+N, -Entropy, -Interval)
partitionEntropy :: Int -> Maybe (Rational, (Rational, Rational))
partitionEntropy n = entropy (partitionNumbers n)

-- | partition_numbers(+N, -Ps), exactly as the Prolog clauses compute it:
-- partition_term/3 reads nth0(I - Penta, Acc) where Acc holds the earlier
-- values newest-first (partition_fill/4 reverses only at the end).
partitionNumbers :: Int -> [Integer]
partitionNumbers n = reverse (fill 0 [])
  where
    fill i acc
      | i > n = acc
      | otherwise = fill (i + 1) (partitionTerm i acc : acc)

-- | partition_term(+I, +Ps, -PI) with Ps newest-first, as passed by partition_fill/4.
partitionTerm :: Int -> [Integer] -> Integer
partitionTerm 0 _ = 1
partitionTerm i ps = sumPos + sumNeg
  where
    sign k = if odd (k + 1) then -1 else 1 :: Integer
    nth0 j = if j >= 0 && j < length ps then Just (ps !! j) else Nothing
    sumPos = sum [ sign k * pk | k <- [1 .. i], let g = k * (3 * k - 1) `div` 2, g <= i, Just pk <- [nth0 (i - g)] ]
    sumNeg = sum [ sign k * pk | k <- [1 .. i], let g = k * (3 * k + 1) `div` 2, g <= i, Just pk <- [nth0 (i - g)] ]
