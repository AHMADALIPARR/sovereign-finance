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

## Provenance — two repositories

This repository is the standalone sovereign-finance repo. The
authoritative ledger lives in Reimann-Operator. They are not the
same tree, and this README covers both, because the work spans
both. The snapshot below is 2026-12-01.

| Source | Pinned commit | Tracked files | Git blob bytes | Role |
|---|---|---:|---:|---|
| [Standalone sovereign-finance](https://github.com/AHMADALIPARR/sovereign-finance/tree/52b52cdb207f46827639c597320cf5879afe0bc1) | `52b52cdb207f46827639c597320cf5879afe0bc1` | 255 | 1,894,441 | Distribution snapshot and additional ports |
| [Reimann-Operator finance subtree](https://github.com/AHMADALIPARR/Reimann-Operator/tree/139ca4812d226459685c6ceb8fd622792ad517a3/research/red-functor/sovereign-finance) | `139ca4812d226459685c6ceb8fd622792ad517a3` | 119 | 1,897,088 | Authoritative proof-debt and treasury ledger |

The 374 file occurrences are deliberately not deduplicated; 90
relative paths occur in both repositories, 165 only in the
standalone snapshot, and 29 only in the canonical subtree. Equal
paths do not imply equal blobs. This README is about the system,
not a file listing: the components and how they connect are in
Representations and How the system works below, and every file
they name is linked at its pinned commit.

Where things live, so nothing is mistaken for being somewhere it
is not: the Treasury Kernel (`treasury/coq`, `treasury/lean`,
`treasury/haskell`, `treasury/tla`), the FORGE asset model, and
the three registries live in the canonical Reimann-Operator
subtree, not in this repo. This repo holds the snapshot of the
shared files, the additional ports (C# digital twin, QuantaBeta,
Assertica), `treasury/zk/`, and the ParrFolio semantic models.
Documentation describing treasury files is therefore not evidence
that those files exist in this repository. The counts in this
README are the canonical counts unless stated otherwise; the
standalone snapshot's own `audit/proof-debt.jsonl` reads 500
total, 21 closed, 479 open, and must not be added to the
canonical counts.

![Sovereign Finance — Architecture &amp; Trust Boundaries](docs/assets/architecture.svg)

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

![Registry status — current main](docs/assets/registry-status.svg)

The machine-readable proof-debt ledger is `audit/proof-debt.jsonl`:
500 total obligations, 477 open, 23 closed. The 470 Parr-Folio
research statements are open in that ledger; they are research, not
production. The production readiness of the treasury is tracked in two
separate registries, not in the research ledger:

- `audit/treasury-registry.jsonl` — the production theorem registry.
  15 total, 6 closed (TR-001..TR-006), 9 open (TR-007..TR-015).
  TR-001 conservation per currency, TR-002 unauthorized transfers
  cannot change balances, TR-003 insufficient funds prevent
  settlement, TR-004 duplicate instructions cannot duplicate
  payments, TR-005 atomic journal posting, TR-006 concurrency —
  any interleaved sequence preserves solvency (Coq/Lean/STM/TLA+).
  Open: immutability, compensating entries, replay, reconciliation,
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
TR-007..TR-015 + FRG-004..FRG-015. The full open-work list is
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
  idempotency, no self-transfer) + `haskell/TreasuryCheck.hs` (13/13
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
  (1/1/0), SF-025 (42/12/30) and SF-026 (76/69/7) sub-ledgers.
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
  `treasury-registry.jsonl` (the production registry, 15 / 6 / 9),
  `forge-registry.jsonl` (the FORGE asset registry, 15 / 3 / 12).
  `DEBT-LEDGER.md` is the human-readable ledger; its totals match the
  JSONL. Receipts for every closed item are in `audit/receipts/`.

## How the system works

Sovereign-finance is a treasury system, not a math library. It
answers one question: when money moves, can you prove it moved
correctly? Everything in it exists to make that answer checkable
by a machine, not by a person reading a spreadsheet. The system
has four layers, and a payment passes through all four.

**Layer 1 — exact money.** Every amount is an exact rational,
never a float. A float cannot represent 0.1 exactly; a rational
represents it as 1/10, exactly. Addition, subtraction,
multiplication, and division by a nonzero rational are exact: no
rounding, no drift, no error that accumulates over a ledger's
lifetime. This is the single decision everything else follows
from. The Coq proofs (`coq/LedgerConservation.v`,
`coq/DoubleEntry.v`, `coq/Settlement.v`) are the unbounded exact
reference. The Haskell mirror (`haskell/Currency.hs`,
`haskell/Ledger.hs`) is arbitrary-precision, exact for any size.
The KCL layer (`k/money.k`, `k/ledger.k`) is exact while every
intermediate fits the host `int64` and every quotient in `qnorm`
is an exact integer below 2^53 — outside that bound, KCL is not
exact and must not be trusted. The three layers are the same
mathematics at three different exactness envelopes, and the bound
is stated wherever it applies rather than hidden.

**Layer 2 — the ledger.** A transaction is a list of signed
amounts. It is balanced when its signed amounts sum to zero
(`coq/DoubleEntry.v`: `balanced_transfer`, `ledger_conservation`).
A ledger of balanced transactions is balanced — that is the
formal content of double-entry bookkeeping. A batch of balanced
transactions conserves (`coq/Settlement.v`): settled +
outstanding = opened, exactly. The holographic ledger
(`coq/HolographicLedger.v`) generalises this to every sub-ledger:
any sub-ledger of balanced transactions sums to zero, and settled
+ outstanding = opened, for every sub-ledger, not just the whole
book. The seed data is the ledger's own state: the Reimann
obligations (13 opened, 6 settled, 7 outstanding), the HK-DSL
sub-ledger (17/17/0), SF-024 (1/1/0), SF-025 (42/12/30), SF-026
(76/69/7). The invariant counts obligations; it does not prove
that any recorded obligation has actually been discharged.

**Layer 3 — the treasury kernel.** The ledger proves the math;
the kernel enforces it over real, concurrent operations. A
payment arrives as an instruction (source, destination, amount,
id, principal). The kernel runs six checks — amount nonnegative,
both accounts exist, source currency matches, principal owns the
source, amount within the source balance, id not already posted,
source is not the destination. If any check fails, the
instruction is rejected and nothing changes: no balance moves, no
journal entry, no id recorded. If all six pass, the kernel posts
exactly two journal legs, debit −x and credit +x, together or
neither — atomic journal posting. The six checks and the five
closed theorems (TR-001 conservation, TR-002 unauthorized
transfers change nothing, TR-003 insufficient funds prevent
settlement, TR-004 duplicate instructions cannot duplicate
payments, TR-005 atomic journal posting) are proved in Coq and
Lean and run in Haskell. TR-006 adds concurrency: any interleaved
sequence of instructions preserves the total and keeps every
balance nonnegative, proved in Coq and Lean, run under Haskell
STM (8 threads × 50 transfers = 400/400, total conserved, no
negative balance), and model-checked in TLA+ (209 distinct states,
no error). The FORGE asset model sits beside the kernel: fiat and
digital assets distinguished at the type level, supply
$S(t) = S_0 + M(t) - B(t)$ and reservation $0 \le R \le B$ with
$A = B - R$ proved in Coq, Lean, and Haskell.

**Layer 4 — the registries.** Three registries track what is
proved and what is open, and they are separate on purpose. The
research ledger (`audit/proof-debt.jsonl`, 500 total, 23 closed,
477 open) holds the 470 Parr-Folio research statements and the
SF-001..SF-026 obligations. The production registry
(`audit/treasury-registry.jsonl`, 15 total, 6 closed, 9 open)
holds the theorems production readiness depends on. The FORGE
registry (`audit/forge-registry.jsonl`, 15 total, 3 closed, 12
open) holds the asset-layer theorems. Mixing research statements
with production theorems would let a research claim masquerade as
production readiness, and mixing the asset layer with the state
machine would hide which layer a theorem belongs to. An entry
closes only when the proposition as written is kernel-checked
with standard axioms only (Lean) or proved with no Axiom/Admitted
(Coq), or when an executable check runs and passes with a recorded
transcript. An entry marked contradicted is FALSE as stated, not
open for interpretation — the refutation is the evidence.

**A payment, end to end.** A principal issues an instruction to
move x from account a to account b. The kernel checks the six
conditions. If they pass, the state transition is
$T(a, b, x) = (a - x, b + x)$: the total $a + b$ is unchanged
(TR-001), the journal gains the paired legs $(-x, +x)$ whose sum
is zero (TR-005), and the instruction id is recorded so a replay
is rejected (TR-004). The ledger layer sees a balanced
transaction, so the whole book stays balanced. The holographic
ledger sees one more settled obligation, so opened = settled +
outstanding still holds. If the same instruction arrives again,
or a second thread tries to spend the same funds concurrently,
the checks reject it — the total is conserved and no balance goes
negative (TR-006). If the instruction is unauthorized, or the
funds are insufficient, it is rejected and nothing changes
(TR-002, TR-003). That is the whole system: exact money, a
balanced ledger, a kernel that enforces the checks, and registries
that record what is proved.

**What the system is not.** It is not a payment rail, a bank, or
a trading platform. It has no bank reconciliation, no payment
rails, no idempotency keys beyond the instruction id, no durable
persistent journal — TR-007 (immutability), TR-008 (compensating
entries), TR-009 (deterministic replay), and TR-014 (crash
recovery / durable atomicity) are open. Black-Scholes and
continuous Ito calculus are not the blocker: the continuous
stochastic mathematics (SF-015..SF-019) stays open and is the
last tranche, not the first. Production acceptance additionally
requires multi-user authorization, banking agreements where
necessary, regulatory controls, disaster recovery, independent
security assessment, and measured throughput under concurrent
workloads — none of which is claimed by v0.1, v0.2, or TR-006.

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
  credit +x). `haskell/TreasuryCheck.hs` runs the driver: 9/9 PASS at
  v0.1, 13/13 PASS at v0.2.

The five closed production theorems:

- TR-001: conservation independently for every currency.
- TR-002: unauthorized transfers cannot change balances.
- TR-003: insufficient available funds prevent settlement.
- TR-004: duplicate instructions cannot duplicate payments.
- TR-005: atomic journal posting.

TR-007..TR-015 are open: immutability, compensating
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

![FORGE — Supply &amp; Reservation](docs/assets/forge-supply.svg)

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
recovery, valuation, production readiness). TR-007..TR-009/TR-014
(persistent journal) are the next workstreams. The FORGE work is
the integration point for the FORGE asset system; the registry is
the contract for what is proved and what is open.

