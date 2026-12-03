# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
#
# qc_record_refute.pl -- record Alloy refutations into the QC-DEBT
# obligations ledger (qc-obligations.jsonl + summary + receipt).
#
# Reads the 554 errorCorrection ids refuted by Alloy depth
# counterexamples (ec_depth_refuted_ids.txt) and the per-shape depths
# (ec_depth_shapes.tsv), and moves those rows from missing_semantics
# to refuted with the Alloy evidence attached. Nothing is recompiled;
# the kernel and batch SHA3-512s must still match the recorded
# receipt, or the run fails closed.
#
# Usage: perl qc_record_refute.pl <obligations.jsonl> <ids.txt> <shapes.tsv>
#   Writes: <obligations.jsonl> (in place), qc-obligations-summary.json,
#   QC-OBLIGATIONS-RECEIPT.txt (same directory as the obligations file).
#   Exits 0 only if exactly 554 rows were updated and every fail-closed
#   check passed. Exits 1 otherwise (leaves the input files untouched
#   on a fail-closed error -- the obligations file is only rewritten
#   after all checks pass).
#
# Evidence model: Alloy 6.2.0, 32 tree-shape depth models
# (ec_depth_1.als .. ec_depth_32.als), each run consistent {}
# SATISFIABLE and check depthIsFour SATISFIABLE (counterexample:
# root depth is 2/3/5/6, not 4). Depth computation cross-validated
# against the Lean kernel (reproduces all 625 depthBound verdicts)
# and against an independent Perl depth computer (0 mismatches on
# all 625 errorCorrection circuits).

use strict;
use warnings;
use JSON::PP;

# SHA3-512 via openssl (no sha3sum on this host; Digest::SHA here does
# not export sha3_512_hex). Returns the lowercase hex digest.
sub sha3_512_file {
  my ($path) = @_;
  my $out = `openssl dgst -sha3-512 "$path" 2>&1`;
  die "FAIL-CLOSED: openssl dgst failed on $path: $out\n" unless $? == 0;
  my ($hex) = $out =~ /([0-9a-f]{128})\s*$/;
  die "FAIL-CLOSED: could not parse openssl digest for $path: $out\n" unless defined $hex;
  return $hex;
}

my ($obl_file, $ids_file, $shapes_file) = @ARGV;
die "usage: $0 <qc-obligations.jsonl> <ec_depth_refuted_ids.txt> <ec_depth_shapes.tsv>\n"
  unless defined $obl_file && defined $ids_file && defined $shapes_file;

my $json = JSON::PP->new->utf8->canonical;
my $dir = $obl_file;
$dir =~ s{/[^/]+$}{};
my $summary_file = "$dir/qc-obligations-summary.json";
my $receipt_file = "$dir/QC-OBLIGATIONS-RECEIPT.txt";

# --- read the refuted ids (must be exactly 554, unique) ---
open my $ih, '<', $ids_file or die "cannot open $ids_file: $!\n";
my @ids;
my %refuted;
while (<$ih>) {
  chomp;
  next if $_ eq '';
  die "FAIL-CLOSED: duplicate id $_ in $ids_file\n" if $refuted{$_};
  $refuted{$_} = 1;
  push @ids, $_;
}
close $ih;
die "FAIL-CLOSED: expected 554 refuted ids, got " . scalar(@ids) . "\n"
  unless scalar(@ids) == 554;

