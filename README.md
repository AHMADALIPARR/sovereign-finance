# sovereign-finance

Exact money, double-entry accounting, settlement conservation, and
no-arbitrage identities, proved before any stochastic calculus.

Lives at `research/red-functor/sovereign-finance/` in Reimann-Operator.
Its purpose is to introduce new mathematical concepts to
Reimann-Operator, using finance. The concepts here are cloned from
the sovereign-finance repository, which is kept at
https://github.com/AHMADALIPARR/sovereign-finance

One ledger only: `research/red-functor/sovereign-finance/audit/` in
Reimann-Operator is the ledger. The standalone sovereign-finance
repository is a snapshot to sync, not a second ledger to audit.
Never audit both as if they were two ledgers. The proof-debt
ledger, the treasury registry, and the forge registry all live
here, in `audit/`, and nowhere else. If a count in this README
disagrees with a count in `audit/`, the `audit/` files are right
and this README is stale — fix the README, not the ledger. Every
number in this file was read off the ledger, the registries, or a
command that ran here; none of it is invented.

## Order of work

1. Double-entry accounting, exact monetary arithmetic, settlement
   conservation, no-arbitrage identities. (This tranche.)
2. Compound interest, net present value, bond pricing, put-call parity,
   portfolio variance, Kelly criterion. (Open proof debt.)
3. Stochastic calculus: Black-Scholes, Ito calculus, martingales,
   convex portfolios, risk measures. (Open proof debt, last.)
4. HK-DSL: Ahmad's handwritten mathematics (T1–T8, validity, NAND
   kernel), core Lean only, closed. See HK-DSL below.
5. SF-024–SF-026: the remainder of the HK-DSL email (QAL, ParrPapers,
   Mythos, SnapKittyProofs, BooleE7GKN, Prolog attestation), core Lean
   only for the provable fragments. See SF-024–SF-026 below.
6. Sovereign Treasury Kernel: the formally verified, multi-entity
   treasury operating system. The first workstream is the verified
   financial state machine connecting the mathematical foundations to
   real treasury operations — authorization, conservation, solvency,
   admission — before Black-Scholes or continuous Ito calculus is the
   blocker. See Treasury Kernel below. This is the production track;
   the 470 Parr-Folio research statements stay in the research ledger
   and are tracked separately from financial production readiness.

## Current state

The machine-readable proof-debt ledger is `audit/proof-debt.jsonl`:
500 total obligations, 477 open, 23 closed. The 470 Parr-Folio
research statements are open in that ledger; they are research, not
production. The production readiness of the treasury is tracked in two
separate registries, not in the research ledger:

- `audit/treasury-registry.jsonl` — the production theorem registry.
  15 total, 5 closed (TR-001..TR-005), 10 open (TR-006..TR-015).
  TR-001 conservation per currency, TR-002 unauthorized transfers
  cannot change balances, TR-003 insufficient funds prevent
  settlement, TR-004 duplicate instructions cannot duplicate
  payments, TR-005 atomic journal posting. Open: concurrency,
  immutability, compensating entries, replay, reconciliation,
  consolidation, FX rounding bounds, reservation, crash recovery,
  portfolio policy.
- `audit/forge-registry.jsonl` — the FORGE asset-model registry.
  15 total, 3 closed (FRG-001..FRG-003), 12 open (FRG-004..FRG-015).
  FRG-001 supply invariant S_t = S_0 + M_t - B_t, FRG-002 reservation
  invariant 0 <= R_a <= B_a with A_a = B_a - R_a, FRG-003 the
  universal asset type and precision rules. Open: issuance
  authorization, burn-to-account binding, FRG transfer, Base Sepolia
  reconciliation, resource consumption, fiat/token separation,
  issuance cap, audit trail, concurrency, crash recovery, valuation,
  production readiness.

