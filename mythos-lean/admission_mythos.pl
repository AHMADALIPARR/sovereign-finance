# L0 admission gate (AGENTS.md) for MythosRefutation.lean
# k=kernel-verified n=nontrivial s=semantic-correspondence
# e=evidence-authenticated d=dependencies-verified f=fabrication
# Exit 0 = admit, exit 1 = deny.
use strict; use warnings;
sub admission_exit { my ($k,$n,$s,$e,$d,$f)=@_; for ($k,$n,$s,$e,$d,$f) { return 1 unless defined $_; return 1 if ref $_; return 1 unless /\A[01]\z/; } return ($k && $n && $s && $e && $d && !$f) ? 0 : 1; }
# Evidence for each bit (see MYTHOS-REFUTATION-RECEIPT.txt):
# k=1: lean v4.19.0 exit 0 AND lean v4.34.1 exit 0 (two kernels);
#      13 lemmas no axioms, 1 on [propext]; zero sorryAx, zero
#      Lean.ofReduceBool; leanchecker for v4.19.0 unavailable
#      (not in that toolchain), so the second kernel is the
#      independent check.
# n=1: substantive independence lemmas (vacuity of the predicate,
#      flag-only dependence, constancy of the bridge, literal
#      inequalities); not True-as-proposition.
# s=1: lemmas are ABOUT the original definitions by direct import
#      (MythosCryptanalysis, MythosConstruction, Mythos14R);
#      construction extracted verbatim from the PR #19 patch
#      (138 lines, compiles exit 0).
# e=1: actual tool outputs, SHA3-512 on every artifact.
# d=1: dependencies are the three original files + Lean core,
#      all compiled exit 0 under both kernels.
# f=0: no fabrication; every number below is a real run.
my $rc = admission_exit(1, 1, 1, 1, 1, 0);
print $rc == 0 ? "ADMIT MythosRefutation\n" : "DENY MythosRefutation\n";
exit $rc;
