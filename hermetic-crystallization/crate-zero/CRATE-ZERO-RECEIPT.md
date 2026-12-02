# OPERATION CRATE ZERO — RECEIPT

**Operation:** OPERATION CRATE ZERO
**Objective:** Eliminate Rust crate dependencies from the admitted HERMETIC production stack.
**Date:** 2026-12-02
**Targets:** TARGET_RUST_CRATES=0, TARGET_CARGO_DEPENDENCIES=0
**Policy:** DEPENDENCY_REMOVAL_POLICY=VERIFIED_REPLACEMENT
**Evidence or Silence.**

---

## 1. Verdict

**The admitted HERMETIC production stack contains ZERO Rust crates and
ZERO Cargo dependencies. TARGET_RUST_CRATES=0 and
TARGET_CARGO_DEPENDENCIES=0 are satisfied for the admitted stack.**

No Rust functionality in the admitted stack required replacement, because
there is no Rust in the admitted stack. No replacement was performed.
No file was modified, moved, copied, built, or executed. No external
package registry was modified. Original source and dependency manifests
are preserved as historical evidence.

---

## 2. Inventory (verified)

| Manifest | Count |
|---|---|
| Cargo.toml | 169 |
| Cargo.lock | 49 |

Full sorted path lists: `cargo-toml-inventory.txt` (169),
`cargo-lock-inventory.txt` (49).

Categorization:

| Category | Cargo.toml | Cargo.lock | In admitted stack? |
|---|---|---|---|
| A. Admitted HERMETIC production stack (hermetic-crystallization/) | 0 | 0 | — (this is the admitted core) |
| B. Hermetic Array | 0 | 0 | No |
| C. lexlean-extract (UOR Foundation) | 98 | 47 | No |
| D. snap-os / lisp-rs / native (zeta-mirror-nogit + snapkitty-clojure-lisp-bridge, identical) | 24 (12 unique) | 2 (1 unique) | No |
| E. surface-code-boundary-lab (39 worktree copies) | 39 | 0 | No |
| F. Quarantined corpus drops | 5 | 0 | No |
| G. QEMU vendored subproject tests | 3 | 0 | No |
| **Total** | **169** | **49** | |

The admitted workspace was verified by recursive find and grep to contain
no Cargo.toml, no Cargo.lock, no `.rs` file, and no `cargo`/`rustc`
reference.

---

## 3. Dependency identification (admitted stack)

| Dependency class | Count |
|---|---|
| Direct | 0 |
| Transitive | 0 |
| Optional | 0 |
| Build-time | 0 |
| **Total** | **0** |

---

## 4. Findings (outside the admitted stack)

1. **Broken path dependency (DD-CZ-001 / FCD-CZ-002).** craft-crypto
   (snap-os) declares `fontan-lisopp = { path = "../fontan-lisopp" }`,
   but no `backend/fontan-lisopp/` exists in either tree. The snap-os
   workspace cannot build as-is. Registered as Dependency Debt and FCD.
   No fix applied (not an admitted component; source preserved as-is).

2. **snap-os external dependencies (DD-CZ-002).** serde, serde_json,
   thiserror, sha2, hex, blake3, ed25519-dalek, rand, sled, crossbeam,
   unicode-segmentation, cranelift-codegen/frontend/jit/module/native
   0.132.1, wasm-bindgen, ed25519-zebra, console_error_panic_hook.
   Excluded by non-admission. If any of this functionality is ever
   required by the admitted stack, it must be re-implemented in verified
   C++, ATS, Hermetic Array, P-machine, or NaNd Sharp — not by admitting
   the Rust crate.

3. **surface-code-boundary-lab (DD-CZ-004).** 39 copies, all with EMPTY
   `[dependencies]`. Zero-dependency. Nothing to replace.

4. **Toolchain absent (FCD-CZ-001).** rustc NOT FOUND, cargo NOT FOUND,
   no `~/.cargo/bin` (re-confirmed 2026-12-02). No Rust crate on disk
   has a verified compilation or test receipt on this host. Any claim
   that a Rust crate builds or its tests pass here is unsupported.

5. **Cryptographic primitives (FCD-CZ-005).** blake3, ed25519-dalek,
   ed25519-zebra, sha2 in snap-os/native are not independently validated
   here. No security claim is made. Not in the admitted stack.