Closed in this tranche, with evidence on main: SF-020 (KCL
money/ledger/holographic executed on ngn/k, `/workspace/bin/k`;
the as-received K sources exited 0 but defined nothing, because a
lone `/` line is an ngn/k block comment to EOF — the dialect/syntax
was fixed and the transcript recorded), SF-021 (Haskell contracts
constructed and run on GHC 9.6.6, 37 checks), SF-024 (T7 rational
identity). The L500 PQ twin was reproduced on OpenSSL 3.5.9
(ML-DSA-65 + SLH-DSA-SHA2-192s). SF-017 and SF-019 were closed with
Mathlib proofs and then reverted whole (PR #30); SF-015/016/017/018/019
are open. The DEBT-LEDGER.md totals match the JSONL (500 / 477 / 23);
an earlier 21-vs-22 discrepancy was the SF-020 closure and is fixed.

What is open, in one place: SF-015..SF-019 (the continuous cases need
Mathlib MeasureTheory/Probability; the finite/discrete versions are
built and kernel-checked), SF-025 (30 of 42 outstanding), SF-026
(7 outstanding), the RED continuous circuit, L502 (blocked, awaiting
direction), the "1599 lab" (unidentified), and the Treasury
TR-006..TR-015 + FRG-004..FRG-015. The full open-work list is
`research/red-functor/handoffs/handoff-open-work-2026-11-30.md` in
Reimann-Operator.

## Representations

Money is exact rational arithmetic (Q), never float.

- `k/` — KCL (ngn/k) semantics. `binary.k` is layer 0, the canonical
  big-endian binary contract, copied byte-identical as received.
  `money.k` is exact Q arithmetic on `(num;den)` pairs; `ledger.k` is
  double-entry and settlement on top of it; `holographic.k` is the
  holographic ledger (any sub-ledger of balanced transactions sums to
  zero; settled + outstanding = opened). SF-020 is closed: KCL
  money/ledger/holographic was executed on ngn/k
  (`/workspace/bin/k`, sha256 c6b94d98…). The as-received K sources
  exited 0 but defined nothing — a lone `/` line is an ngn/k block
  comment to EOF — so the dialect/syntax was fixed and the transcript
  recorded as evidence. There is no ngn/k binary on the audit VM, so
  KCL is not executed there; the executable checks of the same
  statements on that host are Coq, Haskell, Z3.
- `treasury/` — the Sovereign Treasury Kernel. `coq/TreasuryKernel.v`
  (TR-001..TR-005 proved, coqc exit 0, no Axiom/Admitted;
  conservation is Qeq, the canonical rational equality),
  `lean/TreasuryKernel.lean` (same state machine over Nat, core Lean
  v4.19.0, 5 theorems, `#print axioms` = [propext, Quot.sound], zero
  sorry), `haskell/TreasuryKernel.hs` (currency-indexed `Money`,
  hidden constructor, `mkMoney` rejects negatives, explicit FX
  `convert`, `applyInstruction` checks authorization, funds,
  idempotency, no self-transfer) + `haskell/TreasuryCheck.hs` (9/9
  PASS), `coq/ForgeSupply.v` + `lean/ForgeSupply.lean` +
  `haskell/ForgeAsset.hs` + `haskell/ForgeCheck.hs` (the FORGE asset
  model, FRG-001..FRG-003). See Treasury Kernel below.
- `haskell/` — `Currency.hs`, `Ledger.hs`, `Settlement.hs` are the
  executable `Rational` mirror; `HoloLedger.hs` is the holographic
  ledger mirror; `SFOperators.hs` is the HK-DSL computational
  operator module (prime seals, QRA route, FTS56 I4 over `Integer`,
  Grover, five-pass, worm, receipts); `Contracts.hs` is the
  certain-cashflow combinators and exact-Q properties (SF-021,
  constructed and run on GHC 9.6.6, 37 checks); `Check.hs` runs the
  checks.
- `coq/` — Coq proofs. `LedgerConservation.v` is the transfer
  (Z and Q), `DoubleEntry.v` the ledger, `Settlement.v` the batch,
  `RoundingBounds.v` exactness, `NoArbitrage.v` the FX round-trip and
  put-call parity identities, `HolographicLedger.v` the holographic
  ledger: any sub-ledger of balanced transactions sums to zero,
  settled + outstanding = opened, seeded with the Reimann-Operator
  obligations (13 opened, 6 settled, 7 outstanding) plus an HK-DSL
  sub-ledger (17 opened, 17 settled, 0 outstanding) plus SF-024
  (1/1/0), SF-025 (42/12/30) and SF-026 (76/68/8) sub-ledgers.
- `lean/` — `Transfer.lean` proves transfer over `Int` with core Lean
  only (no Mathlib). `HKDSL.lean` is Ahmad's handwritten HK-DSL
  mathematics (T1–T8, validity, NAND kernel), also core Lean only:
  17 theorems + 1 helper, `lean` exit 0, no `sorryAx`. `SF024.lean`
  (T7 rational, cross-multiplied Nat form), `SF025.lean` (QAL +
  ParrPapers provable fragments) and `SF026.lean` (Mythos +
  SnapKittyProofs + BooleE7GKN provable fragments) are also core Lean
  only, exit 0, no `sorryAx`. The stochastic
  Lean files are open.
- `prolog/` — `snapkitty_proofs.pl` is the email's Prolog attestation
  verbatim (its two broken rules and false seal fact documented, not
  repaired); `checks.pl` runs 28 checks (3 known-broken, 0 fail).
- `smt/` — Z3 constraint checks (`QF_LRA` / `QF_NRA`). A Z3 unsat is a
  constraint-consistency check, not a formal proof; the proofs are Coq.
- `audit/` — theorem registry, assumptions, proof debt. Open items are
  listed there, not hidden. Three registries live here:
  `proof-debt.jsonl` (the research ledger, 500 / 477 / 23),
  `treasury-registry.jsonl` (the production registry, 15 / 5 / 10),
  `forge-registry.jsonl` (the FORGE asset registry, 15 / 3 / 12).
  `DEBT-LEDGER.md` is the human-readable ledger; its totals match the
  JSONL. Receipts for every closed item are in `audit/receipts/`.

## Treasury Kernel

The formally verified, multi-entity treasury operating system — not
simply a financial mathematics library. The architecture targets
institutional-grade treasury engineering: capital optimization,
liquidity management, independently verifiable accounting, and
deterministic financial controls. The strongest existing
differentiator is the combination of exact monetary arithmetic,
double-entry conservation, settlement mathematics, and independent
implementations across Coq, Lean, Haskell, K, and Z3.

The flaw it fixes: `haskell/Currency.hs` defined
`type Money = Rational` and `transfer a b x = (a - x, b + x)`.
Mathematically exact, but it enforced nothing — no currency
compatibility, no authorization, no nonnegative transfer amounts, no
account ownership, no available funds. `Ledger.hs` (26 lines) and
`Settlement.hs` (16 lines) are mathematical reference
implementations. The kernel is the operational layer on top of them:
it enforces the same properties over persistent, concurrent financial
transactions.

### v0.1 — the verified state machine (TR-001..TR-005)

`treasury/` holds the kernel in three independent implementations of
the same state machine, plus a test driver and a README.

- `coq/TreasuryKernel.v` — the state machine over Q. TR-001..TR-005
  proved, coqc exit 0, no Axiom commands, no Admitted. Conservation
  is stated with Qeq (`==`), the canonical rational equality,
  because the Qplus lemmas are stated for Qeq. The total uses a
  recursive `sumAccs`, not `fold_left`, so `ring` closes the Qeq
  goals.
- `lean/TreasuryKernel.lean` — the same state machine over Nat
  (core Lean v4.19.0, no Rat). 5 theorems, exit 0, `#print axioms` =
  [propext, Quot.sound] for all five, zero sorry. The journal
  amounts are Int (debit -amount, credit +amount).
- `haskell/TreasuryKernel.hs` — `Money` is indexed by currency
  (`Money (c :: Currency)`), so a USD amount cannot be added to a
  EUR amount (a type error). The constructor is hidden; `mkMoney`
  rejects negatives; FX conversion is explicit (`convert`, with a
  rate). `applyInstruction` checks authorization (the authorizer
  owns the source), sufficient funds, idempotency (the instruction
  id is not already posted), and no self-transfer. A successful
  transfer posts exactly one balanced journal entry (debit -x,
  credit +x). `haskell/TreasuryCheck.hs` runs the driver: 9/9 PASS.

The five closed production theorems:

- TR-001: conservation independently for every currency.
- TR-002: unauthorized transfers cannot change balances.
- TR-003: insufficient available funds prevent settlement.
- TR-004: duplicate instructions cannot duplicate payments.
- TR-005: atomic journal posting.

TR-006..TR-015 are open: concurrency, immutability, compensating
entries, replay, reconciliation, consolidation, FX rounding bounds,
reservation, crash recovery, portfolio policy. The production
registry is `audit/treasury-registry.jsonl`, kept separate from the
470 Parr-Folio research statements.

### v0.2 — review fixes + the FORGE asset model (FRG-001..FRG-003)

v0.2 fixes the eight v0.1 review findings and adds the FORGE asset
model: fiat money and digital assets distinguished at the type
level, with the supply invariant S_t = S_0 + M_t - B_t and the
reservation invariant 0 <= R_a <= B_a, A_a = B_a - R_a.

1. `convert` enforces a strictly positive FX rate (returns Maybe;
   a non-positive rate is rejected, not silently applied).
2. Nominal role annotations on Money, Account, Instruction, and
   TreasuryState, so cross-currency coercion is a type error.
   KnownCurrency singletons link the type-level currency to the
   value-level Currency, so the journal's asset label is real.
3. Account uniqueness: `addAccount` rejects a duplicate id.
4. TreasuryState and Account constructors are hidden; state is
   built only through `emptyState`/`addAccount` and mutated only
   through `applyInstruction`. Read-only accessors
   (`stateAccounts`, `statePosted`, `stateJournal`, `accountIdOf`,
   `ownerOf`, `balanceOf`).
5. Authorization is bound to authenticated principals: a Principal
   is minted only by the treasury (at account creation) or by
   `authenticate` (which checks the credential stored on the
   account). An Instruction carries a Principal, not a raw string.
   The credential is a plain string here; production must store a
   hash.
6. Refinement: Haskell `replaceFirst` updates only the FIRST
   matching account, exactly like Coq/Lean `upd_bal`. With
   uniqueness, first-match and replace-all coincide on every
   reachable state.
7. Durable transaction atomicity (TR-014) is NOT claimed here; it
   needs the persistent journal, which is open in the registry.
8. The journal carries transaction-level metadata: instruction id,
   account, asset, signed amount, timestamp, and provenance.

The FORGE asset model (`haskell/ForgeAsset.hs`) introduces the
universal asset type: Fiat (USD/EUR/GBP/JPY/CHF), Token (FRG),
Asset (FiatAsset Fiat | DigitalAsset Token), and Quantity
(a :: Asset) with a nominal role. FRG uses exact integer base units
at 18 decimals (1 FRG = 10^18); fiat uses minor units
(USD/EUR/GBP/CHF = 100, JPY = 1). Internal valuation continues in
exact rationals.

- FRG-001: S_t = S_0 + M_t - B_t (Coq `frg001_*`, Lean `frg001_*`,
  Haskell ForgeCheck 5/5).
- FRG-002: 0 <= R_a <= B_a, A_a = B_a - R_a (Coq `frg002_*`, Lean
  `frg002_*`, Haskell ForgeCheck 5/5).
- FRG-003: the universal asset type and precision rules (Haskell
  ForgeCheck 6/6).

FRG-004..FRG-015 are open in `audit/forge-registry.jsonl`
(issuance authorization, burn-to-account binding, FRG transfer,
Base Sepolia reconciliation, resource consumption, fiat/token
separation, issuance cap, audit trail, concurrency, crash
recovery, valuation, production readiness). TR-006 (concurrency)
and TR-007..TR-009/TR-014 (persistent journal) are the next
workstreams. The FORGE work is the integration point for the
FORGE asset system; the registry is the contract for what is
proved and what is open.

### What it is not

Black-Scholes and continuous Ito calculus are not the blocker
here. Those are valuable quantitative capabilities, but a treasury
platform must first demonstrate that money is accounted for
correctly under realistic operational conditions. The continuous
stochastic mathematics (SF-015..SF-019) stays open and is the
last tranche, not the first. Production acceptance additionally
requires multi-user authorization, banking agreements where
necessary, regulatory controls appropriate to the operating model,
disaster recovery, independent security assessment, and measured
throughput under concurrent workloads — none of which is claimed
by v0.1 or v0.2.

## HK-DSL

Ahmad's handwritten HK-DSL mathematics (email 2026-11-29), integrated
as `lean/HKDSL.lean`: self-contained core Lean v4.19.0, no imports,
no Mathlib. Statements are his verbatim; proofs were repaired to
core-only tactics where the pasted proofs used Mathlib tactics
(`nlinarith`, `norm_num`, `ring`).

- T1: `x0^2 + x1^2 + x2^2 = 1` over Z has exactly 6 integer solutions
  (`qlg_canonical_solves`, `qlg_six_complete`).
- T2: SLA homomorphism `phi` and its diagonal kernel
  (`sla_homomorphism`, `sla_kernel_diagonal`).
- T3: QRA deterministic routing, zero entropy
  (`qra_is_deterministic`, `qra_zero_entropy`).
- T4: tripartite isomorphism (`tripartite_isomorphism`).
- T5: JWT witness evolution reaches absorbing in <= 36 steps
  (`jwt_bounded_lifetime`, witness n = 2).
- T6: Jordan contraction cross-reference
  (`jordan_contraction_rate_cross_ref`) — a proved `True` statement,
  a cross-reference placeholder, not a proved contraction rate.
- T7: scaling factor arithmetic (`scaling_factor_alt`).
- T8: 25-prime seal (`hkdsl_prime_seal_value`, `hkdsl_all_prime`).
- Validity decomposition (`validity_decomposition`), NAND kernel
  (`nand_not`, `nand_and`, `nand_or`), trust seal (`hkdsl_trust_seal`).

Two pasted numbers were incorrect and are corrected in the theorems
(the pasted values were refuted by `native_decide` / `decide` before
correction; see `audit/receipts/sf-023.json`): the 25-prime seal is
2305567963945518424753102147331756070 (not
6170769903263737367820073580), and the T7-alt remainder is 672 (not
512: 1024 * 97 + 512 = 99840). The T7 rational form
`(100000 : Rat) / 1024 = 97.65625` cannot be stated in core Lean
v4.19.0 (`Rat` does not exist there); its content is the proved Nat
identity. `Function.Injective` / `Surjective` / `Bijective`,
`Nat.Prime` and `ExistsUnique` likewise do not exist in core Lean
v4.19.0 and are carried in the file as local standard definitions.

The email's remaining namespaces (QAL, ParrPapers, Mythos,
SnapKittyProofs, BooleE7GKN) and its Prolog attestation are in
`lean/SF025.lean`, `lean/SF026.lean` and `prolog/` as the provable
fragments only. The rest is registered as open proof debt SF-025–SF-026.

