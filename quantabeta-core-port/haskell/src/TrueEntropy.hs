-- Port of crates/true-entropy/src/lib.rs
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- True Entropy - Shannon entropy with MPFR-style rounding at prec_bits.
-- H(P) = log2(N) - (1/N) * sum(c_i * log2(c_i))
-- Results are the exact Rational value of the rounded binary float.
module TrueEntropy
  ( shannonEntropyExact
  , shannonEntropyInterval
  , SymLog2 (..)
  , shannonEntropySymbolic
  ) where

import Data.Ratio ((%))
import TrueEntropy.Mpfr

positives :: [Integer] -> ([Integer], Integer)
positives cs = let ts = filter (> 0) cs in (ts, sum ts)

-- | Point estimate at prec_bits, round-to-nearest throughout.
shannonEntropyExact :: [Integer] -> Int -> Rational
shannonEntropyExact counts p
  | null terms || total == 0 = 0
  | otherwise =
      let sumCLogC = foldl (\acc c ->
                        let fc = fromIntegerP p c
                            logC = log2P p Nearest fc
                            contrib = mulP p fc logC
                        in addP p acc contrib) 0 terms
          fTotal = fromIntegerP p total
          nLogN = mulP p (log2P p Nearest fTotal) fTotal
          h = subP p nLogN sumCLogC
      in divP p h fTotal
  where
    (terms, total) = positives counts

-- | Interval [L, U]: log2 rounded Up/Down as in the source; other ops round to nearest.
shannonEntropyInterval :: [Integer] -> Int -> (Rational, Rational)
shannonEntropyInterval counts p
  | null terms = (0, 0)
  | otherwise =
      let fTotal = fromIntegerP p total
          sumWith mode = foldl (\acc c ->
                            let fc = fromIntegerP p c
                                logC = log2P p mode fc
                            in addP p acc (mulP p fc logC)) 0 terms
          sumHi = sumWith Up
          nLogNLo = mulP p (log2P p Down fTotal) fTotal
          hLo = divP p (subP p nLogNLo sumHi) fTotal
          sumLo = sumWith Down
          nLogNHi = mulP p (log2P p Up fTotal) fTotal
          hHi = divP p (subP p nLogNHi sumLo) fTotal
      in (hLo, hHi)
  where
    (terms, total) = positives counts

-- | Symbolic representation: coeff * log2(base)
data SymLog2 = SymLog2
  { coeff :: Rational
  , base  :: Integer
  } deriving (Eq, Show)

-- | H = log2(N) + sum(-c_i/N * log2(c_i)); no evaluation, no rounding.
shannonEntropySymbolic :: [Integer] -> [SymLog2]
shannonEntropySymbolic counts
  | null terms = []
  | otherwise = SymLog2 (1 % total) total : [ SymLog2 (negate c % total) c | c <- terms ]
  where
    (terms, total) = positives counts
