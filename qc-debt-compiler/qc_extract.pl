#!/usr/bin/env perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# qc_extract.pl -- extract every `by decide` theorem from the generated Lean
# files, match each one's gate constructors against the QCGates/QCKernel
# lemma catalog with Boyer-Moore-Horspool, and map every QC-DEBT identifier
# to its generalized theorem, instantiation, or formal refutation.
#
# Matching is correspondence only, never discharge: a match names the
# generalized lemma whose gate vocabulary covers the decide theorem; discharge
# is a kernel-checked proof of P or of ¬P, recorded separately in
# qc-obligations.jsonl. Decide theorems that ARE the base cases (the QCMatrix
# gate identities and the QCGates basis actions) are preserved as
# "base_case", not replaced.
#
# The per-id join uses the obligations file's `theorem` field (the authority):
# a batch theorem qcdt_NNNNNN discharges the ids whose obligations row names
# it (shared circuits mean one theorem can discharge several ids). The
# qcdt number is NOT the QC-DEBT id number.
#
# Usage: perl qc_extract.pl [--gen-dir DIR] [--out FILE]
#   --gen-dir: directory holding the generated *.lean + qc-obligations.jsonl
#              (default: <script-dir>/generated)
#   --out:     catalog JSONL (default: <gen-dir>/qc-decide-catalog.jsonl)
# Exit 0 with a summary on stdout; exit 1 on any I/O error (fail-closed).
use strict;
use warnings;
use FindBin qw($Bin);
use JSON::PP ();

