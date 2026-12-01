-- Port of crates/quantabeta-backtest/src/main.rs
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
module Main (main) where

import System.IO (hSetEncoding, stdout, utf8)

main :: IO ()
main = do
  hSetEncoding stdout utf8
  putStrLn "QuantaBeta v0.1.0 \x2014 Sovereign Deterministic Alpha Mining"
  putStrLn "Run: cargo test --workspace to verify all invariants"