The verbatim namespaces were also compiled against the proper
Mathlib (`leanprover/lean4:v4.34.0-rc1`, Mathlib v4.34.0-rc1); see
`audit/HKDSL-MATHLIB-REPORT.md` and the source in `hkdsl/`.
`hkdsl/T7Rat.lean` proves the T7 Rat identity directly
(`(100000 : ℚ) / 1024 = 97.65625`); `hkdsl/Mythos.lean` compiles.
QAL, ParrPapers, SnapKittyProofs and BooleE7GKN do not compile
against that Mathlib (exact errors in the report). The `hkdsl/`
files are verified separately against the Reimann-Operator Mathlib
cache, not by `verify.sh`.

## SF-024–SF-026

The remainder of Ahmad's handwritten email (2026-11-29), integrated
as core Lean v4.19.0 only. An entry is settled only when the Lean
proposition as written is kernel-checked with standard axioms only.
A Mythos entry settles a proved field-value identity; it does NOT
close the cryptanalytic bound the field gestures at (HAWK, AES,
LEA/Serpent, Pauli, Grover, swarm) — those bounds are not stated as
theorems anywhere and stay open. A restatement (Nat coordinates,
`Pairwise`, Bool instances) settles the restated proposition; the
as-stated form, where it is a distinct named theorem in the email,
stays open as its own entry. An entry marked contradicted is FALSE
as stated, not open for interpretation.

