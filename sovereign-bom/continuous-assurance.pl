#!/usr/bin/env perl
# continuous-assurance.pl -- incremental assurance between two sovereign-bom
# run manifests for mission SOVEREIGN-BOM (SnapKitty Collective).
#
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 SnapKitty Collective
#
# Usage:
#   perl continuous-assurance.pl --baseline <baseline-manifest> \
#       --current <current-manifest> [--receipts-dir <dir>] [--out <dir>] \
#       [--source-dir <dir> ...]
#   perl continuous-assurance.pl --help
#
# Manifests are the manifest.tsv files written by sovereign-bom.pl
# (relpath, SHA3-512, bytes, tab-separated). Perl 5.38 core only.
# Fully offline. Never modifies the baseline, the current manifest, or any
# receipt; it only reads them and writes BOM-DIFF.json into --out.
#
# What it does:
#   (a) hash-watch: changed / added / removed / unchanged files;
#   (b) dependency impact: for changed files, list dependents, using the
#       baseline SBOM's dependency edges when present (SBOM.cyclonedx.xml
#       next to the baseline manifest); else a simple import scan of the
#       scanned tree when --source-dir is given; if neither is available
#       it records method "none-no-dependency-data" and says so rather
#       than inventing edges;
#   (c) stale proof receipts: a receipt is STALE if any file it covers
#       changed or was removed; otherwise CURRENT. A receipt covering no
#       file known to the baseline manifest is reported UNKNOWN;
#   (d) cryptographic exposure: re-runs the fixed-string crypto sweep on
#       changed files only and reports the per-file term delta against the
#       baseline CBOM (CBOM.cyclonedx.json next to the baseline manifest).
#
# Exit 0 even when changes are found (changes are data, not errors);
# non-zero only on bad arguments or missing inputs.

use strict;
use warnings;
use Getopt::Long qw(GetOptions);
use JSON::PP qw(decode_json encode_json);
use File::Basename qw(basename dirname);
use File::Path qw(make_path);
use File::Spec;

my $VERSION = '1.0.0';

my @DEFAULT_CRYPTO_TERMS = qw(
    RSA ECC ECDSA Ed25519 X25519 AES SHA-256 SHA-512 SHA3 HMAC
    ML-KEM ML-DSA SLH-DSA Kyber Dilithium lattice TLS
);

sub usage {
    print <<'USAGE';
Usage:
  perl continuous-assurance.pl --baseline <baseline-manifest> --current <current-manifest> [--receipts-dir <dir>] [--out <dir>] [--source-dir <dir> ...]
  perl continuous-assurance.pl --help

Compares two sovereign-bom.pl run manifests, reports changed/added/removed
files, dependency impact, stale proof receipts, and cryptographic-exposure
delta, and writes BOM-DIFF.json into --out. Exit 0 even when changes are
found; non-zero only on bad arguments or missing inputs.
USAGE
    return;
}

my ($baseline_path, $current_path, $receipts_dir, $out_dir, $help, @source_dirs);
GetOptions(
    'baseline=s'     => \$baseline_path,
    'current=s'      => \$current_path,
    'receipts-dir=s' => \$receipts_dir,
    'out=s'          => \$out_dir,
    'source-dir=s@'  => \@source_dirs,
    'help'           => \$help,
) or do { print STDERR "ERROR: bad arguments. Run with --help.\n"; exit 2; };

if ($help) { usage(); exit 0; }
if (!$baseline_path) { print STDERR "ERROR: --baseline <baseline-manifest> is required.\n"; exit 2; }
if (!$current_path)  { print STDERR "ERROR: --current <current-manifest> is required.\n"; exit 2; }
if (!-f $baseline_path) { print STDERR "ERROR: baseline manifest not found: $baseline_path\n"; exit 1; }
if (!-f $current_path)  { print STDERR "ERROR: current manifest not found: $current_path\n"; exit 1; }
if (defined $receipts_dir && !-d $receipts_dir) {
    print STDERR "ERROR: receipts dir not found or not a directory: $receipts_dir\n"; exit 1;
}
$out_dir ||= '.';

# ---------------------------------------------------------------- helpers
sub iso_utc_now {
    my @t = gmtime(time);
    return sprintf('%04d-%02d-%02dT%02d:%02d:%02dZ',
        $t[5] + 1900, $t[4] + 1, $t[3], $t[2], $t[1], $t[0]);
}

