#!/usr/bin/env perl
# sovereign-bom.pl -- repeatable command-line software / cryptographic bill of
# materials inventory for mission SOVEREIGN-BOM (SnapKitty Collective).
#
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 SnapKitty Collective
#
# Usage:
#   perl sovereign-bom.pl --source-dir <dir> [--source-dir <dir> ...] \
#       --policy <policy.json> --out <dir>
#   perl sovereign-bom.pl --help
#
# Perl 5.38 core only (Getopt::Long, JSON::PP, File::Find, Digest-free:
# hashing is done by batched `openssl dgst -sha3-512` calls). Fully offline.
# Read-only on every source tree: this tool never writes into a source dir.
#
# Outputs written into --out:
#   manifest.tsv          run manifest: relpath, SHA3-512, bytes (tab-separated)
#   SBOM.cyclonedx.xml    CycloneDX 1.7 SBOM, one component per scanned file
#   CBOM.cyclonedx.json   CycloneDX 1.7 CBOM, one component per crypto asset
#   inventory-summary.json  machine-readable census (counts, tallies, hits)
#
# License handling: a file's license is whatever identifier is found in its
# header (first 60 lines); if none is found the license is recorded as
# NONE-DETECTED, never invented. A file whose detected license is not in the
# policy's allowedLicenses is flagged in the SBOM as
# license-noncompliant-per-policy, with the policy file cited.
#
# Crypto handling: fixed-string sweep only. Assets are classified, never
# verified: "standardized post-quantum" only for ML-KEM / ML-DSA / SLH-DSA,
# "unverified" for everything else.

use strict;
use warnings;
use Getopt::Long qw(GetOptions);
use JSON::PP qw(decode_json encode_json);
use File::Find qw(find);
use File::Basename qw(basename dirname);
use File::Path qw(make_path);
use File::Spec;

my $VERSION = '1.0.0';

my @DEFAULT_CRYPTO_TERMS = qw(
    RSA ECC ECDSA Ed25519 X25519 AES SHA-256 SHA-512 SHA3 HMAC
    ML-KEM ML-DSA SLH-DSA Kyber Dilithium lattice TLS
);

my @LICENSE_IDS = qw(
    AGPL-3.0-only AGPL-3.0-or-later AGPL-3.0
    GPL-3.0-only GPL-3.0-or-later GPL-2.0-only GPL-2.0-or-later
    LGPL-3.0-only LGPL-2.1-only
    MIT Apache-2.0 BSD-3-Clause BSD-2-Clause MPL-2.0 CC0-1.0 Unlicense
);

my @PROOF_EXTS = qw(lean v elf bel smt pl);

# ---------------------------------------------------------------- usage / args
sub usage {
    print <<'USAGE';
Usage:
  perl sovereign-bom.pl --source-dir <dir> [--source-dir <dir> ...] --policy <policy.json> --out <dir>
  perl sovereign-bom.pl --help

Scans each --source-dir recursively (respecting the policy excludePatterns),
censuses files by extension, scans headers for license identifiers, sweeps for
cryptographic primitives, counts theorems/lemmas in proof files, hashes every
file with SHA3-512 (batched openssl calls), and writes manifest.tsv,
SBOM.cyclonedx.xml, CBOM.cyclonedx.json and inventory-summary.json into --out.
Exit 0 on success; non-zero with a clear error on bad arguments or missing
inputs. Read-only on source trees; fully offline.
USAGE
    return;
}

my (@source_dirs, $policy_path, $out_dir, $help);
GetOptions(
    'source-dir=s@' => \@source_dirs,
    'policy=s'      => \$policy_path,
    'out=s'         => \$out_dir,
    'help'          => \$help,
) or do { print STDERR "ERROR: bad arguments. Run with --help.\n"; exit 2; };

if ($help) { usage(); exit 0; }
if (!@source_dirs) { print STDERR "ERROR: at least one --source-dir is required.\n"; exit 2; }
if (!$policy_path) { print STDERR "ERROR: --policy <policy.json> is required.\n"; exit 2; }
if (!$out_dir)     { print STDERR "ERROR: --out <dir> is required.\n"; exit 2; }
for my $d (@source_dirs) {
    if (!-d $d) { print STDERR "ERROR: source dir not found or not a directory: $d\n"; exit 1; }
}
if (!-f $policy_path) { print STDERR "ERROR: policy file not found: $policy_path\n"; exit 1; }

