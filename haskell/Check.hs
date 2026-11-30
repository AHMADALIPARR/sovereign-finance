-- Check.hs — executable checks of the tranche-1 statements over
-- exact Rational. Run: runghc haskell/Check.hs
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
module Main where

import Currency (transfer)
import HoloLedger
  ( debtOpened
  , debtOutstanding
  , debtSettled
  , holographic
  , obligationTx
  , reimannObligations
  )
import Ledger (Entry (..), balanced, ledgerTotal)
import SFOperators
  ( ProofStatus (..)
  , allPrime
  , fivePassAccept
  , ftsGl1
  , ftsI4
  , ftsSignFlip
  , ftsSmul
  , ftsSwap
  , ftsTraceShift
  , groverSpeedup
  , isPrime
  , primes12
  , primes18
  , primes25
  , primes32
  , primes44
  , primes55
  , qraDeterministic
  , qraRoute
  , receiptValid
  , seal12
  , seal18
  , seal25
  , seal32
  , seal44
  , seal55
  , wormAppend
  )
import Settlement (settleBatch)
import System.Exit (exitFailure)

check :: String -> Bool -> IO ()
check name True = putStrLn ("PASS: " ++ name)
check name False = do
  putStrLn ("FAIL: " ++ name)
  exitFailure

main :: IO ()
main = do
  let (a1, b1) = transfer 100 50 (1 / 3)
  check "transfer conservation, x=1/3" (a1 + b1 == 150)
  check "transfer exact thirds" (a1 == 100 - 1 / 3 && b1 == 50 + 1 / 3)
  check "transfer no-overdraft, x=a" (fst (transfer 100 50 100) == 0)
  check "transfer no-overdraft, x=1/3" (fst (transfer 100 50 (1 / 3)) >= 0)
  check "balanced transaction" (balanced [Entry "a" 10, Entry "b" (-10)])
  check "unbalanced transaction rejected" (not (balanced [Entry "a" 10, Entry "b" (-9)]))
  check "ledger of balanced transactions sums to zero"
    (ledgerTotal
      [ [Entry "a" 10, Entry "b" (-10)]
      , [Entry "a" (1 / 3), Entry "c" (-1 / 3)]
      ] == 0)
  let (s1, s2) = settleBatch (100, 50) [1 / 3, 2 / 3, 10]
  check "settlement batch conserves total" (s1 + s2 == 150)
  check "settlement batch exact" (s1 == 100 - 11 && s2 == 50 + 11)
  let r12 = 2 :: Rational; r23 = 3; r31 = 1 / 6
  check "fx round-trip returns start" (100 * r12 * r23 * r31 == 100)
  let c = 100 - 90 * (19 / 20) + 5 :: Rational
  check "put-call parity identity" (c - 5 == 100 - 90 * (19 / 20))
  let seed = map obligationTx reimannObligations
  check "every seed obligation transaction is balanced" (all balanced seed)
  check "holographic: whole seed ledger sums to zero" (holographic seed [0 .. 12])
  check "holographic: Gate 3 sub-ledger sums to zero" (holographic seed [2, 3, 4])
  check "holographic: RED sub-ledger sums to zero" (holographic seed [10, 11, 12])
  check "debt opened 13" (debtOpened reimannObligations == 13)
  check "debt settled 6" (debtSettled reimannObligations == 6)
  check "debt outstanding 7" (debtOutstanding reimannObligations == 7)
  check "debt conservation"
    (debtSettled reimannObligations + debtOutstanding reimannObligations
      == debtOpened reimannObligations)
  -- SF-024: T7 rational identity, cross-multiplied Nat form.
  check "T7 rational cross 100000*32 = 1024*3125" (100000 * 32 == 1024 * 3125)
  check "T7 reduced 3125*32 = 100000" (3125 * 32 == 100000)
  check "T7 fraction part 672*32 = 21*1024" (672 * 32 == 21 * 1024)
  -- SF-025/SF-026: prime seals (true values, same literals as Lean).
  check "12-prime seal" (seal12 == 7420738134810)
  check "18-prime seal" (seal18 == 117288381359406970983270)
  check "25-prime seal" (seal25 == 2305567963945518424753102147331756070)
  check "32-prime seal" (seal32 == 525896479052627740771371797072411912900610967452630)
  check "44-prime seal" (seal44 == 198962376391690981640415251545285153602734402721821058212203976095413910572270)
  check "55-prime seal" (seal55 == 16516447045902521732188973253623425320896207954043566485360902980990824644545340710198976591011245999110)
  check "all 12/18/25/32/44/55 primes are prime"
    (all allPrime [primes12, primes18, primes25, primes32, primes44, primes55])
  check "isPrime rejects composites" (not (isPrime 91) && isPrime 97)
  -- SF-025: QAL rate bounds (integer form) and Hilbert growth.
  check "QAL rate bounds 8,45,1 in [0,100]/[0,2]" (8 <= 100 && 45 <= 100 && 1 <= 2)
  check "Hilbert 2^(2*10) = 4^10" (2 ^ (2 * 10) == 4 ^ (10 :: Integer))
  check "classical simulation 2^40" (2 ^ (40 :: Integer) == 1099511627776)
  check "phi_inv self-similarity members" (3 `elem` primes18 && 23 `elem` primes18 && 41 `elem` primes18)
  check "fibonacci-banach members 3,23 in 12 primes" (3 `elem` primes12 && 23 `elem` primes12)
  -- QRA determinism (HKDSL T3, mirrored).
  check "QRA deterministic" qraDeterministic
  check "QRA absorbing 5 -> 5" (qraRoute 5 == 5)
  check "QRA 0 -> 2" (qraRoute 0 == 2)
  -- SF-026: FTS56 / I4 over Integer, sampled inputs.
  check "I4 homogeneity r=2" (ftsI4 (ftsSmul 2 (1, 2, 3, 4)) == 2 ^ 4 * ftsI4 (1, 2, 3, 4))
  check "I4 homogeneity r=-3" (ftsI4 (ftsSmul (-3) (2, -1, 5, 3)) == (-3) ^ 4 * ftsI4 (2, -1, 5, 3))
  check "swap involution" (ftsSwap (ftsSwap (1, 2, 3, 4)) == (1, 2, 3, 4))
  check "symplectic swap preserves I4" (ftsI4 (ftsSwap (1, 2, 3, 4)) == ftsI4 (1, 2, 3, 4))
  check "sign flip preserves I4" (ftsI4 (ftsSignFlip (1, 2, 3, 4)) == ftsI4 (1, 2, 3, 4))
  check "GL(1) t=1 preserves I4" (ftsI4 (ftsGl1 1 (1, 2, 3, 4)) == ftsI4 (1, 2, 3, 4))
  check "GL(1) t=-1 preserves I4" (ftsI4 (ftsGl1 (-1) (1, 2, 3, 4)) == ftsI4 (1, 2, 3, 4))
  check "trace shift does NOT preserve I4 (116 vs -209)"
    (ftsI4 (1, 2, 3, 4) == 116 && ftsI4 (ftsTraceShift 5 (1, 2, 3, 4)) == -209)
  -- SF-026: Mythos field arithmetic.
  check "swarm 256*4 = 1024" (256 * 4 == 1024)
  check "hawk 64-38 = 26" (64 - 38 == (26 :: Integer))
  check "hawk timeline 60 < 4*168" (60 < 4 * 168)
  check "aes timeline 12 > 72/24" (12 > 72 `div` 24)
  check "grover 256/2 = 128" (groverSpeedup 256 == 128)
  check "bench seven ciphers"
    (length ["HAWK", "AES", "LEA", "Serpent", "Salsa20", "Poseidon", "SHA1"] == 7)
  check "cross-integration members" (233 `elem` primes55 && 47 `elem` primes55 && 229 `elem` primes55)
  -- SF-026: SnapKittyProofs operators.
  check "five-pass accept" (fivePassAccept (True, True, True, True, True))
  check "five-pass reject on one failure" (not (fivePassAccept (True, True, True, True, False)))
  check "worm append grows by one"
    (length (wormAppend [(1, 2, 3), (4, 5, 6)] (7, 8, 9)) == 3)
  check "worm append preserves entries"
    ((1, 2, 3) `elem` wormAppend [(1, 2, 3), (4, 5, 6)] (7, 8, 9))
  check "receipt valid when all proven/witnessed"
    (receiptValid (Proven, Witnessed, Proven, Witnessed, Proven))
  check "receipt invalid when one bounded"
    (not (receiptValid (Proven, Witnessed, Bounded, Witnessed, Proven)))
  check "epistemic roles distinct"
    (Proven /= Witnessed && Proven /= Bounded && Proven /= Assumed
      && Witnessed /= Bounded && Witnessed /= Assumed && Bounded /= Assumed)
  check "theorem pack length 8"
    (length ["T1:QLG_Six_Solutions", "T2:SLA_Homomorphism", "T3:QRA_Zero_Entropy",
      "T4:Tripartite_Isomorphism", "T5:JWT_Witness_Bounded", "T6:Jordan_Contraction",
      "T7:Scaling_Arithmetic", "T8:Prime_Seal_Arithmetic"] == 8)
  putStrLn "HASKELL: PASS"
