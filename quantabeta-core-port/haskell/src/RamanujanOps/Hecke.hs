-- Port of crates/ramanujan-ops/src/hecke.rs
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- Hecke operators T_n acting on modular form q-expansions. Exact Integer coefficients.
module RamanujanOps.Hecke
  ( ModularForm (..)
  , newModularForm
  , prec
  , HeckeOperator (..)
  , newHeckeOperator
  , apply
  , deligneBoundHolds
  , gcdU64
  , divisors
  ) where

import Data.Array (listArray, (!))
import Data.Word (Word32, Word64)

-- | f(q) = sum_{n=0}^{N} a_n q^n
data ModularForm = ModularForm
  { mfLevel  :: Word32
  , mfWeight :: Word32
  , coeffs   :: [Integer]
  } deriving (Eq, Show)

newModularForm :: Word32 -> Word32 -> [Integer] -> ModularForm
newModularForm = ModularForm

prec :: ModularForm -> Int
prec = length . coeffs

-- | Hecke operator T_n
data HeckeOperator = HeckeOperator
  { index    :: Word64
  , hoWeight :: Word32
  } deriving (Eq, Show)

newHeckeOperator :: Word64 -> Word32 -> HeckeOperator
newHeckeOperator = HeckeOperator

-- | T_n(f) has a_m = sum_{d | gcd(n,m)} d^(k-1) * a_{nm/d^2}
apply :: HeckeOperator -> ModularForm -> Int -> ModularForm
apply (HeckeOperator n k) f pr =
  ModularForm (mfLevel f) (mfWeight f) (map coeffAt [0 .. pr - 1])
  where
    fp = prec f
    arr = listArray (0, max 0 (fp - 1)) (coeffs f)
    kMinus1 = if k == 0 then error "attempt to subtract with overflow" else k - 1
    coeffAt m =
      let g = gcdU64 n (fromIntegral m)
      in sum [ (fromIntegral d ^ kMinus1) * arr ! idx
             | d <- divisors g
             , let idx = fromIntegral ((n * fromIntegral m) `div` (d * d)) :: Int
             , idx < fp ]

-- | Deligne bound check: |a_p| <= 2 * p^((k-1)/2)
deligneBoundHolds :: Integer -> Word64 -> Word32 -> Bool
deligneBoundHolds aP p k =
  let ex = if k == 0 then error "attempt to subtract with overflow" else (k - 1) `div` 2
  in abs aP <= 2 * fromIntegral p ^ ex

gcdU64 :: Word64 -> Word64 -> Word64
gcdU64 a 0 = a
gcdU64 a b = gcdU64 b (a `mod` b)

divisors :: Word64 -> [Word64]
divisors n = go 1
  where
    go i
      | i * i > n = []
      | n `mod` i == 0 = if i /= n `div` i then i : (n `div` i) : go (i + 1) else i : go (i + 1)
      | otherwise = go (i + 1)