- SF-024 (closed): T7 rational identity, cross-multiplied Nat form
  (`scaling_factor_rational_cross`, `scaling_factor_reduced`,
  `scaling_factor_fraction_part`). The `Rat` statement itself cannot
  be stated in core Lean; the three theorems prove its exact content.
- SF-025 (open, 42/12/30): QAL + ParrPapers provable fragments —
  18-prime seal (true value), `hilbert_space_exponential`,
  `classical_simulation_limit`, rate bounds as Nat,
  extended prime seal (true value),
  `fibonacci_banach_self_similarity`, WORM Nat-coordinate
  monotone/no-deletion. Open: the C/Matrix/R items, 3 email sorries,
  7 `True` placeholders, `parr_conjecture` (an axiom in the email,
  proves nothing), 3 jacobian statements, and the as-stated R forms
  of the 3 Nat restatements.
- SF-026 (open, 76/68/8): Mythos 33 field-value theorems,
  SnapKittyProofs 11 proved + 1 cross-reference
  (`gate_entropy_zero_cross_ref`, a proved `True` statement pointing
  at HKDSL `qra_zero_entropy`, not a proved entropy claim), BooleE7GKN
  16 (Bool instances, De Morgan, FTS56 Int instance), 2 helpers,
  Prolog 5. Open: the Mythos trust scalar,
  `gate_entropy_zero` and `trace_symmetry` as stated (both
  contradicted — `ValidGate` is defined as `True`, so uniqueness
  fails; the trace-shift counterexample gives I4 116 vs −209), the
  general Huntington and FTS56 forms, and 3 Prolog defects
  (`thermal_window_ordered`, `five_pass`, the `prime_seal_32` fact).