### TR-006 — concurrency preserves solvency (closed)

TR-006 is the concurrency kernel, the second half of the v0.2
operational-invariants phase. The claim: any interleaved sequence
of instructions preserves the total and keeps every balance
nonnegative. It is proved four ways, all on main (commit
`139ca481`, parent `b2135fe`):

- Coq `treasury/coq/TreasuryKernel.v` — `tr006_solvency`, with
  `seq_preserves_total` and `seq_preserves_nonneg`. The sequence
  theorems generalize over the state before induction, so the
  induction hypothesis is not fixed to one state; a failed
  instruction is a no-op. coqc exit 0, no Axiom/Admitted.
- Lean `treasury/lean/TreasuryKernel.lean` —
  `tr006_solvency` + `seq_preserves_total`. Core Lean v4.19.0,
  exit 0, `#print axioms` = [propext, Quot.sound], zero sorry.
  Nonnegativity is automatic: balances are Nat.
- Haskell STM `treasury/haskell/Concurrency.hs` — the state
  lives in a `TVar`, each transfer runs inside `atomically`.
  `ConcurrencyCheck.hs`: 8 threads × 50 transfers = 400/400
  succeeded, total conserved at 400, no negative balance,
  posted count equals successful transfers, journal balanced.
- TLA+ `treasury/tla/Concurrency.tla` — TLC: "Model checking
  completed. No error has been found", 209 distinct states.
  `CHECK_DEADLOCK FALSE`: deadlock is a modeling artifact of
  the finite instruction-id set being exhausted by design.

