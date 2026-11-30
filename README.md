# sovereign-finance

Exact money, double-entry accounting, settlement conservation, and
no-arbitrage identities, proved before any stochastic calculus.

## Order of work

1. Double-entry accounting, exact monetary arithmetic, settlement
   conservation, no-arbitrage identities. (This tranche.)
2. Compound interest, net present value, bond pricing, put-call parity,
   portfolio variance, Kelly criterion. (Open proof debt.)
3. Stochastic calculus: Black-Scholes, Ito calculus, martingales,
   convex portfolios, risk measures. (Open proof debt, last.)

## Representations

Money is exact rational arithmetic (Q), never float.

- `k/` — KCL (ngn/k) semantics. `binary.k` is layer 0, the canonical
  big-endian binary contract, copied byte-identical as received.
  `money.k` is exact Q arithmetic on `(num;den)` pairs; `ledger.k` is
  double-entry and settlement on top of it. KCL is the specification;
  there is no ngn/k binary on this host, so KCL is not executed here.
  The executable checks of the same statements are Coq, Haskell, Z3.
- `coq/` — Coq proofs. `LedgerConservation.v` is the transfer
  (Z and Q), `DoubleEntry.v` the ledger, `Settlement.v` the batch,
  `RoundingBounds.v` exactness, `NoArbitrage.v` the FX round-trip and
  put-call parity identities.
- `lean/` — `Transfer.lean` proves transfer over `Int` with core Lean
  only (no Mathlib). The stochastic Lean files are open.
- `haskell/` — `Currency.hs`, `Ledger.hs`, `Settlement.hs` are the
  executable `Rational` mirror; `Check.hs` runs the checks.
- `smt/` — Z3 constraint checks (`QF_LRA` / `QF_NRA`). A Z3 unsat is a
  constraint-consistency check, not a formal proof; the proofs are Coq.
- `audit/` — theorem registry, assumptions, proof debt. Open items are
  listed there, not hidden.

## KCL exactness bound

The KCL Q operations are exact while every intermediate fits the host
`int64` and every quotient in `qnorm` is an exact integer below 2^53
(the host float step in the division). The Coq Q proofs are the
unbounded exact reference and carry no such bound.

## License

AGPL-3.0-only. See `LICENSE`.

## Verify

`./verify.sh` — Coq, Lean, Haskell, Z3, plus a sorry/admit and
zero-Python gate. No step is claimed green unless it ran.