The three trust scalars are inexact at the 6th decimal against exact
1/p^2 sums (Mythos exact 0.00021622 vs stated 0.000214; QAL exact
0.45959643 vs 0.459597; Parr exact 0.45709746 vs 0.457096). The
supplied `oracle_mapping` def is omitted: Float literal patterns do
not elaborate in core Lean. The Prolog tail is carried verbatim with
its defects documented, not repaired.

## Low-level code that runs

The inverse-engineering BQN and the Mathieu-operator C code are
executable, not just documented. Two of them were broken and are
now fixed; one had no test driver and now has one.

- `research/red-functor/inverse-engineering/red_qi.bqn` — the
  (q, i) inverse-engineering BQN, extracted verbatim from
  RED-INVERSE-ENGINEERING.md. It did not run in CBQN: in
  `c ← 2×π×⋆1`, the unparenthesised `⋆1` parses as a function
  train, so the right-hand side is a function, not a value
  ("Role of the two sides in assignment must match"). Fixed:
  lowercase value names (`c_base`, `l_base`, `jreg`),
  parenthesised `(⋆1)`, the missing `•math.Log` replaced with
  `•math.Log1p`, a 3x2 `qEq`, row-major `jreg`. It runs in CBQN
  now, exit 0.
- `research/red-functor/apd-64/debt_fanout.bqn` — the inverted
  proof debt across 64 primes fanning to a null point. It was
  written in APL/J-style pseudocode (`IsPrime = {...}`,
  `each`/`take`/`select`/`join`/`reduce` as words), not valid BQN,
  so CBQN rejected it ("Unknown characters"). Translated into
  valid CBQN: trial-division first 64 primes, the inverted ladder
  to a 0 null sink, fan-out, and an open-debt summary. CBQN prints
  `⟨ 64 1 4 1 ⟩`.
