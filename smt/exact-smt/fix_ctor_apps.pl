#!/usr/bin/perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# After premise reversal, every multi-premise constructor C takes its
# arguments in reversed order. Term-level applications (C a1 ... ak)
# in clause heads must be reversed to match. Relation applications
# (premises, %total, %query goals) are NOT touched: a relation's
# argument order is fixed by its type declaration.
# Only constructors whose declaration is a chain of applications
# (every "->" segment contains a space) with >=2 premises are reversed.
use strict;
use warnings;
my $file = $ARGV[0] // "exactsmt.elf";
open my $fh, "<", $file or die "cannot open $file: $!";
my @lines = <$fh>;
close $fh;
chomp @lines;

# Find reversed constructors: clause declarations with >=2 premises.
my %prem_count;
for my $l (@lines) {
  next if $l =~ /^\s*%/;
  if ($l =~ /^([A-Za-z][A-Za-z0-9_'-]*)\s*:\s*(.+)\.\s*$/) {
    my ($name, $ty) = ($1, $2);
    next if $ty =~ /->\s*type\s*$/;
    my $binders = "";
    $ty =~ s/^((?:\{[^}]*\}\s*)+)// and $binders = $1;
    my @segs = split(/\s*->\s*/, $ty);
    my $all_apps = 1;
    for my $s (@segs) { $all_apps = 0 unless $s =~ /\s/; }
    if (@segs >= 3 && $all_apps) { $prem_count{$name} = @segs - 1; }
  }
}
print "reversed constructors: ", scalar(keys %prem_count), "\n";

# Split a paren-group's inside text on TOP-LEVEL spaces.
sub split_top {
  my ($s) = @_;
  my @parts; my $depth = 0; my $cur = "";
  for my $ch (split //, $s) {
    if ($ch eq "(") { $depth++; $cur .= $ch; }
    elsif ($ch eq ")") { $depth--; $cur .= $ch; }
    elsif ($ch eq " " && $depth == 0) { push @parts, $cur if $cur ne ""; $cur = ""; }
    else { $cur .= $ch; }
  }
  push @parts, $cur if $cur ne "";
  return @parts;
}

my $changed = 0;
for my $i (0 .. $#lines) {
  my $l = $lines[$i];
  next if $l =~ /^\s*%/;   # comments and directives
  # Find (NAME args...) groups; reverse args when NAME is a reversed
  # constructor and the arg count matches its premise count.
  my $out = "";
  my $pos = 0;
  while ($l =~ /\(([A-Za-z][A-Za-z0-9_'-]*)\s+([^()]*)\)/g) {
    my ($name, $args) = ($1, $2);
    my $start = $-[0]; my $end = $+[0];
    if (exists $prem_count{$name}) {
      my @a = split_top($args);
      if (@a == $prem_count{$name}) {
        my $new = "(" . $name . " " . join(" ", reverse @a) . ")";
        $out .= substr($l, $pos, $start - $pos) . $new;
        $pos = $end;
        $changed++;
        print "line ", $i+1, ": ($name ", join(" ", @a), ") -> ($name ", join(" ", reverse @a), ")\n";
        next;
      }
    }
    $out .= substr($l, $pos, $end - $pos);
    $pos = $end;
  }
  $out .= substr($l, $pos);
  $lines[$i] = $out;
}
print "applications reversed: $changed\n";
open my $out_fh, ">", $file or die "cannot write $file: $!";
print $out_fh join("\n", @lines), "\n";
close $out_fh;
print "wrote $file\n";