# ---------------------------------------------------------------- policy
my $policy_raw;
{
    open(my $fh, '<', $policy_path) or do {
        print STDERR "ERROR: cannot read policy file: $policy_path: $!\n"; exit 1;
    };
    local $/;
    $policy_raw = <$fh>;
    close $fh;
}
my $policy = eval { decode_json($policy_raw) };
if ($@ || ref $policy ne 'HASH') {
    print STDERR "ERROR: policy file is not valid JSON: $policy_path\n"; exit 1;
}
my @allowed_licenses = @{ $policy->{allowedLicenses} || [] };
my %allowed = map { $_ => 1 } @allowed_licenses;
my @exclude_patterns = @{ $policy->{excludePatterns} || [] };
my @crypto_terms = @{ $policy->{cryptoClassificationsOfInterest} || [] };
@crypto_terms = @DEFAULT_CRYPTO_TERMS if !@crypto_terms;
my $policy_name = $policy->{policyName} || basename($policy_path);

sub is_excluded {
    my ($relpath) = @_;
    for my $pat (@exclude_patterns) {
        return 1 if index($relpath, $pat) != -1;
        for my $part (split m{/}, $relpath) {
            return 1 if $part eq $pat;
        }
    }
    return 0;
}

# ---------------------------------------------------------------- helpers
sub iso_utc_now {
    my @t = gmtime(time);
    return sprintf('%04d-%02d-%02dT%02d:%02d:%02dZ',
        $t[5] + 1900, $t[4] + 1, $t[3], $t[2], $t[1], $t[0]);
}

sub xml_escape {
    my ($s) = @_;
    return '' if !defined $s;
    $s =~ s/&/&amp;/g;
    $s =~ s/</&lt;/g;
    $s =~ s/>/&gt;/g;
    $s =~ s/"/&quot;/g;
    $s =~ s/'/&apos;/g;
    return $s;
}

sub json_escape_str {    # minimal, for hand-built JSON only where JSON::PP is not used
    my ($s) = @_;
    return '' if !defined $s;
    $s =~ s/\\/\\\\/g;
    $s =~ s/"/\\"/g;
    $s =~ s/\n/\\n/g;
    $s =~ s/\r/\\r/g;
    $s =~ s/\t/\\t/g;
    return $s;
}

sub slurp_head_lines {
    my ($path, $max_lines) = @_;
    open(my $fh, '<', $path) or return [];
    binmode $fh;
    my @lines;
    my $saw_nul = 0;
    while (my $line = <$fh>) {
        $saw_nul = 1 if index($line, "\0") != -1;
        push @lines, $line;
        last if @lines >= $max_lines;
    }
    close $fh;
    return $saw_nul ? undef : \@lines;    # undef marks binary
}

sub read_all_lines {
    my ($path) = @_;
    open(my $fh, '<', $path) or return undef;
    binmode $fh;
    my @lines;
    my $saw_nul = 0;
    while (my $line = <$fh>) {
        $saw_nul = 1 if index($line, "\0") != -1;
        push @lines, $line;
        last if $saw_nul && @lines > 200;    # binary: stop early
    }
    close $fh;
    return $saw_nul ? undef : \@lines;
}

sub crypto_classification {
    my ($term) = @_;
    return 'standardized post-quantum'
        if $term eq 'ML-KEM' || $term eq 'ML-DSA' || $term eq 'SLH-DSA';
    return 'unverified';
}

# ---------------------------------------------------------------- scan
my @files;    # each: { abspath, relpath, bytes, ext }
for my $src (@source_dirs) {
    my $base = basename(File::Spec->canonpath($src));
    find({
        wanted => sub {
            return if -d $File::Find::name;
            return if !-f $File::Find::name;
            my $abs = $File::Find::name;
            my $rel_in_src = File::Spec->abs2rel($abs, $src);
            my $relpath = $base . '/' . $rel_in_src;
            $relpath =~ s{\\}{/}g;
            return if is_excluded($relpath);
            my $bytes = -s $abs;
            $bytes = 0 if !defined $bytes;
            my $ext = '';
            if ($rel_in_src =~ /\.([^.\/]+)$/) { $ext = lc $1; }
            push @files, { abspath => $abs, relpath => $relpath, bytes => $bytes, ext => $ext };
        },
        no_chdir => 1,
    }, $src);
}
@files = sort { $a->{relpath} cmp $b->{relpath} } @files;

