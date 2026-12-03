#!/usr/bin/perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# Reverse the premise list of every multi-premise clause in exactsmt.elf.
# Twelf 1.7.1's mode checker checks a clause's premises in REVERSE textual
# order (last premise first): verified by three mini experiments
# (rev-bits-cons, chain2, tutorial-shaped ev-app all fail in natural
# dataflow order and pass reversed). The file was written in natural
# dataflow order (producer before consumer), so each clause's premises
# are reversed; the head (last segment) stays last. Family declarations
# (type ends in "-> type."), definitions (=), %directives, %query and
# comments are left untouched.
use strict;
use warnings;
my $file = $ARGV[0] // "exactsmt.elf";
open my $fh, "<", $file or die "cannot open $file: $!";
my @lines = <$fh>;
close $fh;
chomp @lines;

# Split into units: accumulate lines until one ends with '.' (declaration
# terminator). Comment-only lines (% ...) are their own units.
my @units;
my @cur;
for my $l (@lines) {
  if ($l =~ /^\s*%/ || $l =~ /^\s*$/) {
    if (@cur) { push @units, [@cur]; @cur = (); }
    push @units, [$l];
    next;
  }
  push @cur, $l;
  if ($l =~ /\.\s*$/) { push @units, [@cur]; @cur = (); }
}
push @units, [@cur] if @cur;

my $reversed = 0;
my $clauses = 0;
my @out;
for my $u (@units) {
  my $text = join(" ", @$u);
  $text =~ s/\s+/ /g;
  $text =~ s/^\s+//; $text =~ s/\s+$//;
  # Clause: "name : type." where type does not end in "-> type."
  # and contains at least one top-level " -> ".
  if ($text =~ /^([A-Za-z][A-Za-z0-9_'-]*)\s*:\s*(.+)\.\s*$/ && $text !~ /->\s*type\.\s*$/) {
    my ($name, $ty) = ($1, $2);
    # Leading implicit binders ({X:name} ...) stay at the front: they scope
    # over the whole clause and must not move with a premise.
    my $binders = "";
    if ($ty =~ s/^((?:\{[^}]*\}\s*)+)//) { $binders = $1; $binders =~ s/\s+$//; }
    # Only clauses (type is a chain of premises ending in a head).
    # Split on " -> " (no "->" occurs inside argument positions in this file).
    my @segs = split(/\s*->\s*/, $ty);
    # DISCRIMINATOR (fixes the first run's corruption): a clause is a chain
    # of relation APPLICATIONS, so every segment contains a space
    # ("len Bs N", "rev-bits (bcons B Bs) Out"). A constructor type
    # ("bcons : bit -> bits -> bits") is a chain of BARE type names and
    # must never be touched. Require every segment to contain a space.
    my $all_apps = 1;
    for my $s (@segs) { $all_apps = 0 unless $s =~ /\s/; }
    if (@segs >= 3 && $all_apps) {  # at least 2 premises + head
      $clauses++;
      my $head = pop @segs;
      # Warn if a non-first segment carries a binder (would break scoping).
      for my $s (@segs) {
        print STDERR "WARN binder in non-first segment of $name: $s\n" if $s =~ /\{/;
      }
      @segs = reverse @segs;
      $text = "$name : " . ($binders ? "$binders " : "") . join(" -> ", @segs, $head) . ".";
      $reversed++;
    }
  }
  push @out, $text;
}
print "multi-premise clauses reversed: $reversed (of $clauses with >=2 premises)\n";
open my $out_fh, ">", $file or die "cannot write $file: $!";
print $out_fh join("\n", @out), "\n";
close $out_fh;
print "wrote $file: ", scalar(@out), " lines\n";
