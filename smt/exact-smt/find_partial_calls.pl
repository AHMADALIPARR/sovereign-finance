#!/usr/bin/perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# Find clauses whose premises CALL a partial predicate (a relation with no
# %total). Those calls force "no order assigned" errors, and the partial
# predicates themselves cannot take %total (coverage fails on diagonal cases).
use strict;
use warnings;
open my $f, "<", "exactsmt.elf" or die;
my @lines = <$f>;
my @partial = qw(neq neq-pair neqnat eqnat mem-v notmem-v wf cwf agree agree-all wcons eqbits sat-sem);
my %is_partial = map { $_ => 1 } @partial;
for my $i (0..$#lines) {
  my $l = $lines[$i];
  chomp $l;
  next if $l =~ /^\s*%/;
  next unless $l =~ /^([A-Za-z][A-Za-z0-9_'-]*)\s*:\s*(.+)\.\s*$/;
  my ($name, $ty) = ($1, $2);
  next if $ty =~ /->\s*type\s*$/;
  my @segs = split(/\s*->\s*/, $ty);
  for my $s (@segs) {
    next if $s =~ /^\s*\{/;
    if ($s =~ /^([A-Za-z][A-Za-z0-9_'-]*)\b/) {
      my $h = $1;
      if ($is_partial{$h}) {
        print(($i+1) . ": $name calls partial $h  [$s]\n");
      }
    }
  }
}
