# HAWK — OCaml synthesis, reconciled debt ledger

Scope: independent exact arithmetic model, not a verified extraction and not a security endorsement. The original ledger is preserved in provenance/PROOF-DEBT.original.md. Historical closure reports are not promoted into current verified facts. All eleven parent obligations remain unresolved in this package.

| ID | Current status | Evidence boundary |
|---|---|---|
| HAWK-01 | ACTIVE | Generic rational Gram quadratic form and LDL positivity algorithm supplied; cyclotomic trace and keygen correspondence missing. |
| HAWK-02 | SOURCE_WRITTEN / ACTIVE | Original ledger describes NMA draft. Exact theorem bodies unavailable; finite probability operations do not establish extraction. |
| HAWK-03 | ACTIVE | Signing, sampler, oracle and freshness semantics missing. |
| HAWK-04 | ACTIVE | Independent rational-base finite Gaussian model, TV envelope and parity bounds supplied. No checked Coq statements or equation (3)-(4) correspondence. |
| HAWK-05 | ACTIVE | Exact geometric-unit parity lemma and its proof not supplied. |
| HAWK-06 | ACTIVE | Classical oracle programming and preimage probability bounds absent. |
| HAWK-07 | ACTIVE | Sim/Trans distance and transcript preservation absent. |
| HAWK-08 | ACTIVE | Geometric-unit freshness and repeated salt semantics absent. |
| HAWK-09 | ACTIVE | Reduction composition and concrete parameter instantiation absent. |
| HAWK-10 | ACTIVE | QROM / quantum random-oracle claims not present. |
| HAWK-11 | ACTIVE | End-to-end advantage statement against the withdrawn HAWK parameters not present. |

## Notes

- The OCaml model is an independent mathematical argument; it is not a kernel-checked proof or identified with FH23 equations (3)-(4).
- `Gram.make` requires a nonempty symmetric square rational matrix and copies input rows to protect the shape invariant. `quadratic` computes x^T G x. Exact unpivoted LDL^T checks positive definiteness by rejecting any nonpositive diagonal pivot.
- The CheckAx files contain commands, not command results. `assumption_inventory.tsv` records all 60 command targets as NOT_CHECKED.
