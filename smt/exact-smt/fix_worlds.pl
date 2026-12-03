#!/usr/bin/perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# Twelf %worlds syntax is "%worlds () (family _ _ ...)." -- one line per
# family, with one "_" per argument. A bare "%worlds ()." declares worlds
# for NO family. Moreover, a family's %worlds line must come AFTER the
# %worlds lines of every family its clauses reference (the worldcheck of
# a clause looks up the referenced families' worlds): emit the block in
# topological order by the call graph, callees first (same order as the
# %total block, extended to families without %total).
use strict;
use warnings;
my $file = $ARGV[0] // "exactsmt.elf";
open my $fh, "<", $file or die "cannot open $file: $!";
my @lines = <$fh>;
close $fh;
chomp @lines;

# Argument counts from %mode lines (arg names in order).
my %nargs;
my @fams;
for my $l (@lines) {
  if ($l =~ /^\s*%mode\s+(\S+)\s+(.+)\.\s*$/) {
    my ($fam, $spec) = ($1, $2);
    my @args;
    while ($spec =~ /[+-]\{?([A-Za-z][A-Za-z0-9_']*)\}?/g) { push @args, $1; }
    $nargs{$fam} = scalar(@args);
    push @fams, $fam;
  }
}
print "moded families: ", scalar(@fams), "\n";
my %families = map { $_ => 1 } @fams;

# Reference graph (clauses AND family declarations).
# Twelf's freeze is transitive over subordination: a %worlds line for F
# freezes F and every family reachable from F -- including families named
# only in F's TYPE (e.g. agree-of-dec's type names agree). So a family's
# %worlds must precede the %worlds of every family whose type or clauses
# name it. Clause-only graphs miss the type references and fail.
my %calls;
my @units; my @cur;
for my $l (@lines) {
  if ($l =~ /^\s*%/ || $l =~ /^\s*$/) { push @units, [@cur] if @cur; @cur = (); push @units, [$l]; next; }
  push @cur, $l;
  if ($l =~ /\.\s*$/) { push @units, [@cur]; @cur = (); }
}
push @units, [@cur] if @cur;
for my $u (@units) {
  my $text = join(" ", @$u); $text =~ s/\s+/ /g; $text =~ s/^\s+//; $text =~ s/\s+$//;
  next unless $text =~ /^([A-Za-z][A-Za-z0-9_'-]*)\s*:\s*(.+)\.\s*$/;
  my ($name, $ty) = ($1, $2);
  next if $text =~ /=/ && $text !~ /->/;
  if ($ty =~ /->\s*type\s*$/) {
    # Family declaration: the declared family depends on every family
    # named in its type.
    next unless $families{$name};
    while ($ty =~ /([A-Za-z][A-Za-z0-9_'-]*)\b/g) {
      my $w = $1;
      $calls{$name}{$w} = 1 if $families{$w} && $w ne $name;
    }
    next;
  }
  my @segs = split(/\s*->\s*/, $ty);
  my $head = $segs[-1];
  next unless $head =~ /^([A-Za-z][A-Za-z0-9_'-]*)\b/;
  my $hfam = $1;
  next unless $families{$hfam};
  for my $s (@segs) {
    while ($s =~ /([A-Za-z][A-Za-z0-9_'-]*)\b/g) {
      my $w = $1;
      $calls{$hfam}{$w} = 1 if $families{$w} && $w ne $hfam;
    }
  }
}
# Kahn, stable by file order for ties.
my %indeg;
for my $f (@fams) { $indeg{$f} = 0; }
for my $f (keys %calls) { for my $g (keys %{$calls{$f}}) { $indeg{$f}++; } }
my @order;
my %done;
my @avail = grep { $indeg{$_} == 0 } @fams;
while (@avail) {
  my $f = shift @avail;
  next if $done{$f}++;
  push @order, $f;
  for my $g (@fams) {
    next unless $calls{$g} && $calls{$g}{$f};
    $indeg{$g}--;
    push @avail, $g if $indeg{$g} == 0 && !$done{$g};
  }
}
my @cyclic = grep { !$done{$_} } @fams;
if (@cyclic) {
  print "CYCLE: ", join(", ", @cyclic), "\n";
  push @order, @cyclic;
}
print "topological order: ", scalar(@order), " families\n";

my @worlds;
for my $fam (@order) {
  my $n = $nargs{$fam};
  push @worlds, "%worlds () ($fam" . (" _" x $n) . ").";
}
my @out;
my $inserted = 0;
for my $l (@lines) {
  next if $l =~ /^\s*%worlds\s/;  # drop all existing %worlds lines (regenerate)
  if (!$inserted && $l =~ /^\s*%total\s+\S+\s+\(/) {
    push @out, "% ---------- worlds (one line per family; empty world; callees first) ----------";
    push @out, @worlds;
    push @out, "";
    $inserted = 1;
  }
  push @out, $l;
}
if (!$inserted) { print "WARN: no %total block found\n"; push @out, @worlds; }
open my $out_fh, ">", $file or die "cannot write $file: $!";
print $out_fh join("\n", @out), "\n";
close $out_fh;
print "wrote $file: ", scalar(@out), " lines\n";
