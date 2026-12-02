/ Native q partial-pivot Gaussian elimination and back substitution.
/ No matrix solver, inverse, external backend or decimal serialization.
.cloq.solve:{[a;b]
 n:count b;
 m:{x,enlist y}'[a;b];
 k:0;
 while[k<n;
   ix:k+til n-k;
   col:{x[y]}[;k] each m ix;
   p:ix first idesc abs col;
   tmp:m k; m[k]:m p; m[p]:tmp;
   pivot:m[k;k];
   .cloq.require[not .cloq.zero pivot;"zero pivot"];
   .cloq.require[.cloq.finite pivot;"nonfinite pivot"];
   i:k+1;
   while[i<n;
     f:m[i;k]%pivot;
     row:m[i]-f*m k;
     .cloq.require[all .cloq.finite each row;"nonfinite elimination"];
     row[k]:0f; m[i]:row;
     i+:1];
   k+:1];
 x:n#0f;
 k:n-1;
 while[k>=0;
   r:m k;
   t:(last r)-sum ((k+1)_n#r)*((k+1)_x);
   x[k]:t%r k;
   .cloq.require[.cloq.finite x k;"nonfinite solution"];
   k:k-1];
 x};
