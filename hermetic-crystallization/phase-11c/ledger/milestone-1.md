# Phase 11c — Milestone 1 ledger

## Scope (Ahmad, 2026-12-02)
Recover the existing SNAP OS vectors, port the 18 reproducible GLPD matrices
into native q and Scheme, and establish the Coq Gram-matrix and
Boolean-product contracts. CLOQ will require additional matrix-operation
certificate support beyond its current linear-system checker.

## Recovery (verified)
- 22 embedding records: 18 GLPD + 4 I4-SNAP-OS.
- Coordinates are IEEE-754 binary64 bit patterns of the source Z doubles,
  flattened row-major, as signed int64 (lossless; source JSON is source of truth).
- `vector_sha256` = SHA-256 over concatenated little-endian 8-byte int64 encodings.
- `source_sha256` = sha of the source file (receipts.jsonl for GLPD, the JPEG for snap-os).
- Round-trip (decode int64 -> float64 == source Z): 0 failures across all 22 records.
- Receipt: `receipts/recovery-receipt.json`.

## OCaml (verified)
- `ml/verify_embeddings.ml`: 378 checks, 0 failures. Recomputes Gram/SVD/
  entropy/QR+SVD residuals/Boolean for all 22 matrices; matches the stored
  source values and `recomputed.jsonl` (atol 1e-10; residuals ~1e-16).
- `ml/test_embedding_ir.ml`: 8/8 PASS (FIPS SHA-256 vectors, bits round-trip,
  vector_sha256 matches Perl recovery values, to_json byte-for-byte).
- `ml/test_retrieval.ml`: 11/11 PASS.
- Receipt: `receipts/verify-ocaml.json`.

## Scheme (verified, Guile 3.0.9)
- `scheme/reference.scm`: 378 checks, 0 failures (same count as OCaml).
- `scheme/morphology.scm`: 23/23 PASS.
- `scheme/symbolic_match.scm`: 10/10 PASS.
- Receipt: `receipts/verify-scheme.json`.

## q (written, NOT executed)
- `q/gram.q`, `q/qr.q`, `q/svd.q`, `q/similarity.q`, `q/glpd-data.q`.
- No q runtime on this host. These files still need a q runtime to verify.

## Coq (verified, coqc 8.18.0)
- `coq/EmbeddingIR.v` (exit 0): embedding record, `mk_embedding_admitted`,
  `unresolved_without_certificate`. Depends on the declared `hash_coords`
  parameter (the abstract SHA-256).
- `coq/BooleanProduct.v` (exit 0): `cooccurrence_entry`, `cooccurrence_sym`,
  `cooccurrence_diag`. Closed under the global context (zero axioms).
- `coq/GramMatrix.v` (exit 0): `gram_sym`, `gram_diag_nonneg`, `gram_psd`,
  `gram_quad_eq`, plus `sum_range_ge_term`. Depends only on the standard
  classical Reals library axioms.
- `coq/Provenance.v` (exit 0): `mk_chain_valid`, `mk_chain_admits`.
  Depends on the declared `hash_coords` parameter.
- `coq/SpectralBounds.v` (exit 0): `spectral_energy_nonneg`,
  `spectral_energy_le_1`, `spectral_energy_sum_1`,
  `spectral_entropy_nonneg`. Depends only on the standard classical Reals
  library axioms.
- Zero `sorry`, zero `admit`, zero `Admitted` in any Coq file.
- Receipt: `receipts/verify-coq.json`.

## Prolog (written, NOT executed)
- `prolog/theorem_graph.pl`: the 22 embeddings, sources, derivations,
  chain validity, verdict rules.
- `prolog/obligations.pl`: the proof obligations (discharged and open).
- No Prolog interpreter on this host (swipl absent; Tau Prolog not installed).

## Python removed
- Deleted from both extracted trees: `src/reproduce.py`, `src/snap_os_ir.py`,
  both `requirements.txt`. Zero `.py` / `requirements.txt` remain in
  `~/workspace/.scratch/glpd-i4/`.
- Both extracted-tree READMEs updated: the `python src/*.py` run commands
  now point to the phase-11c Perl recovery (`phase-11c/recover.pl`) and the
  OCaml/Scheme verifiers.

## Haskell / Perl
- The "replace all python with Haskell or Perl" direction is superseded by
  the phase-11c plan: the Python's role (recompute/verify the matrices) is
  replaced by the q + Scheme ports, the Coq contracts, and the OCaml model.
- Haskell is NOT installed on this host (no ghc/cabal/stack/runghc), so a
  Haskell port cannot be compiled or verified here.
- Perl is the recovery/data-generation tool (`recover.pl`, `gen_scheme_data.pl`,
  `gen_q_data.pl`).

## Open obligations (recorded, not closed)
- **CLOQ matrix-certificate extension**: matrix-operation certificate support
  beyond CLOQ's current linear-system checker (`check_sound`). All 22 records
  currently have `certificate = null`, verdict Unresolved. No embedding
  certificate can be issued until this lands.
- **RetrievalCertificate**: `coq/RetrievalCertificate.v` not written; deferred
  to the CLOQ extension.
- **Spectral entropy upper bound** (`H <= log2 n`): needs Jensen's inequality;
  not stated in `SpectralBounds.v`.
- **q port**: written, not executed; needs a q runtime.
- **Prolog**: written, not executed; needs a Prolog interpreter.

## Not pushed
- Phase 11c is a local scratch tree (`~/workspace/.scratch/hermetic-crystallization/phase-11c/`).
  No remote designated. Nothing pushed without Ahmad's explicit approval
  naming the target repo.
