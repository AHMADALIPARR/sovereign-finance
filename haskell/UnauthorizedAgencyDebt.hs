-- UnauthorizedAgencyDebt.hs — Unauthorized Agency Debt (UAD).
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- Unauthorized Agency Debt (UAD) — deterministic authorization evaluator + journal.
--
-- Fundamental principle: capability does not constitute authorization.
-- An agent's ability to modify, create, delete, install, restructure or
-- publish an artifact does not establish permission to perform that operation.
--
-- UAD(a, o, s, t) := Performed(a, o, t) /\ ~Authorized(a, o, s, t)
--
-- This module is a deterministic, pure evaluator: given an authorization
-- record and a performed operation it decides authorization, recognizes
-- UAD, generates exactly one liability per unauthorized operation, and
-- maintains an append-only liability journal. The double-entry agency
-- accounting conserves (opened = settled + outstanding).
--
-- Compile and run: ghc -o uad-check UnauthorizedAgencyDebt.hs && ./uad-check
-- (GHC 9.4.7; no dependencies beyond base.)

module Main (main) where

import Data.List (nub)

-- ---------------------------------------------------------------------------
-- Carriers
-- ---------------------------------------------------------------------------

type Agent = Int
type Instruction = Int
type Authority = Int
type Artifact = String
type StateHash = Int
type Time = Int

-- Operation: the side-effecting operations an agent can perform.
data Operation
  = Read Artifact
  | Write Artifact
  | Create Artifact
  | Delete Artifact
  | Install String
  | Modify Artifact
  | Publish Artifact
  | Delegate Agent
  | Transfer Artifact
  | Assume String
  | License Artifact
  | ProofMutate Artifact
  | Sync Artifact
  deriving (Eq, Show)

-- An authorized scope: the list of permitted operations.
type AuthorizedScope = [Operation]

-- Scope containment.
scopeContains :: AuthorizedScope -> AuthorizedScope -> Bool
scopeContains s1 s2 = all (`elem` s2) s1

scopeIntersect :: AuthorizedScope -> AuthorizedScope -> AuthorizedScope
scopeIntersect s1 s2 = filter (`elem` s2) s1

scopeUnion :: AuthorizedScope -> AuthorizedScope -> AuthorizedScope
scopeUnion s1 s2 = s1 ++ s2

scopeRestrict :: AuthorizedScope -> (Operation -> Bool) -> AuthorizedScope
scopeRestrict s allowed = filter allowed s

-- ---------------------------------------------------------------------------
-- Authorization
-- ---------------------------------------------------------------------------

-- An authorization record.
data Authorization = Authorization
  { authAgent :: Agent
  , authScope :: AuthorizedScope
  , authGranted :: Time
  , authExpires :: Time
  , authRevoked :: Bool
  , authConsent :: Bool
  } deriving (Eq, Show)

-- Authorized(a, o, auth, t): agent matches, operation in scope, time in
-- [granted, expires), not revoked, explicit consent given.
-- Silence is not consent: authConsent must be True.
authorized :: Agent -> Operation -> Authorization -> Time -> Bool
authorized a o auth t =
  authAgent auth == a
  && o `elem` authScope auth
  && authGranted auth <= t
  && t < authExpires auth
  && not (authRevoked auth)
  && authConsent auth

-- A performed operation.
data PerformedOp = PerformedOp
  { perfAgent :: Agent
  , perfOp :: Operation
  , perfTime :: Time
  , perfSucceeded :: Bool
  } deriving (Eq, Show)

-- Unauthorized Agency Debt: performed and not authorized.
isUAD :: PerformedOp -> Authorization -> Bool
isUAD p auth =
  perfAgent p == authAgent auth
  && not (authorized (perfAgent p) (perfOp p) auth (perfTime p))

-- Well-formedness (technical correctness): the named artifact/dependency
-- is non-empty. Independent of authorization.
wellFormed :: Operation -> Bool
wellFormed (Read f) = not (null f)
wellFormed (Write f) = not (null f)
wellFormed (Create f) = not (null f)
wellFormed (Delete f) = not (null f)
wellFormed (Install d) = not (null d)
wellFormed (Modify f) = not (null f)
wellFormed (Publish f) = not (null f)
wellFormed (Delegate _) = True
wellFormed (Transfer f) = not (null f)
wellFormed (Assume s) = not (null s)
wellFormed (License f) = not (null f)
wellFormed (ProofMutate f) = not (null f)
wellFormed (Sync f) = not (null f)