![Treasury Kernel v0.2 — apply transition](docs/assets/treasury-state-machine.svg)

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
  a cross-reference to HKDSL `qra_zero_entropy`, not a proved
  contraction rate.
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
  7 unproved `True` statements, `parr_conjecture` (an axiom in the email,
  proves nothing), 3 jacobian statements, and the as-stated R forms
  of the 3 Nat restatements.
- SF-026 (open, 76/69/7): Mythos 33 field-value theorems,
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

## ParrFolio semantic models

The 470 ledger items (`hkdsl/ParrFolio.lean`) and the 500
`ParrFabricationDebt_*` statements (`hkdsl/ParrFolioAlgebra.lean`)
are open proof debt in their original files: the vocabulary there
is opaque axioms with no bridge rules connecting an antecedent
predicate to its consequent, so the statements are unprovable
under the current axioms in those files. Two separate model files
give the vocabulary a concrete interpretation and prove the
corresponding statements *in the model*. They do not close the
original items.

- `hkdsl/ParrFolioModel.lean` (3,787 lines) — 470 `model_PF_*`
  theorems, one per ledger item, 491 theorems total. Compiles
  core Lean v4.19.0, exit 0, zero `sorry`, zero `admit`, zero
  `axiom` declarations; `#print axioms` reports no axioms or
  `[propext]` only.
