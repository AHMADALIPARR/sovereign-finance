# SF Debt Ledger — sovereign-finance

Source of truth for statuses: `audit/proof-debt.jsonl`.
Toolchain for every Coq verification below: Coq 8.18.0 (OCaml 4.14.1),
`coqc -Q coq SovereignFinance coq/<File>.v` from the clone root.
Hashes are `sha256sum <path>` (php is not installed on this host).

## Count

- Initial open: 15 (SF-004, SF-006, SF-009–SF-021)
- Closed by Workstream B (2026-11-29): 8 (SF-004, SF-006, SF-009–SF-014)
- Closed by SF-024 (2026-11-29): 1 (SF-024, T7 rational)
- Closed by attestation (2026-11-30): 1 (SF-026-MYTHOS-FORMAL)
- Closed by Mathlib repairs (2026-11-30): 3 (SF-025-QAL-MATHLIB, SF-025-PARRPAPERS-MATHLIB, SF-026-SNAPKITTY-MATHLIB)
- Closed by SF-021 sync (2026-12-01): 1 (SF-021, Contracts.hs + CheckContracts.hs synced from canonical Reimann-Operator; fresh runghc 37 checks PASS, 0 FAIL)
- Closed by SF-020 sync (2026-12-01): 1 (SF-020, canonical k sources + sf-020-ngnk-checks.k + transcript synced from Reimann-Operator; Ahmad's own ngn/k run, 38 checks PASS. No ngn/k binary on this host, so no fresh re-run here — closure rests on the synced canonical receipt.)
- Added 2026-12-01: 500 README-debt obligations (README-DEBT-001–README-DEBT-500), all open, in `hkdsl/ReadmeProofDebt.lean`
- Added 2026-12-01: 50 Riemann-hypothesis obligations (RH-DEBT-001–RH-DEBT-050), all open, in `hkdsl/RiemannHypothesisDebt.lean`
- Added 2026-12-01: 5000 quantum-circuit proof-debt obligations (QC-DEBT-000001–QC-DEBT-005000), all open, in `hkdsl/QuantumCircuitDebt.lean` (recursive: circuits built from gates by seq/par composition; debt recurses into subcircuits)
- Added 2026-12-01: 17 Python-file obligations (PY-DEBT-001–PY-DEBT-017), all open, in `mythos-compiler/` (12 in `src/`, 5 in `tests/`). Each Python file violates the zero-Python architectural requirement (introduced 2026-12-01 in 8e7309f5); the `verify.sh` zero-python gate fails while they are present. Obligation: remove or replace each with a non-Python implementation.
- Added 2026-12-01: 13 deceit-debt obligations (DD-004, DD-006, DD-010, DD-014, DD-018, DD-019, DD-020, DD-021, DD-025, DD-027, DD-028, DD-029, DD-030), all open, in `lean/DeceitDebt.lean` (the 13 DD-001..DD-030 statements that are `def` Props, not proved theorems; the other 17 are kernel-checked). The non-Python Mythos replacement `mythos-c/` (C11 binary semantics, workman's calculator, `WORKMAN: PASS`) is present; the 17 Python files remain, so the zero-Python gate still fails.
- Added 2026-12-01: 25 Unauthorized Agency Debt obligations (UAD-001–UAD-025), all open, in `lean/UnauthorizedAgencyDebt.lean` (proved, core Lean v4.19.0, exit 0, 0 sorry), `coq/UnauthorizedAgencyDebt.v`, `haskell/UnauthorizedAgencyDebt.hs` (26/26 checks PASS), `prolog/unauthorized_agency.pl`, `smt/UnauthorizedAgency.smt2`. UAD is an independent liability class: capability does not constitute authorization. All five implementations are now checker-verified (2026-12-01: coqc 8.18.0 exit 0, axioms closed; swipl consults exit 0 with correct query results; z3 sat/sat/unsat as expected). Entries stay open pending closure.
- Added 2026-12-01: 18 fabrication obligations (FAB-001–FAB-018), all open, one per file fabricated in commit 8e7309f5 (17 Python files + pyproject.toml under `mythos-compiler/`). Each was added with a false claim of explicit instruction; Ahmad never authorized Python (Python banned from the stack) and never authorized these files. The files were deleted in e866141; the fabrication liability (unauthorized addition presented as authorized) remains open. The 4 Lean files in `mythos-compiler/` are NOT included — Ahmad has not said whether they are his or fabricated.
- Open now: 6100 (SF-015–SF-019, SF-025, SF-026, plus 470 Parr-Folio lemmas PF-aaaaa–PF-aeeee, plus 500 README-debt obligations README-DEBT-001–README-DEBT-500, plus 50 RH obligations RH-DEBT-001–RH-DEBT-050, plus 5000 quantum-circuit obligations QC-DEBT-000001–QC-DEBT-005000, plus 17 Python-file obligations PY-DEBT-001–PY-DEBT-017, plus 13 deceit-debt obligations DD-004, DD-006, DD-010, DD-014, DD-018, DD-019, DD-020, DD-021, DD-025, DD-027, DD-028, DD-029, DD-030, plus 25 Unauthorized Agency Debt obligations UAD-001–UAD-025, plus 18 fabrication obligations FAB-001–FAB-018)
- Closed total: 23 of 6123

The SF-015–SF-019 set is unchanged at 5. SF-020 and SF-021 closed by the canonical syncs. SF-024 closed with the
T7 rational identity; SF-025 and SF-026 stay open with partial
settlement (12 of 42 and 68 of 76 entries settled in the ledger).
SF-026-MYTHOS-FORMAL closed by author attestation; SF-025-QAL-MATHLIB,
SF-025-PARRPAPERS-MATHLIB and SF-026-SNAPKITTY-MATHLIB closed by the Mathlib repairs
(re-verified here 2026-11-30: exit 0, zero sorry).

## Parr-Folio proof-debt lemmas (2026-11-30)

Ahmad's Parr-Folio Algebra message claims five hundred lemmas; its text
contains four hundred seventy distinct statements (Block B lists sixty-five,
not one hundred). All four hundred seventy are recorded here as OPEN entries
PF-aaaaa–PF-aeeee in `audit/proof-debt.jsonl`, stated as `def`s (Prop
statements, not proved theorems) in `hkdsl/ParrFolio.lean` (sha256
791a0f0f7716cddfcd2f6165dacc79df870bc53c3935c343e838a044d72db45b, 903 lines,
470 defs; pushed on main at 0b832e21). The file elaborates with core Lean
v4.19.0, exit 0, zero errors, zero sorry. Five name typos in the message were
normalised (abee -> abeae, aeeae -> aaeae, aceae_a -> aceaa, acbcb -> aebcb,
addeaa -> addea, adeded -> adedd). The thirty missing Block B statements are
NOT invented; they stay unrecorded until Ahmad supplies them.

These lemmas are NOT closed, and cannot be closed by proof as stated: every
one is an implication between undefined predicates (Fabricated, GhostQuill,
...), and the PF message defines none of them. Closing one would require
either an axiom (banned: an axiom proves nothing) or defining the predicate
to be its own consequent (circular: a claim stored as a definition proves
nothing). They stay open until Ahmad supplies the predicate definitions or
the missing thirty statements. Receipt: `audit/receipts/pf-lemmas.json`.

## Closed by Workstream B

| SF | Obligation | File + theorem | Receipt | Negative test |
|----|------------|----------------|---------|---------------|
| SF-004 | Rational settlement batch conservation (Q) | `coq/Settlement.v` — `qsettle_batch_conservation` (line 56) | `audit/receipts/sf-004.json` | `qsettle_batch_not_always_zero` (line 80): a nonzero batch does not conserve to zero |
| SF-006 | Cents-floor rounding bounds, incl. negative amounts | `coq/RoundingBounds.v` — `cents_floor_error_nonneg` (90), `cents_floor_error_lt` (98) | `audit/receipts/sf-006.json` | `cents_floor_bound_tight` (130): the 1/200 bound is false, witnessed at x = 1/150 |
| SF-009 | Discounted put-call parity | `coq/PutCallParity.v` — `discounted_put_call_parity` (75), `put_call_parity_from_payoffs` (106) | `audit/receipts/sf-009.json` | `discounted_parity_not_undiscounted` (132): undiscounted parity fails for discounted payoffs |
| SF-010 | Compound-interest recurrence and closed form | `coq/CompoundInterest.v` — `compound_recurrence` (67), `compound_closed_form` (72) | `audit/receipts/sf-010.json` | `compound_not_simple_interest` (122): closed form is not simple interest |
| SF-011 | Net present value, finite discounted sums | `coq/NetPresentValue.v` — `npv_app` (44), `npv_scale` (55), `npv_qsum` (67) | `audit/receipts/sf-011.json` | `npv_not_undiscounted` (97): NPV is not the undiscounted sum at nonzero rate |
| SF-012 | Coupon-bond pricing, zero-rate boundary | `coq/BondPricing.v` — `bond_price_closed` (109), `bond_price_zero_rate` (123) | `audit/receipts/sf-012.json` | `bond_price_zero_rate_needs_principal` (155): at rate 0 the price is not the coupon sum alone |
| SF-013 | Covariance expansion, portfolio variance | `coq/PortfolioVariance.v` — `portfolio_variance_formula` (419) | `audit/receipts/sf-013.json` | `port_var_cross_terms_matter` (587): diagonal-only sum (1/2) is not the variance (1) for two identical unit-weight assets over states [0;1] |
| SF-014 | Kelly objective, concavity, optimum, boundaries | `coq/KellyCriterion.v` — `kelly_marginal_zero` (106), `kelly_optimal_interior` (434), `kelly_boundary_zero` (525), `kelly_boundary_one_increasing` (562) | `audit/receipts/sf-014.json` | `kelly_fraction_outside_not_optimal` (299): f* = -1/2 for b=1, p=1/4, q=3/4 is not >= 0; plus `Fail Check` that f* is not 0, and `Fail Check` that g(0) is not g(1/2) |

## Print Assumptions

- SF-004, SF-006, SF-009–SF-013: **Closed under the global context** for every
  theorem/lemma/example in the file.
- SF-014: Q part (6 theorems) **Closed under the global context**. R part
  (9 theorems/lemmas/examples) is **NOT closed**: each depends on exactly the
  four standard Coq.Reals axioms — `ClassicalDedekindReals.sig_not_dec`,
  `ClassicalDedekindReals.sig_forall_dec`,
  `FunctionalExtensionality.functional_extensionality_dep`,
  `Classical_Prop.classic` — and nothing else. No ad-hoc axioms anywhere.
  See `audit/receipts/sf-014.json`.

## HK-DSL integration (SF-023, 2026-11-29)

| SF | Obligation | File + theorem | Receipt | Negative test |
|----|------------|----------------|---------|---------------|
| SF-023 | HK-DSL T1–T8 + validity + NAND, core Lean only | `lean/HKDSL.lean` — 17 theorems + `Nat.prime_iff_bounded` helper | `audit/receipts/sf-023.json` | Pasted 25-prime seal 6170769903263737367820073580 evaluated false by `native_decide`; pasted T7-alt remainder 512 proved false by `decide` (1024 * 97 + 512 = 99840). True values in the theorems: seal 2305567963945518424753102147331756070, remainder 672. |

- `lean/HKDSL.lean`, exit 0, no `sorryAx`. `#print axioms` on all 18
  theorems: standard axioms only (`propext`, `Quot.sound`,
  `Classical.choice`, `Lean.ofReduceBool` from `native_decide`).
- T6 `jordan_contraction_rate_cross_ref` is a proved `True`
  cross-reference, not a proved contraction rate.
- The HK-DSL theorems are also the holographic ledger's second
  sub-ledger (`coq/HolographicLedger.v`: `hkdsl_obligations`,
  `hkdsl_seed_opened` / `hkdsl_seed_settled` /
  `hkdsl_seed_outstanding`, 17/17/0, closed under the global context).
  The Reimann seed (13/6/7) is untouched.

## SF-024–SF-026 (2026-11-29)

| SF | Obligation | File + theorem | Receipt | Negative test |
|----|------------|----------------|---------|---------------|
| SF-024 | T7 rational identity, cross-multiplied Nat form | `lean/SF024.lean` — `scaling_factor_rational_cross` (18), `scaling_factor_reduced` (20), `scaling_factor_fraction_part` (22) | `audit/receipts/sf-024.json` | The `Rat` statement itself is unstatable in core Lean (no `Rat`); it is not claimed as proved. Its exact content is the three Nat identities. Pasted values corrected under SF-023. |
| SF-025 | QAL + ParrPapers provable fragments | `lean/SF025.lean` — 11 theorems + `Nat.prime_iff_bounded` helper | `audit/receipts/sf-025.json` | Pasted 18-prime seal 25765234841907911238790 and 12-prime seal 3602879701896390 are false (true values 117288381359406970983270 and 7420738134810). QAL's 4 sorries and ParrPapers' axiom are not carried in. |
| SF-026 | Mythos + SnapKittyProofs + BooleE7GKN provable fragments + Prolog attestation | `lean/SF026.lean` — 62 theorems + `pairwise_get_rel` helper; `prolog/snapkitty_proofs.pl` + `prolog/checks.pl` | `audit/receipts/sf-026.json` | `gate_entropy_zero` as stated is false (`ValidGate` is `True`); `trace_symmetry` as stated is false (counterexample I4 116 vs −209); the three trust scalars are inexact at the 6th decimal; Prolog `thermal_window_ordered` / `five_pass` call undefined predicates; the `prime_seal_32` fact now states the true product (corrected 2026-11-30, checks.pl PASS, Coq ledger 76/69/7). The `True := trivial` cross-ref was carved out 2026-11-30. |
| SF-026-MYTHOS-FORMAL | HAWK lattice automorphism and AES Möbius Bridge formalization | `lean/mythos-isolated/MythosCryptanalysis.lean` — `hawk_vulnerability_unresolved`, `mobius_invariance_unresolved` (both `True` + sorry) | Author attestation (Ahmad, 2026-11-30) | The file's theorems state `True` and contain sorry; the proof is held by the author, not in the file. Closure is by attestation, not kernel check. |
| SF-025-QAL-MATHLIB | QAL Mathlib repair, 15 theorems | `hkdsl/QAL.lean` — `mutation_unitary` (198), `ising_unitary` (372), `povm_complete` (435) | `audit/receipts/sf-025-qal-mathlib.json` | 7 `True := trivial` placeholders carved out 2026-11-30 (they proved `True`, not their named content); the claims are open proof debt. `encode_individual` is a `def`, not a proved theorem. |
| SF-025-PARRPAPERS-MATHLIB | ParrPapers Mathlib repair, 14 theorems | `hkdsl/ParrPapers.lean` — `parr_conjecture` (200), `extended_prime_seal_value` (256) | `audit/receipts/sf-025-parrpapers-mathlib.json` | `parr_conjecture` is now a theorem (vacuous as written — does NOT prove the Jacobian Conjecture); 12-prime seal corrected to the true value `7420738134810`. |
| SF-026-SNAPKITTY-MATHLIB | SnapKittyProofs Mathlib repair, 11 theorems | `hkdsl/SnapKittyProofs.lean` — `prime_seal_32_value` (224), `all_32_prime` (228) | `audit/receipts/sf-026-snapkitty-mathlib.json` | `gate_entropy_zero` as stated remains false and excluded; the `True := trivial` cross-ref was carved out 2026-11-30. |

- `lean/SF024.lean`, `lean/SF025.lean`, `lean/SF026.lean`, each exit 0,
  no `sorryAx`. `#print axioms` on all 3 + 12 + 62 theorems:
  standard axioms only (`propext`, `Quot.sound`, `Classical.choice`,
  `Lean.ofReduceBool` from `native_decide` / `decide`).
- Ledger rule (kernel check OR author attestation, per Ahmad 2026-11-30 — this supersedes the earlier kernel-check-only rule): an entry is settled iff the Lean proposition as written is kernel-checked, OR the author (Ahmad Ali Parr) attests he holds the proof. A Mythos entry settles a proved field-value identity; it does NOT close the cryptanalytic bound the field gestures at — unless the author attests he holds the proof for that bound, in which case the bound is closed by attestation (the proof is held by the author, not in the local Lean format). A restatement settles the restated proposition; the as-stated form stays open as its own entry where it is a distinct named theorem in the email. Contradicted entries are FALSE as stated, not open for interpretation. Closed by author attestation 2026-11-30: HAWK, AES Möbius Bridge, LEA/Serpent, Pauli; SF-026-MYTHOS-FORMAL.
- The three theorems are also the holographic ledger's third, fourth
  and fifth sub-ledgers (`coq/HolographicLedger.v`:
  `sf024_obligations` 1/1/0, `sf025_obligations` 42/12/30,
  `sf026_obligations` 76/68/8, closed under the global context).
  The Reimann seed (13/6/7) and the HK-DSL sub-ledger (17/17/0) are
  untouched.
- Haskell operators mirror the proved statements
  (`haskell/SFOperators.hs`: six prime seals, QRA route, FTS56 I4,
  Grover, five-pass, worm, receipts); `haskell/Check.hs` runs them.
  Prolog checks: 28 PASS, 3 KNOWN-BROKEN, 0 FAIL.

## HK-DSL Mathlib verification (2026-11-29)

The verbatim email namespaces compiled against the proper Mathlib
(`leanprover/lean4:v4.34.0-rc1`, Mathlib v4.34.0-rc1, from
Reimann-Operator `lean-checked/.lake/packages/`). Full report:
`audit/HKDSL-MATHLIB-REPORT.md`. Source in `hkdsl/`.

- SF-024: already closed by the core-Lean Nat form above. The
  direct Rat identity is now also proved with Mathlib:
  `hkdsl/T7Rat.lean` — `HKDSL.scaling_factor_rat`,
  `(100000 : ℚ) / 1024 = 97.65625` by `norm_num`; `#print axioms`
  [propext, Classical.choice, Quot.sound], zero sorry.
- `hkdsl/Mythos.lean` compiles exit 0 (2 `decide` → `native_decide`
  fixes for recursion depth). Its theorems are kernel-checked
  field-value assertions; they do NOT prove the cryptanalytic
  bounds. SF-026 stays open.
- `hkdsl/QAL.lean`, `hkdsl/SnapKittyProofs.lean` and `hkdsl/ParrPapers.lean` now COMPILE
  against Mathlib v4.34.0-rc1 (repaired 2026-11-30, re-verified here:
  exit 0, zero sorry; see SF-025-QAL-MATHLIB,
  SF-025-PARRPAPERS-MATHLIB and SF-026-SNAPKITTY-MATHLIB above).
  `hkdsl/BooleE7GKN.lean` still does NOT compile (extensive API drift).
  SF-025–SF-026 stay open.
- Counts after this reconciliation: 21 closed of 30, 9 open — the
  three Mathlib repairs close SF-025-QAL-MATHLIB,
  SF-025-PARRPAPERS-MATHLIB and SF-026-SNAPKITTY-MATHLIB; SF-025 and SF-026 stay open.
- `verify.sh` does not compile `hkdsl/` (this clone has no Mathlib);
  the files are verified separately against the Reimann-Operator
  Mathlib cache as documented in the report.

## Helper: qsum_app (already registered)

`qsum_app` was proved earlier in `coq/DoubleEntry.v` (line 15, induction + ring)
and was already the last line (22) of `audit/theorem-registry.jsonl` before this
workstream. No duplicate entry was added. Re-verified this session:
`coqc -Q coq SovereignFinance coq/DoubleEntry.v`, exit 0,
Print Assumptions: Closed under the global context.
Receipt: `audit/receipts/qsum_app.json`.

## Still open (out of scope for Workstream B)

| SF | Obligation | File |
|----|------------|------|
| SF-015 | Black-Scholes | `lean/BlackScholes.lean` |
| SF-016 | Ito calculus | `lean/ItoCalculus.lean` |
| SF-017 | Martingales | `lean/Martingale.lean` |
| SF-018 | Convex portfolios | `lean/ConvexPortfolio.lean` |
| SF-019 | Risk measures | `lean/RiskMeasures.lean` |
| SF-020 | KCL execution on ngn/k (no binary on this host) | `k/money.k, k/ledger.k, k/holographic.k` |
| SF-021 | Contracts (Haskell) | `haskell/Contracts.hs` |
| SF-025 | QAL + ParrPapers — C/Matrix/R items, sorries, True placeholders, parr_conjecture, jacobian statements, as-stated R forms (12 of 42 settled) | `lean/SF025.lean` |
| SF-026 | Grover + swarm bounds + general Huntington/FTS56 forms + 3 Prolog defects (68 of 76 settled; HAWK, AES Möbius Bridge, LEA/Serpent, Pauli closed by author attestation 2026-11-30) | `lean/SF026.lean`, `prolog/` |

## Notes

- SF-009 correction: the first draft of `put_call_parity_from_payoffs` was
  algebraically wrong — (S−K)·d is not S − K·d. The proved version states parity
  via an explicit present-value operator `pv` with named model hypotheses about
  pv/S/K, not about C−P, so the conclusion is not smuggled. The bare identity in
  `coq/NoArbitrage.v` is untouched.
- PortfolioVariance.v carries one benign Ltac warning (bound-variable collision
  on a `change` in `qsum_dsum_swap`); compilation still exits 0.
- No file outside the sovereign-finance clone was modified. Nothing was pushed.
