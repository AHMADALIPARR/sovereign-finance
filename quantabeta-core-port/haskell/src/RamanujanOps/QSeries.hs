-- Port of crates/ramanujan-ops/src/qseries.rs
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- q-Series and Rogers-Ramanujan identities. All arithmetic exact Rational.
module RamanujanOps.QSeries
  ( qInteger
  , qPower
  , qPochhammer
  , rogersRamanujanCheck
  ) where

import Data.Int (Int64)
import Data.Word (Word32)

-- | [n]_q = (q^n - q^(-n)) / (q - q^(-1))
qInteger :: Word32 -> Rational -> Rational
qInteger n q
  | q == 1 = fromIntegral n
  | otherwise =
      let qN = qPower q (fromIntegral n)
          qNeg = qPower q (negate (fromIntegral n))
          num = qN - qNeg
          den = q - qPower q (-1)
      in if den == 0 then fromIntegral n else num / den

-- | q^n as exact Rational, by repeated multiplication / division.
qPower :: Rational -> Int64 -> Rational
qPower q n
  | n == 0 = 1
  | n > 0 = iterate (* q) 1 !! fromIntegral n
  | otherwise = iterate (/ q) 1 !! fromIntegral (negate n)

-- | (a; q)_n = prod_{k=0}^{n-1} (1 - a*q^k)
qPochhammer :: Rational -> Rational -> Word32 -> Rational
qPochhammer a q n = foldl (\acc k -> acc * (1 - a * qPower q (fromIntegral k))) 1 (takeWhile (< n) [0 ..])

-- | Rogers-Ramanujan first identity check up to order prec.
rogersRamanujanCheck :: Rational -> Word32 -> Bool
rogersRamanujanCheck q prc =
  let lhs = foldl (+) 0
              [ qPower q (fromIntegral (n * n)) / poch
              | n <- takeWhile (\n -> n * n < prc) [0 ..]
              , let poch = qPochhammer q q n
              , poch /= 0 ]
      rhs = foldl step 1 (takeWhile (\k -> 5 * k + 4 < prc) [0 ..])
      step acc k =
        let q1 = 1 - qPower q (fromIntegral (5 * k + 1))
            q4 = 1 - qPower q (fromIntegral (5 * k + 4))
        in if q1 /= 0 && q4 /= 0 then acc / (q1 * q4) else acc
  in abs (lhs - rhs) < 1 / 1000000