- `hkdsl/ParrFolioAlgebraModel.lean` (4,019 lines) — 500
  `model_PFAlg_*` theorems, one per Algebra statement, 525
  theorems total, same compile and axiom audit. Three Algebra
  statements are **refuted** in the model, not proved: their
  negations are proved as `model_PFAlg_*_refuted` theorems. Two
  have identical bodies (`HasAntecedentFolio [f, φ] →
  ¬ PaperGrounded [f, φ]` — backwards, since having an antecedent
  is what makes a step grounded) and one claims a structural
  property implies a folio is never closed (`MarginaliaFibre [a, b]
  → ¬ ClosedProof [a]` — refuted by a clean root folio).
- `hkdsl/ParrFolioTypeclass.lean` and
  `hkdsl/ParrFolioPFInstance.lean` — the interpretation as a
  `ParrFolioInterpretation` class with bridge lemmas and a concrete
  `PF` instance.

The model carrier: `DebtTag` (seven kinds of provenance defect —
fabrication, missingAntecedent, palimpsestTrace, weldClash,
vacuousSeal, twistDrift, fibreDefect), `Debt` as an ordered list
of `DebtTag`, `EmptyDebt = []`. Status predicates
(`PaperGrounded`, `ValidDerivation`, `ClosedProof`, `CleanPaper`,
`GenuineProof`) read the debt: a folio is clean exactly when its
debt is empty. `UnpaidFabrication = debt ≠ EmptyDebt`.

The distinction that matters: a model theorem is a theorem
*about the model*. It does not close the corresponding open item
in `ParrFolio.lean` or `ParrFolioAlgebra.lean`, because those
files have no bridge rules from the opaque vocabulary to the
model. The ledger entries for the 470 and the 500 remain open.
The models show the statements are consistent with a non-trivial
interpretation; they do not discharge the debt.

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
plus SF-024 (1/1/0), SF-025 (42/12/30), and SF-026 (76/69/7).
Those numbers are the ledger's own state, not an external
fixture; the holographic property is checked against them.

## Mathematical notation

This section states the mathematics exactly as it is formalized
in the source files. Every definition below names the file and
theorem it comes from. Nothing here is a claim about the real
world; each statement is a property of the formal model named.

### Notation

| Symbol | Meaning | Where it lives |
|---|---|---|
| $\mathbb{Q}$ | Exact rationals | Coq (`QArith`) |
| $\mathbb{Z}$ | Integers | Lean `Int`, Coq `Z` (FORGE amounts) |
| $\mathbb{N}$ | Naturals | Lean `Nat` (balances, FORGE amounts) |
| $\mathbb{R}$ | Reals | Z3 SMT (`QF_LRA`) |
| $=_Q$ | Rational equivalence (`Qeq`, written `==`) | Coq — **not** structural equality |
| $T(a, b, x)$ | The transfer transition | `lean/Transfer.lean` |
| $qsum(xs)$ | $\sum_{x \in xs} x$, as `fold_right Qplus 0` | `coq/DoubleEntry.v` |
| $S = (c, A, P, J)$ | Treasury state: currency, accounts, posted IDs, journal | `treasury/coq/TreasuryKernel.v` |
| $\text{apply}(S, i)$ | Treasury transition, `Option State` | `treasury/coq/TreasuryKernel.v`, `treasury/lean/TreasuryKernel.lean` |
| $S(t)$ | FORGE supply at time $t$ | `treasury/coq/ForgeSupply.v` |
| $\text{Debt}$ | Ordered list of unresolved provenance defects | `hkdsl/ParrFolioModel.lean` |