# ---------------------------------------------------------------- per-file analysis
my %ext_count;  my %ext_bytes;
my %license_tally;
my @crypto_hits;      # { term, relpath, line }
my %crypto_assets;    # "term\0relpath" => { term, relpath, lines => [] }
my %proof_census;     # ext => { files, theorems }
my %file_info;        # relpath => { license, version, supplier, deps => [] }

for my $f (@files) {
    $ext_count{$f->{ext}}++;
    $ext_bytes{$f->{ext}} += $f->{bytes};

    my $head = slurp_head_lines($f->{abspath}, 60);
    my $license = 'NONE-DETECTED';
    my $version;
    my $supplier;
    if (defined $head) {
        for my $line (@$head) {
            if ($license eq 'NONE-DETECTED') {
                for my $lid (@LICENSE_IDS) {
                    if (index($line, $lid) != -1) { $license = $lid; last; }
                }
            }
            if (!defined $version && $line =~ /version\s+([0-9]+\.[0-9]+[0-9A-Za-z.\-]*)/i) {
                $version = $1;
            }
            if (!defined $supplier && $line =~ /Copyright\s+\(C\)\s+\d{4}\s+(.+?)\s*$/) {
                $supplier = $1;
            }
        }
    }
    $license_tally{$license}++;
    $f->{license} = $license;
    $f->{version} = $version;
    $f->{supplier} = $supplier;
    $f->{compliant} = ($license ne 'NONE-DETECTED' && $allowed{$license}) ? 1 : 0;

    # crypto fixed-string sweep (whole file, text files only)
    my $all_lines = read_all_lines($f->{abspath});
    if (defined $all_lines) {
        my $lineno = 0;
        for my $line (@$all_lines) {
            $lineno++;
            for my $term (@crypto_terms) {
                my $found = 0;
                if ($term eq 'lattice') {
                    $found = 1 if $line =~ /lattice/i;
                }
                else {
                    $found = 1 if index($line, $term) != -1;
                }
                next if !$found;
                push @crypto_hits, { term => $term, relpath => $f->{relpath}, line => $lineno };
                my $key = $term . "\0" . $f->{relpath};
                $crypto_assets{$key} ||= { term => $term, relpath => $f->{relpath}, lines => [] };
                push @{ $crypto_assets{$key}{lines} }, $lineno;
            }
        }

        # proof census: theorem/lemma lines in proof files
        if (grep { $_ eq $f->{ext} } @PROOF_EXTS) {
            $proof_census{$f->{ext}}{files}++;
            my $n = 0;
            for my $line (@$all_lines) {
                $n++ if $line =~ /^\s*(theorem|lemma|Theorem|Lemma)\b/;
            }
            $proof_census{$f->{ext}}{theorems} += $n;
            $f->{theorems} = $n;
        }

        # import scan for dependency edges (basename match against scanned files)
        my %dep_basenames;
        for my $line (@$all_lines) {
            if ($line =~ /^\s*#\s*include\s*["<]([^">]+)[">]/) {
                $dep_basenames{basename($1)} = 1;
            }
            elsif ($line =~ /^\s*import\s+([\w.]+)/) {
                my $mod = $1;
                $mod =~ s/\./\//g;
                $dep_basenames{basename($mod)} = 1;
            }
            elsif ($line =~ /^\s*(?:use|require)\s+["']?([\w:\/.]+)["']?/) {
                my $mod = $1;
                $mod =~ s/::/\//g;
                $dep_basenames{basename($mod)} = 1;
            }
        }
        my @deps;
        my %by_basename;
        for my $other (@files) {
            $by_basename{basename($other->{relpath})} ||= $other->{relpath};
        }
        for my $b (sort keys %dep_basenames) {
            if (my $target = $by_basename{$b}) {
                push @deps, $target if $target ne $f->{relpath};
            }
        }
        $f->{deps} = \@deps;
    }
    else {
        $f->{deps} = [];
        $f->{theorems} = 0 if grep { $_ eq $f->{ext} } @PROOF_EXTS;
    }
}

# ---------------------------------------------------------------- SHA3-512, batched openssl
my %hash_of;
if (@files) {
    my $BATCH = 50;
    for (my $i = 0; $i < @files; $i += $BATCH) {
        my $end = $i + $BATCH - 1;
        $end = $#files if $end > $#files;
        my @batch = @files[$i .. $end];
        open(my $oh, '-|', 'openssl', 'dgst', '-sha3-512', map { $_->{abspath} } @batch)
            or die "ERROR: cannot run openssl: $!\n";
        my @out = <$oh>;
        close $oh;
        my $rc = $? >> 8;
        if ($rc != 0) {
            print STDERR "ERROR: openssl dgst -sha3-512 failed (exit $rc).\n";
            exit 1;
        }
        for my $line (@out) {
            chomp $line;
            if ($line =~ /^SHA3-512\((.*)\)=\s*([0-9a-f]{128})\s*$/) {
                my ($fname, $hash) = ($1, $2);
                # match output line to batch entry by abspath (openssl prints the path as given)
                for my $f (@batch) {
                    if ($f->{abspath} eq $fname) { $hash_of{$f->{relpath}} = $hash; last; }
                }
            }
        }
        # fallback: any batch file still unhashed (e.g. odd filename parsing) -> hash singly
        for my $f (@batch) {
            next if exists $hash_of{$f->{relpath}};
            open(my $sh, '-|', 'openssl', 'dgst', '-sha3-512', $f->{abspath})
                or die "ERROR: cannot run openssl: $!\n";
            my $line = <$sh>;
            close $sh;
            if (defined $line && $line =~ /=\s*([0-9a-f]{128})\s*$/) {
                $hash_of{$f->{relpath}} = $1;
            }
            else {
                print STDERR "ERROR: could not hash file: $f->{abspath}\n";
                exit 1;
            }
        }
    }
}
for my $f (@files) {
    $f->{hash} = $hash_of{$f->{relpath}} // '';
    if ($f->{hash} eq '') {
        print STDERR "ERROR: missing SHA3-512 for file: $f->{relpath}\n";
        exit 1;
    }
}

# ---------------------------------------------------------------- outputs
make_path($out_dir) unless -d $out_dir;
my $timestamp = iso_utc_now();

# serialNumber: urn:uuid built from a SHA3-512 of run inputs (identifier only).
# The seed is hashed via a temp file because `openssl dgst` with no file
# argument reads stdin and would block.
my $seed = join('|', $timestamp, $$, map { $_->{relpath} . ':' . $_->{hash} } @files);
my $seed_hash;
{
    my $seed_file = "$out_dir/.seed.tmp";
    open(my $sf, '>', $seed_file) or die "ERROR: cannot write seed file: $!\n";
    print $sf $seed;
    close $sf;
    open(my $oh, '-|', 'openssl', 'dgst', '-sha3-512', $seed_file)
        or die "ERROR: cannot run openssl: $!\n";
    my $line = <$oh>;
    close $oh;
    unlink $seed_file;
    ($seed_hash) = $line =~ /([0-9a-f]{128})/ if defined $line;
}
$seed_hash ||= ('0' x 128);
my $uuid = sprintf('%s-%s-%s-%s-%s',
    substr($seed_hash, 0, 8), substr($seed_hash, 8, 4), substr($seed_hash, 12, 4),
    substr($seed_hash, 16, 4), substr($seed_hash, 20, 12));
my $serial = "urn:uuid:$uuid";

# manifest.tsv
{
    open(my $mh, '>', "$out_dir/manifest.tsv") or do {
        print STDERR "ERROR: cannot write manifest: $out_dir/manifest.tsv: $!\n"; exit 1;
    };
    print $mh "# path\tsha3-512\tbytes\n";
    for my $f (@files) {
        print $mh "$f->{relpath}\t$f->{hash}\t$f->{bytes}\n";
    }
    close $mh;
}

# SBOM.cyclonedx.xml
{
    open(my $xh, '>', "$out_dir/SBOM.cyclonedx.xml") or do {
        print STDERR "ERROR: cannot write SBOM: $out_dir/SBOM.cyclonedx.xml: $!\n"; exit 1;
    };
    print $xh qq{<?xml version="1.0" encoding="UTF-8"?>\n};
    print $xh qq{<bom xmlns="http://cyclonedx.org/schema/bom/1.7" serialNumber="} . xml_escape($serial) . qq{" version="1">\n};
    print $xh "  <metadata>\n";
    print $xh "    <timestamp>" . xml_escape($timestamp) . "</timestamp>\n";
    print $xh "    <tools>\n";
    print $xh "      <tool>\n";
    print $xh "        <vendor>SnapKitty Collective</vendor>\n";
    print $xh "        <name>sovereign-bom.pl</name>\n";
    print $xh "        <version>" . xml_escape($VERSION) . "</version>\n";
    print $xh "      </tool>\n";
    print $xh "    </tools>\n";
    print $xh "    <properties>\n";
    print $xh "      <property name=\"sovereign-bom:policy\" value=\"" . xml_escape($policy_name) . "\" />\n";
    print $xh "      <property name=\"sovereign-bom:policy-file\" value=\"" . xml_escape(basename($policy_path)) . "\" />\n";
    print $xh "      <property name=\"sovereign-bom:dependency-method\" value=\"import-scan-basename-match\" />\n";
    print $xh "    </properties>\n";
    print $xh "  </metadata>\n";
    print $xh "  <components>\n";
    for my $f (@files) {
        print $xh "    <component type=\"file\" bom-ref=\"" . xml_escape($f->{relpath}) . "\">\n";
        print $xh "      <name>" . xml_escape(basename($f->{relpath})) . "</name>\n";
        print $xh "      <version>" . xml_escape($f->{version}) . "</version>\n" if defined $f->{version};
        print $xh "      <supplier><name>" . xml_escape($f->{supplier}) . "</name></supplier>\n" if defined $f->{supplier};
        if ($f->{license} ne 'NONE-DETECTED') {
            print $xh "      <licenses><license><id>" . xml_escape($f->{license}) . "</id></license></licenses>\n";
        }
        else {
            print $xh "      <licenses><license><name>NOASSERTION</name></license></licenses>\n";
        }
        print $xh "      <hashes><hash alg=\"SHA3-512\">" . xml_escape($f->{hash}) . "</hash></hashes>\n";
        print $xh "      <properties>\n";
        print $xh "        <property name=\"sovereign-bom:path\" value=\"" . xml_escape($f->{relpath}) . "\" />\n";
        print $xh "        <property name=\"sovereign-bom:bytes\" value=\"" . xml_escape($f->{bytes}) . "\" />\n";
        print $xh "        <property name=\"sovereign-bom:license-detected\" value=\"" . xml_escape($f->{license}) . "\" />\n";
        if (!$f->{compliant}) {
            my $reason = $f->{license} eq 'NONE-DETECTED'
                ? 'no-license-detected'
                : "license $f->{license} not in allowedLicenses";
            print $xh "        <property name=\"sovereign-bom:license-compliance\" value=\"license-noncompliant-per-policy\" />\n";
            print $xh "        <property name=\"sovereign-bom:license-compliance-detail\" value=\"" . xml_escape($reason) . "\" />\n";
            print $xh "        <property name=\"sovereign-bom:license-compliance-policy\" value=\"" . xml_escape($policy_name) . "\" />\n";
        }
        print $xh "      </properties>\n";
        print $xh "    </component>\n";
    }
    print $xh "  </components>\n";
    print $xh "  <dependencies>\n";
    for my $f (@files) {
        if (@{ $f->{deps} }) {
            print $xh "    <dependency ref=\"" . xml_escape($f->{relpath}) . "\">\n";
            for my $d (@{ $f->{deps} }) {
                print $xh "      <dependency ref=\"" . xml_escape($d) . "\" />\n";
            }
            print $xh "    </dependency>\n";
        }
        else {
            print $xh "    <dependency ref=\"" . xml_escape($f->{relpath}) . "\" />\n";
        }
    }
    print $xh "  </dependencies>\n";
    print $xh "</bom>\n";
    close $xh;
}

# CBOM.cyclonedx.json
my @cbom_components;
for my $key (sort keys %crypto_assets) {
    my $a = $crypto_assets{$key};
    my $class = crypto_classification($a->{term});
    my $bom_ref = $a->{term} . '@' . $a->{relpath};
    my @evidence = map { "$a->{relpath}:$_" } @{ $a->{lines} };
    push @cbom_components, {
        'bom-ref' => $bom_ref,
        type      => 'cryptographic-asset',
        name      => $a->{term},
        classification => $class,
        cryptoProperties => { assetType => 'algorithm' },
        properties => [
            { name => 'sovereign-bom:evidence', value => join(', ', @evidence) },
            { name => 'sovereign-bom:source-file', value => $a->{relpath} },
            { name => 'sovereign-bom:verification', value => 'not-verified-by-this-tool' },
            { name => 'sovereign-bom:classification-note',
              value => $class eq 'standardized post-quantum'
                ? 'Term matches a standardized post-quantum algorithm name; this classification is not a verification of the implementation.'
                : 'Fixed-string mention only; not verified.' },
        ],
    };
}
{
    my $cbom = {
        bomFormat    => 'CycloneDX',
        specVersion  => '1.7',
        serialNumber => $serial,
        version      => 1,
        metadata     => {
            timestamp => $timestamp,
            tools => [ { vendor => 'SnapKitty Collective', name => 'sovereign-bom.pl', version => $VERSION } ],
            properties => [
                { name => 'sovereign-bom:policy', value => $policy_name },
                { name => 'sovereign-bom:crypto-method', value => 'fixed-string sweep of policy cryptoClassificationsOfInterest' },
            ],
        },
        components => \@cbom_components,
    };
    my $json = JSON::PP->new->utf8(0)->canonical(1)->pretty(1)->encode($cbom);
    open(my $jh, '>', "$out_dir/CBOM.cyclonedx.json") or do {
        print STDERR "ERROR: cannot write CBOM: $out_dir/CBOM.cyclonedx.json: $!\n"; exit 1;
    };
    print $jh $json;
    close $jh;
}

# inventory-summary.json
my $total_bytes = 0;
$total_bytes += $_->{bytes} for @files;
my $noncompliant = grep { !$_->{compliant} } @files;
{
    my $summary = {
        tool          => 'sovereign-bom.pl',
        toolVersion   => $VERSION,
        timestamp     => $timestamp,
        policy        => $policy_name,
        policyFile    => basename($policy_path),
        sourceDirs    => \@source_dirs,
        filesScanned  => scalar(@files),
        totalBytes    => $total_bytes,
        filesByExtension => { map { $_ => { count => $ext_count{$_}, bytes => $ext_bytes{$_} } } sort keys %ext_count },
        licenseTally  => { %license_tally },
        licenseNoncompliantCount => $noncompliant,
        cryptoHitCount => scalar(@crypto_hits),
        cryptoAssetCount => scalar(@cbom_components),
        cryptoHits    => \@crypto_hits,
        proofCensus   => { map { $_ => { files => $proof_census{$_}{files} // 0, theorems => $proof_census{$_}{theorems} // 0 } } sort keys %proof_census },
        outputs       => [ 'manifest.tsv', 'SBOM.cyclonedx.xml', 'CBOM.cyclonedx.json', 'inventory-summary.json' ],
    };
    my $json = JSON::PP->new->utf8(0)->canonical(1)->pretty(1)->encode($summary);
    open(my $sh, '>', "$out_dir/inventory-summary.json") or do {
        print STDERR "ERROR: cannot write summary: $out_dir/inventory-summary.json: $!\n"; exit 1;
    };
    print $sh $json;
    close $sh;
}

# ---------------------------------------------------------------- run summary
print "sovereign-bom.pl $VERSION run complete.\n";
print "  policy: $policy_path\n";
print "  source dirs: " . join(', ', @source_dirs) . "\n";
print "  files scanned: " . scalar(@files) . " ($total_bytes bytes)\n";
print "  components (SBOM): " . scalar(@files) . "\n";
print "  crypto assets (CBOM): " . scalar(@cbom_components) . " (" . scalar(@crypto_hits) . " hits)\n";
print "  license-noncompliant-per-policy files: $noncompliant\n";
print "  outputs in: $out_dir\n";
exit 0;