---

## 5. Dependency Debt and FCD

- `DEPENDENCY-DEBT.jsonl`: 9 entries (DD-CZ-000 metadata + DD-CZ-001..008).
  Statuses: 2 VERIFIED (DD-CZ-004 zero-dep, DD-CZ-006 admitted stack zero),
  6 OPEN, 1 OPEN awaiting Ahmad's call (DD-CZ-008, Phase 11 Rust closures).
- `FCD-CRATE-ZERO.jsonl`: 9 entries (FCD-CZ-000 metadata + FCD-CZ-001..008).
  Classes: FCD-005 (tool availability), FCD-001 (implementation),
  FCD-002 (compilation), FCD-004 (test results), FCD-009 (cryptographic
  security), FCD-013 (debt discharge), FCD-014 (phase completion),
  FCD-007 (artifact integrity). All OPEN.

---

## 6. Replacement

None required by this operation. No Rust functionality exists in the
admitted stack. No C++/ATS/Hermetic Array/P-machine/NaNd Sharp replacement
component was written by this operation (Bot).

**Observed pilot (not written by this operation):** During this operation
a separate agent (the HERMETIC side-chat agent, implementing the FULL
CORPUS IMPLEMENTATION MANDATE) placed a pilot C11 reference in
`crate-zero/pilot/surface_code_reference.c` (+ compiled binary). It is an
independent C11 (stdlib only) re-implementation of the deterministic core
of `surface-code-boundary-lab/src/rust/src/main.rs` (d=3), intended to
produce expected values for the P-machine (.hao) pilot. Verified here by
running it: exit 0, deterministic output (data_qubits=9, z_plaquettes=4,
final_data=100010000, logical_z=1, logical_x=1). This pilot is NOT part
of this operation's deliverables and is NOT covered by this receipt's
SHA256SUMS; it is recorded here as an observed artifact. Its
replacement-equivalence verification (against the Rust original's actual
output) is that agent's responsibility, not established here.

---

## 7. Interaction with Phase 11

Phase 11 Directive 2 ordered two Rust files (`gka_cl30.rs`,
`kat_drbg.rs`). rustc/cargo are absent, so they cannot be compiled or
verified here and were not written. Under CRATE ZERO policy, any
functionality those files were to provide to the admitted stack must
come from C++/ATS/Hermetic Array/P-machine/NaNd Sharp instead. Whether
Phase 11 proceeds with C11/Lean-only closures is Ahmad's call.
Recorded in DD-CZ-008. Not decided here.

---

## 8. Admitted build graph verification

- Admitted workspace: no Cargo.toml, no Cargo.lock, no `.rs`, no
  `cargo`/`rustc` reference. Verified 2026-12-02.
- Toolchain: rustc NOT FOUND, cargo NOT FOUND. Re-confirmed 2026-12-02.
- No build script, Makefile, or manifest in the admitted workspace
  invokes Cargo or rustc.
- **The admitted production architecture builds without Cargo, rustc,
  or Rust crate dependencies.** Acceptance criterion satisfied.

---

## 9. Deliverables

| File | Purpose |
|---|---|
| cargo-toml-inventory.txt | 169 Cargo.toml paths (sorted) |
| cargo-lock-inventory.txt | 49 Cargo.lock paths (sorted) |
| CRATE-ZERO-INVENTORY.md | Categorized inventory + dependency analysis |
| DEPENDENCY-DEBT.jsonl | Dependency Debt ledger (9 entries) |
| FCD-CRATE-ZERO.jsonl | FCD liabilities (9 entries) |
| CRATE-ZERO-RECEIPT.md | This receipt |
| SHA256SUMS | Hashes of the above |

SHA256SUMS verified (see below).

---

## 10. Final state

- TARGET_RUST_CRATES=0 — SATISFIED (admitted stack).
- TARGET_CARGO_DEPENDENCIES=0 — SATISFIED (admitted stack).
- DEPENDENCY_REMOVAL_POLICY=VERIFIED_REPLACEMENT — no removal was
  required; nothing was removed from the admitted stack (nothing was
  there to remove). Removals from non-admitted locations were not
  performed (historical evidence preserved).
- RED LATTICE: FROZEN (unchanged).
- Evidence or Silence.
