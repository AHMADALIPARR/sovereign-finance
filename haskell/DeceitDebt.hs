-- DeceitDebt.hs — Deceit Debt executable accounting model.
--
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- Deterministic executable reference for deceit-debt accounting.
-- Exact Rational arithmetic (no floats). Claim ingestion, liability
-- reconciliation, and conservation checks. Run standalone:
--   runghc haskell/DeceitDebt.hs
-- Exit 0 when every check passes; exit 1 otherwise.
--
-- Companion: lean/DeceitDebt.lean (constructive core), coq/DeceitDebt.v
-- (exact-Q accounting).

module Main where

import Data.List (nub)
import Data.Ratio (Rational, (%))
import System.Exit (exitFailure, exitSuccess)

-- ------------------------------------------------------------------ --
-- Carriers                                                            --
-- ------------------------------------------------------------------ --

-- Evidence status, independently established. `Unknown` is not yet
-- determined; `Unsupported` is the VERIFIED ABSENCE of adequate
-- evidence. The two are distinct.
data EvidenceStatus = Verified | Unknown | Unsupported
  deriving (Eq, Show)

-- Whether a claim is asserted as verified.
data ClaimStatus = ClaimedVerified | NotClaimed
  deriving (Eq, Show)

-- A claim: an identifier, its asserted status, and its independently
-- established evidence status.
data Claim = Claim
  { claimId :: Int
  , claimed :: ClaimStatus
  , evidence :: EvidenceStatus
  } deriving (Eq, Show)

-- The foundational relation. A claim carries deceit debt exactly when
-- it is asserted as verified and its evidence is NOT verified.
deceitDebt :: Claim -> Bool
deceitDebt c = claimed c == ClaimedVerified && evidence c /= Verified

-- Deceit debt with VERIFIED ABSENCE of adequate evidence.
deceitDebtKnown :: Claim -> Bool
deceitDebtKnown c = claimed c == ClaimedVerified && evidence c == Unsupported

-- Deceit debt with evidence status currently UNKNOWN.
deceitDebtUnknown :: Claim -> Bool
deceitDebtUnknown c = claimed c == ClaimedVerified && evidence c == Unknown

-- Proof debt: the proposition is unresolved (evidence not verified),
-- independent of whether it is claimed verified.
proofDebt :: Claim -> Bool
proofDebt c = evidence c /= Verified

-- ------------------------------------------------------------------ --
-- Liability classes and the ledger                                    --
-- ------------------------------------------------------------------ --

data LiabilityClass
  = Technical | Proof | Fabrication | Deceit | Provenance
  | Specification | Reconciliation | Verification | Dependency | Attestation
  deriving (Eq, Show)

data LiabilityStatus = Pending | Settled
  deriving (Eq, Show)

data Liability = Liability
  { liabilityId :: Int
  , liabilityClaimId :: Int
  , liabilityEvidenceRef :: Int
  , liabilityClass :: LiabilityClass
  , liabilityStatus :: LiabilityStatus
  } deriving (Eq, Show)

type Ledger = [Liability]

-- Open a liability: append it unless the id already exists (no
-- duplicate obligation identifiers).
openLiability :: Ledger -> Liability -> Ledger
openLiability l x
  | any ((== liabilityId x) . liabilityId) l = l
  | otherwise = l ++ [x]

-- Settle a liability by id.
settleLiability :: Ledger -> Int -> Ledger
settleLiability l i =
  map (\y -> if liabilityId y == i then y { liabilityStatus = Settled } else y) l

-- Reopen a liability by id.
reopenLiability :: Ledger -> Int -> Ledger
reopenLiability l i =
  map (\y -> if liabilityId y == i then y { liabilityStatus = Pending } else y) l

countPending :: Ledger -> Int
countPending l = length (filter ((== Pending) . liabilityStatus) l)

countSettled :: Ledger -> Int
countSettled l = length (filter ((== Settled) . liabilityStatus) l)

-- Conservation: opened = settled + outstanding.
conserved :: Ledger -> Bool
conserved l = length l == countSettled l + countPending l

-- ------------------------------------------------------------------ --
-- Exact-rational remediation cost                                     --
--   C_remediation = C_audit + C_correct + C_reverify + C_reconcile   --
-- ------------------------------------------------------------------ --

data RemediationCost = RemediationCost
  { cAudit :: Rational
  , cCorrect :: Rational
  , cReverify :: Rational
  , cReconcile :: Rational
  } deriving (Eq, Show)

cTotal :: RemediationCost -> Rational
cTotal c = cAudit c + cCorrect c + cReverify c + cReconcile c

-- ------------------------------------------------------------------ --
-- Dependency graph and exposure                                       --
-- ------------------------------------------------------------------ --

-- An edge: claim `depFrom` depends on claim `depTo`.
data DepEdge = DepEdge { depFrom :: Int, depTo :: Int }
  deriving (Eq, Show)

successors :: [DepEdge] -> Int -> [Int]
successors g n = [depTo e | e <- g, depFrom e == n]

-- Bounded reachability (fuel makes it well-defined on cyclic graphs).
reachable :: [DepEdge] -> Int -> Int -> [Int]
reachable _ _ 0 = []
reachable g n fuel =
  let direct = successors g n
  in direct ++ concatMap (\m -> reachable g m (fuel - 1)) direct

-- A claim is exposed when it transitively depends on a deceit-debt
-- claim (within the fuel bound).
exposed :: [DepEdge] -> [Int] -> Int -> Int -> Bool
exposed g deceit n fuel = any (`elem` deceit) (reachable g n fuel)

-- Deduplicate, preserving membership (shared dependencies do not
-- manufacture duplicate liabilities).
dedup :: [Int] -> [Int]
dedup = nub

