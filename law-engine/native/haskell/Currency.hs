-- Currency.hs — exact money as Rational. No floats.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
module Currency
  ( Money
  , transfer
  ) where

type Money = Rational

-- | Move x from a to b. Exact rational arithmetic.
transfer :: Money -> Money -> Money -> (Money, Money)
transfer a b x = (a - x, b + x)

