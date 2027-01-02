#!/usr/bin/env perl
use strict;
use warnings;
use JSON::PP;

my $SBOM = shift @ARGV || 'sbom.cdx.json';
my $OUT  = shift @ARGV || 'README.md';

open my $fh, '<:raw', $SBOM or die "ERROR: cannot open $SBOM: $!\n";
local $/;
my $sbom = decode_json(<$fh>);
close $fh;

my $meta    = $sbom->{metadata}  || {};
my $comp    = $meta->{component} || {};
my $repo    = $comp->{name}      || 'sovereign-finance';
my $version = $comp->{version}   || 'UNKNOWN';
my $ts      = $meta->{timestamp} || 'UNKNOWN';
my $items   = $sbom->{components} || [];

sub prop_val {
    my ($c, $key) = @_;
    for my $p (@{ $c->{properties} || [] }) {
        return $p->{value} if defined $p->{name} && $p->{name} eq $key;
    }
    return '';
}

sub sha256_val {
    my ($c) = @_;
    for my $h (@{ $c->{hashes} || [] }) {
        return $h->{content} if defined $h->{alg} && $h->{alg} eq 'SHA-256';
    }
    return '';
}

# Fixed display order and section headers for bank-statement layout
my @ORDER = qw(ledgers snapkitty math compiler gates hkdsl docs root);
my %TITLE = (
    ledgers   => 'Ledgers',
    snapkitty => 'SnapKitty Production Finance',
    math      => 'Custom Math & Calculi',
    compiler  => 'Compiler & amt_cc',
    gates     => 'L0 Gates & Verification',
    hkdsl     => 'HKDSL & Schemas',
    docs      => 'Release Documentation',
    root      => 'Repository Root',
);

# Group artifacts by domain
my (%group, %count, %bytes);
my $total_bytes = 0;

for my $c (@$items) {
    my $d = prop_val($c, 'domain') || 'root';
    my $b = prop_val($c, 'bytes')  || 0;
    push @{ $group{$d} }, $c;
    $count{$d}++;
    $bytes{$d} += $b;
    $total_bytes += $b;
}

# Include any unexpected domains deterministically at the end
my %seen = map { $_ => 1 } @ORDER;
for my $d (sort keys %group) {
    push @ORDER, $d unless $seen{$d};
}

my @out;
push @out, "# $repo\n\n";
push @out, "| Field | Value |\n";
push @out, "|---|---|\n";
push @out, "| **Commit / Version** | `$version` |\n";
push @out, "| **Snapshot (UTC)** | `$ts` |\n";
push @out, "| **SBOM Source** | `$SBOM` |\n";
push @out, "| **Total Artifacts** | " . scalar(@$items) . " |\n";
push @out, "| **Total Bytes** | $total_bytes |\n\n";

push @out, "## Account Summary\n\n";
push @out, "| Section | Domain | Artifacts | Bytes |\n";
push @out, "|---|---|---:|---:|\n";
for my $d (@ORDER) {
    next unless $count{$d};
    my $title = $TITLE{$d} || ucfirst($d);
    push @out, sprintf("| %s | `%s` | %d | %d |\n",
        $title, $d, $count{$d}, $bytes{$d});
}

# Render a separate bank-statement ledger table per populated domain
for my $d (@ORDER) {
    next unless $group{$d} && @{ $group{$d} };

    my $title = $TITLE{$d} || ucfirst($d);
    my $tag   = uc($d);
    $tag =~ s/[^A-Z0-9]//g;

    my @rows = sort {
        prop_val($a, 'path') cmp prop_val($b, 'path')
    } @{ $group{$d} };

    push @out, "\n## $title\n\n";
    push @out, "| ID | Path | Bytes | SHA-256 |\n";
    push @out, "|---|---|---:|---|\n";

    my $idx = 1;
    for my $c (@rows) {
        my $p    = prop_val($c, 'path')  || $c->{name} || '';
        my $b    = prop_val($c, 'bytes') || 0;
        my $hash = sha256_val($c);
        my $id   = sprintf("SF-%s-%04d", $tag, $idx++);

        push @out, sprintf("| `%s` | `%s` | %d | `%s` |\n",
            $id, $p, $b, $hash);
    }

    push @out, sprintf("\n> Subtotal: %d artifacts, %d bytes.\n",
        $count{$d}, $bytes{$d});
}

open my $w, '>:utf8', $OUT or die "ERROR: cannot write $OUT: $!\n";
print {$w} @out;
close $w;

printf "OK: %s written (%d artifacts across %d sections, %d bytes)\n",
    $OUT, scalar(@$items), scalar(grep { $count{$_} } @ORDER), $total_bytes;
