/ holographic.k — the holographic ledger in KCL (ngn/k).
/ SPDX-License-Identifier: AGPL-3.0-only
/ Copyright (C) 2026 AHMADALIPARR
/ 
/ Holographic property: every transaction is balanced, so ANY sub-ledger
/ (any subset of transactions — one gate, one RED item, the whole book)
/ sums to (0;1). The part mirrors the whole.
/ An obligation is (name; discharged 0/1). Opening it is 1 unit of debt.
/ Requires money.k (qadd, qeq, qsum, qzero) and ledger.k (esum, balanced).
/ 
/ ngn/k: the reimann seed is a multi-line list without a trailing ; on
/ each line (that form is a parse error on this interpreter). n#1 1 is
/ cycle-take, not n copies of the pair (1;1), so opened is qnorm[(#os;1)]
/ (the exact Q for "one unit per obligation"). qsum[esum'...] needs
/ brackets as in ledger.k.

/ total of the transactions at the given indices (a sub-ledger)
subtotal:{[txs;idx] qsum[esum'txs@idx]}

/ holographic check: every kept transaction balanced, subtotal zero
holo:{[txs;idx] (&/balanced'txs@idx) & qeq[subtotal[txs;idx]; qzero]}

/ 0/1 flag as an exact Q
qflag:{[f] $[f;(1;1);(0;1)]}

opened:{[os] qnorm[(#os;1)]}
settled:{[os] qsum[qflag'{x[1]}'os]}
outstanding:{[os] qsum[qflag'{1-x[1]}'os]}
debtcheck:{[os] qeq[qadd[settled os; outstanding os]; opened os]}

/ seed: Reimann-Operator obligations, statuses as attested 2026-11-29
reimann:(("Gate 1 thermodynamic differentiation";1)
 ("Gate 2 truncation bounds";1)
 ("Gate 3 H1-H4 trace identity steps";1)
 ("Gate 3 H5 density";0)
 ("Gate 3 H6 symmetry";0)
 ("Gate 6 operator equivalence";0)
 ("Gate 7 Klong runtime";0)
 ("Gate 8 resolvent chain";1)
 ("APD64 proof debt";1)
 ("crt_fun_unique";1)
 ("RED O_log glyph";0)
 ("RED section 9 equilibrium x0";0)
 ("RED section 3 forward functor";0))