- `research/red-functor/mathieu-operator/c/red_binarray.c` — the
  little-endian semantic binary array (BinHeader with magic
  `REDB`, version, op_id, rank, rows, cols, dtype, count), the RED
  Jacobian and its normalization, the weighted adjoint residual,
  spectral projectors, sigma_min for 2x2 matrices, the heat trace,
  and the truncation bound. It is a library with no `main`, so
  nothing ran it. `test_red_binarray.c` (298 lines, new code) is
  the driver: it exercises `bin_encode_f64` /
  `bin_decode_header` / `bin_decode_f64` (round-trip, header
  fields, wrong-magic and wrong-dtype rejection, truncation),
  `red_jacobian` / `red_normalize` (including
  sigma_min(Jnorm(16,1)) = 1/4), `weighted_adjoint_residual`,
  `spectral_projectors`, `sigma_min_2x2`, `heat_trace`
  (E = 0 is the sum of d; heat_trace = 2 + 3/4), and
  `truncation_bound` (beta = 0 is Z_half; matches
  exp(-beta(N+7/8)/2) Z_half). 29 CHECKs, `gcc -std=c11 -O2
  -Wall -Wextra -Werror -lm`, ALL CHECKS PASSED. The root
  CMakeLists.txt has no `research/` hook, so CTest is not wired
  for it; run it directly with gcc.

The Klong interchange file `klong/interchange.k` (in
Reimann-Operator, not here) still does not run: it hits a parse
error at line 28 (`rmask` uses `<=` and `abs`, which Klong does
not have, plus a stray `:`), one of 4 known defects. It is
Ahmad's file and stays frozen without his approval. The
premidoral C test, both APD-64 discharges, the Klong
gate7-primegas test, the BQN sigmamin check, the Prolog adr007
checks, the Haskell MTC tests (26/26), and the canary/SLENC001
round-trip all run and pass; the full executed-vs-broken list is
`research/red-functor/handoffs/audit-novel-execution-2026-11-30.md`.

## KCL exactness bound

The KCL Q operations are exact while every intermediate fits the host
`int64` and every quotient in `qnorm` is an exact integer below 2^53
(the host float step in the division). The Coq Q proofs are the
unbounded exact reference and carry no such bound.

## The exact-money model

Money is exact rational arithmetic (Q), never float. That is the
single decision everything else in this directory follows from, and
it is worth stating why, because the alternative — binary
floating-point — is the default in almost every financial system and
it is wrong for accounting.

A float cannot represent 0.1 exactly. It represents a binary
approximation of it, and every addition, subtraction, and rounding
accumulates an error that is invisible until it is not. In a ledger,
that error is a real discrepancy: two accounts that should sum to
zero do not, a settlement that should conserve does not, and the
difference has to be written off, absorbed, or hidden. The error is
small per operation and unbounded over a ledger's lifetime. No
amount of careful float code fixes this; it is a property of the
representation, not of the programmer.

A rational (a pair of integers, numerator over denominator, reduced
to lowest terms) represents 0.1 exactly as 1/10. Addition,
subtraction, multiplication, and division by a nonzero rational are
exact: the result is the mathematically correct rational, with no
rounding, no error, and no drift. A ledger over Q conserves exactly:
if every transaction is balanced (debits equal credits), the sum
over the whole ledger is exactly zero, not approximately zero. That
is what the Coq proofs check — `LedgerConservation.v` proves the
transfer over Z and Q, `DoubleEntry.v` proves the ledger,
`Settlement.v` proves the batch, and the holographic ledger proves
that any sub-ledger of balanced transactions sums to zero. The
proofs are over the rationals, so they carry no error bound at all;
there is nothing to bound.

The cost of exactness is that the numbers grow. A rational's
numerator and denominator grow with every operation, and an
unbounded computation can produce astronomically large integers.
That is why the KCL layer carries an explicit exactness bound: the
KCL Q operations are exact while every intermediate fits the host
`int64` and every quotient in `qnorm` is an exact integer below
2^53 (the host float step in the division). Outside that bound, KCL
is not exact and must not be trusted. The Coq Q proofs are the
unbounded exact reference and carry no such bound — they are the
standard against which the bounded implementations are measured.
The Haskell mirror uses `Rational`, which is arbitrary-precision,
so it does not hit the int64 bound; it is exact for any size, at
the cost of speed. The three layers (Coq unbounded, Haskell
arbitrary-precision, KCL int64-bounded) are the same mathematics at
three different exactness envelopes, and the bound is stated
wherever it applies rather than hidden.

