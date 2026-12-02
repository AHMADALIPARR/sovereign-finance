\ qr.q -- Phase 11c: Householder QR in native q.
\ Z (m x n, m >= n) -> (Q;R) with Z = Q R. The QR residual ||Z - Q R||
\ is checked against the stored residuals in recomputed.jsonl / the
\ SNAP-OS records. Run from this directory:  q qr.q
\ (q is not installed on this host, so this file is written, not executed
\ here; it mirrors the verified OCaml ml/geometry.ml and Scheme
\ scheme/reference.scm implementations exactly.)
\ AGPL-3.0-only.

\l glpd-data.q

\ Identity matrix of size n.
eye:{[n] a:(n#n#0.0); i:0; while[i<n; a[i;i]:1.0; i+:1]; a}

\ Householder QR. Returns (Q;R); Q is m x m, R is m x n.
qr:{[z]
  m:count z; n:count first z;
  r:z; q:eye m;
  k:0;
  while[k<n;
    \ norm of column k below row k
    nx:sqrt sum (r[k+til m-k;k]) xexp 2;
    if[nx>0.0;
      alpha:$[(r[k;k])>=0.0; -nx; nx];
      \ Householder vector v (length m, zero above k)
      v:m#0.0;
      v[k]:(r[k;k])-alpha;
      i:k+1; while[i<m; v[i]:r[i;k]; i+:1];
      vv:sum (v[k+til m-k]) xexp 2;
      beta:2.0%vv;
      \ R := (I - beta v v^T) R  (columns k..n-1)
      j:k; while[j<n;
        dot:sum (v[k+til m-k])*(r[k+til m-k;j]);
        d:beta*dot;
        i:k; while[i<m; r[i;j]:r[i;j]-d*v[i]; i+:1];
        j+:1];
      \ Q := Q (I - beta v v^T)
      i:0; while[i<m;
        dot:sum (q[i;k+til m-k])*(v[k+til m-k]);
        d:beta*dot;
        p:k; while[p<m; q[i;p]:q[i;p]-d*v[p]; p+:1];
        i+:1];
      i:k+1; while[i<m; r[i;k]:0.0; i+:1];
      r[k;k]:alpha];
    k+:1];
  (q;r)}

qrResidual:{[z]
  pr:qr z;
  d:z-((pr 0) mmu (pr 1));
  sqrt sum (raze d) xexp 2}

\ ---- verification ----
fails:0
checks:0

\ recomputed row lookup by (source;scale); returns the row.
findRec:{[source;scale]
  recomputedRows first where (recomputedRows[;0]=source) and recomputedRows[;1]=scale}

{[e]
  rec:findRec[e 0;e 1];
  rcalc:qrResidual e 4;
  checks+:1;
  if[not ((rcalc<1e-12) and (abs[rcalc-rec 5])<1e-12);
    fails+:1; -1 "FAIL qr residual GLPD ",e[0]," ",e 1]} each glpdMatrices;

{[e]
  rcalc:qrResidual e 3;
  checks+:1;
  if[not ((rcalc<1e-12) and (abs[rcalc-e 10])<1e-12);
    fails+:1; -1 "FAIL qr residual SNAP-OS ",e 0]} each snapOsMatrices;

-1 "qr.q checks=",string checks," failures=",string fails;
if[fails>0; exit 1];
exit 0
