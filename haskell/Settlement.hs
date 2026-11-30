-- Settlement.hs — a batch of settlement steps conserves the total.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
module Settlement
  ( settleStep
  , settleBatch
  ) where

import Currency (Money, transfer)

settleStep :: (Money, Money) -> Money -> (Money, Money)
settleStep (a, b) x = transfer a b x

settleBatch :: (Money, Money) -> [Money] -> (Money, Money)
settleBatch = foldl settleStep
