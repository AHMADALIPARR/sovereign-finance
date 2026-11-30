-- HoloLedger.hs — the holographic ledger: any sub-ledger of balanced
-- transactions sums to zero; proof-debt accounting in exact Rational.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
module HoloLedger
  ( Obligation (..)
  , obligationTx
  , subledgerTotal
  , holographic
  , debtOpened
  , debtSettled
  , debtOutstanding
  , reimannObligations
  ) where

import Currency (Money)
import Ledger (Entry (..), Transaction, balanced, ledgerTotal)

data Obligation = Obligation
  { obName :: String
  , obDischarged :: Bool
  } deriving (Eq, Show)

-- One obligation is one balanced transaction: +1 to the obligation,
-- -1 to "settled" if discharged, to "outstanding" if still open.
obligationTx :: Obligation -> Transaction
obligationTx o =
  [ Entry (obName o) 1
  , Entry (if obDischarged o then "settled" else "outstanding") (-1)
  ]

-- Total of the transactions at the given indices (a sub-ledger).
subledgerTotal :: [Transaction] -> [Int] -> Money
subledgerTotal txs idx = ledgerTotal [txs !! i | i <- idx]

-- Holographic check: every kept transaction is balanced and the
-- sub-ledger total is zero.
holographic :: [Transaction] -> [Int] -> Bool
holographic txs idx =
  all balanced [txs !! i | i <- idx] && subledgerTotal txs idx == 0

debtOpened :: [Obligation] -> Money
debtOpened os = fromIntegral (length os)

debtSettled :: [Obligation] -> Money
debtSettled os = fromIntegral (length (filter obDischarged os))

debtOutstanding :: [Obligation] -> Money
debtOutstanding os = fromIntegral (length (filter (not . obDischarged) os))

-- Seed: Reimann-Operator obligations, statuses as attested 2026-11-29.
reimannObligations :: [Obligation]
reimannObligations =
  [ Obligation "Gate 1 thermodynamic differentiation" True
  , Obligation "Gate 2 truncation bounds" True
  , Obligation "Gate 3 H1-H4 trace identity steps" True
  , Obligation "Gate 3 H5 density" False
  , Obligation "Gate 3 H6 symmetry" False
  , Obligation "Gate 6 operator equivalence" False
  , Obligation "Gate 7 Klong runtime" False
  , Obligation "Gate 8 resolvent chain" True
  , Obligation "APD64 proof debt" True
  , Obligation "crt_fun_unique" True
  , Obligation "RED O_log glyph" False
  , Obligation "RED section 9 equilibrium x0" False
  , Obligation "RED section 3 forward functor" False
  ]