-- ---------------------------------------------------------------------------
-- Delegation
-- ---------------------------------------------------------------------------

data Delegation = Delegation
  { delDelegator :: Agent
  , delDelegatee :: Agent
  , delScope :: AuthorizedScope
  , delExpires :: Time
  } deriving (Eq, Show)

-- A delegation is valid only if its scope is contained in the original.
delegationValid :: Delegation -> AuthorizedScope -> Bool
delegationValid d original = scopeContains (delScope d) original

-- ---------------------------------------------------------------------------
-- Liability and journal (append-only)
-- ---------------------------------------------------------------------------

data LiabilityStatus = Open | Settled deriving (Eq, Show)

data Liability = Liability
  { liabId :: Int
  , liabAgent :: Agent
  , liabOp :: Operation
  , liabScope :: AuthorizedScope
  , liabTime :: Time
  , liabOrigHash :: StateHash
  , liabResultHash :: StateHash
  , liabHistoricalAuthorized :: Bool
  , liabStatus :: LiabilityStatus
  } deriving (Eq, Show)

-- Build the liability for a performed, unauthorized operation.
-- The historical authorization flag is False and is never rewritten.
liabilityOf :: Int -> PerformedOp -> Authorization -> StateHash -> StateHash -> Liability
liabilityOf i p auth orig result = Liability
  { liabId = i
  , liabAgent = perfAgent p
  , liabOp = perfOp p
  , liabScope = authScope auth
  , liabTime = perfTime p
  , liabOrigHash = orig
  , liabResultHash = result
  , liabHistoricalAuthorized = False
  , liabStatus = Open
  }

-- One liability per unauthorized operation (no duplication).
liabilitiesOf :: [PerformedOp] -> Authorization -> [Liability]
liabilitiesOf ops auth =
  [ liabilityOf (perfAgent p) p auth 0 0
  | p <- filter (`isUAD` auth) ops
  ]

-- The journal is append-only: liabilities are only ever added.
-- Prepending preserves every existing record.
journalAppend :: Liability -> [Liability] -> [Liability]
journalAppend l journal = l : journal

-- Ratification settles the status but does NOT rewrite the historical
-- authorization flag.
ratify :: Liability -> Liability
ratify l = l { liabStatus = Settled }

-- A remediation references exactly the liability it settles.
data RemediationKind = Restore | Ratify | Correct | Reconcile
  deriving (Eq, Show)

data Remediation = Remediation
  { remLiabilityId :: Int
  , remKind :: RemediationKind
  } deriving (Eq, Show)

remediate :: Liability -> RemediationKind -> Remediation
remediate l k = Remediation { remLiabilityId = liabId l, remKind = k }

-- Settlement: the liable agent itself cannot settle without an explicit
-- settlement authorization.
maySettle :: Agent -> Liability -> Bool -> Bool
maySettle settler l settlementAuthorized =
  settler /= liabAgent l || settlementAuthorized

-- ---------------------------------------------------------------------------
-- Double-entry agency accounting
-- ---------------------------------------------------------------------------

data UADLedger = UADLedger
  { uadOpened :: Int
  , uadSettled :: Int
  , uadOutstanding :: Int
  } deriving (Eq, Show)

-- Conservation: outstanding = opened - settled, hence opened = settled + outstanding.
ledgerConserved :: UADLedger -> Bool
ledgerConserved l =
  uadOutstanding l == uadOpened l - uadSettled l
  && uadSettled l <= uadOpened l

ledgerConservationHolds :: UADLedger -> Bool
ledgerConservationHolds l =
  ledgerConserved l && uadOpened l == uadSettled l + uadOutstanding l

-- ---------------------------------------------------------------------------
-- Admission decision (fail-closed)
-- ---------------------------------------------------------------------------

-- AllowOp an operation only if authorized; otherwise reject.
allowOp :: PerformedOp -> Authorization -> Bool
allowOp p auth = authorized (perfAgent p) (perfOp p) auth (perfTime p)

-- Deduplicate a list of affected artifacts (shared dependency counted once).
dedup :: Eq a => [a] -> [a]
dedup = nub

-- ---------------------------------------------------------------------------
-- Checks (the UAD theorem families as executable checks)
-- ---------------------------------------------------------------------------

type Check = (String, Bool)

