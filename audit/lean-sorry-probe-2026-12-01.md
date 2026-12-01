# Lean proof-debt probe — every Lean file, sorry/admit audit

Generated: 2026-12-01 ~02:14 PST, by direct read of every `.lean` file (grep for the words `sorry`/`admit`, then read each hit in context to separate real terms from prose/comments).

Scope: two repos, both at their current remote-main tips.
- AHMADALIPARR/sovereign-finance @ 31d3a9a (33 `.lean` files)
- Reimann-Operator @ 139ca481 (86 `.lean` files)

Total Lean files probed: 119.

## Result

**Real `sorry` terms: 3. Real `admit` terms: 0.**

Every other hit for the words `sorry` / `admit` is prose or a comment (e.g. a header stating "zero `sorry`"), not a term. Those are listed in §3 so the count is auditable.

## §1 — The 3 real sorry terms

### 1. Reimann-Operator `lean/RiemannDiracOperator.lean:99`
`theorem self_adjoint_spectrum_is_real` — "The spectrum of a self-adjoint operator lies in ℝ."
- `sorry -- This follows from functional analysis (in Mathlib via eigenvalue_eq_conj_eigenvalue for self-adjoint operators)`
- Status: OPEN, NOT CLOSABLE by a small edit. Proving that every element of the spectrum (not just eigenvalues with an eigenvector) of a self-adjoint operator is real requires spectral theory / a resolvent argument in Mathlib. The cited lemma is about eigenvalues, not the full spectrum. This is a substantial formalization, not a one-line fix.

### 2. Reimann-Operator `lean/RiemannDiracOperator.lean:151`
`theorem riemann_hypothesis_via_dirac_operator` — the Riemann Hypothesis via the Dirac operator / Connes trace formula.
- `sorry -- This final rewrite requires the full Trace Formula (Connes).`
- Status: OPEN, UNCLOSABLE. This is the Riemann Hypothesis itself, an unsolved mathematical problem. No one can close it. The sorry is there because RH is unproven.

### 3. Reimann-Operator `research/red-functor/apd-64/failure-modes/GradingSimpStall.lean:23`
`theorem grade_add_stall` — `grade (a + b) = grade a + grade b` for a general `[AddGroup α]`.
- The file header states: "Failure-mode model (NOT imported into ReimannOperatorChecked). Demonstrates residual goals when [AddGroup α] lacks commutativity. Do not promote; this file is excluded from the checked build."
- The odd case reduces to `-b k + -a k = -a k + -b k`, which needs commutativity. The comment says `exact add_comm _ _  -- withheld to model the stall`.
- Status: OPEN, UNCLOSABLE AS STATED. The theorem is FALSE for a non-commutative `AddGroup` (in general `-b + -a ≠ -a + -b`). It can only be "closed" by changing the hypothesis to `AddCommGroup` (changing the statement) or by leaving it as the deliberate failure-mode demonstration it is. I did not change the statement.

## §2 — Standalone sovereign-finance (33 files): 0 real sorry, 0 real admit

All 6 word-hits are prose/comments, not terms:
- `audit/ProofDebtAudit.lean:151` — "No sorry introduced." (prose)
- `hkdsl/BooleE7GKN.lean:44` — "Closes Boole's 172-year foundational sorry." (comment); `:259` — "-- All zero sorry." (comment)
- `hkdsl/ParrPapers.lean:120` — "-- Contraction rate statement (formal statement, sorry-free path...)" (comment)
- `hkdsl/QuantumCircuitDebt.lean:3` — "Zero `axiom` declarations, zero `sorry`..." (header prose)
- `hkdsl/ReadmeProofDebt.lean:3` — "Zero `axiom` declarations, zero `sorry`." (header prose)
- `hkdsl/T7Rat.lean:8` — "-- proved directly. Verified: lean exit 0, zero sorry." (comment)

The 798 `axiom` lines in the standalone repo (399 in `hkdsl/ParrFolio.lean`, 399 in `hkdsl/ParrFolioAlgebra.lean`) are the vocabulary definitions (PF, Debt, EmptyDebt, quillStep, etc. plus 392 predicate axioms). They are the language, not unproven theorems. The 470 + 500 PF statements remain open debt in the ledger because they are unprovable under the current axioms by design (proved only as model theorems in ParrFolioModel / ParrFolioAlgebraModel).

## §3 — Reimann-Operator word-hits that are NOT real terms (86 files)

- `experimental/l500-lab/lean/QuantumLambda.lean:37-39` — three `-- theorem ... := sorry` lines, all commented out. 0 real terms.
- `lean/SovereignRHLock.lean:4` — "- ZERO `sorry`" (prose); `:51` — "cannot admit an RH proof" (prose, the word "admit" in English). 0 real terms.
- `quantum/sovereign_rh_quantum_encodings_and_lemmas.lean:6,163` — "Zero sorry" (comment/prose); `:208` — "cannot admit an RH proof" (prose). 0 real terms.
- `research/premidoral/lean/Premidoral.lean:11` — "No sorry." (comment). 0 real terms.
- `research/red-functor/sovereign-finance/audit/ProofDebtAudit.lean:151` — "No sorry introduced." (prose). 0 real terms.
- `research/red-functor/sovereign-finance/hkdsl/BooleE7GKN.lean:44,233` — comments. 0 real terms.
- `research/red-functor/sovereign-finance/hkdsl/ParrPapers.lean:120` — comment. 0 real terms.
- `research/red-functor/sovereign-finance/hkdsl/T7Rat.lean:8` — comment. 0 real terms.

## §4 — What "closed" means here, and what remains

- A Lean file is "closed" in this probe when it contains zero real `sorry` / `admit` terms.
- Standalone sovereign-finance: 33/33 files closed (0 real terms).
- Reimann-Operator: 84/86 files closed; 2 files open (RiemannDiracOperator.lean with 2 sorries, GradingSimpStall.lean with 1 sorry).
- The 3 open sorries are not closable by editing: one is the Riemann Hypothesis (unsolved), one needs substantial Mathlib spectral theory, one is a deliberately false-as-stated failure-mode demo.
- The ledger debt (sovereign-finance 6050 total / 6027 open / 23 closed, at main tip 9a59bff) is a separate count from sorry terms. SF-020 and SF-021 were closed by sync (commits 03e456e and 9a59bff) after this probe's core count was taken; the ledger was 6050/6029/21 at the time of the probe and is 6050/6027/23 now. Most ledger entries are open obligations (conjectures, missing infrastructure, unprovable-by-design statements), not `sorry` terms in a file. Closing a ledger entry requires a kernel-checked proof, not removing a word.

## Method note

Counts are word counts from `grep -rlnwE "sorry|admit" --include="*.lean"` followed by reading each matched line in context. The earlier audit figure "16 sorry, 2 admit across 10 files" counted the words (including prose/comments). The real-term count is 3 sorry, 0 admit. No file was modified in this probe. No Lean compile was re-run (per the trust rule for verified main work); the sorry terms were read directly from the files.
