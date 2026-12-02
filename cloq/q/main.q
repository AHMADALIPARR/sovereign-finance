\l q/ksb.q
\l q/solver.q
.cloq.main:{[unused]
 .cloq.require[0x3ff0000000000000~.cloq.f64 1f;"binary64 one"];
 .cloq.require[0x8000000000000000~.cloq.f64 .cloq.fdec 0x8000000000000000;"signed zero"];
 .cloq.require[0x0000000000000001~.cloq.f64 .cloq.fdec 0x0000000000000001;"subnormal"];
 .cloq.require[3421780262=.cloq.crc "x"$"123456789";"CRC check"];
 req:.cloq.request read1 hsym `$getenv "CLOQ_IN";
 ans:.cloq.solve[req 0;req 1];
 (hsym `$getenv "CLOQ_OUT")1:.cloq.response ans;
 0};
/ q error trap; no successful exit on failed computation.
.cloq.fail:{[e] -2 "CLOQ: ",string e;exit 1};
@[.cloq.main;0;.cloq.fail];
exit 0;
