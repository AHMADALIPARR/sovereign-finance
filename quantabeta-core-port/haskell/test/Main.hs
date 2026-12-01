-- Ports of the #[cfg(test)] modules in crates/*, the plunit tests in
-- logic/factor_synthesis.pl, and theorem phi_approx_property in
-- lean/Quantabeta/Validation.lean.
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
module Main (main) where

import Data.Ratio ((%))
import Test.Tasty
import Test.Tasty.HUnit

import qualified QuantaBeta.Core.Backtest as BT
import qualified QuantaBeta.Core.Features as F
import qualified QuantaBeta.Core.Worm as W
import qualified RamanujanOps.Hecke as H
import qualified RamanujanOps.Partition as P
import qualified RamanujanOps.QSeries as Q
import qualified TrueEntropy as TE
import qualified Logic.FactorSynthesis as FS
import qualified Quantabeta.Validation as V

main :: IO ()
main = defaultMain $ testGroup "quantabeta-core-port"
  [ testGroup "quantabeta-core::features"
      [ testCase "test_partition_numbers_known_values" $ do
          let p = F.partitionNumbers 10
          map (p !!) [0, 1, 2, 3, 4, 5, 10] @?= [1, 1, 2, 3, 5, 7, 42]
      , testCase "test_partition_volatility_deterministic" $ do
          let r1 = [1 % 100, 2 % 100, 3 % 100, 4 % 100]
          F.computePartitionVolatility r1 3 @?= F.computePartitionVolatility r1 3
      ]
  , testGroup "quantabeta-core::backtest"
      [ testCase "test_backtest_deterministic" $ do
          let ticks = [ BT.Tick (100 + i) 1000 (fromIntegral i) | i <- [0 .. 4] ]
              signals = [1, 1, -1, 0, 1]
              (_, r1) = BT.run (BT.newBacktest 1) ticks signals
              (_, r2) = BT.run (BT.newBacktest 1) ticks signals
          BT.pnl r1 @?= BT.pnl r2
          BT.auditHash r1 @?= BT.auditHash r2
      ]
  , testGroup "quantabeta-core::worm"
      [ testCase "test_worm_chain_integrity" $ do
          a1 <- W.newFactorArtifact "QB-HECKE-VOL-0001" "Hecke_T11_Weight2"
                  "0xproof1" "0xcode1" "1.82" "1.91" "4523000"
                  "0xentropy1" "Ahmad_Ali_Parr" Nothing
          let (l1, _) = W.append W.newLedger a1
          a2 <- W.newFactorArtifact "QB-PARTITION-VOL-0002" "Ramanujan_p5k4_Congruence"
                  "0xproof2" "0xcode2" "1.65" "1.73" "3100000"
                  "0xentropy2" "Ahmad_Ali_Parr" Nothing
          let (l2, _) = W.append l1 a2
          assertBool "verify_chain" (W.verifyChain l2)
          W.ledgerLen l2 @?= 2
      ]
  , testGroup "ramanujan-ops::partition"
      [ testCase "test_oeis_a000041" $
          P.partitionNumbers 20 @?=
            [1,1,2,3,5,7,11,15,22,30,42,56,77,101,135,176,231,297,385,490,627]
      , testCase "test_ramanujan_congruence_5" $
          assertBool "p(5k+4)" (P.verifyRamanujanCongruence5 10)
      , testCase "test_ramanujan_congruence_7" $
          assertBool "p(7k+5)" (P.verifyRamanujanCongruence7 5)
      ]
  , testGroup "ramanujan-ops::hecke"
      [ testCase "test_hecke_t2_identity" $ do
          let cs = [0 .. 9]
              f = H.newModularForm 1 12 cs
              res = H.apply (H.newHeckeOperator 1 12) f 10
          H.coeffs res @?= cs
      , testCase "test_deligne_bound" $
          assertBool "deligne" (H.deligneBoundHolds 24 2 12)
      ]
  , testGroup "ramanujan-ops::qseries"
      [ testCase "test_q_integer_at_1" $ Q.qInteger 5 1 @?= 5
      , testCase "test_q_pochhammer_n0" $ Q.qPochhammer 1 (1 % 2) 0 @?= 1
      , testCase "test_rogers_ramanujan_small_q" $
          assertBool "rr" (Q.rogersRamanujanCheck (1 % 10) 20)
      ]
  , testGroup "true-entropy"
      [ testCase "test_uniform_entropy" $ do
          let h = TE.shannonEntropyExact [1, 1] 256
          assertBool "|h-1| < 1e-10" (abs (h - 1) < 1 % 10000000000)
      , testCase "test_certain_entropy" $ do
          let h = TE.shannonEntropyExact [1, 0] 256
          assertBool "|h| < 1e-10" (abs h < 1 % 10000000000)
      , testCase "test_interval_contains_point" $ do
          let counts = [3, 1, 2, 4]
              hPoint = TE.shannonEntropyExact counts 256
              (hLo, hHi) = TE.shannonEntropyInterval counts 256
          assertBool "lo <= point" (hLo <= hPoint)
          assertBool "point <= hi" (hPoint <= hHi)
      , testCase "test_symbolic_terms_count" $
          length (TE.shannonEntropySymbolic [1, 2, 3]) @?= 4
      ]
  , testGroup "logic/factor_synthesis.pl"
      [ testCase "hecke_synthesis" $
          fmap FS.ast (FS.synthesizeFactor (FS.HeckeCorrI 11 2)) @?= Just (FS.Ast "hecke" 11 2)
      , testCase "partition_synthesis" $
          fmap FS.ast (FS.synthesizeFactor (FS.PartitionVolI 20)) @?= Just (FS.Ast "partition" 20 0)
      ]
  , testGroup "lean/Quantabeta/Validation.lean"
      [ testCase "phi_approx_property" $ assertBool "phi > 1" (V.phi > 1) ]
  ]