### Transfer algebra — conservation and no-overdraft

**Definition.** For balances $a, b \in \mathbb{Z}$ and amount $x \in \mathbb{Z}$:

$$T(a, b, x) = (a - x,\ b + x)$$

**Theorem — conservation** (`transfer_conservation`, `lean/Transfer.lean`).

$$(T(a, b, x))_1 + (T(a, b, x))_2 = a + b \qquad \forall\, a, b, x \in \mathbb{Z}$$

Proof: $(a - x) + (b + x) = a + b$ by additive cancellation. The amount $x$ appears once with each sign and cancels. No premise on $x$ is needed.

**Theorem — no-overdraft** (`transfer_no_overdraft`, `lean/Transfer.lean`).

$$0 \le x \le a \ \Rightarrow\ (T(a, b, x))_1 \ge 0$$

The premise is load-bearing: without $x \le a$ the source balance can go negative. The transfer alone does not prevent overdraft; the bound does.

**Worked example.** $a = 100$, $b = 50$, $x = 30$:

$$T(100, 50, 30) = (70,\ 80), \qquad 70 + 80 = 150 = 100 + 50$$

![Transfer conservation — (a, b, x) ↦ (a − x, b + x)](docs/assets/transfer-conservation.gif)

The same transition is stated in Coq over $\mathbb{Q}$ (`coq/LedgerConservation.v`), in Haskell over `Rational` (`haskell/Currency.hs`, `haskell/Ledger.hs`), and in K as numerator/denominator pairs (`k/money.k`). The Z3 check (`smt/Solvency.smt2`) states both properties as `QF_LRA` implications and reports `unsat`, meaning no counterexample exists to either implication.

### Double-entry accounting — balanced transactions compose

**Definition.** A transaction is a list of signed amounts. Its sum is

$$qsum(xs) = \sum_{x \in xs} x$$

computed as `fold_right Qplus 0` over $\mathbb{Q}$.

**Definition.** A transaction is *balanced* when

$$\text{balanced}(tx) \iff qsum(tx) =_Q 0$$

**Theorem — append** (`qsum_app`, `coq/DoubleEntry.v`).

$$qsum(xs ++ ys) =_Q qsum(xs) + qsum(ys)$$

**Theorem — a transfer is balanced** (`balanced_transfer`, `coq/DoubleEntry.v`).

$$\text{balanced}([x,\ -x]) \qquad \forall\, x \in \mathbb{Q}$$

A transfer is the pair $(-x, +x)$: debit the source, credit the destination. Its sum is $x + (-x) = 0$.

**Theorem — ledger conservation** (`ledger_conservation`, `coq/DoubleEntry.v`).

$$(\forall\, tx \in txs,\ \text{balanced}(tx)) \ \Rightarrow\ qsum(\text{concat}(txs)) =_Q 0$$

A ledger of balanced transactions is balanced. This is the formal content of double-entry bookkeeping: the invariant is preserved by concatenation, so it holds for the whole ledger if it holds for every transaction. It does **not** say the transactions are real, authorized, or correctly recorded — only that their signed amounts sum to zero.

### Holographic ledger — obligation accounting

The holographic ledger (`coq/HolographicLedger.v`) applies the same conservation to obligation accounting. Let $O$ be the number of obligations opened, $S$ the number settled, $U$ the number outstanding. The invariant is

$$O = S + U$$

proved as `debt_conservation` and `holographic_subledger`, and instantiated for the Reimann seed (13 opened / 6 settled / 7 outstanding) and for SF-024, SF-025, SF-026 in `seed_opened` / `seed_settled` / `seed_outstanding` and the corresponding `sf024_*`, `sf025_*`, `sf026_*` theorems. The invariant counts obligations; it does not prove that any recorded obligation has actually been discharged — the inputs and receipt provenance still need validation.

### Treasury Kernel v0.2 — the state machine

**State.** A treasury state is a tuple

$$S = (c,\ A,\ P,\ J)$$

where $c$ is the currency, $A$ is the list of accounts (each an identifier paired with a balance), $P$ is the set of posted instruction IDs, and $J$ is the journal (a list of signed legs).

