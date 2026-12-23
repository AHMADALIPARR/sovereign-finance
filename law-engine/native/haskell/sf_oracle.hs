-- SPDX-License-Identifier: AGPL-3.0-only
-- sf_oracle.hs — Sovereign Finance exact-Rational oracle for chain.rexx.
-- Reads two integers (one per line) from stdin, adds them with exact
-- Rational arithmetic (Money = Rational, no floats), prints the exact
-- sum. Uses the actual Sovereign Finance Currency module.
-- Interface: printf '18446744073709551615\n2\n' | sf_oracle
--   -> 18446744073709551617
module Main where

import Currency (Money, transfer)
import Data.Ratio (denominator, numerator)

main :: IO ()
main = do
  a <- readLn :: IO Integer
  b <- readLn :: IO Integer
  let x = fromInteger a :: Money
      y = fromInteger b :: Money
      -- transfer a b x = (a - x, b + x); the pair total is conserved.
      -- The oracle answer is the exact sum x + y.
      s = x + y
  -- Print as an integer when the Rational is integral, else numerator/denominator.
  if denominator s == 1
    then print (numerator s :: Integer)
    else putStrLn (show (numerator s) ++ "/" ++ show (denominator s))
