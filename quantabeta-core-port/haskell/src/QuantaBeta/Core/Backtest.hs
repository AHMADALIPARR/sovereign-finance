-- Port of crates/quantabeta-core/src/backtest.rs
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- Layer 4: Deterministic Backtest Engine
-- Integer ticks. Lamport logical clock.
module QuantaBeta.Core.Backtest
  ( LogicalClock (..)
  , advance
  , BacktestResult (..)
  , Tick (..)
  , Signal
  , DeterministicBacktest (..)
  , newBacktest
  , run
  ) where

import Data.Int (Int8)
import Data.Word (Word64)
import QuantaBeta.Core.RustFmt (sha256Hex, showInteger, showRational)

-- | Logical clock - Lamport ordering, no wall-time dependency.
newtype LogicalClock = LogicalClock { tick :: Word64 }
  deriving (Eq, Show)

advance :: LogicalClock -> LogicalClock
advance (LogicalClock t) = LogicalClock (t + 1)

data BacktestResult = BacktestResult
  { pnl         :: String
  , sharpeLow   :: String
  , sharpeHigh  :: String
  , maxDrawdown :: String
  , totalTrades :: Word64
  , auditHash   :: String
  } deriving (Eq, Show)

-- | Tick-level market event - integer price, integer volume.
data Tick = Tick
  { price  :: Integer
  , volume :: Integer
  , clock  :: Word64
  } deriving (Eq, Show)

-- | Compiled factor signal: +1 long, -1 short, 0 flat.
type Signal = Int8

data DeterministicBacktest = DeterministicBacktest
  { feeBps  :: Word64
  , btClock :: LogicalClock
  } deriving (Eq, Show)

newBacktest :: Word64 -> DeterministicBacktest
newBacktest fee = DeterministicBacktest fee (LogicalClock 0)

-- | Run backtest over ticks with a signal vector.
-- PnL = Sum(pos_t * (price_{t+1} - price_t)) - fees. Returns the advanced engine.
run :: DeterministicBacktest -> [Tick] -> [Signal] -> (DeterministicBacktest, BacktestResult)
run bt ticks signals
  | length ticks /= length signals = error "ticks and signals must align"
  | otherwise =
      let steps = zip3 ticks (drop 1 ticks) signals
          (clk, pnlV, rets, _peak, maxDd, trades) = foldl step (btClock bt, 0, [], 0, 0, 0) steps
          (sl, sh) = sharpeInterval (reverse rets)
          audit = sha256Hex (showInteger pnlV ++ "|" ++ showRational sl ++ "|" ++ showRational sh)
      in ( bt { btClock = clk }
         , BacktestResult
             { pnl = showInteger pnlV
             , sharpeLow = showRational sl
             , sharpeHigh = showRational sh
             , maxDrawdown = showInteger maxDd
             , totalTrades = trades
             , auditHash = audit
             } )
  where
    step (c, pnlAcc, rets, peak, maxDd, trades) (t0, t1, sig) =
      let c' = advance c
          pos = fromIntegral sig :: Integer
      in if pos == 0
           then (c', pnlAcc, rets, peak, maxDd, trades)
           else
             let priceDiff = price t1 - price t0
                 gross = pos * priceDiff
                 fee = (fromIntegral (feeBps bt) * price t0) `quot` 10000
                 net = gross - fee
                 pnl' = pnlAcc + net
                 peak' = if pnl' > peak then pnl' else peak
                 dd = peak' - pnl'
                 maxDd' = if dd > maxDd then dd else maxDd
             in (c', pnl', fromIntegral net : rets, peak', maxDd', trades + 1)

sharpeInterval :: [Rational] -> (Rational, Rational)
sharpeInterval [] = (0, 0)
sharpeInterval returns =
  let n = fromIntegral (length returns) :: Rational
      mean = foldl (+) 0 returns / n
      variance = foldl (+) 0 [ (r - mean) * (r - mean) | r <- returns ] / n
      eps = 1 / 1000
  in if variance <= 0
       then (0, 0)
       else
         let stddevApprox = variance -- simplified, as in the source
         in (mean / (stddevApprox + eps), mean / (stddevApprox - eps))