sub read_manifest {
    my ($path) = @_;
    open(my $fh, '<', $path) or do {
        print STDERR "ERROR: cannot read manifest: $path: $!\n"; exit 1;
    };
    my %m;   # relpath => { hash, bytes }
    my @order;
    while (my $line = <$fh>) {
        chomp $line;
        next if $line =~ /^\s*$/;
        next if $line =~ /^\s*#/;
        my ($rel, $hash, $bytes) = split /\t/, $line;
        if (!defined $rel || !defined $hash || !defined $bytes) {
            print STDERR "ERROR: malformed manifest line in $path: $line\n";
            exit 1;
        }
        $m{$rel} = { hash => $hash, bytes => $bytes + 0 };
        push @order, $rel;
    }
    close $fh;
    return (\%m, \@order);
}

sub slurp_file {
    my ($path) = @_;
    open(my $fh, '<', $path) or return undef;
    local $/;
    my $data = <$fh>;
    close $fh;
    return $data;
}

# Resolve a manifest relpath (e.g. "src/crypto.c") to a real file on disk so
# the crypto sweep can re-read changed files. Tries, in order: each
# --source-dir (with and without the first path segment stripped), the path
# as given relative to the working directory, and the baseline/current
# manifest directories and their parents. Records which rule matched.
sub resolve_changed_file {
    my ($relpath, $baseline_dir, $current_dir) = @_;
    my @candidates;   # [path, method]
    my ($first, $rest) = $relpath =~ m{^([^/]+)/(.*)$} ? ($1, $2) : (undef, $relpath);
    for my $sd (@source_dirs) {
        push @candidates, [ File::Spec->catfile($sd, $rest), 'source-dir-stripped-first-segment' ] if defined $rest;
        push @candidates, [ File::Spec->catfile($sd, $relpath), 'source-dir-as-given' ];
    }
    push @candidates, [ $relpath, 'cwd-relative' ];
    for my $d ($baseline_dir, $current_dir, dirname($baseline_dir), dirname($current_dir)) {
        next if !defined $d || $d eq '' || $d eq '.';
        push @candidates, [ File::Spec->catfile($d, $relpath), 'manifest-dir-relative' ];
        push @candidates, [ File::Spec->catfile($d, $rest), 'manifest-dir-relative-stripped' ] if defined $rest;
    }
    # walk up from the baseline dir up to 3 levels looking for the relpath
    my $up = $baseline_dir;
    for (1 .. 3) {
        $up = dirname($up);
        last if $up eq '.' || $up eq '/' || $up eq '';
        push @candidates, [ File::Spec->catfile($up, $relpath), 'ancestor-search' ];
    }
    for my $c (@candidates) {
        return $c if -f $c->[0];
    }
    return undef;
}

sub crypto_sweep_file {
    my ($path) = @_;
    open(my $fh, '<', $path) or return undef;
    binmode $fh;
    my %terms;   # term => [lines]
    my $lineno = 0;
    while (my $line = <$fh>) {
        $lineno++;
        last if index($line, "\0") != -1 && $lineno > 200;    # binary guard
        next if index($line, "\0") != -1;
        for my $term (@DEFAULT_CRYPTO_TERMS) {
            my $found = 0;
            if ($term eq 'lattice') { $found = 1 if $line =~ /lattice/i; }
            else                    { $found = 1 if index($line, $term) != -1; }
            push @{ $terms{$term} }, $lineno if $found;
        }
    }
    close $fh;
    return \%terms;
}

# ---------------------------------------------------------------- load manifests
my ($baseline, $baseline_order) = read_manifest($baseline_path);
my ($current,  $current_order)  = read_manifest($current_path);

my (@changed, @added, @removed, @unchanged);
for my $rel (sort keys %$baseline) {
    if (!exists $current->{$rel}) {
        push @removed, $rel;
    }
    elsif ($baseline->{$rel}{hash} ne $current->{$rel}{hash}) {
        push @changed, { path => $rel, oldHash => $baseline->{$rel}{hash},
                         newHash => $current->{$rel}{hash},
                         oldBytes => $baseline->{$rel}{bytes},
                         newBytes => $current->{$rel}{bytes} };
    }
    else {
        push @unchanged, $rel;
    }
}
for my $rel (sort keys %$current) {
    push @added, { path => $rel, hash => $current->{$rel}{hash}, bytes => $current->{$rel}{bytes} }
        if !exists $baseline->{$rel};
}
my %changed_set = map { $_->{path} => 1 } @changed;
my %removed_set = map { $_ => 1 } @removed;