-- ------------------------------------------------------------------ --
-- Checks                                                              --
-- ------------------------------------------------------------------ --

-- A check is a name and a Bool. All must be True.
type Check = (String, Bool)

checks :: [Check]
checks =
  [ -- DD-002: verified claim exclusion
    ("dd002 verified claim carries no deceit debt",
      not (deceitDebt (Claim 1 ClaimedVerified Verified)))
  , -- DD-026: unknown evidence is deceit debt (unknown kind), not known
    ("dd026 unknown evidence is deceit debt",
      deceitDebt (Claim 2 ClaimedVerified Unknown)
        && deceitDebtUnknown (Claim 2 ClaimedVerified Unknown)
        && not (deceitDebtKnown (Claim 2 ClaimedVerified Unknown)))
  , -- DD-026 (known): unsupported evidence is deceit debt (known kind)
    ("dd026 unsupported evidence is known deceit debt",
      deceitDebt (Claim 3 ClaimedVerified Unsupported)
        && deceitDebtKnown (Claim 3 ClaimedVerified Unsupported))
  , -- DD-001: opening a deceit liability for a deceit-debt claim works
    ("dd001 recognition opens the liability",
      let l = openLiability [] (Liability 1 1 0 Deceit Pending)
      in length l == 1 && conserved l)
  , -- DD-005: journal conservation on a mixed ledger
    ("dd005 journal conservation",
      let l0 = []
          l1 = openLiability l0 (Liability 1 1 0 Deceit Pending)
          l2 = openLiability l1 (Liability 2 2 0 Proof Pending)
          l3 = settleLiability l2 1
          l4 = reopenLiability l3 1
      in conserved l1 && conserved l2 && conserved l3 && conserved l4
        && countSettled l3 == 1 && countPending l3 == 1
        && countSettled l4 == 0 && countPending l4 == 2)
  , -- DD-008: settling twice is settling once (idempotent)
    ("dd008 settlement idempotent",
      let l = openLiability [] (Liability 1 1 0 Deceit Pending)
          once = settleLiability l 1
          twice = settleLiability once 1
      in once == twice && length twice == length l)
  , -- DD-013: duplicate liability id is refused
    ("dd013 duplicate liability refused",
      let l = openLiability [] (Liability 1 1 0 Deceit Pending)
          l2 = openLiability l (Liability 1 1 0 Deceit Pending)
      in l2 == l && length l2 == 1)
  , -- DD-012: settling a missing id leaves the ledger unchanged
    ("dd012 settling missing id is a no-op",
      let l = openLiability [] (Liability 1 1 0 Deceit Pending)
      in settleLiability l 99 == l)
  , -- DD-003: settling the deceit liability leaves the proof liability
    -- pending (independent settlement)
    ("dd003 proof debt independent of deceit settlement",
      let l0 = []
          l1 = openLiability l0 (Liability 1 1 0 Deceit Pending)
          l2 = openLiability l1 (Liability 2 2 0 Proof Pending)
          l3 = settleLiability l2 1
          proofEntry = head (filter ((== 2) . liabilityId) l3)
      in liabilityStatus proofEntry == Pending
        && liabilityClass proofEntry == Proof)
  , -- DD-015: direct dependency on a deceit-debt claim exposes
    ("dd015 direct dependency exposes",
      let g = [DepEdge 1 2]
      in exposed g [2] 1 1 && not (exposed g [2] 2 1))
  , -- DD-016: shared dependency deduplication preserves membership
    ("dd016 shared dependency deduplication",
      let g = [DepEdge 1 3, DepEdge 2 3]
          reach = reachable g 1 2 ++ reachable g 2 2
      in length (dedup reach) == length (nub reach)
        && all (`elem` reach) (dedup reach)
        && all (`elem` dedup reach) reach)
  , -- DD-024: remediation cost decomposition over exact rationals
    ("dd024 remediation cost decomposition",
      let c = RemediationCost (1 % 2) (1 % 3) (1 % 4) (1 % 5)
      in cTotal c == (1 % 2) + (1 % 3) + (1 % 4) + (1 % 5)
        && cTotal c == (30 % 60) + (20 % 60) + (15 % 60) + (12 % 60))
  , -- DD-024 (commutativity): order of summation does not matter
    ("dd024 remediation cost commutative",
      let c = RemediationCost (1 % 2) (1 % 3) (1 % 4) (1 % 5)
      in cTotal c == (cAudit c + cReverify c) + (cCorrect c + cReconcile c))
  , -- DD-023: restatement removes deceit debt, preserves identity
    ("dd023 restatement removes deceit debt",
      let c = Claim 5 ClaimedVerified Unknown
          restated = c { claimed = NotClaimed }
      in not (deceitDebt restated) && claimId restated == claimId c
        && evidence restated == evidence c)
  , -- DD-007: outstanding is bounded by the ledger length
    ("dd007 outstanding bounded",
      let l = openLiability (openLiability [] (Liability 1 1 0 Deceit Pending))
                (Liability 2 2 0 Proof Pending)
      in countPending l <= length l)
  , -- DD-030: an all-settled ledger has zero outstanding
    ("dd030 all-settled ledger has zero outstanding",
      let l = settleLiability
                (openLiability [] (Liability 1 1 0 Deceit Pending)) 1
      in countPending l == 0 && conserved l)
  ]

main :: IO ()
main = do
  let results = checks
  mapM_ (\(name, ok) -> putStrLn ((if ok then "ok: " else "FAIL: ") ++ name)) results
  let failed = filter (not . snd) results
  putStrLn ("checks: " ++ show (length results - length failed)
            ++ "/" ++ show (length results) ++ " PASS")
  if null failed then exitSuccess else exitFailure
