-- CheckContracts.hs — executable checks of the SF-021 contract
-- properties over exact Rational. Run:
--   ghc -Wall -o CheckContracts CheckContracts.hs && ./CheckContracts
--   runghc CheckContracts.hs
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
module Main where

import Contracts (contractChecks)
import System.Exit (exitFailure)

check :: String -> Bool -> IO ()
check name True = putStrLn ("PASS: " ++ name)
check name False = do
  putStrLn ("FAIL: " ++ name)
  exitFailure

main :: IO ()
main = do
  mapM_ (uncurry check) contractChecks
  putStrLn ("SF-021: " ++ show (length contractChecks) ++ " checks PASS")
