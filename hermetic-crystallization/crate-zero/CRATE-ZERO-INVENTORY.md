# OPERATION CRATE ZERO — INVENTORY

**Operation:** OPERATION CRATE ZERO
**Objective:** Eliminate Rust crate dependencies from the admitted HERMETIC production stack.
**Date:** 2026-12-02
**Targets:** TARGET_RUST_CRATES=0, TARGET_CARGO_DEPENDENCIES=0
**Policy:** DEPENDENCY_REMOVAL_POLICY=VERIFIED_REPLACEMENT
**Evidence or Silence.**

---

## 1. Scope and method

Inventory covers every `Cargo.toml` and `Cargo.lock` reachable from `~/workspace`,
excluding `node_modules` and `.git` directories. Found by recursive `find`,
sorted, saved to `crate-zero/cargo-toml-inventory.txt` and
`crate-zero/cargo-lock-inventory.txt`.

The "admitted HERMETIC production stack" is the architecture defined by the
HERMETIC CRYSTALLIZATION Phase 11 charter (§15 Crystallization Acceptance)
and the FULL CORPUS IMPLEMENTATION MANDATE: components admitted only when
their semantic, typing, numerical, hardware and cryptographic obligations
are independently established. Unresolved components are retained OUTSIDE
the admitted production core. The assigned development workspace is
`~/workspace/.scratch/hermetic-crystallization/`.

No file was modified, moved, copied, built, or executed during this
inventory. Original source and dependency manifests are preserved as
historical evidence. No external package registry was modified.

---

## 2. Totals

| Manifest | Count |
|---|---|
| Cargo.toml | 169 |
| Cargo.lock | 49 |

---

## 3. Categorization

| Category | Cargo.toml | Cargo.lock | Disposition |
|---|---|---|---|
| A. Admitted HERMETIC production stack (`hermetic-crystallization/`) | 0 | 0 | Admitted core. Already zero-Rust. |
| B. Hermetic Array (`hermetic-array-drop/`, folded `hermetic-array/`) | 0 | 0 | Admitted component. Zero-Rust (C11 + .hao + Agda). |
| C. lexlean-extract (UOR Foundation: lexlean-mcp, compression, PrismPM) | 98 | 47 | NOT HERMETIC. Separate project in scratch as an extraction. Preserved, not modified. |
| D. snap-os / lisp-rs / native (zeta-mirror-nogit + snapkitty-clojure-lisp-bridge, identical duplicates) | 24 (12 unique) | 2 (1 unique) | NOT in admitted HERMETIC stack. Ahmad's SnapKitty projects. Preserved, not modified. |
| E. surface-code-boundary-lab (sovereign-finance / Reimann worktrees, wt-*/fresh-*) | 39 | 0 | NOT in admitted HERMETIC stack. Research lab copies across worktrees. All zero-dependency. |
| F. Quarantined corpus drops (nvidia-stack-drop, sovereign-quantum-stack-drop, enki-atomic-clock-drop) | 5 | 0 | HISTORICAL EVIDENCE. Quarantined, static read-only. Preserved, not modified. |
| G. QEMU vendored subproject tests (keycodemapdb rust-test) | 3 | 0 | NOT HERMETIC. Vendored third-party test fixtures inside QEMU source. Preserved, not modified. |
| **Total** | **169** | **49** | |

### 3a. Category A — Admitted HERMETIC production stack: ZERO

