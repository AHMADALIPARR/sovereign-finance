#!/usr/bin/perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# Move every %mode line to immediately after its family's type declaration.
# Twelf elaborates clauses in order and needs a relation's %mode before the
# first clause that mentions it; grouping all %modes at the end fails.
# %total lines are NOT moved (totality needs the clauses to exist).
use strict;
use warnings;
my $file = $ARGV[0] // "exactsmt.elf";
open my $fh, "<", $file or die "cannot open $file: $!";
my @lines = <$fh>;
close $fh;
chomp @lines;

# Pass 1: collect %mode lines, keyed by family name.
my %mode_of;
for my $l (@lines) {
  if ($l =~ /^\s*%mode\s+(\S+)\s+.*$/) { $mode_of{$1} = $l; }
}
print "collected ", scalar(keys %mode_of), " %mode lines\n";

# Pass 2: rebuild. Drop %mode lines. After a family declaration ends,
# insert that family's %mode line (if any).
my @out;
my $i = 0;
my %inserted;
while ($i < @lines) {
  my $l = $lines[$i];
  # Drop %mode lines entirely.
  if ($l =~ /^\s*%mode\s+(\S+)/) { $i++; next; }
  # A type declaration starts with "name :" at line start (not %).
  if ($l =~ /^([A-Za-z][A-Za-z0-9_'-]*)\s*:/ && exists $mode_of{$1} && !$inserted{$1}) {
    my $fam = $1;
    # Emit lines until the declaration ends (first line ending in '.').
    while ($i < @lines) {
      push @out, $lines[$i];
      my $done = ($lines[$i] =~ /\.\s*$/);
      $i++;
      if ($done) {
        push @out, $mode_of{$fam};
        $inserted{$fam} = 1;
        last;
      }
    }
    next;
  }
  push @out, $l;
  $i++;
}
my @missing = grep { !$inserted{$_} } keys %mode_of;
print "inserted: ", scalar(keys %inserted), "\n";
print "MISSING (mode not placed): ", join(", ", @missing), "\n" if @missing;
open my $out_fh, ">", $file or die "cannot write $file: $!";
print $out_fh join("\n", @out), "\n";
close $out_fh;
print "wrote $file: ", scalar(@out), " lines\n";