**Transition.** `apply` takes a state and an instruction $i = (\text{src}, \text{dst}, \text{amount}, \text{id}, \text{principal}, \dots)$ and returns `Some S'` or `None`. It returns `Some S'` **only if all six checks pass**:

$$\text{checks}(S, i) \iff \text{amount} \ge 0 \land \text{src} \in A \land \text{dst} \in A \land \text{currency}(\text{src}) = c \land \text{principal} = \text{owner}(\text{src}) \land \text{amount} \le \text{bal}(\text{src}) \land \text{id} \notin P \land \text{src} \ne \text{dst}$$

If any check fails, `apply` returns `None` and the caller must keep the previous state — no balance changes, no journal entry, no ID recorded. FX conversion is part of check 6: `convert` returns `Maybe`, and rejects any non-positive rate.

**Theorem — conservation, per currency** (`tr001_conservation`, Coq and Lean).

$$\text{apply}(S, i) = \text{Some}\ S' \ \Rightarrow\ \text{total}(S') =_Q \text{total}(S)$$

The total is the sum of all account balances in the state's currency. The proof goes through `sum_upd`: updating one account by $-x$ and another by $+x$ leaves the sum unchanged.

**Theorem — unauthorized transfers change nothing** (`tr002_unauthorized`).

$$\text{principal} \ne \text{owner}(\text{src}) \ \Rightarrow\ \text{apply}(S, i) = \text{None}$$

**Theorem — insufficient funds prevent settlement** (`tr003_insufficient`).

$$\text{amount} > \text{bal}(\text{src}) \ \Rightarrow\ \text{apply}(S, i) = \text{None}$$

**Theorem — duplicate instructions cannot duplicate payments** (`tr004_idempotent`).

$$\text{apply}(S, i) = \text{Some}\ S' \ \Rightarrow\ \text{apply}(S', i) = \text{None}$$

The second application is rejected because the instruction ID is now in $P$. Applying an instruction twice is the same as applying it once.

**Theorem — atomic journal posting** (`tr005_atomic_journal`).

$$\text{apply}(S, i) = \text{Some}\ S' \ \Rightarrow\ J' = (\text{src}, -x) :: (\text{dst}, +x) :: J \ \land\ qsum(J') =_Q 0$$

Both legs are posted together or neither is. The journal sum is zero because the legs cancel.

**Theorem — concurrency preserves solvency** (`tr006_solvency`, Coq and Lean; Haskell STM; TLA+).

For any finite sequence of instructions $is = [i_1, \dots, i_n]$, let $\text{applySeq}(is, S)$ be the state after applying them in order, where a failed instruction is a no-op (it leaves the state unchanged). Then

$$\text{total}(\text{applySeq}(is, S)) = \text{total}(S) \qquad \land \qquad \forall\, a \in \text{applySeq}(is, S),\ \text{bal}(a) \ge 0$$

proved as `seq_preserves_total` and `seq_preserves_nonneg`. The order of instructions does not matter for the total, and no interleaving can drive a balance negative, because each single step preserves both properties (`apply_preserves_nonneg`). The Haskell runtime realizes the same property with STM: the state lives in a `TVar`, each transfer runs inside `atomically`, and the check (8 threads × 50 transfers = 400/400 succeeded, total conserved at 400, no negative balance, posted count equals successful transfers, journal balanced) is the measured counterpart. The TLA+ model (`treasury/tla/Concurrency.tla`) was model-checked by TLC with no error found over 209 distinct states.

### FORGE — supply and reservation

**Supply.** Let $S_0$ be the initial supply, $M(t)$ the total minted up to time $t$, and $B(t)$ the total burned up to time $t$. The invariant is

$$S(t) = S_0 + M(t) - B(t)$$

proved as `frg001_supply_identity` (Coq and Lean). The operations are:

$$\text{mint}(x): S' = S + x, \quad x \ge 0$$

$$\text{burn}(x): S' = S - x, \quad \text{rejected if } x > S$$

proved as `frg001_mint`, `frg001_burn`, `frg001_burn_rejected`. Burning more than the supply is not a negative supply; it is a rejected operation.

![FORGE supply — S(t) = S₀ + M(t) − B(t)](docs/assets/forge-supply.gif)

**Reservation.** For a reservation with balance $B$ and reserved amount $R$:

$$0 \le R \le B \qquad \text{and} \qquad A = B - R$$

where $A$ is the available amount. The operations are:

$$\text{reserve}(x): R' = R + x, \quad \text{rejected if } R + x > B$$

$$\text{release}(x): R' = R - x, \quad \text{rejected if } x > R$$

proved as `frg002_available`, `frg002_reserve`, `frg002_release`, `frg002_reserve_rejected`. Reservations are what TR-013 will use to prevent double spending: a reserved amount cannot be spent twice because it is subtracted from the available balance.

**Precision.** `Quantity (a :: Asset)` is indexed by asset, its constructor is private, and `mkQuantity` rejects negatives. FRG uses $10^{18}$ exact integer base units; USD/EUR/GBP/CHF use 100 minor units per major unit; JPY uses 1.

### FX conversion and rounding

Conversion takes a rate $r$ and returns `Maybe`:

$$\text{convert}(r) = \text{Some}(\dots) \text{ if } r > 0, \quad \text{None if } r \le 0$$

A non-positive FX rate is a rejected conversion, not a zero or negative amount. The Coq finance files (`coq/NoArbitrage.v`, `coq/RoundingBounds.v`) state the FX/no-arbitrage identities and rounding bounds under ideal assumptions. TR-012 (FX conversion and rounding bounds) is open; the rounding bounds in the current code are algebraic identities, not a proof that any particular rounding mode is used in production.

### Journal — paired legs, atomic posting

Every accepted transfer posts exactly two journal legs, one negative and one positive:

$$J' = (\text{src}, -x) :: (\text{dst}, +x) :: J, \qquad qsum(J') =_Q 0$$