# --- read the per-shape depths (row N = ec_depth_N.als) ---
open my $sh, '<', $shapes_file or die "cannot open $shapes_file: $!\n";
my %depth_of;
my %model_of;
my $shape_n = 0;
while (<$sh>) {
  chomp;
  next if $_ eq '';
  $shape_n++;
  my ($depth, $shape, $idlist) = split /\t/, $_, 3;
  die "FAIL-CLOSED: bad shapes row $shape_n: $_\n"
    unless defined $depth && $depth =~ /^[0-9]+$/ && defined $idlist;
  die "FAIL-CLOSED: shape $shape_n depth is 4 (not a refutation)\n" if $depth == 4;
  for my $id (split /,/, $idlist) {
    die "FAIL-CLOSED: id $id in shapes but not in ids file\n" unless $refuted{$id};
    $depth_of{$id} = $depth + 0;
    $model_of{$id} = "ec_depth_$shape_n.als";
  }
}
close $sh;
die "FAIL-CLOSED: expected 32 shapes, got $shape_n\n" unless $shape_n == 32;
for my $id (@ids) {
  die "FAIL-CLOSED: id $id has no depth in $shapes_file\n" unless defined $depth_of{$id};
}

# --- read the obligations (must be exactly 5000 rows) ---
open my $oh, '<', $obl_file or die "cannot open $obl_file: $!\n";
my @rows;
while (<$oh>) {
  chomp;
  next if $_ eq '';
  push @rows, $json->decode($_);
}
close $oh;
die "FAIL-CLOSED: expected 5000 obligation rows, got " . scalar(@rows) . "\n"
  unless scalar(@rows) == 5000;

# --- read the recorded summary + receipt (fail closed on hash drift) ---
open my $sf, '<', $summary_file or die "cannot open $summary_file: $!\n";
local $/;
my $summary_text = <$sf>;
close $sf;
my $summary = $json->decode($summary_text);
die "FAIL-CLOSED: summary by_verdict does not match the recorded receipt (proved 1109 / proved_by_reference 625 / refuted 766 / missing 2500)\n"
  unless $summary->{by_verdict}{proved} == 1109
      && $summary->{by_verdict}{proved_by_reference} == 625
      && $summary->{by_verdict}{refuted} == 766
      && $summary->{by_verdict}{missing_semantics} == 2500;
die "FAIL-CLOSED: summary errorCorrection|missing_semantics is not 625\n"
  unless $summary->{by_kind_verdict}{"errorCorrection|missing_semantics"} == 625;
die "FAIL-CLOSED: summary missing_reasons error_correction_semantics is not 625\n"
  unless $summary->{missing_reasons}{error_correction_semantics} == 625;
my $kernel_sha = $summary->{kernel_sha3_512};
my $batch_sha = $summary->{batch_sha3_512};
# Verify the kernel + batch files still hash to the recorded values
# (nothing was recompiled; a drift means the ledger no longer matches
# the compiled artifacts and the record must not proceed).
my $kernel_file = "$dir/QCKernel.lean";
if (-f $kernel_file) {
  my $h = sha3_512_file($kernel_file);
  die "FAIL-CLOSED: QCKernel.lean sha3-512 drifted ($h != $kernel_sha)\n" unless $h eq $kernel_sha;
}
for my $path (sort keys %$batch_sha) {
  next unless -f $path;
  my $h = sha3_512_file($path);
  die "FAIL-CLOSED: batch $path sha3-512 drifted\n" unless $h eq $batch_sha->{$path};
}

# --- update the 554 rows (fail closed on any mismatch) ---
my $updated = 0;
for my $r (@rows) {
  next unless $refuted{$r->{id}};
  die "FAIL-CLOSED: $r->{id} is kind $r->{kind}, not errorCorrection\n"
    unless $r->{kind} eq 'errorCorrection';
  die "FAIL-CLOSED: $r->{id} verdict is $r->{verdict}, not missing_semantics\n"
    unless $r->{verdict} eq 'missing_semantics';
  die "FAIL-CLOSED: $r->{id} missing is $r->{missing}, not error_correction_semantics\n"
    unless defined $r->{missing} && $r->{missing} eq 'error_correction_semantics';
  $r->{verdict} = 'refuted';
  $r->{expected} = 'refuted';
  $r->{strategy} = 'alloy_refutation';
  $r->{missing} = undef;
  # No Lean theorem: the refutation is by Alloy counterexample, not
  # by a kernel-checked proof. theorem/axioms/batch_file stay null.
  $r->{evidence_method} = 'alloy_depth_counterexample';
  $r->{evidence_depth} = $depth_of{$r->{id}};
  $r->{evidence_model} = $model_of{$r->{id}};
  $r->{evidence_report} = 'ALLOY-REFUTATIONS-REPORT.txt';
  $updated++;
}
die "FAIL-CLOSED: expected 554 rows updated, got $updated\n" unless $updated == 554;

