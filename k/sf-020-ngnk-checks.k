/ sf-020-ngnk-checks.k — executable ngn/k checks for money/ledger/holographic.
/ SPDX-License-Identifier: AGPL-3.0-only
/ Copyright (C) 2026 AHMADALIPARR
/ 
/ Run from this directory: /workspace/bin/k sf-020-ngnk-checks.k
/ Requires money.k, ledger.k, holographic.k in the same directory.

\l money.k
\l ledger.k
\l holographic.k

fails:0
chk:{[n;p] `0:$[p;"PASS: ",n;"FAIL: ",n]; $[~p;fails::fails+1;::]; ::}

/ money.k
chk["qadd 1/2+1/3 = 5/6"; qeq[qadd[1 2;1 3];5 6]]
chk["qeq 1/2+1/2 = 1"; qeq[qadd[1 2;1 2];1 1]]
chk["qmk 2/4 normalizes to 1/2"; qmk[2;4]~(`ok;1 2)]
chk["qmk denom 0 is err"; qmk[1;0]~(`err;"denom")]
chk["qmul 2/3*3/4 = 1/2"; qeq[qmul[2 3;3 4];1 2]]
chk["qsub 1-1/3 = 2/3"; qeq[qsub[1 1;1 3];2 3]]
chk["qneg 1/2"; qneg[1 2]~-1 2]
chk["qle 1/3 <= 1/2"; qle[1 3;1 2]]
chk["qle 1/2 <= 1/3 is false"; ~qle[1 2;1 3]]
chk["qle 1/2 <= 1/2"; qle[1 2;1 2]]
chk["qnorm 2/4 = 1/2"; qeq[qnorm[2 4];1 2]]
chk["qnorm -2/4 = -1/2"; qeq[qnorm[-2 4];-1 2]]
chk["qnorm 2/-4 = -1/2"; qeq[qnorm[2 -4];-1 2]]
chk["qnorm 0/5 = 0/1"; qnorm[0 5]~0 1]
chk["qsum 1/2+1/3+1/6 = 1"; qeq[qsum[(1 2;1 3;1 6)];1 1]]
chk["qzero is 0/1"; qzero~0 1]

/ ledger.k — same cases as haskell/Check.hs transfer/ledger/settlement
t:transfer[100 1;50 1;1 3]
chk["transfer conservation, x=1/3"; qeq[qadd[t 0;t 1];150 1]]
chk["transfer exact thirds"; (t[0]~299 3)&t[1]~151 3]
chk["transfer no-overdraft, x=a"; (transfer[100 1;50 1;100 1])[0]~0 1]
chk["transfer no-overdraft, x=1/3"; qle[0 1;t 0]]
es:((`a;10 1);(`b;-10 1))
chk["balanced transaction"; balanced es]
chk["unbalanced transaction rejected"; ~balanced ((`a;10 1);(`b;-9 1))]
txs:(es;((`a;1 3);(`c;-1 3)))
chk["ledger of balanced transactions sums to zero"; qeq[qsum[esum'txs];0 1]]
s:settle[(100 1;50 1);(1 3;2 3;10 1)]
chk["settlement batch conserves total"; qeq[qadd[s 0;s 1];150 1]]
chk["settlement batch exact"; (s[0]~89 1)&s[1]~61 1]
chk["post balanced is ok and conserves"; post[0 1;es]~(`ok;0 1)]
chk["post unbalanced is err"; post[0 1;((`a;10 1);(`b;-9 1))]~(`err;"unbalanced")]

/ holographic.k — debt on the Reimann seed; holo on balanced txs
chk["reimann seed length 13"; 13=#reimann]
chk["debt opened 13"; opened[reimann]~13 1]
chk["debt settled 6"; settled[reimann]~6 1]
chk["debt outstanding 7"; outstanding[reimann]~7 1]
chk["debt conservation"; debtcheck reimann]
chk["holographic: whole constructed ledger sums to zero"; holo[txs;0 1]]
chk["holographic: first transaction sub-ledger"; holo[txs;,0]]
chk["holographic: second transaction sub-ledger"; holo[txs;,1]]
gate3:(((`g3a;2 1);(`g3b;-2 1));((`g3c;1 5);(`g3d;-1 5));((`g3e;7 3);(`g3f;-7 3)))
red:(((`r1;1 1);(`r2;-1 1));((`r3;3 2);(`r4;-3 2));((`r5;5 7);(`r6;-5 7)))
chk["holographic: Gate 3 sub-ledger sums to zero"; holo[gate3;0 1 2]]
chk["holographic: RED sub-ledger sums to zero"; holo[red;0 1 2]]
bad:,((`a;10 1);(`b;-9 1))
chk["holo rejects an unbalanced transaction"; ~holo[bad;,0]]

`0:$[fails=0;"SF-020: PASS";"SF-020: FAIL (",($fails)," failed)"]