# ---------------------------------------------------------------- (b) dependency impact
my $baseline_dir = dirname(File::Spec->rel2abs($baseline_path));
my $current_dir  = dirname(File::Spec->rel2abs($current_path));
my $sbom_path    = File::Spec->catfile($baseline_dir, 'SBOM.cyclonedx.xml');
my $dep_method;
my %dependents;   # changed path => [dependent relpaths]
my %edges;        # component => [dependencies]

if (-f $sbom_path) {
    my $xml = slurp_file($sbom_path);
    if (defined $xml) {
        # <dependency ref="A"> ... <dependency ref="B" /> ... </dependency>
        while ($xml =~ m{<dependency\s+ref="([^"]+)">(.*?)</dependency>}gs) {
            my ($comp, $inner) = ($1, $2);
            my @deps = $inner =~ m{<dependency\s+ref="([^"]+)"\s*/>}g;
            $edges{$comp} = \@deps;
        }
        if (%edges) {
            $dep_method = 'sbom-dependency-edges';
        }
        else {
            $dep_method = 'sbom-present-no-dependency-edges';
        }
    }
    else {
        $dep_method = 'sbom-unreadable';
    }
}
if (!$dep_method && @source_dirs) {
    $dep_method = 'import-scan';
    # scan the given source trees for files importing a changed file's basename
    my @tree_files;
    for my $sd (@source_dirs) {
        next if !-d $sd;
        opendir(my $dh, $sd) or next;
        my @stack = ($sd);
        while (my $dir = shift @stack) {
            opendir(my $d2, $dir) or next;
            for my $e (sort readdir $d2) {
                next if $e eq '.' || $e eq '..';
                my $p = File::Spec->catfile($dir, $e);
                if (-d $p) { push @stack, $p; }
                elsif (-f $p) { push @tree_files, $p; }
            }
            closedir $d2;
        }
        closedir $dh;
    }
    for my $ch (@changed) {
        my $base = basename($ch->{path});
        for my $tf (@tree_files) {
            next if File::Spec->rel2abs($tf) eq File::Spec->rel2abs($ch->{path});
            my $content = slurp_file($tf);
            next if !defined $content;
            if (index($content, $base) != -1) {
                push @{ $dependents{$ch->{path}} }, $tf;
            }
        }
    }
}
if (!$dep_method) {
    $dep_method = 'none-no-dependency-data';
}
if ($dep_method eq 'sbom-dependency-edges' || $dep_method eq 'sbom-present-no-dependency-edges') {
    for my $ch (@changed) {
        my @deps_of;
        for my $comp (sort keys %edges) {
            if (grep { $_ eq $ch->{path} } @{ $edges{$comp} }) {
                push @deps_of, $comp;
            }
        }
        $dependents{$ch->{path}} = \@deps_of;
    }
}
elsif ($dep_method eq 'sbom-unreadable') {
    for my $ch (@changed) { $dependents{$ch->{path}} = []; }
}
# note: 'none-no-dependency-data' leaves dependents empty and the method says why

# ---------------------------------------------------------------- (c) receipts
my @receipt_results;
if (defined $receipts_dir) {
    opendir(my $dh, $receipts_dir) or do {
        print STDERR "ERROR: cannot read receipts dir: $receipts_dir: $!\n"; exit 1;
    };
    my @receipt_files = sort grep { -f File::Spec->catfile($receipts_dir, $_) } readdir $dh;
    closedir $dh;
    for my $rf (@receipt_files) {
        my $rpath = File::Spec->catfile($receipts_dir, $rf);
        my $content = slurp_file($rpath);
        if (!defined $content) {
            push @receipt_results, { receipt => $rf, status => 'UNKNOWN',
                detail => 'receipt unreadable', coveredFiles => [], changedCoveredFiles => [] };
            next;
        }
        my %covered;
        # coverage by manifest relpath mentioned in the receipt
        for my $rel (keys %$baseline, keys %$current) {
            $covered{$rel} = 1 if index($content, $rel) != -1;
        }
        # coverage by baseline hash mentioned in the receipt
        for my $rel (keys %$baseline) {
            $covered{$rel} = 1 if index($content, $baseline->{$rel}{hash}) != -1;
        }
        my @covered = sort keys %covered;
        my @bad = grep { $changed_set{$_} || $removed_set{$_} } @covered;
        my $status = @covered ? (@bad ? 'STALE' : 'CURRENT') : 'UNKNOWN';
        push @receipt_results, {
            receipt => $rf,
            status  => $status,
            coveredFiles => \@covered,
            changedCoveredFiles => \@bad,
            detail => $status eq 'UNKNOWN'
                ? 'receipt covers no file known to the baseline manifest'
                : $status eq 'STALE'
                    ? 'covers changed or removed file(s)'
                    : 'no covered file changed or removed',
        };
    }
}

