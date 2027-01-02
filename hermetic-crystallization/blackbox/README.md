# OPERATION BLACK BOX — Evidence Archive
## Hermetic Crystallization

Frozen 2026-12-01 ~21:48 PST. SYSTEM_STATE=FROZEN. CONSTRUCTION=HALTED.
AGENT_DISPATCH=HALTED. TERMINAL_VERDICT=UNRESOLVED.

Archive contents are listed below. Unavailable records are listed in UNAVAILABLE.md.

## Contents

- `INVENTORY.sha256` — SHA-256 of every file in the workspace at freeze time
  (generated after all preservation writes; see the generation note below).
- `records/` — copies of the ledgers, receipts, manifests, selftest receipt,
  fracture check-log, audit stdout, process snapshot, llama health check.
- `fracture/` — the partial OPERATION FRACTURE work as it stood at suspension:
  negative-test output (68/68 re-run at freeze), ALOAD/ASTORE probe output
  after the fix.
- `PROVENANCE.md` — operational reconciliation (Codespace question).
- `CLAIMS-REGISTER.md` — confirmed vs unsupported/contradicted claims.
- `FREEZE.md` — revoked and frozen classifications.
- `SHUTDOWN.md` — process shutdown receipts.
- `UNAVAILABLE.md` — explicit inventory of unavailable records.
- `PROCESS-HISTORY.md` — tool invocation record.

## Generation note

INVENTORY.sha256 covers `fracture/` and `blackbox/records/`, excluding the inventory file and tarball. The tarball `blackbox-evidence-archive.tar.gz` contains this `blackbox/` directory.

## Contents summary

Zero-dependency C++17 implementation: P-machine, Hermetic Array, grammar, symbolic layer, Q-lambda simulator, NAND hardware simulation, SHA-256 evidence records. Formal specifications: Coq, F*, ATS, EasyCrypt, Q#. Compiler: g++ 13.3.0. See PROVENANCE.md.
