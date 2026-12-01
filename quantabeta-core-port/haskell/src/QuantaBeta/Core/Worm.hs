-- Port of crates/quantabeta-core/src/worm.rs
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- Layer 6: Bifrost WORM factor registry
-- Every alpha factor sealed with SHA-256 chain + audit manifest.
module QuantaBeta.Core.Worm
  ( FactorArtifact (..)
  , newFactorArtifact
  , newFactorArtifactAt
  , FactorLedger
  , newLedger
  , append
  , verifyChain
  , ledgerLen
  , entries
  ) where

import Data.List (intercalate)
import Data.Maybe (fromMaybe)
import Data.Time.Clock.POSIX (getPOSIXTime)
import Data.Word (Word64)
import QuantaBeta.Core.RustFmt (sha256Hex)

data FactorArtifact = FactorArtifact
  { factorId            :: String
  , arithmeticInvariant :: String
  , proofHash           :: String
  , codeHash            :: String
  , sharpeLow           :: String
  , sharpeHigh          :: String
  , pnl                 :: String
  , entropySignature    :: String
  , operator            :: String
  , timestamp           :: Word64
  , previousSeal        :: Maybe String
  , seal                :: String
  } deriving (Eq, Show)

sealContent :: FactorArtifact -> String -> String
sealContent a prev = intercalate "|"
  [ factorId a, arithmeticInvariant a, proofHash a, codeHash a
  , pnl a, entropySignature a, operator a, show (timestamp a), prev ]

-- | FactorArtifact::new, with the timestamp (UNIX seconds) supplied.
newFactorArtifactAt
  :: Word64 -> String -> String -> String -> String -> String -> String
  -> String -> String -> String -> Maybe String -> FactorArtifact
newFactorArtifactAt ts fid inv ph ch sl sh p es op prev =
  let a0 = FactorArtifact fid inv ph ch sl sh p es op ts prev ""
  in a0 { seal = sha256Hex (sealContent a0 (fromMaybe "GENESIS" prev)) }

-- | FactorArtifact::new - timestamp from SystemTime::now() in UNIX seconds.
newFactorArtifact
  :: String -> String -> String -> String -> String -> String
  -> String -> String -> String -> Maybe String -> IO FactorArtifact
newFactorArtifact fid inv ph ch sl sh p es op prev = do
  now <- getPOSIXTime
  let ts = fromIntegral (floor now :: Integer)
  pure (newFactorArtifactAt ts fid inv ph ch sl sh p es op prev)

-- | Append-only WORM ledger for alpha factors.
newtype FactorLedger = FactorLedger [FactorArtifact] -- stored newest first

newLedger :: FactorLedger
newLedger = FactorLedger []

-- | Wire previous seal for chain continuity and append.
append :: FactorLedger -> FactorArtifact -> (FactorLedger, FactorArtifact)
append (FactorLedger es) artifact =
  let artifact' = case es of
        [] -> artifact
        (lastE : _) ->
          let linked = artifact { previousSeal = Just (seal lastE) }
          in linked { seal = sha256Hex (sealContent linked (seal lastE)) }
  in (FactorLedger (artifact' : es), artifact')

verifyChain :: FactorLedger -> Bool
verifyChain l = and (zipWith linked xs (drop 1 xs))
  where
    xs = entries l
    linked prev cur = previousSeal cur == Just (seal prev)

ledgerLen :: FactorLedger -> Int
ledgerLen (FactorLedger es) = length es

entries :: FactorLedger -> [FactorArtifact]
entries (FactorLedger es) = reverse es