# ---------------------------------------------------------------- (d) crypto exposure
my $cbom_baseline_path = File::Spec->catfile($baseline_dir, 'CBOM.cyclonedx.json');
my %baseline_crypto;   # relpath => { term => 1 }
my $baseline_crypto_available = 0;
if (-f $cbom_baseline_path) {
    my $raw = slurp_file($cbom_baseline_path);
    if (defined $raw) {
        my $cbom = eval { decode_json($raw) };
        if (!$@ && ref $cbom eq 'HASH' && ref $cbom->{components} eq 'ARRAY') {
            $baseline_crypto_available = 1;
            for my $comp (@{ $cbom->{components} }) {
                my $src;
                if (ref $comp->{properties} eq 'ARRAY') {
                    for my $p (@{ $comp->{properties} }) {
                        $src = $p->{value} if $p->{name} eq 'sovereign-bom:source-file';
                    }
                }
                $src ||= $comp->{'bom-ref'} =~ /@(.+)$/ ? $1 : undef;
                next if !defined $src;
                $baseline_crypto{$src}{ $comp->{name} } = 1 if defined $comp->{name};
            }
        }
    }
}

my %crypto_delta;      # changed path => { baselineTerms, currentTerms, addedTerms, removedTerms, resolution }
my $crypto_method = 're-sweep-changed-files-only';
my $crypto_note = '';
if (!$baseline_crypto_available) {
    $crypto_note = 'baseline CBOM not found next to baseline manifest; delta is current-sweep-only, no baseline comparison';
}
for my $ch (@changed) {
    my $rel = $ch->{path};
    my $resolved = resolve_changed_file($rel, $baseline_dir, $current_dir);
    my @baseline_terms = sort keys %{ $baseline_crypto{$rel} || {} };
    if (!$resolved) {
        $crypto_delta{$rel} = {
            baselineTerms => \@baseline_terms, currentTerms => [],
            addedTerms => [], removedTerms => \@baseline_terms,
            resolution => 'unresolved-file-not-found',
            note => 'changed file could not be located on disk; current sweep not run for it',
        };
        next;
    }
    my $sweep = crypto_sweep_file($resolved->[0]);
    my @current_terms = defined $sweep ? sort keys %$sweep : ();
    my %cur = map { $_ => 1 } @current_terms;
    my %base = map { $_ => 1 } @baseline_terms;
    my @added_terms   = grep { !$base{$_} } @current_terms;
    my @removed_terms = grep { !$cur{$_} } @baseline_terms;
    $crypto_delta{$rel} = {
        baselineTerms => \@baseline_terms,
        currentTerms  => \@current_terms,
        addedTerms    => \@added_terms,
        removedTerms  => \@removed_terms,
        resolution    => $resolved->[1] . ':' . $resolved->[0],
    };
}
my $baseline_asset_total = 0;
$baseline_asset_total += scalar(keys %{ $baseline_crypto{$_} }) for keys %baseline_crypto;
my $current_asset_total = $baseline_asset_total;
for my $rel (keys %crypto_delta) {
    my $d = $crypto_delta{$rel};
    $current_asset_total -= scalar(@{ $d->{baselineTerms} });
    $current_asset_total += scalar(@{ $d->{currentTerms} });
}

