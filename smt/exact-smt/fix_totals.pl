#!/usr/bin/perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# Fix %total directives in exactsmt.elf:
# (1) syntax: %total <order> (<fam> <args>). -- the order is a VARIABLE
#     (the decreasing argument), not the family name.
# (2) order: %total for a family must come AFTER %total for every family
#     its clauses call (Twelf: "no order assigned for <callee>").
#     Topologically sort by the call graph; insert the sorted block just
#     before the %query section (after all clauses).
use strict;
use warnings;
my $file = $ARGV[0] // "exactsmt.elf";
open my $fh, "<", $file or die "cannot open $file: $!";
my @lines = <$fh>;
close $fh;
chomp @lines;

# Decreasing argument overrides (default: first argument of the family).
my %dec = (
  "drop-n" => "N", "firstn" => "N", "le-dec" => "N", "minus" => "N",
  "drop-flist" => "N", "firstn-flist" => "N", "all-bits" => "N",
  "zeros" => "N", "repeat-f" => "N", "bit-atoms" => "N",
  "mul-lsb" => "B", "cross-one" => "Envs", "cross-envs" => "Bss",
  "th-solve-invalid" => "D", "eqname-dec-refl" => "D",
  "agree-of-dec" => "D", "dec-of-agree" => "A",
  "agree-all-of-dec" => "D", "dec-of-agree-all" => "A",
  "wcons-of-dec" => "D", "dec-of-wcons" => "A",
  "agree-all" => "Vs", "mem-v" => "Vs", "notmem-v" => "Vs",
  "sat-sem" => "C",
  "block-from" => "Bs", "find-dec" => "Envs", "agree-all-dec" => "Vs",
  "eq-pair-dec" => "X", "eqbits-dec" => "A", "mem-v-dec" => "Vs",
  "mul-f" => "B",  # recursive call keeps A, shrinks B (and N)
  "feval" => "F",  # recursive calls keep Env, shrink the formula F
  "bveval" => "E",  # recursive calls keep Env, shrink the expression E
);

# Collect existing %total lines: family -> parenthetical args.
my %total_args;
my @total_fams;
for my $l (@lines) {
  if ($l =~ /^\s*%total\s+(\S+)\s+\((\S+)\s+(.*)\)\.\s*$/) {
    my ($fam, $args) = ($2, $3);
    $total_args{$fam} = $args;
    push @total_fams, $fam;
  }
}
print "found ", scalar(@total_fams), " %total lines\n";

# Parse declarations: family name -> first argument name.
my %first_arg;
for my $l (@lines) {
  next if $l =~ /^\s*%/;
  if ($l =~ /^([A-Za-z][A-Za-z0-9_'-]*)\s*:\s*(.+)$/) {
    my ($fam, $ty) = ($1, $2);
    # first argument: from %mode line is easier; here take the type's
    # first token after splitting on "->": handled below via %mode.
    $first_arg{$fam} = $ty;
  }
}
# Argument names from %mode lines (in order).
my %mode_args;
for my $l (@lines) {
  if ($l =~ /^\s*%mode\s+(\S+)\s+(.+)\.\s*$/) {
    my ($fam, $spec) = ($1, $2);
    my @args;
    while ($spec =~ /[+-]\{?([A-Za-z][A-Za-z0-9_']*)\}?/g) { push @args, $1; }
    # Also handle bare +X / -Y forms and {X:name} forms in the spec.
    $mode_args{$fam} = \@args;
  }
}
# th-* statement families have no %mode; take args from their declarations.
for my $fam (keys %total_args) {
  next if exists $mode_args{$fam};
  # find declaration line(s) for $fam and extract {Var:type} binders
  my $decl = "";
  for (my $i = 0; $i < @lines; $i++) {
    if ($lines[$i] =~ /^\Q$fam\E\s*:/) {
      $decl = $lines[$i];
      my $j = $i;
      $decl .= " " . $lines[++$j] while $decl !~ /\.\s*$/ && $j < @lines;
      last;
    }
  }
  my @args;
  while ($decl =~ /\{([A-Za-z][A-Za-z0-9_']*)\s*:/g) { push @args, $1; }
  $mode_args{$fam} = \@args if @args;
}

# Call graph: for each family F (head of a clause), families called in F's clauses.
my %calls;
my %families = map { $_ => 1 } keys %total_args;
# Reconstruct clause units (same unit logic as reverse_premises: lines until '.').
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
  next if $ty =~ /->\s*type\s*$/;   # family declaration, not a clause
  next if $text =~ /=/ && $text !~ /->/;  # definition
  # Head family: last segment's leading identifier.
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
# Topological sort (Kahn, stable by original %total order for ties).
my %indeg;
for my $f (keys %families) { $indeg{$f} = 0; }
for my $f (keys %calls) { for my $g (keys %{$calls{$f}}) { $indeg{$f}++; } }
# indeg here counts dependencies; process families with no dependencies first.
my @order;
my %done;
my @avail = grep { $indeg{$_} == 0 } @total_fams;
while (@avail) {
  my $f = shift @avail;
  next if $done{$f}++;
  push @order, $f;
  for my $g (keys %families) {
    next unless $calls{$g} && $calls{$g}{$f};
    $indeg{$g}--;
    push @avail, $g if $indeg{$g} == 0 && !$done{$g};
  }
}
my @cyclic = grep { !$done{$_} } @total_fams;
if (@cyclic) {
  print "CYCLE (mutual recursion, needs joint order): ", join(", ", @cyclic), "\n";
  push @order, @cyclic;
}
print "topological order: ", scalar(@order), " families\n";

# Build new %total lines.
my @new_totals;
for my $fam (@order) {
  my $args = $total_args{$fam};
  my $dec_arg = $dec{$fam};
  unless (defined $dec_arg) {
    my $a = $mode_args{$fam};
    $dec_arg = ($a && @$a) ? $a->[0] : "?";
  }
  push @new_totals, "%total $dec_arg ($fam $args).";
}

# Remove old %total lines; insert the new block before the %query section.
my @out;
my $inserted = 0;
for my $l (@lines) {
  next if $l =~ /^\s*%total\s+\S+\s+\(/;
  if (!$inserted && $l =~ /^\s*%query\b/) {
    push @out, "% ---------- totality (dependency order: callees first) ----------";
    push @out, @new_totals;
    push @out, "";
    $inserted = 1;
  }
  push @out, $l;
}
if (!$inserted) { push @out, @new_totals; print "WARN: no %query section found; appended at end\n"; }
open my $out_fh, ">", $file or die "cannot write $file: $!";
print $out_fh join("\n", @out), "\n";
close $out_fh;
print "wrote $file: ", scalar(@out), " lines\n";