Rounding is not abolished; it is made explicit and bounded.
`RoundingBounds.v` proves the exactness of the rounding rules:
when a rational must be rounded to a minor unit (cents, yen), the
rounding is a stated operation with a proved bound on the error,
not a silent float rounding. The FX round-trip and put-call parity
identities in `NoArbitrage.v` are stated over exact rationals, so
an arbitrage that exists only because of rounding error cannot
appear: if the identities hold over Q, there is no arbitrage in
the model, and any discrepancy in an implementation is an
implementation error, not a market opportunity. The Z3 checks in
`smt/` are constraint-consistency checks (`QF_LRA` / `QF_NRA`):
a Z3 unsat says the constraints are consistent, not that a theorem
is proved. The proofs are Coq; Z3 is the oracle that finds
counterexamples when the constraints are wrong.

Settlement conservation is the same idea at the batch level.
`Settlement.v` proves that a batch of balanced transactions
conserves: the sum of the settled amounts equals the sum of the
opened amounts minus the outstanding amounts, exactly. The
holographic ledger (`HolographicLedger.v`, `HoloLedger.hs`,
`holographic.k`) generalises this: any sub-ledger of balanced
transactions sums to zero, and settled + outstanding = opened, for
every sub-ledger, not just the whole book. The seed data is the
Reimann-Operator obligations (13 opened, 6 settled, 7 outstanding)
plus an HK-DSL sub-ledger (17 opened, 17 settled, 0 outstanding)
plus SF-024 (1/1/0), SF-025 (42/12/30), and SF-026 (76/68/8).
Those numbers are the ledger's own state, not an external
fixture; the holographic property is checked against them.

## Reading the ledger

There are three registries. They are separate on purpose: mixing
research statements with production theorems would let a research
claim masquerade as production readiness, and mixing the FORGE
asset model with the treasury kernel would hide which layer a
theorem belongs to.

- `audit/proof-debt.jsonl` — the research ledger. 500 total, 477
  open, 23 closed. Each line is one obligation with an id
  (SF-001..SF-026, PF-*, APD64-*), a status (open, closed,
  contradicted), and the evidence (file, commit, receipt). The 470
  Parr-Folio statements are open here. An entry closes only when
  the proposition as written is kernel-checked with standard
  axioms only (Lean) or proved with no Axiom/Admitted (Coq), or
  when an executable check runs and passes with a recorded
  transcript (KCL, Haskell, C). An entry marked contradicted is
  FALSE as stated, not open for interpretation — the refutation is
  the evidence, and it stays contradicted. `audit/DEBT-LEDGER.md`
  is the human-readable form of this ledger; its totals match the
  JSONL.
- `audit/treasury-registry.jsonl` — the production registry. 15
  total, 5 closed (TR-001..TR-005), 10 open (TR-006..TR-015).
  These are the theorems that production readiness depends on.
  They are tracked here, not in the research ledger, so that the
  4.4% closure of the research ledger is never mistaken for
  production readiness, and the 33% closure of the production
  registry is never inflated by research statements.
- `audit/forge-registry.jsonl` — the FORGE asset-model registry.
  15 total, 3 closed (FRG-001..FRG-003), 12 open (FRG-004..FRG-015).
  These are the theorems about the FORGE asset system (fiat vs
  digital assets, supply, reservation, issuance). They are
  tracked here because they belong to the asset layer, not to the
  treasury state machine or to the research ledger.

Receipts for every closed item are in `audit/receipts/` as JSON
(`sf-020.json`, `sf-021.json`, `treasury-kernel-v01.json`,
`treasury-kernel-v02.json`, and the per-item receipts). A receipt
names the file, the commit, the command that was run, and the
output. A claim without a receipt is not closed. The handoffs in
`research/red-functor/handoffs/` (open work, VM-blocked work, the
novel-parts audit) are the narrative form of the same state; the
JSONL files are the machine-readable form. Read the JSONL for the
counts, the receipts for the evidence, and the handoffs for the
story.

## The Coq proofs

The Coq directory is the unbounded exact reference. Every proof
there is a kernel-checked term: coqc exit 0, no Axiom commands, no
Admitted. The files and what each one proves:

- `LedgerConservation.v` — the transfer over Z and Q. A transfer
  of x from a to b yields (a - x, b + x), and the sum a + b is
  unchanged. Proved over both the integers and the rationals, so
  the conservation is exact in both.
- `DoubleEntry.v` — the ledger. Every transaction is balanced
  (debits equal credits), and the sum over the whole ledger is
  zero. A ledger that is not balanced is not a ledger; it is an
  error.
- `Settlement.v` — the batch. A batch of balanced transactions
  conserves: settled + outstanding = opened, exactly. The batch
  is the unit of settlement, and the proof is over the batch, not
  over individual transactions.
- `RoundingBounds.v` — exactness of the rounding rules. When a
  rational must be rounded to a minor unit, the rounding is a
  stated operation with a proved bound on the error. The bound is
  part of the theorem, not a comment.
