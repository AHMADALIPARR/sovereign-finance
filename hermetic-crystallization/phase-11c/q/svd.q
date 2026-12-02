\ svd.q -- Phase 11c: one-sided Jacobi SVD in native q.
\ Z (m x n) -> (U;s;V) with s descending, Z = U diag(s) V^T. Spectral
\ entropy H = -sum p log2 p with p = s^2 / sum s^2. Verified against the
\ stored singular values, energies and entropies of the 18 GLPD matrices
\ and the 4 SNAP-OS vectors. Run from this directory:  q svd.q
\ (q is not installed on this host, so this file is written, not executed
\ here; it mirrors the verified OCaml ml/geometry.ml and Scheme
\ scheme/reference.scm implementations exactly.)
\ AGPL-3.0-only.

\l glpd-data.q

eye:{[n] a:(n#n#0.0); i:0; while[i<n; a[i;i]:1.0; i+:1]; a}

\ dot product of columns p and q of matrix a
colDot:{[a;p;q] sum (a[;p])*(a[;q])}
colNorm:{[a;j] sqrt sum (a[;j]) xexp 2}

\ One-sided Jacobi SVD. Returns (U;s;V).
svd:{[z]
  m:count z; n:count first z;
  a:z; v:eye n;
  tol:1e-13; maxSweeps:100; sweep:0;
  converged:0b;
  while[(sweep<maxSweeps) and not converged;
    converged:1b;
    p:0; while[p<n-1;
      q:p+1; while[q<n;
        app:colDot[a;p;p]; aqq:colDot[a;q;q]; apq:colDot[a;p;q];
        scale:sqrt app*aqq;
        if[(scale>0.0) and abs[apq]>tol*scale;
          converged:0b;
          theta:(aqq-app)%(2.0*apq);
          t:$[theta>=0.0;1.0;-1.0]%(abs[theta]+sqrt 1.0+theta xexp 2);
          c:1.0%sqrt 1.0+t xexp 2;
          s:t*c;
          \ rotate columns p, q of a and v
          i:0; while[i<m;
            ap:a[i;p]; aq:a[i;q];
            a[i;p]:c*ap-s*aq;
            a[i;q]:s*ap+c*aq;
            i+:1];
          i:0; while[i<n;
            vp:v[i;p]; vq:v[i;q];
            v[i;p]:c*vp-s*vq;
            v[i;q]:s*vp+c*vq;
            i+:1]];
        q+:1];
      p+:1];
    sweep+:1];
  \ singular values = column norms; U = a / s
  s:n#0.0; u:(m#n#0.0);
  j:0; while[j<n;
    s[j]:colNorm[a;j];
    if[s[j]>0.0; i:0; while[i<m; u[i;j]:a[i;j]%s[j]; i+:1]];
    j+:1];
  \ sort descending by s
  ord:idesc s;
  (u[;ord]; s ord; v[;ord])}

svdResidual:{[z]
  sv:svd z;
  u:sv 0; s:sv 1; v:sv 2;
  d:z-((u mmu ("f"$s=\:til count s)) mmu flip v);
  sqrt sum (raze d) xexp 2}

\ spectral entropy (bits) from singular values; 0 log 0 = 0.
entropyBits:{[s]
  total:sum s xexp 2;
  if[total=0.0; 0.0;
    p:(s xexp 2)%total;
    p:p where p>0.0;
    -sum p*log[p]%log 2.0]}

energy:{[s]
  total:sum s xexp 2;
  $[total=0.0; (count s)#0.0; (s xexp 2)%total]}

\ ---- verification ----
fails:0
checks:0
close:{[a;b] abs[a-b]<1e-10}
vecClose:{[a;b] (count a)=count b; all abs[a-b]<1e-10}

findRec:{[source;scale]
  recomputedRows first where (recomputedRows[;0]=source) and recomputedRows[;1]=scale}

{[e]
  rec:findRec[e 0;e 1];
  sv:svd e 4; sCalc:sv 1;
  checks+:1; if[not vecClose[sCalc;e 6]; fails+:1; -1 "FAIL svd values GLPD ",e[0]," ",e 1];
  checks+:1; if[not close[entropyBits sCalc;e 7]; fails+:1; -1 "FAIL entropy GLPD ",e[0]," ",e 1];
  checks+:1; if[not close[entropyBits sCalc;rec 2]; fails+:1; -1 "FAIL entropy vs recomputed GLPD ",e[0]," ",e 1];
  rcalc:svdResidual e 4;
  checks+:1; if[not ((rcalc<1e-12) and (abs[rcalc-rec 6])<1e-12); fails+:1; -1 "FAIL svd residual GLPD ",e[0]," ",e 1]} each glpdMatrices;

{[e]
  sv:svd e 3; sCalc:sv 1;
  checks+:1; if[not vecClose[sCalc;e 5]; fails+:1; -1 "FAIL svd values SNAP-OS ",e 0];
  checks+:1; if[not vecClose[energy sCalc;e 6]; fails+:1; -1 "FAIL energy SNAP-OS ",e 0];
  checks+:1; if[not close[entropyBits sCalc;e 9]; fails+:1; -1 "FAIL entropy SNAP-OS ",e 0];
  rcalc:svdResidual e 3;
  checks+:1; if[not rcalc<1e-12; fails+:1; -1 "FAIL svd residual SNAP-OS ",e 0]} each snapOsMatrices;

-1 "svd.q checks=",string checks," failures=",string fails;
if[fails>0; exit 1];
exit 0
