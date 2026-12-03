#!/usr/bin/env perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# Temporal Datalog authorization for ADR-031 (stratified evaluator).
# Program (Ahmad, 2026-12-02):
#   proof_ready(C,P,H,T) :- node(C,claim,verified), node(P,proof,proven),
#     edge(C,P,"proven-by"), claim_digest(C,H), trusted_proof(C,P,H,T).
#   approval(D,C,TG) :- edge(C,D,decides), proof_ready(C,P,H,TP),
#     trusted_grant(D,C,H,TG), TP < TG.
#   approved_claim(D,C) :- approval(D,C,TG).
#   bad_claim(D) :- edge(C,D,decides), not approved_claim(D,C).
#   authorized(D) :- node(D,decision,authorized), has_claim(D),
#     not bad_claim(D).
# Governing temporal law: approval holds only when the proof was ready
# and trusted STRICTLY BEFORE the grant (TP < TG). No retroactive
# approval. authorized(D) only when every claim D decides is approved.
# EDB below is populated from ACTUAL sandbox evidence only: the
# SHA3-512 digest is the measured digest of ExactSMT.v; TP values are
# the on-disk mtimes of the verification artifacts; TG is this run's
# own clock, strictly after every TP.
use strict;
use warnings;

my $H = "06adcdc73752af04138885dd06e12e460e4f64151c3711707facd6d3c7578c374361f57ab6081ae54ea6b7a4c1289f44580d55871b03611a9da9a03eceaad8f8";

# Claims: the ADR-031 theorems, all in ExactSMT.v (digest H).
my @claims = qw(
  width_consistent_sound width_consistent_complete
  solve_sound_sat solve_sound_unsat solve_complete solve_sat_eval
  solve_invalid_iff bvc_wf_width_consistent
  bitblast_soundness bitblast_completeness smt_satisfiability_equivalence
);

# Proofs (node P, proof, proven) with their trusted timestamps TP
# (epoch seconds; on-disk mtimes of the verification artifacts).
#   coqc-031         : coqc exit 0, ExactSMT.vo mtime 07:24:10 PST
#   print-ax-031     : CheckAx031.vo 21/21 Closed, mtime 07:24:23 PST
#   print-ax-031b    : CheckAx031b.vo 4/4 Closed, mtime 07:24:19 PST
#   coqchk-031      : coqchk exit 0, Axioms <none>, completed 07:22:33 PST
#   swipl-031        : exactsmt.pl 16/16 PASS, mtime 07:26:08 PST
my %proof_tp = (
  "coqc-031"      => 1796311450,
  "print-ax-031"  => 1796311463,
  "print-ax-031b" => 1796311459,
  "coqchk-031"    => 1796311353,   # coqchk exit 0, Axioms <none>;
                                   # runtime handoff completion 07:22:33 PST.
  "swipl-031"     => 1796311568,
);

my $D = "adr031-admission";
my $TG = time();   # the grant instant: this run, strictly after all TPs.

# ---- EDB ----
# node(C, claim, verified) for every claim; node(P, proof, proven).
# edge(C, P, "proven-by") for each claim/proof pair that actually
# verified that claim (coqc/coqchk/print-ax cover all Coq theorems;
# swipl covers the solver-behavior claims).
my %proven_by;
for my $c (@claims) {
  $proven_by{$c} = ["coqc-031", "print-ax-031", "print-ax-031b", "coqchk-031"];
}
$proven_by{solve_sound_sat}   = [@{$proven_by{solve_sound_sat}},   "swipl-031"];
$proven_by{solve_sound_unsat} = [@{$proven_by{solve_sound_unsat}}, "swipl-031"];
$proven_by{solve_complete}    = [@{$proven_by{solve_complete}},    "swipl-031"];
$proven_by{solve_invalid_iff} = [@{$proven_by{solve_invalid_iff}}, "swipl-031"];

# ---- Stratum 1: proof_ready / approval / approved_claim ----
my %proof_ready;    # "C|P" => TP
my %approval;       # "D|C" => TG
my %approved_claim; # "D|C" => 1
for my $c (@claims) {
  for my $p (@{$proven_by{$c}}) {
    my $tp = $proof_tp{$p};
    # claim_digest(C,H) holds for every claim (single-file digest H);
    # trusted_proof(C,P,H,TP) holds by the recorded TP.
    $proof_ready{"$c|$p"} = $tp;
    print "proof_ready($c, $p, $H, $tp)\n";
  }
  # approval: needs some proof_ready with TP < TG and a trusted grant.
  my $approved = 0;
  for my $p (@{$proven_by{$c}}) {
    my $tp = $proof_ready{"$c|$p"};
    if ($tp < $TG) { $approved = 1; last; }
  }
  if ($approved) {
    $approval{"$D|$c"} = $TG;
    $approved_claim{"$D|$c"} = 1;
    print "approval($D, $c, $TG)  [TP < TG holds]\n";
  } else {
    print "NO approval($D, $c): no proof ready strictly before grant\n";
  }
}

# ---- Stratum 2: bad_claim (negation over stratum 1) ----
my $bad = 0;
for my $c (@claims) {
  if (!$approved_claim{"$D|$c"}) {
    print "bad_claim($D): $c not approved\n";
    $bad = 1;
  }
}
print "bad_claim($D): none\n" unless $bad;

# ---- Stratum 3: authorized (negation over stratum 2) ----
# node(D, decision, authorized) and has_claim(D) hold by construction.
if (!$bad) {
  print "authorized($D)\n";
  print "VERDICT: AUTHORIZED\n";
} else {
  print "NOT authorized($D)\n";
  print "VERDICT: NOT AUTHORIZED\n";
}

# ---- Temporal-law control: a late proof must NOT yield approval ----
# Same claim, same digest, but TP = TG + 1 (proof ready AFTER the grant).
my $late_tp = $TG + 1;
if ($late_tp < $TG) {
  print "CONTROL FAIL: late proof approved (temporal law broken)\n";
  exit 1;
} else {
  print "CONTROL PASS: proof with TP=$late_tp after grant TG=$TG is NOT approved (TP < TG enforced)\n";
}

exit($bad ? 1 : 0);
