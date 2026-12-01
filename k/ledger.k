/ ledger.k — double-entry and settlement in KCL (ngn/k).
/ SPDX-License-Identifier: AGPL-3.0-only
/ Copyright (C) 2026 AHMADALIPARR
/ 
/ An entry is (account; amount-Q). Debit is positive, credit negative.
/ A transaction is a list of entries. It is balanced iff its amounts
/ sum to (0;1). Posting a balanced transaction preserves the ledger total.
/ A settlement step moves x from account a to account b. A settlement
/ batch is a fold of steps; the two-account total is conserved.
/ Requires money.k (qadd, qsub, qeq, qsum, qzero).
/ 
/ ngn/k: $[...] in post is one expression (see money.k). qsum[{x[1]}'es]
/ needs brackets; qsum {x[1]}'es is parsed as a composition and is 'rank.

transfer:{[a;b;x] (qsub[a;x]; qadd[b;x])}
esum:{[es] qsum[{x[1]}'es]}
balanced:{[es] qeq[esum es; qzero]}
post:{[tot;es]
 $[balanced es; (`ok; qadd[tot; esum es]); (`err;"unbalanced")]}
settle:{[s;xs] {[st;x] transfer[st[0]; st[1]; x]}/[s; xs]}