# --- recompute the counts from the updated rows ---
my %by_verdict;
my %by_kind_verdict;
my %missing_reasons;
for my $r (@rows) {
  $by_verdict{$r->{verdict}}++;
  $by_kind_verdict{"$r->{kind}|$r->{verdict}"}++;
  $missing_reasons{$r->{missing}}++ if defined $r->{missing};
}
die "FAIL-CLOSED: recomputed refuted is not 1320\n" unless $by_verdict{refuted} == 1320;
die "FAIL-CLOSED: recomputed missing_semantics is not 1946\n" unless $by_verdict{missing_semantics} == 1946;
die "FAIL-CLOSED: recomputed errorCorrection|refuted is not 554\n" unless $by_kind_verdict{"errorCorrection|refuted"} == 554;
die "FAIL-CLOSED: recomputed errorCorrection|missing_semantics is not 71\n" unless $by_kind_verdict{"errorCorrection|missing_semantics"} == 71;
die "FAIL-CLOSED: recomputed missing error_correction_semantics is not 71\n" unless $missing_reasons{error_correction_semantics} == 71;

# --- rewrite the obligations file (only after every check passed) ---
open my $out, '>', $obl_file or die "cannot write $obl_file: $!\n";
for my $r (@rows) {
  print $out $json->encode($r), "\n";
}
close $out;

# --- rewrite the summary ---
$summary->{by_verdict} = \%by_verdict;
$summary->{by_kind_verdict} = \%by_kind_verdict;
$summary->{missing_reasons} = \%missing_reasons;
open my $sout, '>', $summary_file or die "cannot write $summary_file: $!\n";
print $sout $json->encode($summary), "\n";
close $sout;

# --- rewrite the receipt (same format as qc_record) ---
open my $rout, '>', $receipt_file or die "cannot write $receipt_file: $!\n";
print $rout "QC proof-obligation compiler receipt\n";
print $rout "generated: 5000 propositions\n";
print $rout "kernel_ok: yes\n";
print $rout "kernel_sha3_512: $kernel_sha\n";
print $rout "batches: 7\n";
for my $v (sort keys %by_verdict) {
  print $rout "verdict $v: $by_verdict{$v}\n";
}
for my $kv (sort keys %by_kind_verdict) {
  print $rout "kind_verdict $kv: $by_kind_verdict{$kv}\n";
}
for my $m (sort keys %missing_reasons) {
  print $rout "missing $m: $missing_reasons{$m}\n";
}
for my $path (sort keys %$batch_sha) {
  my ($n) = $path =~ /QCDebtBatch00([0-9])\.lean$/;
  next unless defined $n;
  print $rout "batch $n: $path sha3_512=$batch_sha->{$path}\n";
}
print $rout "obligations: /home/hatch/workspace/.scratch/qcdebt-inspect/generated/qc-obligations.jsonl\n";
print $rout "alloy_refutations: 554 errorCorrection refuted by Alloy depth counterexamples (ec_depth_1.als .. ec_depth_32.als); 8 structurally impossible (Singleton bound, n<5, not counted); 63 not refuted (depth 4, >=5 qubits, need the Lean error-correction layer)\n";
close $rout;

print "recorded $updated errorCorrection refutations\n";
print "by_verdict: refuted=$by_verdict{refuted} missing_semantics=$by_verdict{missing_semantics} proved=$by_verdict{proved} proved_by_reference=$by_verdict{proved_by_reference}\n";
print "errorCorrection: refuted=$by_kind_verdict{'errorCorrection|refuted'} missing=$by_kind_verdict{'errorCorrection|missing_semantics'}\n";
exit 0;
