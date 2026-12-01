<!-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
     Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. -->

# quantabeta-core-port

Ports of [SNAPKITTYWEST/quantabeta-core](https://github.com/SNAPKITTYWEST/quantabeta-core)
(Rust crates, `haskell/`, `lean/`, `logic/`) to Haskell, Scala, Coq, OCaml and V.

| Folder     | Language | Dependencies | Build / test |
|------------|----------|--------------|--------------|
| `haskell/` | GHC 9.6, Cabal | Hackage: `array`, `bytestring`, `containers`, `cryptohash-sha256`, `time` | `cabal build all --enable-tests && cabal test all` |
| `scala/`   | Scala 3.3 (scala-cli) | JDK only; `munit` for tests | `scala-cli test .` |
| `coq/`     | Coq 8.20 | stdlib only | `make` (checks every proof and Example) |
| `ocaml/`   | OCaml | compiler + bundled `unix` | `make all && make test` |
| `v/`       | V 0.5.2 | vlib only | `v test quantabeta` |

CI: `.github/workflows/quantabeta-core-port.yml`, scoped to this folder.

## What is ported

| Source | Content |
|--------|---------|
| `crates/quantabeta-core/src/features.rs` | partition numbers, partition volatility, Hecke cross-correlation |
| `crates/quantabeta-core/src/backtest.rs` | logical clock, deterministic backtest, Sharpe interval, SHA-256 audit hash |
| `crates/quantabeta-core/src/worm.rs` | factor artifacts sealed with SHA-256, append-only ledger, chain verification |
| `crates/quantabeta-backtest/src/main.rs` | the two banner lines |
| `crates/ramanujan-ops/src/{partition,hecke,qseries}.rs` | partition congruences, Hecke operators, Deligne check, q-series, Rogers-Ramanujan check |
| `crates/true-entropy/src/lib.rs` | Shannon entropy point value, interval and symbolic form |
| `haskell/src/Quantabeta/InvariantSearch.hs` | invariant grammar, well-typing, search, ranking, SGML claim |
| `haskell/src/Verified/Entropy.hs` | symbolic entropy, rational log intervals, serialization |
| `lean/Quantabeta/Validation.lean` | factor / tick / noise types, pnl, phi, robustness, entropy monotonicity |
| `logic/entropy.pl`, `logic/factor_synthesis.pl` | entropy bridge, Prolog partition numbers, factor synthesis, Bifrost manifest |

Each source test (`#[cfg(test)]` modules, the plunit tests and `phi_approx_property`)
is ported to every language: Haskell `test/Main.hs` (tasty), Scala
`test/QuantaBetaSuite.test.scala` (munit), Coq `Tests.v` (Examples), OCaml
`test_main.ml`, V `quantabeta/quantabeta_test.v`.

## Number model

- `rug::Integer` / `rug::Rational` / Haskell `Integer`, `Rational`, Lean `ℚ`: exact
  integers and rationals (OCaml and V use the in-tree `bigint` / `rational`
  modules; Coq uses `Z` and `Q`).
- `rug::Float` at `prec_bits`: an exact rational rounded once per operation to
  `prec_bits` significand bits (`Mpfr` module). Round-to-nearest is ties-to-even;
  `Up` / `Down` are directed. `log2` is correctly rounded: rigorous fixed-point
  lower and upper bounds, refined until both round to the same value.
- Haskell `Double` in `icPositive`: the rational is rounded to 53 bits, then
  `sqrt` / division in the host's IEEE double (Coq: primitive floats).

## Behaviour kept as written

- `logic/entropy.pl` `partition_numbers/2` reads `nth0(I - Penta, Acc)` from an
  accumulator that is newest-first, so it does not return the partition numbers
  for `N >= 3`; the ports compute what the clauses compute.
- Where the source panics, raises or does not terminate (division by zero, `u32`
  underflow, `!!` out of range, `1 % 0`), the Haskell, Scala, OCaml and V ports
  raise an error (exception or panic); the Coq port returns `None`.

## Not ported, or changed

- `haskell/src/Verified/Entropy.hs` does not compile (`Data.List` does not export
  `toList`). It is kept byte-for-byte in `haskell/src/Verified/Entropy.hs`; the
  build uses `Entropy_checked.hs`, which imports `toList` from `Data.Foldable`.
- `term_hash/2` (SWI-Prolog internal hash) in `factor_synthesis.pl`:
  `bifrost_manifest` takes the hash as an argument.
- `bifrost_call/3` and `ledge_audit/2` are not defined in the source repository:
  `entropy/3` calls the true-entropy port at 256 bits; no audit record is written.
- `serde` derives: unused by the source; not ported.
- `FactorArtifact::new` reads the wall clock: Haskell, Scala, OCaml and V do the
  same; Coq takes the timestamp as an argument.
- Coq has no executable `main`; `Main.v` holds the two banner lines as a value.
- `lean/Quantabeta/Validation.lean` (Coq port, stdlib only):
  - `Tick` / `pnl` / `IsRobust` are defined over raw prices, because the source's
    sentinel `⟨0, _⟩` and perturbed ticks cannot carry `0 < price`.
  - `axiom ramanujan_partition_congruence_5` (placeholder `partitionNum := 0`) is
    replaced by a proof for `k <= 50` with real partition numbers.
  - `axiom deligne_hecke_bound` is false as stated (`a_p` is unconstrained);
    `deligne_hecke_bound_false` proves its negation.
  - `theorem trivially_robust_increasing` is false as stated: `pnl` telescopes to
    `-signal * first price` (`pnl_prices_telescopes`);
    `trivially_robust_increasing_false` proves its negation.
  - The other languages port the computable parts (`Factor`, `Tick`, noise,
    `pnl`, `phi`).
- Coq `Mpfr.log2`: the refinement loop is bounded (10 doublings) and returns
  `None` if it never settles; the entropy functions return `option` for that reason.
