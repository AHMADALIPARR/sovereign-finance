-- Main.hs — QLAM -> Sovereign Finance bridge, protocol v1.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- Version negotiation is explicit and mandatory: the first non-comment
-- line MUST be exactly
--
--   QLAM-BRIDGE 1
--
-- Any other version, a missing header, or a malformed header is rejected
-- with exit status 2 before any transaction is read. There is no silent
-- downgrade and no default version.
--
-- Body directives, one per line (# comments and blanks ignored):
--   tx                              start a transaction block
--   UNIT ACCOUNT NUM DEN            entry, amount = NUM % DEN exact
--   carto STATE EVENT               CARTO lifecycle record (interface)
--   triton NUM DEN NUM DEN          TRITON scalar vs vector result;
--                                   both exact Rational, must be equal
--   cobol ACCOUNT NUM DEN NUM DEN   COBOL journal debit/credit pair;
--                                   exact Rational, must be equal
--   obligation settled|outstanding NAME...
--
-- Checks: single-unit tx, Ledger.balanced, per-unit ledgerTotal = 0,
-- HoloLedger.holographic, triton scalar = vector, cobol debit = credit.
-- Interface records are parsed and validated here; CARTO/TRITON/COBOL
-- execution itself happens in those systems, not in this bridge.
--
-- Build from repo root: ghc -O1 -Wall -ihaskell bridge/qlam/Main.hs -o qlam-bridge
module Main (main) where

import Data.List (groupBy, intercalate, nub, sortOn)
import Data.Ratio (denominator, numerator, (%))
import System.Environment (getArgs)
import System.Exit (ExitCode (ExitFailure), exitWith)
import System.IO (hPutStrLn, stderr)

import Currency (Money)
import HoloLedger
  ( Obligation (..), debtOpened, debtOutstanding, debtSettled
  , holographic, obligationTx )
import Ledger (Entry (..), Transaction, balanced, ledgerTotal)

bridgeVersion :: Int
bridgeVersion = 1

data UTx = UTx {utxUnit :: String, utxTx :: Transaction}

data Parsed = Parsed
  { pTxs :: [UTx]
  , pObligations :: [Obligation]
  , pCarto :: [(String, String)]
  , pTriton :: [(Money, Money)]
  , pCobol :: [(String, Money, Money)]
  }

main :: IO ()
main = do
  args <- getArgs
  input <- case args of
    [] -> getContents
    ["-"] -> getContents
    [f] -> readFile f
    _ -> die 2 "usage: qlam-bridge [FILE|-]"
  case negotiate (lines input) of
    Left err -> die 2 err
    Right body -> case parseBody body of
      Left err -> die 1 err
      Right parsed -> report parsed

die :: Int -> String -> IO a
die code msg = do
  hPutStrLn stderr ("FAIL " ++ msg)
  exitWith (ExitFailure code)

-- Version negotiation -----------------------------------------------------

negotiate :: [String] -> Either String [(Int, String)]
negotiate ls =
  case dropWhile ignorable numbered of
    [] -> Left "version negotiation failed: missing QLAM-BRIDGE header"
    ((n, raw) : rest) ->
      case words raw of
        ["QLAM-BRIDGE", vS] ->
          case reads vS of
            [(v, "")]
              | v == bridgeVersion -> Right rest
              | otherwise ->
                  Left
                    ( "version mismatch: peer=" ++ show v
                        ++ " bridge=" ++ show bridgeVersion
                        ++ " (line " ++ show n ++ ")"
                    )
            _ -> Left ("malformed version at line " ++ show n ++ ": " ++ raw)
        _ ->
          Left
            ( "version negotiation failed: first directive at line "
                ++ show n ++ " is not QLAM-BRIDGE header: " ++ raw
            )
  where
    numbered = zip [1 :: Int ..] ls
    ignorable (_, raw) = case words raw of
      [] -> True
      (w : _) -> head w == '#'

-- Body parsing --------------------------------------------------------------

data Acc = Acc
  { aDone :: [UTx]
  , aCur :: [(String, Entry)]
  , aObs :: [Obligation]
  , aCarto :: [(String, String)]
  , aTriton :: [(Money, Money)]
  , aCobol :: [(String, Money, Money)]
  , aOpen :: Bool
  }

parseBody :: [(Int, String)] -> Either String Parsed
parseBody body = do
  acc <- foldl step (Right (Acc [] [] [] [] [] [] False)) body
  acc' <- closeBlock acc
  let txs = reverse (aDone acc')
  if null txs
    then Left "no transactions in input"
    else
      Right
        ( Parsed txs (reverse (aObs acc')) (reverse (aCarto acc'))
            (reverse (aTriton acc')) (reverse (aCobol acc')) )
  where
    step (Left e) _ = Left e
    step (Right acc) (n, raw) =
      case words raw of
        [] -> Right acc
        (w : _)
          | head w == '#' -> Right acc
        ["tx"] -> do
          acc' <- closeBlock acc
          Right acc' {aOpen = True}
        ["carto", state, event] ->
          Right acc {aCarto = (state, event) : aCarto acc}
        ["triton", a, b, c, d] -> do
          scalar <- rat n a b
          vector <- rat n c d
          Right acc {aTriton = (scalar, vector) : aTriton acc}
        ["cobol", account, a, b, c, d] -> do
          debit <- rat n a b
          credit <- rat n c d
          Right acc {aCobol = (account, debit, credit) : aCobol acc}
        ("obligation" : status : nameParts)
          | status == "settled" || status == "outstanding"
          , not (null nameParts) -> do
              acc' <- closeBlock acc
              let ob = Obligation (unwords nameParts) (status == "settled")
              Right
                acc'
                  { aDone = UTx "OBLIGATION" (obligationTx ob) : aDone acc'
                  , aObs = ob : aObs acc'
                  }
        [unit, account, numS, denS] -> do
          amount <- rat n numS denS
          Right
            acc
              { aCur = (unit, Entry account amount) : aCur acc
              , aOpen = True
              }
        _ -> Left ("line " ++ show n ++ ": unrecognized line: " ++ raw)

    rat n numS denS = do
      num <- readInt n "numerator" numS
      den <- readInt n "denominator" denS
      if den == 0
        then Left ("line " ++ show n ++ ": denominator is zero")
        else Right (num % den)

    readInt n what s = case reads s of
      [(v, "")] -> Right v
      _ -> Left ("line " ++ show n ++ ": " ++ what ++ " is not an integer: " ++ s)

closeBlock :: Acc -> Either String Acc
closeBlock acc
  | not (aOpen acc) = Right acc
  | null (aCur acc) = Left "empty transaction block"
  | otherwise =
      case nub (map fst entries) of
        [unit] ->
          Right
            acc
              { aDone = UTx unit (map snd entries) : aDone acc
              , aCur = []
              , aOpen = False
              }
        units ->
          Left ("cross-unit transaction: units " ++ intercalate "," units)
  where
    entries = reverse (aCur acc)

-- Reporting / checking --------------------------------------------------------

showMoney :: Money -> String
showMoney m = show (numerator m) ++ "%" ++ show (denominator m)

report :: Parsed -> IO ()
report parsed = do
  let txs = pTxs parsed
      obs = pObligations parsed
      indexed = zip [1 :: Int ..] txs
      failures =
        [ "tx " ++ show i ++ " unit=" ++ utxUnit t
            ++ " unbalanced sum=" ++ showMoney (ledgerTotal [utxTx t])
        | (i, t) <- indexed, not (balanced (utxTx t)) ]
        ++ [ "triton scalar=" ++ showMoney s ++ " vector=" ++ showMoney v
           | (s, v) <- pTriton parsed, s /= v ]
        ++ [ "cobol account=" ++ a ++ " debit=" ++ showMoney d
               ++ " credit=" ++ showMoney c
           | (a, d, c) <- pCobol parsed, d /= c ]
      byUnit = groupBy (\a b -> utxUnit a == utxUnit b) (sortOn utxUnit txs)
  putStrLn ("bridge_version=" ++ show bridgeVersion ++ " negotiated=1")
  mapM_
    ( \(i, t) ->
        putStrLn
          ( "tx " ++ show i ++ " unit=" ++ utxUnit t
              ++ " entries=" ++ show (length (utxTx t))
              ++ " balanced=" ++ show (balanced (utxTx t))
              ++ " sum=" ++ showMoney (ledgerTotal [utxTx t]) ) )
    indexed
  mapM_
    ( \grp ->
        let unit = utxUnit (head grp)
            gtxs = map utxTx grp
        in putStrLn
             ( "unit " ++ unit ++ " txs=" ++ show (length grp)
                 ++ " ledgerTotal=" ++ showMoney (ledgerTotal gtxs)
                 ++ " holographic="
                 ++ show (holographic gtxs [0 .. length gtxs - 1]) ) )
    byUnit
  mapM_
    (\(s, e) -> putStrLn ("carto state=" ++ s ++ " event=" ++ e))
    (pCarto parsed)
  mapM_
    ( \(s, v) ->
        putStrLn
          ("triton scalar=" ++ showMoney s ++ " vector=" ++ showMoney v
             ++ " equal=" ++ show (s == v)) )
    (pTriton parsed)
  mapM_
    ( \(a, d, c) ->
        putStrLn
          ("cobol account=" ++ a ++ " debit=" ++ showMoney d
             ++ " credit=" ++ showMoney c ++ " equal=" ++ show (d == c)) )
    (pCobol parsed)
  putStrLn
    ( "obligations opened=" ++ showMoney (debtOpened obs)
        ++ " settled=" ++ showMoney (debtSettled obs)
        ++ " outstanding=" ++ showMoney (debtOutstanding obs) )
  if null failures
    then putStrLn "PASS qlam-bridge v1: balanced, single-unit, interfaces equal"
    else do
      mapM_ (hPutStrLn stderr . ("FAIL " ++)) failures
      exitWith (ExitFailure 1)