# ---------------------------------------------------------------- BOM-DIFF.json
my $timestamp = iso_utc_now();
my $diff = {
    tool              => 'continuous-assurance.pl',
    toolVersion       => $VERSION,
    generated         => $timestamp,
    baselineManifest  => $baseline_path,
    currentManifest   => $current_path,
    receiptsDir       => $receipts_dir,
    changed           => \@changed,
    added             => \@added,
    removed           => \@removed,
    unchangedCount    => scalar(@unchanged),
    unchanged         => \@unchanged,
    counts            => {
        changed   => scalar(@changed),
        added     => scalar(@added),
        removed   => scalar(@removed),
        unchanged => scalar(@unchanged),
    },
    dependencyImpact  => {
        method => $dep_method,
        methodNote => $dep_method eq 'none-no-dependency-data'
            ? 'No baseline SBOM dependency edges and no --source-dir import scan available; no dependency edges claimed.'
            : $dep_method eq 'sbom-dependency-edges'
                ? 'Dependents taken from the baseline SBOM dependency edges (SBOM.cyclonedx.xml next to the baseline manifest).'
                : $dep_method eq 'sbom-present-no-dependency-edges'
                    ? 'Baseline SBOM present but contains no dependency edges.'
                    : $dep_method eq 'import-scan'
                        ? 'Dependents found by scanning the --source-dir tree for files mentioning a changed file basename.'
                        : 'Baseline SBOM unreadable; no dependency edges claimed.',
        dependentsByFile => \%dependents,
    },
    receipts => \@receipt_results,
    cryptoExposure => {
        method => $crypto_method,
        baselineAvailable => $baseline_crypto_available ? JSON::PP::true : JSON::PP::false,
        note => $crypto_note,
        baselineAssetCount => $baseline_asset_total,
        currentAssetCount  => $current_asset_total,
        deltaByFile => \%crypto_delta,
    },
};

make_path($out_dir) unless -d $out_dir;
my $diff_path = File::Spec->catfile($out_dir, 'BOM-DIFF.json');
{
    my $json = JSON::PP->new->utf8(0)->canonical(1)->pretty(1)->encode($diff);
    open(my $jh, '>', $diff_path) or do {
        print STDERR "ERROR: cannot write diff: $diff_path: $!\n"; exit 1;
    };
    print $jh $json;
    close $jh;
}

# ---------------------------------------------------------------- summary
my @stale = grep { $_->{status} eq 'STALE' } @receipt_results;
my @current_r = grep { $_->{status} eq 'CURRENT' } @receipt_results;
my @unknown_r = grep { $_->{status} eq 'UNKNOWN' } @receipt_results;
print "continuous-assurance.pl $VERSION run complete.\n";
print "  baseline: $baseline_path\n";
print "  current: $current_path\n";
print "  changed: " . scalar(@changed) . " (" . join(', ', map { $_->{path} } @changed) . ")\n";
print "  added: " . scalar(@added) . " (" . join(', ', map { $_->{path} } @added) . ")\n";
print "  removed: " . scalar(@removed) . " (" . join(', ', @removed) . ")\n";
print "  unchanged: " . scalar(@unchanged) . "\n";
print "  dependency impact method: $dep_method\n";
for my $ch (@changed) {
    my $deps = $dependents{$ch->{path}} || [];
    print "    dependents of $ch->{path}: " . (@$deps ? join(', ', @$deps) : '(none found)') . "\n";
}
if (defined $receipts_dir) {
    print "  receipts: " . scalar(@receipt_results) . " checked, "
        . scalar(@stale) . " STALE, " . scalar(@current_r) . " CURRENT, "
        . scalar(@unknown_r) . " UNKNOWN\n";
    for my $r (@receipt_results) {
        print "    $r->{receipt}: $r->{status}";
        print " (changed covered: " . join(', ', @{ $r->{changedCoveredFiles} }) . ")" if @{ $r->{changedCoveredFiles} };
        print "\n";
    }
}
print "  crypto exposure: baseline assets $baseline_asset_total, current assets $current_asset_total\n";
for my $rel (sort keys %crypto_delta) {
    my $d = $crypto_delta{$rel};
    print "    $rel: baseline [" . join(', ', @{ $d->{baselineTerms} }) . "] -> current ["
        . join(', ', @{ $d->{currentTerms} }) . "]";
    print " (added: " . join(', ', @{ $d->{addedTerms} }) . ")" if @{ $d->{addedTerms} };
    print " (removed: " . join(', ', @{ $d->{removedTerms} }) . ")" if @{ $d->{removedTerms} };
    print "\n";
}
print "  diff artifact: $diff_path\n";
exit 0;
