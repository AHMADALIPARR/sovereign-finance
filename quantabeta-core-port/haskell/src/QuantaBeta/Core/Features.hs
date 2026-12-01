-- Port of crates/quantabeta-core/src/features.rs
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- Layer 1: Symbolic Feature Algebra
-- All arithmetic is exact rational (Haskell Rational / Integer).
module QuantaBeta.Core.Features
  ( FeatureExpr (..)
  , FeatureMeta (..)
  , SymbolicFeature (..)
  , partitionNumbers
  , computePartitionVolatility
  , heckeCrossCorrelation
  ) where

import Data.Array (listArray, (!))
import qualified Data.Map.Strict as Map
import Data.Ratio (numerator, (%))
import Data.Word (Word32)

-- | AST node for symbolic feature expressions
data FeatureExpr
  = LogReturn
  | PartitionVol { window :: Int }
  | HeckeCorr { level :: Word32 }
  | Compose FeatureExpr FeatureExpr
  deriving (Eq, Show)

data FeatureMeta = FeatureMeta
  { arity           :: Int
  , complexity      :: Word32
  , algebraicDegree :: Word32
  } deriving (Eq, Show)

data SymbolicFeature = SymbolicFeature
  { expr     :: FeatureExpr
  , metadata :: FeatureMeta
  } deriving (Eq, Show)

-- | Compute partition numbers p(0)..p(n) using Euler's pentagonal recurrence.
-- p(n) = sum_{k != 0} (-1)^(k-1) * p(n - g_k), g_k = k(3k-1)/2.
partitionNumbers :: Int -> [Integer]
partitionNumbers n = [p ! i | i <- [0 .. n]]
  where
    p = listArray (0, n) (map term [0 .. n])
    term :: Int -> Integer
    term 0 = 1
    term i = go 1 0
      where
        go :: Int -> Integer -> Integer
        go k acc
          | gPos > i  = acc
          | otherwise =
              let s    = if odd k then 1 else -1
                  acc1 = acc + s * p ! (i - gPos)
                  acc2 = if gNeg <= i then acc1 + s * p ! (i - gNeg) else acc1
              in go (k + 1) acc2
          where
            gPos = (k * (3 * k - 1)) `div` 2
            gNeg = (k * (3 * k + 1)) `div` 2

-- | Ramanujan partition volatility over sliding windows.
computePartitionVolatility :: [Rational] -> Int -> [Rational]
computePartitionVolatility returns win
  | length returns < win = []
  | win == 0 = error "window size must be non-zero"
  | otherwise = map entropyOf (slidingWindows returns)
  where
    cacheList = partitionNumbers (win + 10)
    cache = listArray (0, win + 10) cacheList
    slidingWindows xs =
      [take win (drop i xs) | i <- [0 .. length xs - win]]
    entropyOf w =
      let buckets = map bucket w
          freq = Map.fromListWith (+) [(b, 1 :: Int) | b <- buckets]
          pTotal = cache ! win
      in if pTotal == 0
           then 0
           else foldl (+) 0 [ (cache ! min f win) % pTotal | f <- Map.elems freq ]
    bucket :: Rational -> Integer
    bucket r =
      let scaled = r * 10000
          nAbs = abs (numerator scaled)
      in nAbs `mod` fromIntegral win

-- | Hecke T_n applied to series_a, inner product with series_b, normalised by length.
heckeCrossCorrelation :: [Rational] -> [Rational] -> Word32 -> Rational
heckeCrossCorrelation seriesA seriesB lvl
  | len < n = 0
  | otherwise = dot / fromIntegral len
  where
    n = fromIntegral lvl :: Int
    len = min (length seriesA) (length seriesB)
    arrA = listArray (0, max 0 (length seriesA - 1)) seriesA
    tNA = [ if m * n < len then arrA ! (m * n) else 0 | m <- [0 .. len - 1] ]
    dot = foldl (+) 0 (zipWith (*) tNA seriesB)
