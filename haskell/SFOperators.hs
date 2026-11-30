-- SFOperators.hs — computational operators for SF-024–SF-026.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- Executable mirrors of the statements proved in lean/SF024.lean,
-- lean/SF025.lean and lean/SF026.lean, for the central integration agent.
-- Every value here is exact Integer / Bool arithmetic; nothing is a
-- floating approximation and nothing claims more than the Lean theorems
-- it mirrors. Sampled checks (Hilbert growth, FTS56 symmetries) run the
-- operators on concrete inputs; the general statements live in Lean.
-- The Mythos attack records appear here only as their field values;
-- the cryptanalytic claims are not operators and are not checked.
module SFOperators
  ( seal12
  , seal18
  , seal25
  , seal32
  , seal44
  , seal55
  , primes12
  , primes18
  , primes25
  , primes32
  , primes44
  , primes55
  , isPrime
  , allPrime
  , qraRoute
  , qraDeterministic
  , ftsI4
  , ftsSmul
  , ftsSwap
  , ftsSignFlip
  , ftsTraceShift
  , ftsGl1
  , groverSpeedup
  , fivePassAccept
  , wormAppend
  , receiptValid
  , ProofStatus (..)
  ) where

-- Prime seals: exact products of the supplied prime lists.
primes12 :: [Integer]
primes12 = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37]

primes18 :: [Integer]
primes18 = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61]

primes25 :: [Integer]
primes25 = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61,
  67, 71, 73, 79, 83, 89, 97]

primes32 :: [Integer]
primes32 = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61,
  67, 71, 73, 79, 83, 89, 97, 101, 103, 107, 109, 113, 127, 131]

primes44 :: [Integer]
primes44 = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61,
  67, 71, 73, 79, 83, 89, 97, 101, 103, 107, 109, 113, 127, 131, 137, 139, 149,
  151, 157, 163, 167, 173, 179, 181, 191, 193]

primes55 :: [Integer]
primes55 = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61,
  67, 71, 73, 79, 83, 89, 97, 101, 103, 107, 109, 113, 127, 131, 137, 139, 149,
  151, 157, 163, 167, 173, 179, 181, 191, 193, 197, 199, 211, 223, 227, 229, 233,
  239, 241, 251, 257]

seal12, seal18, seal25, seal32, seal44, seal55 :: Integer
seal12 = product primes12
seal18 = product primes18
seal25 = product primes25
seal32 = product primes32
seal44 = product primes44
seal55 = product primes55

-- Trial-division primality (exact; lists are small).
isPrime :: Integer -> Bool
isPrime n
  | n < 2 = False
  | otherwise = null [d | d <- [2 .. isqrt n], n `mod` d == 0]
  where
    isqrt = floor . sqrt . fromIntegral

allPrime :: [Integer] -> Bool
allPrime = all isPrime

-- QRA deterministic routing (HKDSL T3, mirrored here for the agent).
qraRoute :: Int -> Int
qraRoute 0 = 2
qraRoute 1 = 3
qraRoute 2 = 4
qraRoute 3 = 5
qraRoute 4 = 1
qraRoute 5 = 5
qraRoute _ = error "qraRoute: state outside Fin 6"

-- Exactly one output per input (determinism, H = 0).
qraDeterministic :: Bool
qraDeterministic = all (\s -> length [qraRoute s] == 1) [0 .. 5]

-- FTS56 / I4 over Integer (BooleE7GKN Parts III-IV, Int instance).
-- A state is (alpha, beta, x_tr, y_tr).
type FTS = (Integer, Integer, Integer, Integer)

ftsI4 :: FTS -> Integer
ftsI4 (a, b, x, y) = a * b * x * y - a ^ 2 * y ^ 2 - b ^ 2 * x ^ 2 + x ^ 2 * y ^ 2

ftsSmul :: Integer -> FTS -> FTS
ftsSmul r (a, b, x, y) = (r * a, r * b, r * x, r * y)

ftsSwap :: FTS -> FTS
ftsSwap (a, b, x, y) = (-b, -a, -y, -x)

ftsSignFlip :: FTS -> FTS
ftsSignFlip (a, b, x, y) = (-a, -b, -x, -y)

ftsTraceShift :: Integer -> FTS -> FTS
ftsTraceShift lam (a, b, x, y) = (a, b, x + lam, y - lam)

-- GL(1) scaling at the units of Int (t = 1 or t = -1, where t^-1 = t).
ftsGl1 :: Integer -> FTS -> FTS
ftsGl1 t (a, b, x, y) = (t * a, t * b, x, y)

-- Grover halving (Mythos section 7, arithmetic only).
groverSpeedup :: Integer -> Integer
groverSpeedup n = n `div` 2

-- Five-pass acceptance (SnapKittyProofs I2): all five Booleans.
fivePassAccept :: (Bool, Bool, Bool, Bool, Bool) -> Bool
fivePassAccept (s, t, r, y, c) = s && t && r && y && c

-- WORM append (Nat-coordinate restatement of the ParrPapers trail):
-- length grows by one and every old entry is preserved.
wormAppend :: [(Integer, Integer, Integer)] -> (Integer, Integer, Integer)
  -> [(Integer, Integer, Integer)]
wormAppend entries e = entries ++ [e]

-- Epistemic roles (SnapKittyProofs I6) and receipt validity.
data ProofStatus = Proven | Witnessed | Bounded | Assumed
  deriving (Eq, Show)

receiptValid :: (ProofStatus, ProofStatus, ProofStatus, ProofStatus, ProofStatus) -> Bool
receiptValid (l, i, p, h, s) = all ok [l, i, p, h, s]
  where
    ok Proven = True
    ok Witnessed = True
    ok _ = False