Each leg carries the instruction ID, account, asset, signed amount, timestamp and provenance. The journal is append-only in the model; immutability of posted transactions (TR-007), compensating entries (TR-008) and deterministic replay (TR-009) are open. A mathematical state transition is not a durable commit — crash recovery and durable atomicity (TR-014) are open.

![Journal posting — paired legs sum to zero](docs/assets/journal-posting.gif)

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
  total, 6 closed (TR-001..TR-006), 9 open (TR-007..TR-015).
  These are the theorems that production readiness depends on.
  They are tracked here, not in the research ledger, so that the
  4.4% closure of the research ledger is never mistaken for
  production readiness, and the 40% closure of the production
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
  (1/1/0), SF-025 (42/12/30), and SF-026 (76/69/7).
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

## Source listings — exact retrieved examples

The following blocks reproduce selected retrieved files rather than
invent pseudocode. Every file they name is linked at its pinned
commit in the Provenance section.

### `lean/Transfer.lean`

```lean
-- Transfer.lean — transfer conservation and no-overdraft over Int.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- Core Lean only (no Mathlib). The Q version is Coq (QArith).

def transfer (a b x : Int) : Int × Int := (a - x, b + x)

theorem transfer_conservation (a b x : Int) :
    (transfer a b x).1 + (transfer a b x).2 = a + b := by
  simp [transfer]
  omega

theorem transfer_no_overdraft (a b x : Int) :
    0 ≤ x → x ≤ a → 0 ≤ (transfer a b x).1 := by
  intro h0 h1
  simp [transfer]
  omega
```

### `haskell/Currency.hs`

```haskell
-- Currency.hs — exact money as Rational. No floats.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
module Currency
  ( Money
  , transfer
  ) where

type Money = Rational

-- | Move x from a to b. Exact rational arithmetic.
transfer :: Money -> Money -> Money -> (Money, Money)
transfer a b x = (a - x, b + x)
```

Note: `haskell/Currency.hs` is the original reference with
`type Money = Rational`. The typed treasury uses
`Money (c :: Currency)` with nominal roles in
`treasury/haskell/TreasuryKernel.hs` (v0.2). Do not confuse the
two.

### `coq/DoubleEntry.v`

