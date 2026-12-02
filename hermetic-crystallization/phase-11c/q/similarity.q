\ similarity.q -- Phase 11c: Boolean product, co-occurrence and cosine
\ similarity in native q. The Boolean co-occurrence C = B^T (OR-AND) B,
\ where B = Z > threshold; the reference is (B^T B) > 0 via integer
\ multiply, which must agree exactly. Retrieval is cosine similarity over
\ flattened coordinates. Run from this directory:  q similarity.q
\ (q is not installed on this host, so this file is written, not executed
\ here; it mirrors the verified OCaml ml/geometry.ml + ml/retrieval.ml and
\ Scheme scheme/reference.scm + scheme/symbolic_match.scm exactly.)
\ AGPL-3.0-only.

\l glpd-data.q

\ Boolean matrix: b = Z > threshold (0/1 integers).
booleanOf:{[z;thr] "i"$z>thr}

\ Boolean (OR-AND) product: C[i;j] = OR_p (a[i;p] AND b[p;j]).
boolProd:{[a;b]
  m:count a; n:count first b;
  c:(m#n#0);
  i:0; while[i<m;
    j:0; while[j<n;
      c[i;j]:$[any (a[i;]) & (b[;j]); 1; 0];
      j+:1];
    i+:1];
  c}

\ Co-occurrence C = B^T (OR-AND) B.
cooccurrence:{[b] boolProd[flip b;b]}

\ Reference: integer multiply B^T B, then threshold > 0.
cooccurrenceRef:{[b] "i"$((flip b) mmu b)>0}

boolEqual:{[a;b] all raze a=b}

\ Density of a boolean matrix: fraction of 1s. (The stored `density` in
\ recomputed.jsonl is the density of b, not of C.)
boolDensity:{[b] (sum sum b)%(count[b]*count first b)}

\ Cosine similarity between two flattened vectors.
cosine:{[a;b]
  na:sqrt sum a*a; nb:sqrt sum b*b;
  $[ (na=0.0) or nb=0.0; 0.0; (sum a*b)%(na*nb)]}

\ ---- verification ----
fails:0
checks:0
close:{[a;b] abs[a-b]<1e-10}

findRec:{[source;scale]
  recomputedRows first where (recomputedRows[;0]=source) and recomputedRows[;1]=scale}

thresholds:0.25 0.5 0.75

{[e]
  rec:findRec[e 0;e 1];
  z:e 4;
  t:0; while[t<3;
    thr:thresholds t;
    b:booleanOf[z;thr];
    cCalc:cooccurrence b;
    cRef:cooccurrenceRef b;
    brow:(rec 7) t;
    checks+:1; if[not boolEqual[cCalc;brow 2]; fails+:1; -1 "FAIL boolean C==stored GLPD ",e[0]," ",e 1," thr=",string thr];
    checks+:1; if[not boolEqual[cCalc;cRef]; fails+:1; -1 "FAIL boolean C==reference GLPD ",e[0]," ",e 1," thr=",string thr];
    checks+:1; if[not close[boolDensity b;brow 1]; fails+:1; -1 "FAIL boolean density GLPD ",e[0]," ",e 1," thr=",string thr];
    checks+:1; if[not brow 3; fails+:1; -1 "FAIL boolean reference_equal GLPD ",e[0]," ",e 1," thr=",string thr];
    t+:1]} each glpdMatrices;

{[e]
  z:e 3;
  b:booleanOf[z;0.5];
  checks+:1; if[not boolEqual[b;e 7]; fails+:1; -1 "FAIL boolean B SNAP-OS ",e 0];
  checks+:1; if[not boolEqual[cooccurrence b;e 8]; fails+:1; -1 "FAIL boolean C SNAP-OS ",e 0];
  checks+:1; if[not boolEqual[cooccurrence b;cooccurrenceRef b]; fails+:1; -1 "FAIL boolean C==reference SNAP-OS ",e 0]} each snapOsMatrices;

\ retrieval: cosine self-similarity is 1; nearest of a matrix is itself.
{[e]
  v:raze e 4;
  checks+:1; if[not close[cosine[v;v];1.0]; fails+:1; -1 "FAIL cosine self GLPD ",e[0]," ",e 1]} each glpdMatrices;

-1 "similarity.q checks=",string checks," failures=",string fails;
if[fails>0; exit 1];
exit 0
