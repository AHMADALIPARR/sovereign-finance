#!/usr/bin/perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# Strict caller analysis: for each clause, list the families called as
# EXPLICIT premises (arrow segments, not {binders}, not the head).
# A family needs %total iff it is called as an explicit premise by a
# %total family (or by a family that itself needs %total).
use strict;
use warnings;
open my $f, "<", "exactsmt.elf" or die;
my @lines = <$f>;
# %total families
my %total;
for my $l (@lines) {
  if ($l =~ /^\s*%total\s+\S+\s+\((\S+)\s+/) { $total{$1} = 1; }
}
# clause units
my @units; my @cur;
for my $l (@lines) {
  if ($l =~ /^\s*%/ || $l =~ /^\s*$/) { push @units, [@cur] if @cur; @cur = (); next; }
  push @cur, $l;
  if ($l =~ /\.\s*$/) { push @units, [@cur]; @cur = (); }
}
push @units, [@cur] if @cur;
my %calls;  # caller family -> { callee -> 1 }
for my $u (@units) {
  my $text = join(" ", @$u); $text =~ s/\s+/ /g; $text =~ s/^\s+//; $text =~ s/\s+$//;
  next unless $text =~ /^([A-Za-z][A-Za-z0-9_'-]*)\s*:\s*(.+)\.\s*$/;
  my ($name, $ty) = ($1, $2);
  next if $ty =~ /->\s*type\s*$/;
  next if $text =~ /=/ && $text !~ /->/;
  my @segs = split(/\s*->\s*/, $ty);
  my $head = $segs[-1];
  next unless $head =~ /^([A-Za-z][A-Za-z0-9_'-]*)\b/;
  my $hfam = $1;
  for my $i (0..$#segs-1) {
    my $s = $segs[$i];
    next if $s =~ /^\s*\{/;  # binder, not a premise
    if ($s =~ /^\s*([A-Za-z][A-Za-z0-9_'-]*)\b/) {
      my $callee = $1;
      $calls{$hfam}{$callee} = 1 if $callee ne $hfam;
    }
  }
}
# For each family F, list %total callers.
my %callers;
for my $caller (keys %calls) {
  for my $callee (keys %{$calls{$caller}}) {
    push @{$callers{$callee}}, $caller;
  }
}
for my $fam (sort keys %callers) {
  my @tot = grep { $total{$_} } @{$callers{$fam}};
  my @nontot = grep { !$total{$_} } @{$callers{$fam}};
  print "$fam: total-callers=[" . join(",", @tot) . "] other-callers=[" . join(",", @nontot) . "]\n";
}
print "\n--- %total families and their explicit-premise callees ---\n";
for my $fam (sort keys %total) {
  print "$fam -> " . join(",", sort keys %{$calls{$fam}}) . "\n";
}
