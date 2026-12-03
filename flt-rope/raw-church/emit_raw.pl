#!/usr/bin/env perl
# SPDX-License-Identifier: AGPL-3.0-only
use strict;
use warnings;
use FindBin qw($Bin);
open my $f,'<',"$Bin/flt_church_agc_rope.lc" or die $!;
my @defs;
while (<$f>) {
  s/\#.*//; next unless /\S/;
  /\A\s*([A-Z][A-Z_0-9]*)\s*=\s*(.*?)\s*;\s*\z/ or die "invalid definition: $_";
  push @defs,[$1,$2];
}
my $t='PIPE';
for my $d (reverse @defs) { $t='(\\'.$d->[0].'. '.$t.') ('.$d->[1].')'; }
print "$t\n";