```coq
(* DoubleEntry.v — a balanced transaction sums to zero; a ledger of *)
(* balanced transactions sums to zero. Amounts are exact Q. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring List.
Import ListNotations.
From SovereignFinance Require Import LedgerConservation.
Open Scope Q_scope.

Definition qsum (xs : list Q) : Q := fold_right Qplus 0%Q xs.

Definition balanced (tx : list Q) : Prop := (qsum tx == 0)%Q.

Theorem qsum_app :
  forall xs ys : list Q,
    (qsum (xs ++ ys) == qsum xs + qsum ys)%Q.
Proof.
  induction xs as [|x xs IH]; intros ys; simpl.
  - ring.
  - rewrite IH. ring.
Qed.

Theorem balanced_transfer :
  forall x : Q, balanced [x; (- x)%Q].
Proof.
  intros x. unfold balanced, qsum. simpl. ring.
Qed.

Theorem ledger_conservation :
  forall txs : list (list Q),
    (forall tx, In tx txs -> balanced tx) ->
    (qsum (concat txs) == 0)%Q.
Proof.
  induction txs as [|tx txs IH]; intros H; simpl.
  - ring.
  - rewrite qsum_app.
    assert (Hb : balanced tx) by (apply H; left; reflexivity).
    unfold balanced in Hb.
    rewrite Hb.
    rewrite IH.
    + ring.
    + intros t Hin. apply H. right. exact Hin.
Qed.

Print Assumptions ledger_conservation.
Print Assumptions balanced_transfer.
Print Assumptions qsum_app.
```

### `smt/Solvency.smt2`

```smtlib
; SPDX-License-Identifier: AGPL-3.0-only
; Copyright (C) 2026 AHMADALIPARR
; Solvency.smt2 — Z3 constraint checks (QF_LRA) for transfer.
; unsat = no counterexample to the stated implication.
; This is a constraint-consistency check, not a formal proof;
; the proofs are in coq/LedgerConservation.v.
(set-logic QF_LRA)
(declare-const a Real)
(declare-const b Real)
(declare-const x Real)
(assert (<= 0 x))
(assert (<= x a))
; 1. conservation: (a-x)+(b+x) = a+b has no counterexample
(push)
(assert (not (= (+ (- a x) (+ b x)) (+ a b))))
(check-sat)
(pop)
; 2. no-overdraft: a-x >= 0 has no counterexample
(push)
(assert (not (>= (- a x) 0)))
(check-sat)
(pop)
```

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
(13/13), the ForgeCheck drivers (FRG-001 5/5, FRG-002 5/5, FRG-003
6/6), the ConcurrencyCheck driver (400/400 transfers, total
conserved, no negative balance, plus a TLC model check with no
error found over 209 distinct states), the red_binarray driver (29 CHECKs, ALL CHECKS PASSED), the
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
## Acceptance boundary

Coverage: this README describes the system, not a file listing.
The two repositories it covers are pinned in the Provenance
section (standalone `52b52cd`, 255 files; canonical subtree
`139ca481`, 119 files; 374 path occurrences, 90 in both, 165
standalone-only, 29 canonical-only). The components and how they
connect are in Representations and How the system works, and
every file they name is linked at its pinned commit. Full literal
source coverage in this README: selected files only
(Transfer.lean, Currency.hs, DoubleEntry.v, Solvency.smt2,
reproduced verbatim in the Source listings section). This is
documentation, not a new formal-verification receipt: it restates
the theorems, registries, and receipts that already exist on
main, and it adds no new proof.

What this README does not claim: the diagrams in `docs/assets/`
are rendered from the verified numbers in this README — the
architecture and state-machine SVGs restate the checked
transitions and registries, the registry-status SVG restates the
JSONL counts (proof-debt 500/23/477, treasury 15/6/9, forge
15/3/12), and the three GIFs animate the worked examples in the
mathematical notation section ($T(100, 50, 30)$ with total 150
constant, $S_0 = 1000$ with mint $+200$ and burn $-50$ to $1150$,
and instruction #42 posting $(-30, +30)$ with sum zero). They are
illustrations of the stated mathematics, not measurements and not
proofs. The 5 TLC build artifacts committed with TR-006
(`treasury/tla/Concurrency_TTrace_1796111533.bin` and 4 empty files
under `treasury/tla/states/`) are recorded in the Provenance
section, not hidden, and not removed here. The LaTeX in the
mathematical notation section uses only plain single-line display
formulas — no alignment or case environments — so it renders in
any GitHub markdown renderer.
