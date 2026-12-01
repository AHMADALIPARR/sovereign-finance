/ money.k — exact rational money (Q) in KCL (ngn/k).
/ SPDX-License-Identifier: AGPL-3.0-only
/ Copyright (C) 2026 AHMADALIPARR
/ 
/ A rational is a pair (num;den) with den>0, normalized by gcd.
/ No floats anywhere in the values. The one host-float step is the
/ exact-integer division in qnorm (see bound below).
/ Raw pair operations take normalized pairs and return normalized pairs.
/ Only qmk validates and wraps: success (`ok;pair), failure (`err;code),
/ as in binary.k (layer 0).
/ 
/ Exactness bound: exact while every intermediate fits host int64 and
/ every quotient in qnorm is an exact integer below 2^53. The Coq Q
/ proofs in coq/LedgerConservation.v are the unbounded exact reference.
/ 
/ ngn/k execution notes (SF-020): a lone / line is a block comment until
/ \ so separators are "/ ". x!y is y mod x, so gcd uses b!a. $[...] must
/ be one expression; a trailing ; at EOL closes it with an empty else.
/ <= is not a comparison verb (it is < applied to =, the identity matrix);
/ qle uses ~x>y.

absx:{[x] $[x<0;-x;x]}
gcd:{[a;b] $[b=0;a;gcd[b;b!a]]}
qnorm:{[q]
 n:q[0]; d:q[1]
 $[d<0; qnorm[(-n;-d)]; n=0; (0;1); g:gcd[absx n; d]; (_(n%g); _(d%g))]}
qmk:{[n;d]
 $[d=0; (`err;"denom"); (`ok; qnorm[(n;d)])]}
qadd:{[a;b] qnorm[((a[0]*b[1])+(b[0]*a[1]); a[1]*b[1])]}
qneg:{[q] (-q[0]; q[1])}
qsub:{[a;b] qadd[a; qneg b]}
qmul:{[a;b] qnorm[((a[0]*b[0]); a[1]*b[1])]}
qeq:{[a;b] (qnorm a)~(qnorm b)}
qle:{[a;b] ~((a[0]*b[1])>b[0]*a[1])}
qzero:(0;1)
qsum:{[qs] qadd/[(0;1); qs]}