- `NoArbitrage.v` — the FX round-trip and put-call parity
  identities over exact rationals. If the identities hold over Q,
  there is no arbitrage in the model. Any discrepancy in an
  implementation is an implementation error.
- `HolographicLedger.v` — the holographic ledger. Any sub-ledger
  of balanced transactions sums to zero; settled + outstanding =
  opened, for every sub-ledger. Seeded with the Reimann-Operator
  obligations (13/6/7), the HK-DSL sub-ledger (17/17/0), SF-024
  (1/1/0), SF-025 (42/12/30), and SF-026 (76/68/8).
- `treasury/coq/TreasuryKernel.v` — the Treasury Kernel state
  machine over Q, TR-001..TR-005. Conservation is Qeq, because
  the Qplus lemmas are stated for Qeq. The total is a recursive
  `sumAccs`, not `fold_left`, so `ring` closes the Qeq goals.
- `treasury/coq/ForgeSupply.v` — the FORGE supply and reservation
  invariants, FRG-001..FRG-002. S_t = S_0 + M_t - B_t, and
  0 <= R_a <= B_a with A_a = B_a - R_a.

The APD-64 discharge C code (`research/red-functor/apd-64/`) is
the computational counterpart: `discharge_token.c` proves the
token involution by finite exhaustive check, `discharge_grading.c`
proves the grading involution. Both print VERDICT=0x05. The Coq
file `research/red-functor/proof-debt/APD64_DebtResolution.v`
discharges all 8 APD-64 root obligations by explicit arithmetic
(lia/nia/reflexivity), zero Admitted. The C discharges and the
Coq discharge are separate; neither is conflated with the other.

## License

AGPL-3.0-only. See `LICENSE`.

## Verify

`./verify.sh` — Coq, Lean, Haskell, Prolog, Z3, plus a sorry/admit and
zero-Python gate. No step is claimed green unless it ran. The
treasury step (Coq + Lean + Haskell) runs inside `verify.sh` and
counts the treasury registry; `make treasury` runs it alone,
`make verify` includes it. The FORGE step runs inside `verify.sh`
too.

Run the pieces directly:

```bash
./verify.sh                    # everything: Coq, Lean, Haskell, Prolog, Z3, treasury, FORGE, gates
make treasury                  # the Treasury Kernel step alone
make verify                    # verify.sh through make
```

The red_binarray driver is not wired into CTest (the root
CMakeLists.txt has no `research/` hook); run it directly:

```bash
gcc -std=c11 -O2 -Wall -Wextra -Werror -I research/red-functor/mathieu-operator/c \
  research/red-functor/mathieu-operator/c/test_red_binarray.c \
  research/red-functor/mathieu-operator/c/red_binarray.c -lm -o /tmp/test_red_binarray
/tmp/test_red_binarray          # ALL CHECKS PASSED
```

The BQN files run in CBQN (`~/workspace/.tools/bqn/bqn`):

```bash
bqn research/red-functor/inverse-engineering/red_qi.bqn
bqn research/red-functor/apd-64/debt_fanout.bqn   # prints ⟨ 64 1 4 1 ⟩
```

What runs and what does not, as of this writing: the premidoral C
test (ALL CHECKS PASSED), both APD-64 discharges (VERDICT=0x05),
the Klong gate7-primegas test (errors: 0), the BQN sigmamin check
(sigmamin_diag21 1, sigmamin_jnorm 0.032120039846212624), the Prolog
adr007 checks (all passed), the Haskell MTC tests (26/26), the
Haskell contracts (37 checks, SF-021), the TreasuryCheck driver
(9/9), the ForgeCheck drivers (FRG-001 5/5, FRG-002 5/5, FRG-003
6/6), the red_binarray driver (29 CHECKs, ALL CHECKS PASSED), the
ParrFolio Lean and Coq files (exit 0), the canary.php round-trip
(ADMIT), and the micro_soc.sh demo (self-test OK). What does not
run: `klong/interchange.k` (parse error, line 28, 4 known defects,
Ahmad's file, frozen), and the RED continuous circuit (not
constructed — a separate refinement obligation). The full
executed-vs-broken list, with the exact commands and outputs, is
`research/red-functor/handoffs/audit-novel-execution-2026-11-30.md`.
A step is green only if it ran; a receipt without a run is not
evidence.

KCL runs on ngn/k (`/workspace/bin/k`); the audit VM has no ngn/k
binary, so the KCL transcript is the evidence, not a local run.
The Lean files compile with core Lean only unless they import
Mathlib (the stochastic files and the checked track need the
Mathlib cache; `import Mathlib` standalone hangs, so use
`lake env lean` inside `lean-checked/`). The Coq files compile
with coqc 8.18.0. A full `lake build` / full `verify.sh` is never
re-run on work already verified on main; a commit's recorded
fresh-clone verification stands.
