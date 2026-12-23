{- BudgetVariance.hs -- Sovereign Finance exact-rational budget variance
   and rational ledger check.  No floating point anywhere: amounts are
   integer cents (Integer, arbitrary precision) and variancePct is an
   exact Rational (Data.Ratio), serialised as numerator%denominator.

   Sign convention (schema): negative variancePct = over budget.
     varianceCents = budgetCents - actualCents
     variancePct   = varianceCents * 100 / budgetCents   (exact)
   budgetCents <= 0: variancePct is UNDEFINED.  It is rejected, never
   reported as 0 (the C# BudgetVariance defect: budget<=0 -> 0.0).

   Threshold comparison is exact rational comparison; no rounding.

   Usage:
     budget-variance variance BUDGET_CENTS ACTUAL_CENTS [THR_NUM THR_DEN]
     budget-variance rational-check FILE
     budget-variance counts VO LEAN LEAN16 RESIDUAL [REPAIR TIMEOUT]

   rational-check input, one posting per line, TAB or space separated:
     RATIONAL <txn> <unit> <D|C> <num> <den>
   Debit adds num%den, credit subtracts it.  Every (txn,unit) group
   must sum to exactly 0%1, a txn must use exactly one unit, den=0 is
   a clean FAIL, decimal/exponent tokens are rejected (never coerced),
   and an empty file is NOT_ESTABLISHED, never balanced-zero.
   Numerators/denominators are arbitrary precision (beyond 18 digits).

   Exit: 0 ok, 2 rejected/undefined, 3 usage or unreadable input. -}

module Main (main) where

import Data.Char (isDigit)
import Data.List (groupBy, intercalate, nub, sortOn)
import Data.Ratio (Rational, denominator, numerator, (%))
import System.Environment (getArgs)
import System.Exit (ExitCode (ExitFailure), exitWith)
import System.IO (hPutStrLn, stderr)

main :: IO ()
main = do
  args <- getArgs
  case args of
    ("variance" : rest)       -> cmdVariance rest
    ("rational-check" : [f])  -> cmdRational f
    ("counts" : rest)         -> cmdCounts rest
    _ -> do
      hPutStrLn stderr
        "USAGE: budget-variance variance BUDGET ACTUAL [THR_NUM THR_DEN] | rational-check FILE | counts VO LEAN LEAN16 RESIDUAL [REPAIR TIMEOUT]"
      exitWith (ExitFailure 3)

failWith :: String -> IO a
failWith msg = do
  putStrLn ("FAIL " ++ msg)
  exitWith (ExitFailure 2)

-- | Strict integer token: optional leading '-', then 1+ digits.
-- Rejects decimals, exponents, '+', spaces and empty strings, so a
-- value like 0.1 or 1e3 can never be silently coerced.
readIntStrict :: String -> Maybe Integer
readIntStrict s =
  case s of
    ('-' : ds) | ok ds -> Just (negate (read ds))
    ds         | ok ds -> Just (read ds)
    _                  -> Nothing
  where
    ok ds = not (null ds) && all isDigit ds

needInt :: String -> String -> IO Integer
needInt label tok =
  case readIntStrict tok of
    Just n  -> pure n
    Nothing -> failWith ("NON_INTEGER " ++ label ++ "=" ++ tok)

showRat :: Rational -> String
showRat r = show (numerator r) ++ "%" ++ show (denominator r)

cmdVariance :: [String] -> IO ()
cmdVariance args = do
  (budgetTok, actualTok, mThr) <- case args of
    [b, a]          -> pure (b, a, Nothing)
    [b, a, tn, td]  -> pure (b, a, Just (tn, td))
    _ -> do hPutStrLn stderr "USAGE: variance BUDGET_CENTS ACTUAL_CENTS [THR_NUM THR_DEN]"
            exitWith (ExitFailure 3)
  budget <- needInt "budget_cents" budgetTok
  actual <- needInt "actual_cents" actualTok
  if budget <= 0
    then failWith ("VARIANCE_UNDEFINED budget_cents=" ++ show budget)
    else pure ()
  let variance = budget - actual
      pct      = (variance * 100) % budget :: Rational
      label | actual > budget = "OVER_BUDGET"
            | actual < budget = "UNDER_BUDGET"
            | otherwise       = "ON_BUDGET"
  putStrLn ("budget_cents=" ++ show budget)
  putStrLn ("actual_cents=" ++ show actual)
  putStrLn ("variance_cents=" ++ show variance)
  putStrLn ("variancePct=" ++ showRat pct)
  putStrLn ("variancePct_num=" ++ show (numerator pct))
  putStrLn ("variancePct_den=" ++ show (denominator pct))
  putStrLn ("variance_label=" ++ label)
  case mThr of
    Nothing -> pure ()
    Just (tnTok, tdTok) -> do
      tn <- needInt "threshold_num" tnTok
      td <- needInt "threshold_den" tdTok
      if td == 0
        then failWith "THRESHOLD_DEN_ZERO"
        else pure ()
      let thr = tn % td :: Rational
      putStrLn ("thresholdPct=" ++ showRat thr)
      -- Exact comparison of |variancePct| against the threshold.
      putStrLn ("threshold=" ++ if abs pct > thr then "EXCEEDED" else "WITHIN")

data Posting = Posting
  { pTxn  :: String
  , pUnit :: String
  , pSide :: Char
  , pAmt  :: Rational
  } deriving (Show)

parsePosting :: String -> IO (Maybe Posting)
parsePosting line
  | null (words line) = pure Nothing
  | otherwise =
      case words (map tabToSpace line) of
        ["RATIONAL", txn, unit, [side], numTok, denTok]
          | side == 'D' || side == 'C' -> do
              num <- needInt "num" numTok
              den <- needInt "den" denTok
              if den == 0
                then failWith ("DEN_ZERO txn=" ++ txn)
                else pure (Just (Posting txn unit side (num % den)))
        _ -> failWith ("BAD_RATIONAL_LINE " ++ line)
  where
    tabToSpace '\t' = ' '
    tabToSpace c    = c

cmdRational :: FilePath -> IO ()
cmdRational path = do
  contents <- readFile path
  parsed <- mapM parsePosting (lines contents)
  let postings = [p | Just p <- parsed]
  if null postings
    then failWith "RATIONAL_NOT_ESTABLISHED empty"
    else pure ()
  -- One unit per transaction: cross-unit netting to zero is rejected.
  let txns = nub (map pTxn postings)
  mapM_ (\txn ->
           let units = nub [pUnit p | p <- postings, pTxn p == txn]
           in if length units > 1
                then failWith ("CROSS_UNIT txn=" ++ txn
                                 ++ " units=" ++ intercalate "," units)
                else pure ()) txns
  let groups = groupBy (\a b -> pTxn a == pTxn b && pUnit a == pUnit b)
                 (sortOn (\p -> (pTxn p, pUnit p)) postings)
      signed p = if pSide p == 'D' then pAmt p else negate (pAmt p)
  mapM_ (\g -> do
           let total = sum (map signed g)
               txn   = pTxn (head g)
               unit  = pUnit (head g)
           putStrLn ("txn=" ++ txn ++ " unit=" ++ unit
                       ++ " rational_sum=" ++ showRat total
                       ++ " balanced=" ++ show (total == 0))
           if total /= 0
             then failWith ("RATIONAL_UNBALANCED txn=" ++ txn
                              ++ " sum=" ++ showRat total)
             else pure ()) groups
  putStrLn ("RATIONAL_BALANCED txns=" ++ show (length groups))

-- | Count partition check.  Targets 889/41/16/133 are a comparison
-- only; the printed totals are computed from the supplied counts.
-- Overlapping credit cannot be detected from counts alone -- that is
-- the importer's per-record double-count guard, not this check.
cmdCounts :: [String] -> IO ()
cmdCounts args = do
  nums <- mapM (needInt "count") args
  case nums of
    [vo, lean, lean16, residual] -> report vo lean lean16 residual Nothing
    [vo, lean, lean16, residual, repair, timeout] ->
      report vo lean lean16 residual (Just (repair, timeout))
    _ -> do hPutStrLn stderr "USAGE: counts VO LEAN LEAN16 RESIDUAL [REPAIR TIMEOUT]"
            exitWith (ExitFailure 3)
  where
    report vo lean lean16 residual mExtra = do
      let execTotal = vo + lean + lean16
          inventory = execTotal + residual
      putStrLn ("vo=" ++ show vo ++ " lean=" ++ show lean
                  ++ " lean16=" ++ show lean16
                  ++ " exec=" ++ show execTotal
                  ++ " residual=" ++ show residual
                  ++ " inventory=" ++ show inventory)
      case mExtra of
        Just (repair, timeout) ->
          putStrLn ("lean_individual=" ++ show (lean + repair + timeout)
                      ++ " lean_port=" ++ show lean
                      ++ " lean_repair=" ++ show repair
                      ++ " lean_timeout=" ++ show timeout)
        Nothing -> pure ()
      if vo == 889 && lean == 41 && lean16 == 16 && residual == 133
           && execTotal == 946 && inventory == 1079
        then putStrLn "COUNTS=COMPLETE counts_only_not_adjudication=1"
        else failWith "COUNTS_INCOMPLETE counts_only_not_adjudication=1"
