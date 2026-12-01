-- Port of lean/Quantabeta/Validation.lean (computable parts)
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- Layer 5: Formal Validation. The propositions and theorems are in ../coq.
module Quantabeta.Validation
  ( Factor
  , mkFactor
  , signal
  , Tick
  , mkTick
  , tickPrice
  , EntropyBoundedNoise
  , mkNoise
  , epsilon
  , pnl
  , phi
  ) where

-- | A compiled factor signal: rational value bounded in [-1, 1]
newtype Factor = Factor { signal :: Rational } deriving (Eq, Show)

mkFactor :: Rational -> Maybe Factor
mkFactor s = if -1 <= s && s <= 1 then Just (Factor s) else Nothing

-- | Market tick: rational price, positive
newtype Tick = Tick { tickPrice :: Rational } deriving (Eq, Show)

mkTick :: Rational -> Maybe Tick
mkTick p = if 0 < p then Just (Tick p) else Nothing

-- | Entropy-bounded noise: perturbation magnitude bounded by epsilon
newtype EntropyBoundedNoise = EntropyBoundedNoise { epsilon :: Rational } deriving (Eq, Show)

mkNoise :: Rational -> Maybe EntropyBoundedNoise
mkNoise e = if 0 < e then Just (EntropyBoundedNoise e) else Nothing

-- | Backtest PnL: zipWith over ticks and (ticks.tail ++ [price 0]), summed with foldl.
pnl :: Factor -> [Tick] -> Rational
pnl f ticks =
  foldl (+) 0 (zipWith (\a b -> signal f * (b - a)) prices (drop 1 prices ++ [0]))
  where prices = map tickPrice ticks

-- | Rational approximation used in the source: 1 + 1618033988749895/10^15
phi :: Rational
phi = 1 + 1618033988749895 / 1000000000000000
