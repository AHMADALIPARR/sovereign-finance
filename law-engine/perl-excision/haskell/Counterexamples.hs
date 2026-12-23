-- SPDX-License-Identifier: AGPL-3.0-only
import Data.Ratio ((%))
import System.Exit (exitFailure, exitSuccess)
check n b = putStrLn (n ++ "=" ++ if b then "PASS" else "FAIL") >> return b
main = do
  rs <- sequence
    [ check "NUM_float_0.1+0.2/=0.3" ((0.1+0.2 :: Double) /= 0.3)
    , check "NUM_rational_1/10+2/10=3/10" ((1%10)+(2%10) == 3%10)
    , check "NUM_2^53+1_float_loss" (fromIntegral (9007199254740993 :: Integer) == (9007199254740992 :: Double))
    , check "NUM_2^53+1_exact" ((9007199254740993 % 1) /= (9007199254740992 % 1))
    , check "NUM_variance_zero_denom_reject" (variance 100 0 == Nothing)
    , check "NUM_variance_exact" (variance 110 100 == Just (1%10))
    , check "NUM_trial_empty_not_zero" (trial [] == Nothing)
    , check "NUM_trial_balanced" (trial [(5,5)] == Just 0)
    , check "NUM_trial_unbalanced" (trial [(5,4)] == Just 1) ]
  if and rs then exitSuccess else exitFailure
variance a b | b == 0 = Nothing | otherwise = Just ((a-b) % b)
trial [] = Nothing
trial ps = Just (sum [d-c | (d,c) <- ps])
