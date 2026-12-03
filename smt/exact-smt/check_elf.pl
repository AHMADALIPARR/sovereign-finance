#!/usr/bin/perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# Mechanical cross-check of exactsmt.elf (NOT a Twelf substitute):
# declaration-before-use order, mode/total coverage of relation families.
use strict;
use warnings;
my $file = $ARGV[0] // "exactsmt.elf";
open my $fh, "<", $file or die "cannot open $file: $!";
my @lines = <$fh>;
close $fh;
my (%decl, %mode, %total, %isrel);
for my $i (0 .. $#lines) {
  my $l = $lines[$i];
  if ($l =~ /^%mode\s+(\S+)\s+(.*)$/) { $mode{$1} = $2; next; }
  if ($l =~ /^%total\s+\S+\s+\((\S+)/) { $total{$1} = $i + 1; next; }
  next if $l =~ /^\s*%/;
  if ($l =~ /^([A-Za-z][A-Za-z0-9_'-]*)\s*:\s*(.+)$/) {
    my ($name, $ty) = ($1, $2);
    $decl{$name} = $i + 1;
    $isrel{$name} = 1 if $ty =~ /->\s*type\s*\.\s*$/;
  }
}
# second pass: uses before declaration
my @fwd;
for my $i (0 .. $#lines) {
  my $l = $lines[$i];
  next if $l =~ /^\s*%/ && $l !~ /^%(mode|total|query|worlds)/;
  my $t = $l;
  $t =~ s/%.*$//;
  my %bound;
  while ($t =~ /\[([A-Za-z][A-Za-z0-9_'-]*)\]/g) { $bound{$1} = 1; }
  while ($t =~ /\{([A-Za-z][A-Za-z0-9_'-]*)\s*:/g) { $bound{$1} = 1; }
  # the constant being declared on this line does not count as a use
  my $selfdecl = ($t =~ /^([A-Za-z][A-Za-z0-9_'-]*)\s*:/) ? $1 : "";
  while ($t =~ /([A-Za-z][A-Za-z0-9_'-]*)/g) {
    my $w = $1;
    next if $w eq "type" or $w eq $selfdecl or $bound{$w};
    next if $w =~ /^(true|false|z|s)$/;
    next unless $w =~ /^[a-z]/;
    if (!exists $decl{$w}) {
      push @fwd, ($i + 1) . ":$w(unresolved)";
    } elsif ($decl{$w} > $i + 1) {
      push @fwd, ($i + 1) . ":$w(forward, declared at $decl{$w})";
    }
  }
}
my %seen;
@fwd = grep { !$seen{$_}++ } @fwd;
print "declared constants: ", scalar(keys %decl), "\n";
print "relation families: ", scalar(grep { $isrel{$_} } keys %decl), "\n";
print "mode directives: ", scalar(keys %mode),
      " total directives: ", scalar(keys %total), "\n";
print "use-before-declare / unresolved: ", (@fwd ? join(", ", @fwd) : "NONE"), "\n";
my @rel = sort grep { $isrel{$_} } keys %decl;
my @nomode = grep { !exists $mode{$_} } @rel;
print "relations w/o mode: ", (@nomode ? join(", ", @nomode) : "NONE"), "\n";
my @pure = grep { exists $mode{$_} && $mode{$_} !~ /-/ } @rel;
print "pure predicates (total N/A): ", join(", ", @pure), "\n";
my @nototal = grep { exists $mode{$_} && $mode{$_} =~ /-/ && !exists $total{$_} } @rel;
print "functional relations w/o total: ", (@nototal ? join(", ", @nototal) : "NONE"), "\n";
print "mode of undeclared: ", join(",", grep { !exists $decl{$_} } keys %mode), "\n";
print "total of undeclared: ", join(",", grep { !exists $decl{$_} } keys %total), "\n";
print "lines: ", scalar(@lines), "\n";