my $gen_dir = "$Bin/generated";
my $out     = undef;
while (my $a = shift @ARGV) {
    if ($a eq '--gen-dir') { $gen_dir = shift @ARGV // die "--gen-dir needs a value\n"; }
    elsif ($a eq '--out')  { $out = shift @ARGV // die "--out needs a value\n"; }
    else { die "unknown argument: $a\n"; }
}
$out //= "$gen_dir/qc-decide-catalog.jsonl";
die "gen dir not found: $gen_dir\n" unless -d $gen_dir;

# --- Boyer-Moore-Horspool (verbatim algorithm shape, as in qc_match.pl) ---
sub bmh_search {
    my ($text, $pat) = @_;
    my $n = length $text; my $m = length $pat;
    return -1 if $m == 0 || $m > $n;
    my %skip;
    for (my $i = 0; $i < $m - 1; $i++) { $skip{substr($pat, $i, 1)} = $m - 1 - $i; }
    my $i = 0;
    while ($i <= $n - $m) {
        my $j = $m - 1;
        $j-- while $j >= 0 && substr($text, $i + $j, 1) eq substr($pat, $j, 1);
        return $i if $j < 0;
        my $c = substr($text, $i + $m - 1, 1);
        $i += $skip{$c} // $m;
    }
    return -1;
}
sub bmh_contains { bmh_search($_[0], $_[1]) >= 0 }

# --- Gate vocabulary: every constructor / matrix name the catalog knows. ---
my @GATES = qw(
  QGate.X QGate.Y QGate.Z QGate.H QGate.S QGate.T QGate.Sdg QGate.Tdg
  QGate.RX QGate.RY QGate.RZ QGate.CNOT QGate.CH
  matX matY matZ matH matS matSdg matT matTdg matCNOT matCH matCZ matSWAP
  matCCNOT ctrlMat ctrlCtrlMat decompAct decompMat
  gateMatrix
  depth width gatesOf size decompose qubits dedup QCircuit QGate
);

# --- Stage 1: scan generated/*.lean for every theorem, with proof kind. ---
my @decide;
my @reuse;
my %all;     # theorem name -> record
opendir(my $dh, $gen_dir) or die "cannot open $gen_dir: $!\n";
my @files = sort grep { /\.lean$/ } readdir $dh; closedir $dh;
for my $f (@files) {
    my $path = "$gen_dir/$f";
    open(my $fh, '<', $path) or die "cannot read $path: $!\n";
    my @lines = <$fh>; close $fh;
    my $i = 0;
    while ($i < @lines) {
        my $line = $lines[$i];
        if ($line =~ /^\s*theorem\s+(\S+)/) {
            my $name = $1; my $start = $i + 1; my $stmt = $line;
            while ($stmt !~ /:=/ && $i + 1 < @lines) { $i++; $stmt .= $lines[$i]; }
            { my ($post) = $stmt =~ /:=\s*(.*)$/s; $post //= '';
              while ($post !~ /\S/ && $i + 1 < @lines) { $i++; $stmt .= $lines[$i];
                  ($post) = $stmt =~ /:=\s*(.*)$/s; $post //= ''; } }
            my $full = join('', @lines[$start - 1 .. $i]);
            my ($proof) = $full =~ /:=\s*(.*)/s; $proof //= '';
            $proof =~ s/\s+/ /g; $proof =~ s/^\s+|\s+$//g;
            $stmt =~ s/^\s*theorem\s+\S+//; $stmt =~ s/\s*:=.*$//s;
            $stmt =~ s/^\s*:\s*//;
            my $lhs = $stmt; $lhs =~ s/\s+/ /g; $lhs =~ s/^\s+|\s+$//g;
            my $kind;
            if ($proof =~ /^by\s+decide\b/) { $kind = 'decide'; }
            elsif ($proof =~ /^(\S+)\s*$/) { $kind = 'reference'; }
            elsif ($proof =~ /^by\s+(\S+)/) { $kind = "tactic:$1"; }
            elsif ($proof ne '') { $kind = 'term'; }
            else { $kind = 'unknown'; }
            my $rec = { theorem => $name, file => $f, line => $start,
                        statement => $lhs, proof => $proof, proof_kind => $kind };
            $all{$name} = $rec;
            push @decide, $rec if $kind eq 'decide';
            push @reuse, $rec if $kind eq 'reference';
        }
        $i++;
    }
}

# --- Stage 2: the generalization catalog: QCGates + QCKernel theorems. ---
my %catalog;   # name -> { gates => [...], file, line }
for my $cf ('QCGates.lean', 'QCKernel.lean') {
    my $qc_path = "$gen_dir/$cf";
    next unless -f $qc_path;
    open(my $fh, '<', $qc_path) or die "cannot read $qc_path: $!\n";
    my @lines = <$fh>; close $fh;
    my $i = 0;
    while ($i < @lines) {
        my $line = $lines[$i];
        if ($line =~ /^\s*theorem\s+(\S+)/) {
            my $name = $1; my $start = $i + 1; my $stmt = $line;
            while ($stmt !~ /:=/ && $i + 1 < @lines) { $i++; $stmt .= $lines[$i]; }
            $stmt =~ s/^\s*theorem\s+\S+//; $stmt =~ s/\s*:=.*$//s;
            my @gates = grep { bmh_contains($stmt, $_) } @GATES;
            $catalog{$name} = { gates => \@gates, file => $cf, line => $start };
        }
        $i++;
    }
}

# --- Stage 3: generalize each decide theorem (BMH vocabulary coverage). ---
sub generalize {
    my ($rec) = @_;
    return 'base_case' if $rec->{file} eq 'QCMatrix.lean'
        || $rec->{file} eq 'QCGates.lean' || $rec->{file} eq 'QCKernel.lean';
    my @gates = grep { bmh_contains($rec->{statement}, $_) } @GATES;
    return undef unless @gates;
    my ($best, $best_n) = (undef, 0);
    for my $c (sort keys %catalog) {
        next if $c eq $rec->{theorem};
        my %cg; $cg{$_} = 1 for @{ $catalog{$c}{gates} };
        my $n = grep { $cg{$_} } @gates;
        if ($n > $best_n && $n == @gates) { ($best, $best_n) = ($c, $n); }
    }
    return $best;
}

my @rows;
my %counts = (decide_total => 0, base_case => 0, generalized => 0, unmapped => 0);
my %gen_of;   # theorem name -> generalization (decide theorems only)
for my $d (@decide) {
    $counts{decide_total}++;
    my @gates = grep { bmh_contains($d->{statement}, $_) } @GATES;
    my $gen = generalize($d);
    if (!defined $gen) { $counts{unmapped}++; }
    elsif ($gen eq 'base_case') { $counts{base_case}++; }
    else { $counts{generalized}++; }
    $gen_of{$d->{theorem}} = $gen;
    push @rows, { theorem => $d->{theorem}, file => $d->{file}, line => $d->{line},
                  statement => $d->{statement}, gates => \@gates,
                  generalization => $gen };
}

# --- Stage 4: map every QC-DEBT identifier, joining on the obligations
# file's `theorem` field (the authority). ---
my %idmap;    # id -> obligations row
my $obl = "$gen_dir/qc-obligations.jsonl";
if (-f $obl) {
    open(my $fh, '<', $obl) or die "cannot read $obl: $!\n";
    my $json = JSON::PP->new->utf8(0);
    while (my $l = <$fh>) {
        $l =~ s/\s+$//; next unless length $l;
        my $r = eval { $json->decode($l) };
        next if $@ || !$r || !defined $r->{id};
        $idmap{$r->{id}} = $r;
    }
    close $fh;
}

my $json = JSON::PP->new->utf8(0)->canonical(1);
open(my $out_fh, '>', $out) or die "cannot write $out: $!\n";
for my $r (@rows) { print $out_fh $json->encode($r), "\n"; }
close $out_fh;

my $map_out = "$gen_dir/qc-debt-generalization.jsonl";
open(my $map_fh, '>', $map_out) or die "cannot write $map_out: $!\n";
my ($mapped_ids, $unmapped_ids) = (0, 0);
for my $id (sort keys %idmap) {
    my $o = $idmap{$id};
    my $thm = $o->{theorem};
    my ($gen, $kind);
    if (defined $thm && exists $all{$thm}) {
        $kind = $all{$thm}{proof_kind};
        $gen = $gen_of{$thm} // generalize($all{$thm});
    } else {
        $kind = undef; $gen = undef;
    }
    if (defined $gen) { $mapped_ids++; } else { $unmapped_ids++; }
    print $map_fh $json->encode({
        id => $id, kind => $o->{kind}, verdict => $o->{verdict},
        missing => $o->{missing},
        decide_theorem => $thm,
        theorem_proof_kind => $kind,
        generalization => $gen,
    }), "\n";
}
close $map_fh;

print "qc_extract: decide_total=$counts{decide_total} base_case=$counts{base_case} ",
      "generalized=$counts{generalized} unmapped=$counts{unmapped}\n";
print "qc_extract: theorems_total=" . scalar(keys %all) . " reuse_by_reference=" . scalar(@reuse) . "\n";
print "qc_extract: qc_debt_ids=" . scalar(keys %idmap) . " mapped=$mapped_ids unmapped=$unmapped_ids\n";
print "qc_extract: catalog=$out map=$map_out\n";
