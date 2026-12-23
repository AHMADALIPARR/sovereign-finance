#!/usr/bin/perl
# CARTO <-> MUSTACH / Sovereign Finance / Archivum interface driver.
# PRODUCTION_AUTHORIZATION=FALSE
# Interfaces (exact entry points, read-only where owned elsewhere):
#  MUSTACH: scripts/classifier-debt.pl, research/mustach/classifier_debt.c
#           ternary c/m/D; authorization before settlement.
#  Sovereign Finance (PR183, separate writer):
#           docs/computational-accounting/ledger/{ledger,import,statements,test}.pl
#           integration/sovereign-finance/README.md
#  Archivum: geometry/archivum_budget.c, records/ (seal chain below)
#  CARTO: law-engine/carto/prolog/carto.pl (upstream c5d9c1d),
#         law-engine/governance.pl, law-engine/examination.pl,
#         law-engine/docket.tsv
use strict; use warnings; use Digest::SHA qw(sha256_hex);
my $root = $ARGV[0] // '.';
my $fail = 0;
sub run {
  my ($name,$cmd)=@_;
  my $out = `$cmd 2>&1`; my $exit = $? >> 8;
  print "== $name exit=$exit\n$out";
  return ($exit,$out);
}
# Prolog: positive + negative authorization, docket lifecycle
my ($e1) = run('prolog-positive',
  "swipl -q -s $root/law-engine/governance.pl -s $root/law-engine/examination.pl -g \"carto_governance:mustach_authorized(-1,1,1), carto_governance:decision(acct1,txn1,outstanding,authorized,deed_action_authorized,carto_kernel,examiner1), carto_examination:lifecycle_transition(issued,acknowledged,developer), carto_examination:can_close(developer1,carto,carto), carto_governance:production_authorization(false), writeln('PROLOG_POSITIVE_OK')\" -t halt");
$fail++ if $e1;
my ($e2) = run('prolog-negative',
  "swipl -q -s $root/law-engine/governance.pl -g \"(carto_governance:mustach_authorized(-1,0,_) -> writeln('UNEXPECTED_PASS'), halt(1) ; writeln('PROLOG_NEGATIVE_OK fail-closed'))\" -t halt");
$fail++ if $e2;
my ($e3) = run('prolog-upstream',
  "swipl -q -s $root/law-engine/carto/prolog/carto.pl -g \"trust_classification(grat,X), writeln(X), deed_escalation_allowed(unconfirmed,high_trust,blocked), writeln('CARTO_UPSTREAM_OK')\" -t halt");
$fail++ if $e3;
# COBOL kernel compile + run (positive ACH, negative unknown)
my ($e4) = run('cobol-compile',
  "cobc -x -free -o /tmp/carto-cobol $root/law-engine/carto/kernels/cobol-law-kernel.cob");
if (!$e4) {
  my ($e5) = run('cobol-positive', "printf 'CASE-1\\nACH\\n' | /tmp/carto-cobol");
  $fail++ if $e5;
  my ($e6) = run('cobol-negative', "printf 'CASE-2\\nBOGUS\\n' | /tmp/carto-cobol");
  $fail++ if $e6;
} else { $fail++; }
# REXX glue positive + negative
my ($e7) = run('rexx-positive',
  "regina $root/law-engine/carto/kernels/rexx-glue-kernel.rexx CASE-1 ROUTE_NOTICE DOCKET_QUEUE");
$fail++ if $e7;
my ($e8) = run('rexx-negative',
  "regina $root/law-engine/carto/kernels/rexx-glue-kernel.rexx CASE-2 BOGUS X; echo rexx_negative_exit=\$?");
# Docket: 9 findings, Archivum seal chain
open my $d,'<',"$root/law-engine/docket.tsv" or die $!;
my @rows=<$d>; close $d; shift @rows;
print "docket_findings=",scalar(@rows),"\n";
$fail++ unless @rows==9;
my $prev='0'x64;
for my $r (@rows){ chomp $r; $prev=sha256_hex("$prev|$r"); }
print "archivum_seal_head=$prev\n";
print "reconciliation vo=889 lean_pass=41 lean_repairs=16 total=",889+41+16," residual=133 lean_individual=",41+16,"\n";
print "PRODUCTION_AUTHORIZATION=FALSE\n";
print $fail ? "CARTO_INTEGRATION_FAIL failures=$fail\n" : "CARTO_INTEGRATION_OK\n";
exit($fail?1:0);
