-- MPFR-style binary floating point at a given precision, for the port of
-- crates/true-entropy/src/lib.rs (which uses rug::Float).
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- A value is an exact Rational that is representable with 'prec' significand bits.
-- Every operation is computed exactly and then rounded once, as MPFR does.
-- log2 is correctly rounded with Ziv's strategy over rigorous fixed-point bounds.
module TrueEntropy.Mpfr
  ( Round (..)
  , roundTo
  , fromIntegerP
  , addP, subP, mulP, divP
  , log2P
  , log2Bounds
  ) where

import Data.Bits (shiftL, shiftR)
import Data.Ratio (denominator, numerator, (%))

data Round = Nearest | Up | Down
  deriving (Eq, Show)

bitLen :: Integer -> Int
bitLen 0 = 0
bitLen n = go 0 n where
  go acc 0 = acc
  go acc m = go (acc + 1) (m `shiftR` 1)

-- floor(log2 a) for a > 0
floorLog2 :: Rational -> Int
floorLog2 a =
  let e0 = bitLen (numerator a) - bitLen (denominator a)
  in if a >= pow2 e0 then e0 else e0 - 1

pow2 :: Int -> Rational
pow2 e = if e >= 0 then fromInteger (1 `shiftL` e) else 1 % (1 `shiftL` negate e)

-- | Round x to p significand bits (ties-to-even for Nearest; Up = toward +inf; Down = toward -inf).
roundTo :: Int -> Round -> Rational -> Rational
roundTo p mode x
  | x == 0 = 0
  | otherwise =
      let s = signum x
          a = abs x
          k = p - 1 - floorLog2 a
          scaled = a * pow2 k
          num = numerator scaled
          den = denominator scaled
          (q, r) = num `quotRem` den
          q' = case mode of
            Nearest -> if 2 * r > den || (2 * r == den && odd q) then q + 1 else q
            Up      -> if r > 0 && s > 0 then q + 1 else q
            Down    -> if r > 0 && s < 0 then q + 1 else q
      in s * fromInteger q' / pow2 k

fromIntegerP :: Int -> Integer -> Rational
fromIntegerP p = roundTo p Nearest . fromInteger

addP, subP, mulP, divP :: Int -> Rational -> Rational -> Rational
addP p a b = roundTo p Nearest (a + b)
subP p a b = roundTo p Nearest (a - b)
mulP p a b = roundTo p Nearest (a * b)
divP p a b
  | b == 0 = error "division by zero"
  | otherwise = roundTo p Nearest (a / b)

-- | Rigorous bounds lo <= log2 c <= hi for an integer c >= 1, with b fractional bits.
log2Bounds :: Integer -> Int -> (Rational, Rational)
log2Bounds c b
  | c < 1 = error "log2Bounds: c < 1"
  | c == 1 `shiftL` e = (fromIntegral e, fromIntegral e)
  | otherwise = (fromIntegral e + bitsLo % (1 `shiftL` b), fromIntegral e + (bitsHi + 1) % (1 `shiftL` b))
  where
    e = bitLen c - 1
    f = b + 32
    two = 1 `shiftL` (f + 1) :: Integer
    x0lo = (c `shiftL` f) `shiftR` e
    x0hi = ceilShift (c `shiftL` f) e
    ceilShift v s = negate ((negate v) `shiftR` s)
    bitsLo = go (\v -> (v * v) `shiftR` f) (`shiftR` 1) x0lo b 0
    bitsHi = go (\v -> ceilShift (v * v) f) (\v -> ceilShift v 1) x0hi b 0
    go _ _ _ 0 acc = acc
    go sq halve x n acc =
      let y = sq x
      in if y >= two then go sq halve (halve y) (n - 1) (2 * acc + 1)
                     else go sq halve y (n - 1) (2 * acc)

-- | log2 of a representable value that is a positive integer, correctly rounded.
log2P :: Int -> Round -> Rational -> Rational
log2P p mode x
  | denominator x /= 1 || x <= 0 = error "log2P: only positive integers are needed here"
  | otherwise = ziv (p + 16)
  where
    c = numerator x
    ziv b =
      let (lo, hi) = log2Bounds c b
          rl = roundTo p mode lo
          rh = roundTo p mode hi
      in if rl == rh then rl else ziv (2 * b)