The assigned development workspace `~/workspace/.scratch/hermetic-crystallization/`
contains no `Cargo.toml`, no `Cargo.lock`, and no `.rs` file. A recursive
grep for `cargo`, `rustc`, and `.rs` across the workspace returns zero
matches (excluding this operation's own inventory files). The admitted
production core therefore already satisfies TARGET_RUST_CRATES=0 and
TARGET_CARGO_DEPENDENCIES=0. There is no Rust functionality in the admitted
stack to replace, because there is no Rust in the admitted stack.

### 3b. Category B — Hermetic Array: ZERO

`hermetic-array-drop/` and the folded `hermetic-array/` (in sovereign-finance)
contain no `Cargo.toml`, no `Cargo.lock`, and no `.rs` file. The component
is C11 + .hao + Agda sketches. Zero-Rust.

### 3c. Category C — lexlean-extract: 98 Cargo.toml, 47 Cargo.lock

UOR Foundation project (github.com/UOR-Foundation/lexlean-mcp). Three
workspaces: lexlean-mcp, compression, PrismPM. This is a separate Rust
project held in scratch as an extraction. It is NOT part of the HERMETIC
architecture: the HERMETIC charter and mandate do not name LexLean,
PrismPM, or UOR Foundation. The word "hermetic" appearing in PrismPM
docs (CONFORMANCE.md, SPEC.md, model files) is the adjective "hermetic
build" (sealed/reproducible build), not the HERMETIC architecture.
Its house rules (lexlean-mcp/AGENTS.md, uor/template-contract/1) require
locked production dependencies (R6) and `just vv` inside the pinned SDK
image. Preserved as-is; not modified; not admitted.

External dependencies observed (summary, from crates/*/Cargo.toml,
excluding workspace/path deps): camino, libc, proc-macro2, serde,
serde_json, sha1, sha2, syn, tempfile, toml, unicode-normalization,
lexlean, test-frames. No exhaustive per-crate dependency audit was
performed here because the project is outside the admitted stack.

### 3d. Category D — snap-os / lisp-rs / native: 12 unique Cargo.toml, 1 unique Cargo.lock

Two identical copies (zeta-mirror-nogit and snapkitty-clojure-lisp-bridge
backends are byte-identical Cargo.toml). Ahmad's SnapKitty projects
(SNAPKITTYWEST/ahmad-docking). NOT in the admitted HERMETIC stack: the
HERMETIC mandate's domain list (P-machine, Hermetic Grammar, Hermetic
Array, C++ backend, Wolfram, Qλ, Q#, NaNd Sharp, SoC, Coq, ATS, F*, APL,
EasyCrypt, Dylan, ENKI, I4) does not name snap-os, soulvm, lisp-rs, or
any of these crates. Preserved, not modified.

**snap-os workspace** (`backend/snap-os/Cargo.toml`): members bifrost,
bifrost-policy, craft-crypto, soul-agent, soul-bus, soul-narrator,
silverback, soulvm, context-hydrator. Workspace dependencies: serde 1
(derive), serde_json 1, thiserror 1, sha2 0.10, hex 0.4.

| Member | External dependencies |
|---|---|
| bifrost | blake3 1, ed25519-dalek 2 (rand_core), rand 0.8, sled 0.34, crossbeam 0.8, time |
| bifrost-policy | (path only: bifrost) |
| craft-crypto | unicode-segmentation 1 (plus path: soulvm, fontan-lisopp) |
| soul-agent | (path only: soulvm, craft-crypto, silverback) |
| soul-bus | (path only: soul-agent, craft-crypto, soulvm) |
| soul-narrator | (serde/serde_json only) |
| silverback | deliberately empty — kernel has no runtime deps |
| soulvm | cranelift-codegen 0.132.1, cranelift-frontend 0.132.1, cranelift-jit 0.132.1, cranelift-module 0.132.1, cranelift-native 0.132.1 (plus path: silverback, bifrost) |
| context-hydrator | (serde/serde_json only) |

**lisp-rs** (`backend/lisp-rs/Cargo.toml`, package ahmad-docking):
serde 1 (derive), serde_json 1, sha2 0.10, thiserror 1.
LicenseRef-Sovereign-Source-v1. Repo SNAPKITTYWEST/ahmad-docking.

**native** (`native/Cargo.toml`, package skclisp-crypto-wasm):
wasm-bindgen 0.2, blake3 1.5, ed25519-zebra 4.0,
console_error_panic_hook 0.1 (optional), wasm-bindgen-test 0.3 (dev).

**BROKEN PATH DEPENDENCY (finding):** craft-crypto declares
`fontan-lisopp = { path = "../fontan-lisopp" }`, but no
`backend/fontan-lisopp/` directory exists in either zeta-mirror-nogit or
snapkitty-clojure-lisp-bridge. The path dependency is unresolvable. The
snap-os workspace cannot build as-is (cargo would fail resolving the
path). Registered as Dependency Debt (DD-CZ-001) and FCD (FCD-CZ-002,
hidden/broken transitive dependency). No fix applied — these are not
admitted components and the source is preserved as-is.

**Security-critical primitives (note):** blake3, ed25519-dalek,
ed25519-zebra, sha2 are used by bifrost, craft-crypto (via path), and
native. Per the directive, production authentication must use
established, independently validated implementations. These crates are
NOT in the admitted HERMETIC stack, so no replacement is performed here.
If any of this functionality is ever required by the admitted stack, it
must be re-implemented with verified C++/ATS/Hermetic Array/P-machine/
NaNd Sharp components or an independently validated implementation —
not by admitting these Rust crates.

### 3e. Category E — surface-code-boundary-lab: 39 Cargo.toml, 0 Cargo.lock

The same zero-dependency Rust crate (`surface-code-boundary-lab`,
AGPL-3.0-or-later, "Rust surface-code stabilizer and boundary-distance
utilities") copied across 39 sovereign-finance / Reimann-Operator
worktrees (wt-*/fresh-*, in `.scratch` and `.cache`) at
`research/surface-code-boundary-lab/src/rust/Cargo.toml`. Every copy has
an EMPTY `[dependencies]` section. Zero external dependencies in all 39.
These are research-lab copies, not admitted HERMETIC components.
No replacement required (nothing to replace). Preserved, not modified.

### 3f. Category F — Quarantined corpus drops: 5 Cargo.toml, 0 Cargo.lock

Historical evidence, static read-only, preserved byte-for-byte. NOT
admitted. NOT modified.

| Drop | Cargo.toml | Dependencies |
|---|---|---|
| nvidia-stack-drop (root) | 1 | none |
| nvidia-stack-drop/quantum/rustq | 1 | none ("none required for the core IR + lowering") |
| nvidia-stack-drop/waveforms | 1 | ndarray 0.15, rand 0.8 |
| sovereign-quantum-stack-drop/rust-stack | 1 | none |
| enki-atomic-clock-drop | 1 | none |

### 3g. Category G — QEMU vendored subproject tests: 3 Cargo.toml, 0 Cargo.lock

`qemu-8.2.2`, `qemu-pristine`, `qemu-verify` each carry
`subprojects/keycodemapdb/tests/rust-test/Cargo.toml`. These are test
fixtures vendored inside QEMU source. NOT HERMETIC. Preserved, not
modified.

---

## 4. Dependency identification summary (admitted stack)

| Dependency class | Count in admitted stack |
|---|---|
| Direct | 0 |
| Transitive | 0 |
| Optional | 0 |
| Build-time | 0 |
| **Total** | **0** |

---

## 5. Replacement analysis

Required functionality in the admitted HERMETIC production stack that
currently depends on a Rust crate: **none**. The admitted stack contains
no Rust, so there is no required Rust functionality to replace. No
replacement was performed. No C++/ATS/Hermetic Array/P-machine/NaNd
Sharp component was written for this operation, because there is no
Rust functionality in the admitted stack that needs a replacement.

If a future HERMETIC component requires functionality that currently
exists only in a Rust crate elsewhere on disk (e.g. a Lisp machine,
a Cranelift-based VM, a surface-code stabilizer, or BLAKE3/Ed25519
primitives), that functionality must be re-implemented in the admitted
languages (verified C++, ATS, Hermetic Array, P-machine, or NaNd Sharp)
or sourced from an independently validated implementation — not by
admitting the Rust crate. That is a future admission decision, not part
of this operation.

---

## 6. Interaction with Phase 11 native remediation

Phase 11 Directive 2 (Quantum Euclid native remediation, 2026-12-01)
ordered two Rust files: `gka_cl30.rs` and `kat_drbg.rs`. rustc and cargo
are NOT installed on this host (re-confirmed 2026-12-02), so those files
cannot be compiled or verified here; they were not written. Under
OPERATION CRATE ZERO policy, any functionality those files were to
provide to the admitted stack must come from C++/ATS/Hermetic Array/
P-machine/NaNd Sharp components instead. The Phase 11 Rust closures
remain unwritten and uncompiled. This is recorded, not decided: whether
Phase 11 proceeds with C11/Lean-only closures is Ahmad's call.

---

## 7. Verification of the admitted build graph

- The admitted workspace (`hermetic-crystallization/`) contains no
  Cargo.toml, no Cargo.lock, no `.rs` file, and no `cargo`/`rustc`
  reference. Verified by recursive find and grep, 2026-12-02.
- rustc: NOT FOUND. cargo: NOT FOUND. No `~/.cargo/bin`. Re-confirmed
  2026-12-02. The admitted architecture therefore cannot depend on
  Cargo, rustc, or Rust crate dependencies — there is no Rust toolchain
  and no Rust source in the admitted stack.
- No build script, Makefile, or manifest in the admitted workspace
  invokes Cargo or rustc.

**Admitted build graph verdict: ZERO Rust crates, ZERO Cargo
dependencies. TARGET_RUST_CRATES=0 and TARGET_CARGO_DEPENDENCIES=0
are satisfied for the admitted HERMETIC production stack.**

---

## 8. Files

- `crate-zero/cargo-toml-inventory.txt` — 169 Cargo.toml paths (sorted).
- `crate-zero/cargo-lock-inventory.txt` — 49 Cargo.lock paths (sorted).
- `crate-zero/CRATE-ZERO-INVENTORY.md` — this file.
- `crate-zero/DEPENDENCY-DEBT.jsonl` — Dependency Debt ledger.
- `crate-zero/FCD-CRATE-ZERO.jsonl` — FCD liabilities.
- `crate-zero/CRATE-ZERO-RECEIPT.md` — operation receipt.
- `crate-zero/SHA256SUMS` — hashes of the above.
