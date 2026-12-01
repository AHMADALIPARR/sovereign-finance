-- Port of logic/factor_synthesis.pl
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
-- Layer 3: Factor Synthesis. Invariant -> AST -> Rust source text -> manifest.
-- term_hash/2 is SWI-Prolog's internal term hash, so the hash is passed in to
-- bifrostManifest instead of being computed here.
module Logic.FactorSynthesis
  ( Invariant (..)
  , Ast (..)
  , invariantToAst
  , rustFeature
  , Factor (..)
  , synthesizeFactor
  , showInvariant
  , showAst
  , bifrostManifest
  ) where

data Invariant
  = HeckeCorrI Integer Integer
  | PartitionVolI Integer
  | RamanujanCongruenceI Integer Integer
  deriving (Eq, Show)

data Ast = Ast String Integer Integer
  deriving (Eq, Show)

invariantToAst :: Invariant -> Ast
invariantToAst (HeckeCorrI l w) = Ast "hecke" l w
invariantToAst (PartitionVolI w) = Ast "partition" w 0
invariantToAst (RamanujanCongruenceI m r) = Ast "congruence" m r

-- | rust_feature//1 DCG, generation direction.
rustFeature :: Ast -> Maybe String
rustFeature (Ast "hecke" l _) = Just $
  "pub fn factor_hecke_" ++ show l ++
  "(series: &[Rational]) -> Rational {\n" ++
  "    hecke_cross_correlation(series, series, " ++ show l ++ ")\n" ++
  "}\n"
rustFeature (Ast "partition" w _) = Just $
  "pub fn factor_partition_vol_" ++ show w ++
  "(returns: &[Rational]) -> Vec<Rational> {\n" ++
  "    compute_partition_volatility(returns, " ++ show w ++ ")\n" ++
  "}\n"
rustFeature (Ast "congruence" m r) = Just $
  "// Ramanujan congruence: p(" ++ show m ++ "k+" ++ show r ++
  ") \x2261 0 mod " ++ show m ++ "\n" ++
  "pub fn factor_ramanujan_congruence(n: u64) -> bool {\n" ++
  "    let p = partition_numbers(n as usize);\n" ++
  "    let target = (n % " ++ show m ++ " == " ++ show r ++ ") as u64;\n" ++
  "    (p[n as usize].clone() % Integer::from(" ++ show m ++ ")).is_zero() || target == 0\n" ++
  "}\n"
rustFeature _ = Nothing

data Factor = Factor
  { ast       :: Ast
  , rustCode  :: String
  , invariant :: Invariant
  } deriving (Eq, Show)

synthesizeFactor :: Invariant -> Maybe Factor
synthesizeFactor inv = do
  let a = invariantToAst inv
  code <- rustFeature a
  pure (Factor a code inv)

-- | Prolog ~w rendering of an invariant term.
showInvariant :: Invariant -> String
showInvariant (HeckeCorrI l w) = "hecke_corr(" ++ show l ++ "," ++ show w ++ ")"
showInvariant (PartitionVolI w) = "partition_vol(" ++ show w ++ ")"
showInvariant (RamanujanCongruenceI m r) = "ramanujan_congruence(" ++ show m ++ "," ++ show r ++ ")"

showAst :: Ast -> String
showAst (Ast t a b) = "ast(" ++ t ++ "," ++ show a ++ "," ++ show b ++ ")"

-- | bifrost_manifest/2 with the hash supplied by the caller.
bifrostManifest :: Factor -> String -> String
bifrostManifest f hash =
  "{\"factor_id\":\"QB-" ++ hash ++ "\",\"invariant\":\"" ++ showInvariant (invariant f) ++
  "\",\"code_hash\":\"" ++ hash ++ "\",\"code_len\":" ++ show (length (rustCode f)) ++ "}"
