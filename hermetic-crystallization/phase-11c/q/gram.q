\ gram.q -- Phase 11c: the Gram matrix in native q.
\ G = Z^T Z. Verified against the stored Gram matrices of the 18
\ reproducible GLPD matrices and the 4 SNAP-OS vectors (glpd-data.q).
\ Run from this directory:  q gram.q
\ (q is not installed on this host, so this file is written, not executed
\ here; it mirrors the verified OCaml ml/geometry.ml and Scheme
\ scheme/reference.scm implementations exactly.)
\ AGPL-3.0-only.

\l glpd-data.q

atol:1e-10

\ Gram matrix: G = Z^T Z (flip is transpose, mmu is matrix multiply).
gram:{[z] (flip z) mmu z}

\ Maximum absolute entrywise difference between two matrices.
maxAbsDiff:{[a;b] max max abs raze a-b}

closeMat:{[a;b] (maxAbsDiff[a;b])<atol}

\ ---- verification ----
fails:0
checks:0
checkGram:{[z;gStored;label]
  checks+:1;
  if[not closeMat[gram z;gStored];
    fails+:1;
    -1 "FAIL gram ",label]}

\ glpdMatrices entries: (name;scale;rows;cols;Z;G;S;H)
{[e] checkGram[e 4;e 5;"GLPD ",e[0]," ",e 1]} each glpdMatrices;

\ snapOsMatrices entries: (resolution;rows;cols;Z;G;S;E;B;C;H;qrResidual)
{[e] checkGram[e 3;e 4;"SNAP-OS ",e 0]} each snapOsMatrices;

-1 "gram.q checks=",string checks," failures=",string fails;
if[fails>0; exit 1];
exit 0
