# Sovereign BOM — Commercial Service Catalog

**SnapKitty Collective · SOVEREIGN-BOM · 2026-12-03**

This catalog describes services by what each one delivers and what evidence it
produces. Nothing here is a certification, and no compliance claim is made:
compliance claims require certification, which has not been obtained.

## Enterprise products

### Sovereign Discovery
The inventory product. Runs `sovereign-bom.pl` against customer-controlled
source directories with a policy file, fully offline, and emits the SBOM
(CycloneDX 1.7 XML + SPDX JSON), CBOM, PBOM, HBOM, and trust graph.
**Delivers:** the full BOM set + receipt with SHA3-512 hashes.
**Evidence produced:** the BOM files themselves, `SHA3-512SUMS`, and
`SOVEREIGN-BOM-RECEIPT.txt`.

### Sovereign PQC Migration
The cryptographic migration product. Built on the CBOM inventory: it identifies
quantum-vulnerable assets, wires standardized post-quantum replacements
(ML-DSA / SLH-DSA), and re-runs the inventory to show the before/after
exposure.
**Delivers:** migrated code + updated CBOM + migration report.
**Evidence produced:** before/after CBOM diffs (via `continuous-assurance.pl`),
harness run receipts.

### Sovereign Mathematical Assurance
The proof product. Built on the PBOM inventory: kernel-checked proofs
(Lean / Coq) for the customer's obligations, with per-proof axiom inventories
and implementation correspondence.
**Delivers:** proof objects + kernel verification receipts.
**Evidence produced:** compiler exit 0, axiom inventories, `l0_gate.pl` ADMIT
records, SHA3-512 proof-object hashes.

### Sovereign Continuous Assurance
The recurring assurance product. `continuous-assurance.pl` watches source
hashes, identifies affected dependencies, invalidates stale proof receipts,
recalculates cryptographic exposure, and generates incremental BOM diffs.
**Delivers:** periodic BOM diffs + invalidation reports.
**Evidence produced:** `CONTINUOUS-ASSURANCE-TEST-RECEIPT.txt`-style run receipts
and `BOM-DIFF.json` artifacts.

### Sovereign Enterprise Appliance
The on-premises product. The CLI + continuous-assurance tooling packaged for
deployment on customer-controlled infrastructure, offline, with no mandatory
external API.
**Delivers:** installed tooling + runbooks for the customer's operators.
**Evidence produced:** installation and smoke-test receipts.

## Service lines

### Initial discovery assessment
A one-off engagement: run Sovereign Discovery against the customer's source
directories under their policy file.
**Delivers:** the full BOM set, the five HTML reports, and the receipt.
**Evidence produced:** the deliverable files + `SHA3-512SUMS`.

### Migration engineering
Hands-on migration work: replace quantum-vulnerable dependencies, wire PQC
replacements, re-verify.
**Delivers:** migrated code + updated CBOM + PQC migration report.
**Evidence produced:** before/after CBOM diffs, harness run receipts.

### Formal verification services
Kernel-checked proofs for the customer's obligations (Lean / Coq), with axiom
inventories and correspondence to the implementation.
**Delivers:** proof objects + verification receipts.
**Evidence produced:** compiler exit 0, axiom inventories, ADMIT records,
proof-object hashes.

### Annual enterprise licensing
A yearly license to use the BOM tooling and reports on-premises, including
updates to the inventory tooling.
**Delivers:** license + tooling updates.
**Evidence produced:** license record. No certification is included or implied.

### Recurring assurance subscriptions
Scheduled continuous-assurance runs (hash-watch, stale-receipt invalidation,
crypto-exposure recalculation, incremental BOM diffs) on a recurring basis.
**Delivers:** periodic BOM diffs + invalidation reports.
**Evidence produced:** per-run CA receipts and `BOM-DIFF.json` artifacts.

### On-premises deployment and support
Installation of the CLI + continuous-assurance tooling on customer-controlled
infrastructure, offline, plus operator support.
**Delivers:** installed tooling + runbooks + support.
**Evidence produced:** installation and smoke-test receipts.

## Explicit non-claims

- No certifications are claimed for any product or service.
- No compliance claim is made; compliance requires certification, which has
  not been obtained.
- No vulnerability assessment is included unless an offline CVE database is
  available at assessment time; where none is available the assessment records
  "not assessed offline".
- No performance guarantees are made: no PQC timing or benchmark is measured
  in this delivery.
- No NIST guidance mapping is claimed unless the actual guidance text is
  cited from a source on disk.
- Findings are evidence statements, not risk scores: no risk score, severity
  rating, or probability is assigned anywhere in this delivery.
