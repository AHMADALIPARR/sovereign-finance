# OPERATION CRATE ZERO — PILOT TRANSMUTATION RECEIPT

**Operation:** OPERATION CRATE ZERO — HERMETIC TRANSMUTATION (pilot)
**Date:** 2026-12-02
**Scope note:** The inventory, dependency-debt register, and FCD register for
the full corpus are closed in the main-chat receipt
`crate-zero/CRATE-ZERO-RECEIPT.md` (169 Cargo.toml, 49 Cargo.lock; admitted
HERMETIC stack holds ZERO Rust, ZERO Cargo deps). This receipt adds the one
thing that receipt does not contain: an actually executed transmutation,
Rust -> Hermetic Array (.hao) -> P-machine, with independently computed
expected values. No other crate was transmuted in this turn.

## 1. Source (preserved, unmodified)

- `~/workspace/.scratch/wt-ledger/research/surface-code-boundary-lab/src/rust/src/main.rs`
- 298 lines, sha256 `1c31772470c6d6d67abf8e6a712870bf7d06fb7f631ae9e4c0c3e2c0eacd0590`
- `surface-code-boundary-lab` v0.1.0, edition 2021, AGPL-3.0-or-later,
  **zero `[dependencies]`** — std-only (`std::collections::HashMap` only).
  Chosen as pilot precisely because it is the only admitted-candidate-shape
  crate with no external crates at all.
- Cross-copy identity, established 2026-12-02 ~21:13 PST by workspace-wide
  sha256 of every `surface-code-boundary-lab/src/rust/src/main.rs`
  (41 paths): **38 copies are byte-identical to this source**
  (hash `1c317724...`, 298 lines). **3 copies differ** — `wt-integ`,
  `wt-integ2`, `wt-integ3` — all hash `d41f1e7f...`, 112 lines each: an
  early truncated variant ending at `z_boundary()`, with a stub `main()`
  that only prints the header and a comment claiming the remaining methods
  are "preserved from upstream full file". They are not in the file: no
  `x_boundary`, no `apply_x`/`apply_z`, no logical ops, no syndrome, no
  noise, no tests. That comment is false on the file's own evidence.
  The pilot covers only the 298-line version; the stub variant would need
  its own disposition. Note the count gap: 41 `main.rs` files vs 39
  manifests in the inventory — `wt-integ` and `wt-integ2` have `src/` only,
  no `Cargo.toml` sibling.

## 2. Independent reference (C11, stdlib only, no Rust, no Python)

- `crate-zero/pilot/surface_code_reference.c` (97 lines)
  sha256 `3b68f6976d5a1f3129f62e83c97c7767283b65747f2ce26e9dad1425067d166f`
- Built: `gcc -O2 -Wall -Wextra -Werror surface_code_reference.c -o surface_code_reference`
  exit 0. Binary sha256 `18798d33e76b50875e6f5589345e3e18a347683e9b7f1dae22f92f7d13a02855`
- Reproduces exactly: wrapping-u64 LCG
  (`seed = seed*6364136223846793005 + 1`, draw `(seed >> 33) as f64 / 2^31`),
  fault flip of qubit 4, 9 depolarizing draws at p=0.001, plaquette/boundary
  counts, logical parities, boundary-distance map, first-round Z-bulk syndrome.
- Reference output (run exit 0):
  `data_qubits=9, z_plaquettes=4, z_boundary=4, x_boundary=4`,
  `draw[0]=0 flip=1`, draws 1-8 no flip,
  `final_data=100010000`, `logical_z=1`, `logical_x=1`,
  `dist_map=0,0,0,0,1,0,0,0,0`, `z_bulk_round0=0111`.

## 3. Transmutation (Rust -> .hao -> P-machine)

- `crate-zero/pilot/surface_code_pilot.hao` (128 lines)
  sha256 `a56454df85afa17857a80dee7bbc29a94f9e1cc454f3ce37ed9fa8060c929139`
