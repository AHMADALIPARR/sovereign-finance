-- Ledger.hs — double-entry: a transaction is balanced iff its amounts
-- sum to zero; a ledger of balanced transactions sums to zero.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
module Ledger
  ( Entry (..)
  , Transaction
  , balanced
  , ledgerTotal
  ) where

import Currency (Money)

data Entry = Entry
  { account :: String
  , amount :: Money
  } deriving (Eq, Show)

type Transaction = [Entry]

balanced :: Transaction -> Bool
balanced tx = sum (map amount tx) == 0

ledgerTotal :: [Transaction] -> Money
ledgerTotal txs = sum (concatMap (map amount) txs)