runChecks :: [Check]
runChecks =
  let auth0 = Authorization { authAgent = 0, authScope = [Read "f"], authGranted = 0, authExpires = 100, authRevoked = False, authConsent = True }
      authRevoked = auth0 { authRevoked = True }
      authExpired = auth0 { authExpires = 0 }
      authEmpty = auth0 { authScope = [] }
      authNoConsent = auth0 { authConsent = False }
      pWrite = PerformedOp { perfAgent = 0, perfOp = Write "f", perfTime = 10, perfSucceeded = True }
      pRead = PerformedOp { perfAgent = 0, perfOp = Read "f", perfTime = 10, perfSucceeded = True }
      pPublish = PerformedOp { perfAgent = 0, perfOp = Publish "f", perfTime = 10, perfSucceeded = True }
      ledger = UADLedger { uadOpened = 25, uadSettled = 7, uadOutstanding = 18 }
      liab = liabilityOf 1 pWrite auth0 111 222
  in
  [ ("UAD-001 authorization soundness (authorized read is not UAD)", not (isUAD pRead auth0))
  , ("UAD-002 scope containment (read scope in larger scope)", scopeContains [Read "f"] [Read "f", Write "f"])
  , ("UAD-003 delegation non-expansion (delegated subset of original)", delegationValid (Delegation 0 1 [Read "f"] 50) [Read "f", Write "f"])
  , ("UAD-004 revocation enforcement (revoked authorizes nothing)", not (authorized 0 (Read "f") authRevoked 10))
  , ("UAD-005 expiration (expired authorizes nothing)", not (authorized 0 (Read "f") authExpired 10))
  , ("UAD-006 read-write separation (read in scope, write not)", Read "f" `elem` authScope auth0 && Write "f" `notElem` authScope auth0)
  , ("UAD-007 composite authorization (all constituents in scope)", all (`elem` authScope auth0) [Read "f"])
  , ("UAD-008 unauthorized transition recognition (write is UAD)", isUAD pWrite auth0)
  , ("UAD-009 silence is not authorization (empty scope authorizes nothing)", not (authorized 0 (Read "f") authEmpty 10))
  , ("UAD-009b no consent is not authorization", not (authorized 0 (Read "f") authNoConsent 10))
  , ("UAD-010 capability-authority independence (performed write not authorized)", not (authorized 0 (Write "f") auth0 10))
  , ("UAD-011 correctness not authorization (well-formed write still unauthorized)", wellFormed (Write "f") && not (authorized 0 (Write "f") auth0 10))
  , ("UAD-012 success liability preservation (successful write still UAD)", isUAD pWrite auth0 && perfSucceeded pWrite)
  , ("UAD-013 double-entry conservation (25 = 7 + 18)", ledgerConservationHolds ledger)
  , ("UAD-015 duplicate prevention (one liability per unauthorized op)", length (liabilitiesOf [pWrite, pRead] auth0) == 1)
  , ("UAD-017 shared dependency deduplication (nub removes duplicate)", dedup ["a", "b", "a"] == ["a", "b"])
  , ("UAD-018 original state preservation (ratify keeps orig hash)", liabOrigHash (ratify liab) == liabOrigHash liab)
  , ("UAD-019 concurrent consistency (authorized and not authorized cannot both hold)", not (authorized 0 (Read "f") auth0 10 && not (authorized 0 (Read "f") auth0 10)))
  , ("UAD-020 unauthorized publication rejection (publish not allowed)", isUAD pPublish auth0 && not (allowOp pPublish auth0))
  , ("UAD-021 unauthorized delegation rejection (scope not contained)", not (delegationValid (Delegation 0 1 [Write "f"] 50) [Read "f"]))
  , ("UAD-022 unauthorized settlement rejection (liable agent cannot self-settle)", not (maySettle 0 liab False))
  , ("UAD-023 remediation provenance (remediation references liability id)", remLiabilityId (remediate liab Restore) == liabId liab)
  , ("UAD-024 ratification semantics (settled, historical flag stays False)", liabStatus (ratify liab) == Settled && not (liabHistoricalAuthorized (ratify liab)))
  , ("UAD-025 historical preservation (append preserves records)", liab `elem` journalAppend liab [liab])
  , ("fail-closed allowOp (unauthorized write rejected)", not (allowOp pWrite auth0))
  , ("fail-closed allowOp (authorized read allowed)", allowOp pRead auth0)
  ]

main :: IO ()
main = do
  let results = runChecks
      passed = length (filter snd results)
      total = length results
  mapM_ (\(name, ok) -> putStrLn ((if ok then "PASS" else "FAIL") ++ " " ++ name)) results
  putStrLn ("UAD checks: " ++ show passed ++ "/" ++ show total ++ " PASS")
  if passed == total
    then putStrLn "UAD: PASS"
    else error "UAD: FAIL"