- Normalization used (P-machine ops observed in `src/pmachine.hpp`):
  integer `+ - * / %`, comparisons `<= <`, `LIT/LOD/STO/PRINT`,
  XOR-fold of bits as `(a + b) % 2`, `min(a,b)` as `a*(a<=b) + b*(b<a)`.
  The .hao language is straight-line only (let/assign/print); there are no
  loops, no if, no functions — the d=3 instance is computed, not unrolled
  from a table: counts from `(d-1)*(d-1)` and `2*(d-1)`, coordinates from
  `i % d` / `i / d`, parities from XOR-folds of the flip inputs.
- Run: `cd hermetic-crystallization && ./hermetic run crate-zero/pilot/surface_code_pilot.hao`
  exit 0. Output diffed against the expected 19-value sequence
  `9 4 4 4 1 1 0 1 1 1 0 0 0 0 1 0 0 0 0`: **19/19 match**, `diff` empty.
- Disassembly: `./hermetic dis crate-zero/pilot/surface_code_pilot.hao`
  = **821 P-code instructions**, ending `HALT`. Head shows real lowering
  (`LIT 3; STO 0; LOD 0; LOD 0; MUL; STO 1; ... PRINT`).
- Hermetic rebuild + selftest in the same turn: `./build.sh` exit 0,
  module checks 165 passed / 0 failed, fixture checks 4 passed / 0 failed.

## 4. Quarantined (not transmuted, not claimed)

- **LCG draw sequence (FCD-CZ-006).** The wrapping-u64 multiply and the f64
  division have no P-machine representation (P-machine arithmetic is
  overflow-checked i64; no f64). The flip inputs (noise qubit 0, fault
  qubit 4) enter the .hao pilot as labeled inputs computed by the C11
  reference, not as P-machine-computed values.
- **HashMap.** `boundary_distance_map()` returns a `HashMap`; only key
  lookups are used in the Rust `main()`, so lookup order does not affect
  any printed value — but HashMap itself has no Hermetic Array
  representation yet.
- **X-basis measurement.** The Rust code itself returns Z-parity for X-faces
  and documents it as a placeholder; the pilot reproduces Z-bulk only.
- **Quantum circuit / Qλ / Q#.** No reversible-circuit equivalence is
  claimed for this classical simulation. Q# execution is blocked: dotnet
  not found in searched locations (PATH, /usr/bin, /usr/local/bin,
  ~/.cargo absent, ~/workspace/.tools).
- **HolyC-inspired native language / NaNd Sharp lowering.** Not executed
  for this pilot; the .hao -> P-machine path is the only lowering verified
  here. The `hw` (NAND/RAM/cycle-sim) layer was self-tested (165 checks)
  but the pilot was not separately run through it.
- **Formal verification (Coq / ATS / F* / APL / EasyCrypt).** No theorems
  proved in this turn. coqc, atscc, fstar, easycrypt not found in searched
  locations (PATH, /usr/bin, /usr/local/bin, ~/.opam absent,
  /usr/lib/coq absent, ~/workspace/.tools top-level and host/usr/bin).
  The `coq/`, `ats/`, `fst/`, `ec/` files in this workspace are UNCHECKED
  theory/specification, never claimed verified. EasyCrypt retains its veto;
  no cryptographic claim is made from this pilot (BLAKE3 / Ed25519 are not
  involved in it at all).

## 5. What this does NOT do

- Does not remove any Rust crate: there is no Rust in the admitted stack
  to remove, and the 63-file / 9,827-line snap-os + lisp-rs + native
  corpus (plus its 24 manifests) is preserved as historical evidence,
  unmodified — including its known break (craft-crypto's missing
  `fontan-lisopp` path dependency, DD-CZ-001/FCD-CZ-002 in the main receipt).
- Does not claim the transmutation generalizes: it is one std-only,
  zero-dependency crate. Every other Rust crate still needs its own
  per-crate disposition before any replacement is admitted.
