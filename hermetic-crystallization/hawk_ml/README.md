# hawk_ml — Independent Exact Model for HAWK Obligations

Scope: independent exact arithmetic model, **not** a verified extraction and **not** a security endorsement.

This package supplies:

- Exact rational probability, discrete-Gaussian, and Gram utilities in OCaml (`src/`)
- Bounded exhaustive tests (`tests/`)
- Assumption-inventory and proof-debt ledgers that record the current status of the Coq HAWK modules
- Audit scripts that fail closed when theorem bodies are unavailable

It does **not** contain `HawkNMA.v`, the full untruncated `HawkGaussian.v` tail, or `HawkGeometricUnits.v`. Those remain parent obligations.

## File inventory

| Path | Purpose |
|---|---|
| `src/hawk_exact.ml` | Exact computation and validation |
| `src/hawk_exact.mli` | Abstract probability, Gaussian and Gram types |
| `tests/test_hawk.ml` | Bounded exhaustive arithmetic/event checks, TV, tail, parity and negative fixtures |
| `coq/CheckAxProb.v` | Original 13 assumption queries |
| `coq/CheckAxGauss.v` | Original 47 assumption queries |
| `coq/ProbeNatQ2.v` | Newer rational proof probe |
| `provenance/ProbeNatQ.original.v` | Older probe, deliberately excluded from build |
| `provenance/PROOF-DEBT.original.md` | Original source ledger, unmodified |
| `assumption_inventory.tsv` | Exact named query inventory (all NOT_CHECKED in the recovery environment) |
| `PROOF-DEBT.md` | Reconciled parent obligations |
| `audit_coq.sh` | Isolated Coq compile, kernel and assumption audit |
| `gate.sh` | Fail-closed aggregate status |
| `Makefile` | Native compiler/test targets |
| `verification.txt` | Actual environment/build receipts |
| `SHA256SUMS` | Byte integrity manifest |

## Relationship to the Coq HAWK modules

The Coq modules currently in `hermetic-crystallization/coq/` are:

- `HawkCMA.v` — structural CMA extract + parameterized advantage bound
- `HawkProbability.v` — finite-mass probability toolkit
- `HawkGaussian.v` — recovered Gaussian lemmas (source was truncated mid-lemma; tail still owed)

`HawkNMA.v` (the base module) and `HawkGeometricUnits.v` (HAWK-05) are still missing.

## Status of parent obligations (from PROOF-DEBT.md)

All eleven parent obligations remain unresolved in this package. See `PROOF-DEBT.md` for the exact ledger.
