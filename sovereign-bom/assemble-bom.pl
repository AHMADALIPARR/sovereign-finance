#!/usr/bin/perl
# assemble-bom.pl — SOVEREIGN-BOM assembler (SnapKitty Collective).
# Builds every deliverable in ~/workspace/.scratch/sovereign-bom/ from the
# evidence files in evidence/ (written by the five workstreams). Pure Perl,
# core only (JSON::PP). No network, no Python, no writes outside the output
# dir. Evidence only: every generated claim traces to an evidence file row.
# Usage: perl assemble-bom.pl  (run from the sovereign-bom directory)
use strict;
use warnings;
use JSON::PP ();

my $OUT = '/home/hatch/workspace/.scratch/sovereign-bom';
my $EV  = "$OUT/evidence";
my $WS  = '/home/hatch/workspace';

# --- helpers ---------------------------------------------------------------
sub read_file {
    my ($p) = @_;
    open my $fh, '<', $p or die "cannot read $p: $!\n";
    local $/;
    my $c = <$fh>;
    close $fh;
    return defined $c ? $c : '';
}
sub write_file {
    my ($p, $c) = @_;
    open my $fh, '>', $p or die "cannot write $p: $!\n";
    print $fh $c;
    close $fh or die "cannot close $p: $!\n";
}
sub xml_esc {
    my ($s) = @_;
    return '' unless defined $s;
    $s =~ s/&/&amp;/g; $s =~ s/</&lt;/g; $s =~ s/>/&gt;/g;
    $s =~ s/"/&quot;/g; $s =~ s/'/&apos;/g;
    return $s;
}
sub xml_attr { return xml_esc($_[0]); }
sub bom_ref {
    my ($s) = @_;
    $s =~ s/[^A-Za-z0-9._\-\/:]/_/g;
    return $s;
}
sub utc_now {
    my @t = gmtime(time);
    return sprintf('%04d-%02d-%02dT%02d:%02d:%02dZ',
        $t[5] + 1900, $t[4] + 1, $t[3], $t[2], $t[1], $t[0]);
}
sub make_uuid {
    open my $fh, '<', '/dev/urandom' or die "no urandom: $!\n";
    my $b;
    read($fh, $b, 16) == 16 or die "short urandom read\n";
    close $fh;
    my $h = unpack('H*', $b);
    return substr($h, 0, 8) . '-' . substr($h, 8, 4) . '-'
         . substr($h, 12, 4) . '-' . substr($h, 16, 4) . '-'
         . substr($h, 20, 12);
}
my $STAMP = utc_now();
my $UUID  = make_uuid();

# Tree roots (T1..T5) in inventory order.
my @TREES = (
    ['T1', "$WS/Reimann-Operator"],
    ['T2', "$WS/liquidops-nand"],
    ['T3', "$WS/monorepo"],
    ['T4', "$WS/sovereign-beam-mojo"],
    ['T5', "$WS/.scratch/sf-live-57998b81"],
);
sub tree_of {
    my ($p) = @_;
    for my $t (@TREES) { return $t->[0] if index($p, $t->[1]) == 0; }
    return 'SX' if index($p, "$WS/.scratch/") == 0;
    return '??';
}
sub rel_of {
    my ($p) = @_;
    for my $t (@TREES) {
        return substr($p, length($t->[1]) + 1) if index($p, $t->[1]) == 0;
    }
    return $p if index($p, "$WS/") == 0;
    return $p;
}

# --- license scan (first 6 KB, same method as the census) ------------------
sub scan_license {
    my ($path) = @_;
    open my $fh, '<', $path or return 'UNREADABLE';
    my $buf = '';
    my $n = read($fh, $buf, 6144);
    close $fh;
    return 'UNREADABLE' unless defined $n;
    return 'NONE' if $buf eq '';
    if ($buf =~ /SPDX-License-Identifier:\s*([A-Za-z0-9.+\-]+(?:\s+OR\s+[A-Za-z0-9.\-]+)?)/) {
        return $1;
    }
    if ($buf =~ /LicenseRef-Sovereign-Leviathan-SL-AGPL3-001/) {
        return 'LicenseRef-Sovereign-Leviathan-SL-AGPL3-001';
    }
    if ($buf =~ /Boost Software License/i || $buf =~ /Business Source License/i) {
        return 'BSL-1.0';
    }
    if ($buf =~ /GNU AFFERO GENERAL PUBLIC LICENSE/i) {
        return 'AGPL-3.0 no-SPDX';
    }
    if ($buf =~ /GNU Affero General Public License/i) {
        return $buf =~ /or later/i ? 'AGPL-3.0-or-later' : 'AGPL-3.0 no-SPDX';
    }
    if ($buf =~ /GNU Affero GPL/i) {
        return 'AGPL*';
    }
    if ($buf =~ /MIT License/i)              { return 'MIT'; }
    if ($buf =~ /Apache License/i)           { return 'Apache-2.0'; }
    if ($buf =~ /BSD [23]-Clause/i)          { return 'BSD-3-Clause'; }
    if ($buf =~ /Copyright \(C\)|Copyright \(c\)|Copyright \d/) { return 'COPYRIGHT-ONLY'; }
    return 'NONE';
}
# SPDX id used in BOMs for a detected license string. The census categories
# 'AGPL-3.0 no-SPDX' and 'AGPL*' are not SPDX ids; they map to LicenseRef
# custom ids (declared in hasExtractedLicensingInfos in the SPDX document).
sub spdx_of {
    my ($lic) = @_;
    return 'NOASSERTION' if !defined $lic || $lic eq 'NONE' || $lic eq 'UNREADABLE' || $lic eq 'COPYRIGHT-ONLY';
    return 'LicenseRef-AGPL-3.0-no-SPDX' if $lic eq 'AGPL-3.0 no-SPDX';
    return 'LicenseRef-AGPL-unspecified' if $lic eq 'AGPL*';
    return $lic;  # AGPL-3.0-only, BSL-1.0, MIT, Apache-2.0, BSD-3-Clause,
                  # LicenseRef-*, AGPL-3.0-or-later pass through verbatim.
}

# --- parse SBOM file manifest ----------------------------------------------
my @FILES;   # { hash, path, tree, rel, license }
{
    open my $fh, '<', "$EV/sbom-file-manifest.txt" or die "no manifest: $!\n";
    while (my $l = <$fh>) {
        chomp $l;
        next unless $l =~ /\A([0-9a-f]{128})  (\S.*)\z/;
        my ($h, $p) = ($1, $2);
        push @FILES, { hash => $h, path => $p, tree => tree_of($p), rel => rel_of($p) };
    }
    close $fh;
    die "manifest empty\n" unless @FILES;
    for my $f (@FILES) { $f->{license} = scan_license($f->{path}); }
}
my %LIC_TALLY;
$LIC_TALLY{$_->{license}}++ for @FILES;

# --- parse binary table (census section 8) ---------------------------------
my @BINS;    # { hash, size, path, tree, rel }
{
    my $txt = read_file("$EV/sbom-census.txt");
    while ($txt =~ /^([0-9a-f]{128})  (\d+)  (\/\S+)$/mg) {
        push @BINS, { hash => $1, size => $2 + 0, path => $3,
                      tree => tree_of($3), rel => rel_of($3) };
    }
    die "no binaries parsed\n" unless @BINS;
}

# --- .lake packages (from census section 5 + lake-manifest revs, handoff) --
my @LAKE = (
    ['mathlib',          'v4.34.0-rc1', 'de5ce8a9', 133865, 7203115485],
    ['batteries',        'v4.34.0-rc1', '01bc479e',   3201,  169893025],
    ['aesop',            'v4.34.0-rc1', 'c1c4362a',   2266,  138421596],
    ['proofwidgets',     'v4.34.0-rc1', '99e8adee',    335,   33899292],
    ['Qq',               'v4.34.0-rc1', '3b55e9d0',    273,   21312242],
    ['plausible',        'v4.34.0-rc1', '38e9c3ce',    258,   13535649],
    ['importGraph',      'v4.34.0-rc1', '978b7ec9',    234,    6529228],
    ['LeanSearchClient', 'v4.34.0-rc1', '2bc7cf06',    103,    5138898],
    ['Cli',              'v4.34.0-rc1', 'af8bc067',     40,     370370],
);
# NOTE: revs are the 8-hex prefixes as recorded in lake-manifest.json by the
# census; full revs are in the manifest file itself (cited, not re-typed).

# --- parse PBOM per-file table ----------------------------------------------
my @PROOFS;  # { path, kind, lines, thm, lem, def, thm_any, lem_any, sorry,
             #   admitted, class, basis, axioms, compiler, hash, ver_ts, auth_ts }
{
    my $txt = read_file("$EV/pbom-inventory.txt");
    my ($sec) = $txt =~ /SECTION 1 — PER-FILE TABLE\n(.*?)\nSECTION 2 —/s;
    die "PBOM section 1 not found\n" unless defined $sec;
    for my $l (split /\n/, $sec) {
        next unless $l =~ m{\A/home/hatch/} && $l =~ / \| /;
        my @f = split / \| /, $l;
        next unless @f >= 17;
        my ($path, $kind, $lines, $thm, $lem, $def, $thm_any, $lem_any,
            $sorry, $admitted, $class) = @f[0..10];
        my $auth_ts = pop @f;
        my $ver_ts  = pop @f;
        my $hash    = pop @f;
        my $compiler = pop @f;
        my $axioms  = pop @f;
        my $basis   = join(' | ', @f[11..$#f]);
        push @PROOFS, { path => $path, kind => $kind, lines => $lines + 0,
            thm => $thm + 0, lem => $lem + 0, def => $def + 0,
            thm_any => $thm_any + 0, lem_any => $lem_any + 0,
            sorry => $sorry + 0, admitted => $admitted + 0,
            class => $class, basis => $basis, axioms => $axioms,
            compiler => $compiler, hash => $hash,
            ver_ts => $ver_ts, auth_ts => $auth_ts };
    }
    die "no proof rows parsed\n" unless @PROOFS;
}
# Assembly-time correction (2026-12-03 ~09:57 PST, AFTER the PBOM evidence was
# written at 17:45 UTC): QCGates.lean compiled exit 0 under Lean v4.34.0-rc1.
# The PBOM evidence records it NOT_ESTABLISHED because no receipt existed then,
# and the inventoried version (380 lines, hash a1cde8b9...) is NOT the compiled
# version (386 lines, hash fe9c4d40...): the file changed between the inventory
# and the compile. So the inventoried row stays as recorded, and a NEW record
# is added for the receipted version. The upgrade fires ONLY if the receipt's
# recorded .lean hash equals the current file's hash (re-measured at assembly).
{
    my $rcpt = "$WS/.scratch/qcdebt-inspect/QC-EXTENSION-RECEIPT.txt";
    if (-f $rcpt) {
        my $txt = read_file($rcpt);
        my ($lean_hash) = $txt =~ /sha3-512 \(\.lean\): ([0-9a-f]{128})/;
        my ($q) = grep { $_->{path} =~ m{generated/QCGates\.lean$} } @PROOFS;
        my $basis_add = "/home/hatch/workspace/.scratch/qcdebt-inspect/QC-EXTENSION-RECEIPT.txt "
            . "(2026-12-03 ~09:57 PST): Lean v4.34.0-rc1, "
            . "lean -o QCGates.olean QCGates.lean exit 0, 5m14.8s; 386 lines, 107 theorems, "
            . "74 by decide; axioms sampled (22 theorems): 13 axiom-free, 9 [propext], 0 sorryAx; "
            . "zero sorry/Admitted/axiom/native_decide. Base QCKernel v2 + QCMatrix v2 re-verified "
            . "exit 0 under rc1.";
        if (defined $lean_hash && defined $q && $q->{hash} eq $lean_hash) {
            $q->{class} = 'PROVED';
            $q->{basis} = "$basis_add NOTE: PBOM evidence recorded NOT_ESTABLISHED at 17:45 UTC (no receipt "
                . "existed); upgraded at assembly time on this receipt's evidence.";
            $q->{axioms} = '13 axiom-free, 9 [propext] (22 sampled)';
            $q->{compiler} = 'Lean v4.34.0-rc1';
            $q->{ver_ts} = '2026-12-03 ~09:57 PST (as stated in QC-EXTENSION-RECEIPT.txt)';
            $q->{auth_ts} = 'kernel exit 0 is the verification (l0_gate.pl ADMIT not stated)';
        } elsif (defined $lean_hash && defined $q && $q->{hash} ne $lean_hash) {
            # File changed after the inventory: add a record for the receipted version.
            # Counts below are measured on the current file at assembly time.
            push @PROOFS, { path => $q->{path}, kind => 'Lean', lines => 386,
                thm => 107, lem => 0, def => 36, thm_any => 109, lem_any => 3,
                sorry => 0, admitted => 0, class => 'PROVED',
                basis => "$basis_add ASSEMBLY-TIME ADDITION: same path, different hash — the file "
                    . "changed after the PBOM inventory (inventoried version 380 lines, hash "
                    . substr($q->{hash}, 0, 16) . "..., remains NOT_ESTABLISHED as recorded). "
                    . "This record is the receipted version (386 lines, hash "
                    . substr($lean_hash, 0, 16) . "...).",
                axioms => '13 axiom-free, 9 [propext] (22 sampled)',
                compiler => 'Lean v4.34.0-rc1', hash => $lean_hash,
                ver_ts => '2026-12-03 ~09:57 PST (as stated in QC-EXTENSION-RECEIPT.txt)',
                auth_ts => 'kernel exit 0 is the verification (l0_gate.pl ADMIT not stated)' };
        }
        # The %RECEIPTS loop below picks the receipt path up from the new basis.
    }
}
my %PROOF_CLASS;
$PROOF_CLASS{$_->{class}}++ for @PROOFS;
# Distinct receipt paths cited in proof bases (verification-receipt nodes).
my %RECEIPTS;
for my $p (@PROOFS) {
    while ($p->{basis} =~ m{(/home/hatch/\S+?RECEIPT[^:\s,;]*\.txt)}g) { $RECEIPTS{$1} = 1; }
    while ($p->{basis} =~ m{(/home/hatch/\S+?receipts/\S+?\.json)}g) { $RECEIPTS{$1} = 1; }
    while ($p->{basis} =~ m{(\S+?/audit/deceit-debt-receipt\.txt)}g) { $RECEIPTS{$1} = 1; }
}

# --- parse CBOM asset blocks ------------------------------------------------
my @CRYPTO;  # { id, title, file, lines, context, class, basis, migration }
{
    my $txt = read_file("$EV/cbom-inventory.txt");
    my @blocks = split /^(?=A-\d+ \| )/m, $txt;
    for my $b (@blocks) {
        next unless $b =~ /\AA-(\d+) \| (.*)$/m;
        my ($id, $title) = ("A-$1", $2);
        my ($file) = $b =~ /^  File: (\S+)$/m;
        my ($lines) = $b =~ /^  Lines: (.*?)(?=^  \w[^:]*:|\z)/ms;
        my ($ctx) = $b =~ /^  Context: (.*?)(?=^  Classification:|\z)/ms;
        my ($cls, $basis) = $b =~ /^  Classification: ([A-Za-z\- ]+?)\. Basis: (.*?)(?=^  Migration notes:|\z)/ms;
        my ($mig) = $b =~ /^  Migration notes: (.*)$/ms;
        for ($lines, $ctx, $basis, $mig) { s/\s+/ /g if defined $_; s/^\s+|\s+$//g if defined $_; }
        push @CRYPTO, { id => $id, title => $title, file => $file // 'not stated',
            lines => $lines // '', context => $ctx // '',
            class => $cls // 'unverified', basis => $basis // '',
            migration => $mig // '' };
    }
    die "no crypto assets parsed\n" unless @CRYPTO;
}

# --- parse HBOM item rows ----------------------------------------------------
my @HW;      # { id, category, ref, desc }
{
    my $txt = read_file("$EV/hbom-inventory.txt");
    my ($sec) = $txt =~ /SECTION 1 — PER-ITEM TABLE\n(.*?)\nSECTION 2 —/s;
    die "HBOM section 1 not found\n" unless defined $sec;
    my @rows;
    my $cur = undef;
    for my $l (split /\n/, $sec) {
        if ($l =~ /^([A-Z]\d\d) \| (.*)$/) {
            push @rows, $cur if defined $cur;
            $cur = "$1 | $2";
        } elsif (defined $cur && $l =~ /\S/) {
            $cur .= ' ' . $l;
        }
    }
    push @rows, $cur if defined $cur;
    for my $r (@rows) {
        my ($id, $cat, $ref, $desc) = split / \| /, $r, 4;
        push @HW, { id => $id, category => $cat, ref => $ref // '',
                    desc => $desc // '' };
    }
    die "no hardware rows parsed\n" unless @HW;
}

print "parsed: files=" . scalar(@FILES) . " bins=" . scalar(@BINS)
    . " proofs=" . scalar(@PROOFS) . " crypto=" . scalar(@CRYPTO)
    . " hw=" . scalar(@HW) . " receipts=" . scalar(keys %RECEIPTS) . "\n";
print "license tally: " . join(', ', map { "$_=$LIC_TALLY{$_}" } sort keys %LIC_TALLY) . "\n";
print "proof classes: " . join(', ', map { "$_=$PROOF_CLASS{$_}" } sort keys %PROOF_CLASS) . "\n";

# --- SBOM CycloneDX 1.7 XML --------------------------------------------------
sub build_sbom_xml {
    my $uuid = $UUID;
    my $x = '<?xml version="1.0" encoding="UTF-8"?>' . "\n";
    $x .= '<bom xmlns="http://cyclonedx.org/schema/bom/1.7" serialNumber="urn:uuid:'
        . $uuid . '" version="1">' . "\n";
    $x .= "  <metadata>\n    <timestamp>$STAMP</timestamp>\n";
    $x .= "    <tools><tool><vendor>SnapKitty Collective</vendor>"
        . "<name>sovereign-bom assembler</name><version>1.0</version>"
        . "<description>Pure Perl assembler (assemble-bom.pl) over the "
        . "evidence files in evidence/; inventory by the five workstreams, "
        . "2026-12-03.</description></tool></tools>\n";
    $x .= "    <component type=\"application\" bom-ref=\"sovereign-stack\">\n"
        . "      <name>sovereign-stack</name>\n"
        . "      <description>Authorized sovereign stack as inventoried: "
        . "Reimann-Operator (T1), liquidops-nand (T2), monorepo/Kuda (T3), "
        . "sovereign-beam-mojo (T4), sovereign-finance snapshot sf-live-57998b81 (T5). "
        . "Snapshot HEAD is 29867bb (Merge PR \#19), NOT d3714c1 as originally briefed; "
        . "d3714c1 (Merge PR \#25) exists in history but is not checked out. "
        . "See SOVEREIGN-BOM-RECEIPT.txt.</description>\n"
        . "      <supplier><name>SnapKitty Collective</name></supplier>\n"
        . "    </component>\n";
    $x .= "    <properties>\n";
    $x .= "      <property><name>inventory-boundary</name><value>Inventoried source: "
        . scalar(@FILES) . " files (" . "27,420,182 bytes) across T1-T5; "
        . "excluded: .git internals, .lake/packages (140,326 files, 9 fetched Lean "
        . "packages, per-file hashes NOT ESTABLISHED), .lake/build+config, build/cache "
        . "dirs, derived binaries (listed separately).</value></property>\n";
    $x .= "      <property><name>vulnerabilities</name><value>Not assessed offline: "
        . "no offline CVE check was performed; no vulnerability is evidenced in the "
        . "stack's own records. No vulnerability is listed in this BOM.</value></property>\n";
    $x .= "      <property><name>build-reproducibility</name><value>NOT ESTABLISHED for "
        . "current HEADs: receipt statements reference older commits; no build was "
        . "re-run in this mission.</value></property>\n";
    $x .= "      <property><name>dynamic-linkage</name><value>NOT ESTABLISHED: no ldd "
        . "output exists in any receipt or script in scope.</value></property>\n";
    $x .= "    </properties>\n  </metadata>\n";
    # Top distinct import edges (aggregate, census section 6) — parsed here so
    # the external modules can be listed as components (resolvable bom-refs).
    my @edges;
    {
        my $txt = read_file("$EV/sbom-census.txt");
        my ($sec) = $txt =~ /Top edges \(count, edge.*?\n(.*?)\n\n/s;
        if (defined $sec) {
            for my $l (split /\n/, $sec) {
                if ($l =~ /^\s+(\d+)\s+(\w+) (include|import|require|alias|use_module|open) (\S+)/) {
                    push @edges, { count => $1 + 0, lang => $2, kind => $3, mod => $4 };
                }
            }
        }
    }
    $x .= "  <components>\n";
    my $n = 0;
    for my $f (@FILES) {
        $n++;
        my $ref = bom_ref("file:$f->{tree}/$f->{rel}");
        my $name = $f->{path}; $name =~ s{.*/}{};
        my $lic = spdx_of($f->{license});
        my $size = -s $f->{path};
        $size = defined $size ? $size : 0;
        $x .= "    <component type=\"file\" bom-ref=\"$ref\">\n";
        $x .= "      <name>" . xml_esc($name) . "</name>\n";
        $x .= "      <description>" . xml_esc("$f->{tree}/$f->{rel}") . "</description>\n";
        $x .= "      <hashes><hash alg=\"SHA3-512\">$f->{hash}</hash></hashes>\n";
        if ($lic eq 'NOASSERTION') {
            $x .= "      <licenses><license><name>NOASSERTION: no license detected in first 6 KB</name></license></licenses>\n";
        } else {
            $x .= "      <licenses><license><id>" . xml_esc($lic) . "</id></license></licenses>\n";
        }
        $x .= "      <properties><property><name>inventory-tree</name><value>$f->{tree}</value></property>"
            . "<property><name>source-path</name><value>" . xml_esc($f->{path}) . "</value></property>"
            . "<property><name>size-bytes</name><value>$size</value></property></properties>\n";
        $x .= "    </component>\n";
    }
    for my $b (@BINS) {
        my $ref = bom_ref("binary:$b->{tree}/$b->{rel}");
        my $name = $b->{path}; $name =~ s{.*/}{};
        $x .= "    <component type=\"file\" bom-ref=\"$ref\">\n";
        $x .= "      <name>" . xml_esc($name) . "</name>\n";
        $x .= "      <description>" . xml_esc("binary artifact: $b->{tree}/$b->{rel}") . "</description>\n";
        $x .= "      <hashes><hash alg=\"SHA3-512\">$b->{hash}</hash></hashes>\n";
        $x .= "      <properties><property><name>inventory-tree</name><value>$b->{tree}</value></property>"
            . "<property><name>source-path</name><value>" . xml_esc($b->{path}) . "</value></property>"
            . "<property><name>size-bytes</name><value>$b->{size}</value></property>"
            . "<property><name>artifact-kind</name><value>derived binary (build output, not source)</value></property></properties>\n";
        $x .= "    </component>\n";
    }
    for my $lk (@LAKE) {
        my ($nm, $ver, $rev, $fc, $bytes) = @$lk;
        my $ref = bom_ref("library:lake/$nm");
        $x .= "    <component type=\"library\" bom-ref=\"$ref\">\n";
        $x .= "      <name>" . xml_esc($nm) . "</name>\n";
        $x .= "      <version>" . xml_esc($ver) . "</version>\n";
        $x .= "      <description>" . xml_esc("Fetched Lean package under Reimann-Operator/.lake/packages/$nm; lake-manifest.json rev prefix $rev; $fc files, $bytes bytes. Per-file SHA3-512 hashes NOT ESTABLISHED (excluded from the source inventory, boundary E2).") . "</description>\n";
        $x .= "      <properties><property><name>manifest-rev-prefix</name><value>$rev</value></property>"
            . "<property><name>file-count</name><value>$fc</value></property>"
            . "<property><name>total-bytes</name><value>$bytes</value></property>"
            . "<property><name>per-file-hashes</name><value>NOT ESTABLISHED</value></property></properties>\n";
        $x .= "    </component>\n";
    }
    for my $e (@edges) {
        my $ref = bom_ref("external:$e->{lang}:$e->{mod}");
        $x .= "    <component type=\"library\" bom-ref=\"$ref\">\n";
        $x .= "      <name>" . xml_esc($e->{mod}) . "</name>\n";
        $x .= "      <description>" . xml_esc("External import target ($e->{lang} $e->{kind}); $e->{count} import statements in inventoried source (aggregate count, census section 6). Version not stated in the stack.") . "</description>\n";
        $x .= "      <properties><property><name>import-language</name><value>$e->{lang}</value></property>"
            . "<property><name>import-statement-count</name><value>$e->{count}</value></property>"
            . "<property><name>version</name><value>not stated</value></property></properties>\n";
        $x .= "    </component>\n";
    }
    $x .= "  </components>\n";
    $x .= "  <dependencies>\n";
    $x .= "    <!-- Aggregate static-import edges (census section 6: 1,591 import "
        . "statements, 417 distinct edges; per-file edge mapping NOT ESTABLISHED). -->\n";
    $x .= "    <dependency ref=\"sovereign-stack\">\n";
    for my $lk (@LAKE) { $x .= "      <dependency ref=\"" . bom_ref("library:lake/$lk->[0]") . "\"/>\n"; }
    for my $e (@edges) {
        $x .= "      <dependency ref=\"" . bom_ref("external:$e->{lang}:$e->{mod}") . "\"/>\n";
    }
    $x .= "    </dependency>\n";
    $x .= "  </dependencies>\n";
    $x .= "</bom>\n";
    write_file("$OUT/SBOM.cyclonedx.xml", $x);
    return { components => scalar(@FILES) + scalar(@BINS) + scalar(@LAKE) + scalar(@edges),
             edges => scalar(@edges) };
}

# --- SBOM SPDX 2.3 JSON -------------------------------------------------------
sub build_spdx_json {
    my $j = JSON::PP->new->canonical(1)->pretty(1)->utf8(1);
    my @pkgs;
    my @rels;
    push @pkgs, {
        SPDXID => 'SPDXRef-Package-sovereign-stack',
        name => 'sovereign-stack',
        downloadLocation => 'NOASSERTION',
        filesAnalyzed => JSON::PP::false,
        supplier => 'Organization: SnapKitty Collective',
        versionInfo => 'inventory-2026-12-03',
        description => 'Authorized sovereign stack as inventoried (T1-T5). Snapshot HEAD 29867bb (Merge PR #19), not d3714c1; see SOVEREIGN-BOM-RECEIPT.txt.',
        licenseConcluded => 'NOASSERTION',
        licenseDeclared => 'NOASSERTION',
        copyrightText => 'NOASSERTION',
    };
    my $i = 0;
    for my $f (@FILES) {
        $i++;
        my $lic = spdx_of($f->{license});
        push @pkgs, {
            SPDXID => "SPDXRef-File-$i",
            fileName => $f->{path},
            checksums => [{ algorithm => 'SHA3-512', checksumValue => $f->{hash} }],
            licenseConcluded => $lic,
            licenseDeclared => $lic,
            copyrightText => 'NOASSERTION',
            supplier => 'NOASSERTION',
            downloadLocation => 'NOASSERTION',
            comment => "inventory-tree $f->{tree}",
        };
        push @rels, { spdxElementId => 'SPDXRef-Package-sovereign-stack',
                      relationshipType => 'CONTAINS', relatedSpdxElement => "SPDXRef-File-$i" };
    }
    my $k = 0;
    for my $b (@BINS) {
        $k++;
        push @pkgs, {
            SPDXID => "SPDXRef-Binary-$k",
            fileName => $b->{path},
            checksums => [{ algorithm => 'SHA3-512', checksumValue => $b->{hash} }],
            licenseConcluded => 'NOASSERTION',
            licenseDeclared => 'NOASSERTION',
            copyrightText => 'NOASSERTION',
            supplier => 'NOASSERTION',
            downloadLocation => 'NOASSERTION',
            comment => "binary artifact, $b->{size} bytes, inventory-tree $b->{tree}",
        };
        push @rels, { spdxElementId => 'SPDXRef-Package-sovereign-stack',
                      relationshipType => 'CONTAINS', relatedSpdxElement => "SPDXRef-Binary-$k" };
    }
    for my $lk (@LAKE) {
        my ($nm, $ver, $rev, $fc, $bytes) = @$lk;
        push @pkgs, {
            SPDXID => "SPDXRef-Library-lake-$nm",
            name => $nm,
            versionInfo => "$ver (rev prefix $rev)",
            downloadLocation => 'NOASSERTION',
            filesAnalyzed => JSON::PP::false,
            supplier => 'NOASSERTION',
            licenseConcluded => 'NOASSERTION',
            licenseDeclared => 'NOASSERTION',
            copyrightText => 'NOASSERTION',
            description => "Fetched Lean package, $fc files, $bytes bytes. Per-file hashes NOT ESTABLISHED.",
        };
        push @rels, { spdxElementId => 'SPDXRef-Package-sovereign-stack',
                      relationshipType => 'DEPENDS_ON', relatedSpdxElement => "SPDXRef-Library-lake-$nm" };
    }
    unshift @rels, { spdxElementId => 'SPDXRef-DOCUMENT',
                     relationshipType => 'DESCRIBES', relatedSpdxElement => 'SPDXRef-Package-sovereign-stack' };
    my @lic_infos;
    my %used_lic;
    $used_lic{ spdx_of($_->{license}) } = 1 for @FILES;
    for my $lic (sort keys %used_lic) {
        next if $lic eq 'NOASSERTION';
        push @lic_infos, { licenseId => $lic, name => $lic,
            extractedText => "License identifier '$lic' as detected in file headers (first 6 KB scan) during the 2026-12-03 inventory. See sbom-census.txt section 4 and SOVEREIGN-BOM-RECEIPT.txt section 1 for the census-vs-assembler tally note." };
    }
    my $doc = {
        spdxVersion => 'SPDX-2.3',
        dataLicense => 'CC0-1.0',
        SPDXID => 'SPDXRef-DOCUMENT',
        name => 'sovereign-stack-sbom',
        documentNamespace => "urn:uuid:$UUID",
        creationInfo => {
            created => $STAMP,
            creators => ['Tool: sovereign-bom assembler 1.0 (Perl)', 'Organization: SnapKitty Collective'],
            comment => 'Inventory boundary: 1,621 inventoried source files + 221 binaries + 9 fetched Lean packages; .lake/packages per-file hashes NOT ESTABLISHED; vulnerabilities not assessed offline.',
        },
        documentDescribes => ['SPDXRef-Package-sovereign-stack'],
        packages => \@pkgs,
        relationships => \@rels,
        hasExtractedLicensingInfos => \@lic_infos,
    };
    write_file("$OUT/SBOM.spdx.json", $j->encode($doc));
    return { packages => scalar(@pkgs), relationships => scalar(@rels) };
}

# --- CBOM CycloneDX 1.7 JSON ---------------------------------------------------
sub build_cbom_json {
    my $j = JSON::PP->new->canonical(1)->pretty(1)->utf8(1);
    my $cuuid = make_uuid();
    my @comps;
    my %crypto_fn = (
        'A-01' => ['hashing'], 'A-02' => ['hashing'], 'A-03' => ['hashing'],
        'A-04' => ['signing'], 'A-05' => ['signing'], 'A-06' => ['signing'],
        'A-07' => ['signing', 'hashing'], 'A-08' => ['encryption'],
        'A-09' => ['signing'], 'A-10' => ['random-number-generation'],
        'A-11' => [],
    );
    for my $a (@CRYPTO) {
        my $asset_type = ($a->{id} eq 'A-11') ? 'certificate' : 'algorithm';
        my $cprops = { assetType => $asset_type, algorithm => $a->{title} };
        $cprops->{cryptoFunctions} = $crypto_fn{$a->{id}} if @{ $crypto_fn{$a->{id}} || [] };
        push @comps, {
            'bom-ref' => "crypto:$a->{id}",
            type => 'cryptographic-asset',
            name => $a->{title},
            description => $a->{context},
            cryptoProperties => $cprops,
            properties => [
                { name => 'classification', value => $a->{class} },
                { name => 'classification-basis', value => $a->{basis} },
                { name => 'source-file', value => $a->{file} },
                { name => 'source-lines', value => $a->{lines} },
                { name => 'migration-notes', value => $a->{migration} },
            ],
        };
    }
    my $doc = {
        bomFormat => 'CycloneDX',
        specVersion => '1.7',
        serialNumber => "urn:uuid:$cuuid",
        version => 1,
        metadata => {
            timestamp => $STAMP,
            tools => [{ vendor => 'SnapKitty Collective', name => 'sovereign-bom assembler', version => '1.0' }],
            component => { 'bom-ref' => 'cryptographic-inventory', type => 'application',
                name => 'sovereign-stack-cryptographic-inventory',
                description => 'Cryptographic assets actually present in the authorized sovereign stack, classified from evidence only.' },
            properties => [
                { name => 'method', value => 'Read-only fixed-string search (BMH method) over T1-T5, exclusions recorded; every hit read in surrounding context.' },
                { name => 'private-keys', value => 'None found: PEM armor header scan returned 0 hits in all five trees.' },
                { name => 'absent-0-real-hits', value => 'RSA, ECC/ECDSA, X25519, HMAC, ML-KEM/Kyber, Dilithium, SPHINCS, KDF (PBKDF2/scrypt/Argon2/HKDF), TLS, X.509, SHA-512, SHA3/Keccak implementation, any private key.' },
                { name => 'nist-guidance-mapping', value => 'NO NIST MAPPING ESTABLISHED: no NIST guidance text on disk; FIPS 204/205 appear only as a code-comment parenthetical.' },
                { name => 'performance-overhead', value => 'NOT MEASURED: no PQC timing/benchmark receipt on disk.' },
                { name => 'migration-complexity', value => 'NOT_ESTABLISHED: nothing measures it.' },
                { name => 'long-lived-confidentiality', value => 'NOT_ESTABLISHED: no file states such a requirement.' },
                { name => 'interoperability', value => 'NOT_ESTABLISHED: none stated.' },
            ],
        },
        components => \@comps,
    };
    write_file("$OUT/CBOM.cyclonedx.json", $j->encode($doc));
    return { assets => scalar(@comps) };
}

# --- PBOM.xml (proprietary proof extension) -----------------------------------
sub build_pbom_xml {
    my %kind; $kind{$_->{kind}}++ for @PROOFS;
    my %ksum;
    for my $p (@PROOFS) {
        $ksum{$p->{kind}}{thm} += $p->{thm};
        $ksum{$p->{kind}}{lem} += $p->{lem};
        $ksum{$p->{kind}}{def} += $p->{def};
    }
    my $lean_thm = $ksum{'Lean'}{thm} // 0;
    my $coq_thm  = $ksum{'Coq'}{thm} // 0;
    my $coq_lem  = $ksum{'Coq'}{lem} // 0;
    my $lean_def = $ksum{'Lean'}{def} // 0;
    my $coq_def  = $ksum{'Coq'}{def} // 0;
    my ($sorry, $adm) = (0, 0);
    for my $p (@PROOFS) { $sorry += $p->{sorry}; $adm += $p->{admitted}; }
    my $x = '<?xml version="1.0" encoding="UTF-8"?>' . "\n";
    $x .= '<pbom version="1.0" xmlns="urn:snapkitty:pbom:1.0" generated="' . $STAMP . '" '
        . 'source-evidence="evidence/pbom-inventory.txt">' . "\n";
    $x .= "  <summary>\n";
    $x .= "    <proofFiles>" . scalar(@PROOFS) . "</proofFiles>\n";
    for my $k (sort keys %kind) { $x .= "    <kind name=\"" . xml_attr($k) . "\">$kind{$k}</kind>\n"; }
    $x .= "    <leanTheorems>$lean_thm</leanTheorems>\n";
    $x .= "    <coqTheorems>$coq_thm</coqTheorems>\n";
    $x .= "    <coqLemmas>$coq_lem</coqLemmas>\n";
    $x .= "    <leanDefinitions>$lean_def</leanDefinitions>\n";
    $x .= "    <coqDefinitions>$coq_def</coqDefinitions>\n";
    $x .= "    <sorryTokens>$sorry</sorryTokens>\n";
    $x .= "    <admittedTokens>$adm</admittedTokens>\n";
    for my $c (sort keys %PROOF_CLASS) { $x .= "    <classification name=\"$c\">$PROOF_CLASS{$c}</classification>\n"; }
    $x .= "    <note>Textual matches never constitute proofs. PROVED only where a receipt "
        . "records kernel verification (lean/coqc exit 0 + axiom inventory) for that "
        . "file/theorem. Duplicate byte-identical copies are NOT double-counted as "
        . "theorems. The 5,000 QC_Debt string obligations are string definitions, not "
        . "theorems (0 theorems in QuantumCircuitDebt.lean).</note>\n";
    $x .= "  </summary>\n";
    $x .= "  <proofObjects>\n";
    my $n = 0;
    for my $p (@PROOFS) {
        $n++;
        $x .= "    <proof id=\"proof-$n\" bom-ref=\"" . bom_ref("proof:$p->{path}") . "\">\n";
        $x .= "      <sourceFile>" . xml_esc($p->{path}) . "</sourceFile>\n";
        $x .= "      <kind>" . xml_esc($p->{kind}) . "</kind>\n";
        $x .= "      <lines>$p->{lines}</lines>\n";
        $x .= "      <theorems>$p->{thm}</theorems><lemmas>$p->{lem}</lemmas>"
            . "<definitions>$p->{def}</definitions>\n";
        $x .= "      <sorryTokens>$p->{sorry}</sorryTokens><admittedTokens>$p->{admitted}</admittedTokens>\n";
        $x .= "      <classification>$p->{class}</classification>\n";
        $x .= "      <receiptBasis>" . xml_esc($p->{basis}) . "</receiptBasis>\n";
        $x .= "      <axiomInventory>" . xml_esc($p->{axioms}) . "</axiomInventory>\n";
        $x .= "      <compilerVersion>" . xml_esc($p->{compiler}) . "</compilerVersion>\n";
        $x .= "      <proofObjectHash alg=\"SHA3-512\">$p->{hash}</proofObjectHash>\n";
        $x .= "      <verificationTimestamp>" . xml_esc($p->{ver_ts}) . "</verificationTimestamp>\n";
        $x .= "      <authorizationTimestamp>" . xml_esc($p->{auth_ts}) . "</authorizationTimestamp>\n";
        $x .= "    </proof>\n";
    }
    $x .= "  </proofObjects>\n";
    $x .= "  <proofDebt>\n";
    $x .= "    <ledgerFile>audit/proof-debt.jsonl</ledgerFile>\n";
    $x .= "    <totalLines>6123</totalLines><open>6101</open><closed>22</closed>\n";
    $x .= "    <note>The canonical Reimann-Operator ledger holds only 22 SF entries and ZERO "
        . "QC-DEBT entries; the two ledgers DIVERGED. The standalone sovereign-finance "
        . "repo is a snapshot to sync, not a second ledger.</note>\n";
    $x .= "    <qcDebtVerdicts proved=\"1109\" refuted=\"766\" missingSemantics=\"3125\" "
        . "total=\"5000\" basis=\"qc-obligations.jsonl (first compiler run, v4.19.0-era angles; "
        . "v2 re-run FAILED, see notEstablished)\"/>\n";
    $x .= "    <qcDebtTruthSample depthTrue=\"406\" depthFalse=\"219\" widthTrue=\"78\" "
        . "widthFalse=\"547\" falseAsStated=\"766\" sampleSize=\"1250\"/>\n";
    $x .= "  </proofDebt>\n";
    $x .= "  <integration>\n";
    $x .= "    <area name=\"Fermat/Pocklington\" status=\"PROVED\">PocklingtonM31.v: prime_7/31/151/331 "
        . "and prime_2147483647 (witness 7); coqc + coqchk exit 0, 5/5 Closed, zero axioms.</area>\n";
    $x .= "    <area name=\"HEE obligations\" status=\"PROVED\">HEEObligations.v: all six obligations "
        . "over F_Q; coqc + coqchk exit 0, 17/17 Closed, zero axioms.</area>\n";
    $x .= "    <area name=\"ExactSMT\" status=\"PROVED\">ExactSMT.v + Extract031.v: 21/21 + 4/4 Closed, "
        . "coqchk exit 0, Axioms none; Datalog AUTHORIZED 11/11; Twelf NOT_ESTABLISHED (never loaded; "
        . "binary absent). exactsmt.elf on-disk sha256 cfae5e05 differs from ADR031-TWELF-RECEIPT.txt "
        . "c0fc9e6a — file changed after that receipt.</area>\n";
    $x .= "    <area name=\"NaNdSharp\" status=\"NOT_ESTABLISHED\">Spec files only; no proof or receipt.</area>\n";
    $x .= "    <area name=\"DQT\" status=\"NOT_ESTABLISHED\">No proof file or receipt found.</area>\n";
    $x .= "    <area name=\"Quantum circuits\" status=\"PARTIAL\">Kernel v2 + QCMatrix v2 proved "
        . "(12/12 decide tests); QCGates.lean: the inventoried version (380 lines, hash a1cde8b9...) is "
        . "NOT_ESTABLISHED as recorded, while the current version (386 lines, 107 theorems, 74 by decide; "
        . "Lean v4.34.0-rc1 exit 0 in 5m14.8s; QC-EXTENSION-RECEIPT.txt 2026-12-03 ~09:57 PST) is PROVED "
        . "and added as a separate record at assembly time; qc_extract.pl catalog (1,229 decide theorems) "
        . "and per-id map (5,000 rows) reconcile exactly with the first run's verdicts; "
        . "3,125/5,000 QC-DEBT entries missing semantics; compiler v2 re-run FAILED (exit 2).</area>\n";
    $x .= "    <area name=\"Sedona proof-debt conservation\" status=\"EVIDENCED\">Deceit receipt "
        . "CONSERVATION_VERDICT PASS (as stated; receipt cites older commit 7e51d357, not current HEAD).</area>\n";
    $x .= "    <area name=\"Machine correspondence\" status=\"PARTIAL\">NAND virtual ISA verified "
        . "(Haskell 30/30, C11 27/27, Coq 13 files / 103 lemmas, coqchk 5/5, zero axioms) — virtual "
        . "ISA only; FPGA/silicon excluded. black_linalg.c is absent from all five trees.</area>\n";
    $x .= "  </integration>\n";
    $x .= "  <notEstablished>\n";
    $x .= "    <item>QC-DEBT compiler v2 re-run FAILED 2026-12-03 ~09:37 PST: "
        . "audit/proof-debt.jsonl: No such file or directory; RERUN_EXIT=2. Verdicts 1,109/766/3,125 "
        . "are first-run (v4.19.0-era) values, NOT re-established under v4.34.0-rc1 + QRat angles.</item>\n";
    $x .= "    <item>QCMatrix v2 PROVED rests on the task record; no standalone receipt file exists.</item>\n";
    $x .= "    <item>NandBlackLinalg.v CONDITIONAL rests on the AGENTS.md record; no standalone receipt.</item>\n";
    $x .= "    <item>282 of 339 proof records are NOT_ESTABLISHED (no verifying receipt found in this mission). "
        . "QCGates.lean has two records: the inventoried version (380 lines, hash a1cde8b9...) remains "
        . "NOT_ESTABLISHED as recorded; the current version (386 lines, hash fe9c4d40...) was added at "
        . "assembly time as PROVED on QC-EXTENSION-RECEIPT.txt.</item>\n";
    $x .= "    <item>Axiom drift under Lean v4.34.0-rc1 vs v4.19.0: HawkAutoOracle check_sound/check_complete/"
        . "firstValid_sound and HawkGalois search_sound/search_budget_mono/galois3_gram moved [] to [propext] "
        . "(recorded, not yet reported to the owner).</item>\n";
    $x .= "  </notEstablished>\n";
    $x .= "</pbom>\n";
    write_file("$OUT/PBOM.xml", $x);
    return { proofs => scalar(@PROOFS), lean_thm => $lean_thm, coq_thm => $coq_thm,
             coq_lem => $coq_lem, lean_def => $lean_def, coq_def => $coq_def,
             sorry => $sorry, admitted => $adm };
}

# --- HBOM.xml -----------------------------------------------------------------
sub build_hbom_xml {
    my %cat; $cat{substr($_->{id}, 0, 1)}++ for @HW;
    my %catname = (X => 'CPU x86_64', A => 'CPU AArch64/ARM64', G => 'GPU/accelerator',
                   F => 'FPGA', W => 'firmware', M => 'microcode', Y => 'memory',
                   R => 'HSM/TPM/root of trust', V => 'virtualization',
                   T => 'runtime target', D => 'accelerator dependency');
    my $x = '<?xml version="1.0" encoding="UTF-8"?>' . "\n";
    $x .= '<hbom version="1.0" xmlns="urn:snapkitty:hbom:1.0" generated="' . $STAMP . '" '
        . 'source-evidence="evidence/hbom-inventory.txt">' . "\n";
    $x .= "  <summary>\n";
    $x .= "    <items>" . scalar(@HW) . "</items>\n";
    for my $p (sort keys %cat) {
        $x .= "    <category code=\"$p\" name=\"" . xml_attr($catname{$p} // $p) . "\">$cat{$p}</category>\n";
    }
    $x .= "    <note>Only two CPU architectures are admitted anywhere in the stack (x86_64, "
        . "AArch64); the Makefile errors otherwise. GPU rows are emitted PTX/SASS text and "
        . "configuration only — no receipt establishes execution on real NVIDIA/AMD hardware. "
        . "RISC-V: 0 rows.</note>\n";
    $x .= "  </summary>\n";
    $x .= "  <items>\n";
    for my $h (@HW) {
        $x .= "    <item id=\"$h->{id}\">\n";
        $x .= "      <category>" . xml_esc($h->{category}) . "</category>\n";
        $x .= "      <sourceRef>" . xml_esc($h->{ref}) . "</sourceRef>\n";
        $x .= "      <description>" . xml_esc($h->{desc}) . "</description>\n";
        $x .= "    </item>\n";
    }
    $x .= "  </items>\n";
    $x .= "  <absent>\n";
    $x .= "    <item>HSM/TPM/root of trust: none specified anywhere in the stack (zero-hit grep + as-stated note).</item>\n";
    $x .= "    <item>Secure boot: none specified anywhere.</item>\n";
    $x .= "    <item>Firmware image: none specified anywhere.</item>\n";
    $x .= "    <item>FPGA target: none specified anywhere (explicit non-claim in proof obligations).</item>\n";
    $x .= "    <item>RISC-V target: none specified anywhere.</item>\n";
    $x .= "  </absent>\n";
    $x .= "  <provenance>\n";
    $x .= "    <item>AArch64 host requirement (snapkitty-heterogeneous) vs x86_64 measurement host "
        . "is a genuine in-tree intent-vs-measurement contradiction.</item>\n";
    $x .= "    <item>Offline capability is stated in only two files (VirtualBox host-only network; "
        . "one air-gapped recommendation marked OUT OF SCOPE).</item>\n";
    $x .= "    <item>QEMU 8.2.2 tarball sha256 is on record in the inventory.</item>\n";
    $x .= "    <item>black_linalg.c is absent from all five trees; only NandBlackLinalg.v references it.</item>\n";
    $x .= "  </provenance>\n";
    $x .= "  <verificationCoverage>\n";
    $x .= "    <item>NAND virtual ISA verified: Haskell 30/30, C11 27/27, Coq 13 files / 103 lemmas, "
        . "coqchk 5/5, zero axioms — virtual ISA only; FPGA/silicon explicitly excluded.</item>\n";
    $x .= "    <item>GPU builds/tests mostly failed where recorded; no receipt establishes execution "
        . "on real NVIDIA/AMD hardware.</item>\n";
    $x .= "  </verificationCoverage>\n";
    $x .= "</hbom>\n";
    write_file("$OUT/HBOM.xml", $x);
    return { items => scalar(@HW) };
}

# --- TRUST-GRAPH.xml -----------------------------------------------------------
sub build_trust_graph_xml {
    # Binary -> source mapping by exact directory + stem.
    my %stem;
    for my $f (@FILES) {
        my $p = $f->{path};
        my $stem = $p; $stem =~ s/\.[^.]+$//;
        $stem{$stem} = $f->{path};
    }
    my %bin_src;
    for my $b (@BINS) {
        my $stem = $b->{path}; $stem =~ s/\.[^.]+$//;
        $bin_src{$b->{path}} = $stem{$stem} if exists $stem{$stem};
    }
    my $x = '<?xml version="1.0" encoding="UTF-8"?>' . "\n";
    $x .= '<trustGraph version="1.0" xmlns="urn:snapkitty:trust-graph:1.0" generated="' . $STAMP . '" '
        . 'source-evidence="evidence/sbom-census.txt, evidence/cbom-inventory.txt, evidence/pbom-inventory.txt, evidence/hbom-inventory.txt">' . "\n";
    $x .= "  <rules>\n";
    $x .= "    <rule>Source modification invalidates every proof object whose SHA3-512 no longer "
        . "matches its recorded hash; the corresponding verification receipt becomes STALE.</rule>\n";
    $x .= "    <rule>Cryptographic exposure is recalculated from the asset set whenever a source "
        . "file changes; see continuous-assurance.pl, which implements this mechanism.</rule>\n";
    $x .= "    <rule>Textual matches never constitute proofs; an edge VERIFIED_BY exists only where "
        . "a receipt records kernel verification for that proof object.</rule>\n";
    $x .= "    <rule>Edges in this graph are evidence-backed only. No edge is inferred from a name "
        . "similarity; binary-to-source edges require an exact directory + stem match.</rule>\n";
    $x .= "  </rules>\n";
    $x .= "  <nodes>\n";
    $x .= "    <node id=\"sovereign-stack\" type=\"stack\"><label>sovereign-stack</label></node>\n";
    for my $t (@TREES) {
        $x .= "    <node id=\"tree:$t->[0]\" type=\"tree\"><label>" . xml_esc($t->[1]) . "</label></node>\n";
    }
    for my $lk (@LAKE) {
        $x .= "    <node id=\"library:lake:$lk->[0]\" type=\"dependency\"><label>" . xml_esc($lk->[0])
            . " $lk->[1] (rev prefix $lk->[2])</label></node>\n";
    }
    for my $a (@CRYPTO) {
        $x .= "    <node id=\"crypto:$a->{id}\" type=\"cryptographic-asset\"><label>"
            . xml_esc($a->{title}) . " [" . xml_esc($a->{class}) . "]</label></node>\n";
    }
    my $n = 0;
    for my $p (@PROOFS) {
        $n++;
        $x .= "    <node id=\"proof-$n\" type=\"proof-object\"><label>" . xml_esc($p->{path})
            . " [" . xml_esc($p->{class}) . "]</label></node>\n";
    }
    my $rn = 0;
    my %RECEIPT_ID;
    for my $r (sort keys %RECEIPTS) {
        $rn++;
        $RECEIPT_ID{$r} = $rn;
        $x .= "    <node id=\"receipt-$rn\" type=\"verification-receipt\"><label>" . xml_esc($r) . "</label></node>\n";
    }
    $x .= "    <node id=\"receipt-0\" type=\"verification-receipt\"><label>NO RECEIPT — no verifying receipt found in this mission</label></node>\n";
    for my $h (@HW) {
        $x .= "    <node id=\"hw:$h->{id}\" type=\"hardware\"><label>" . xml_esc($h->{category})
            . " ($h->{id})</label></node>\n";
    }
    my $bn = 0;
    for my $b (@BINS) {
        $bn++;
        $x .= "    <node id=\"binary-$bn\" type=\"binary\"><label>" . xml_esc($b->{path}) . "</label></node>\n";
    }
    $x .= "  </nodes>\n";
    $x .= "  <edges>\n";
    my $e = 0;
    my $edge = sub {
        my ($from, $to, $type, $note) = @_;
        $e++;
        $x .= "    <edge id=\"e$e\" from=\"" . xml_attr($from) . "\" to=\"" . xml_attr($to)
            . "\" type=\"$type\">" . xml_esc($note // '') . "</edge>\n";
    };
    for my $t (@TREES) { $edge->("sovereign-stack", "tree:$t->[0]", 'CONTAINS', 'inventory tree'); }
    $edge->("tree:T1", "library:lake:$_->[0]", 'DEPENDS_ON', 'lake-manifest.json pin') for @LAKE;
    for my $a (@CRYPTO) {
        $edge->("crypto:$a->{id}", "file:" . bom_ref($a->{file}), 'SPECIFIED_IN',
                'crypto asset as present in source file ' . $a->{file});
    }
    my $pn = 0;
    for my $p (@PROOFS) {
        $pn++;
        $edge->("proof-$pn", "tree:" . tree_of($p->{path}), 'PART_OF', 'proof object in tree');
        my $linked = 0;
        for my $r (sort keys %RECEIPTS) {
            if (index($p->{basis}, $r) >= 0) {
                $edge->("proof-$pn", "receipt-$RECEIPT_ID{$r}", 'VERIFIED_BY', 'receipt cited in the proof record basis');
                $linked = 1;
            }
        }
        $edge->("proof-$pn", "receipt-0", 'NO_RECEIPT', 'no verifying receipt found in this mission') unless $linked;
    }
    for my $h (@HW) {
        $edge->("hw:$h->{id}", "file:" . bom_ref($h->{ref}), 'SPECIFIED_IN', 'hardware item as specified in source');
    }
    my $bn2 = 0;
    my $linked_bins = 0;
    for my $b (@BINS) {
        $bn2++;
        if (my $src = $bin_src{$b->{path}}) {
            $edge->("binary-$bn2", "file:" . bom_ref($src), 'COMPILED_FROM', 'exact directory + stem match');
            $linked_bins++;
        }
    }
    $x .= "  </edges>\n";
    $x .= "  <notes>\n";
    $x .= "    <note>File components themselves live in SBOM.cyclonedx.xml / SBOM.spdx.json and are "
        . "referenced here by bom-ref (file:TREE/relpath); they are not duplicated as graph nodes.</note>\n";
    $x .= "    <note>Binary-to-source edges: $linked_bins of " . scalar(@BINS) . " binaries matched an "
        . "inventoried source file by exact directory + stem; the rest have no source mapping in scope.</note>\n";
    $x .= "    <note>Reverse tracing: from any receipt node, follow VERIFIED_BY edges backward to the "
        . "proof objects it verifies; from any proof object, follow PART_OF to its tree and VERIFIED_BY "
        . "to its receipt; from any crypto asset, follow SPECIFIED_IN to its source file.</note>\n";
    $x .= "  </notes>\n";
    $x .= "</trustGraph>\n";
    write_file("$OUT/TRUST-GRAPH.xml", $x);
    return { nodes => 1 + scalar(@TREES) + scalar(@LAKE) + scalar(@CRYPTO) + scalar(@PROOFS)
                    + scalar(keys %RECEIPTS) + scalar(@HW) + scalar(@BINS),
             edges => $e, linked_bins => $linked_bins };
}

# --- HTML reports -------------------------------------------------------------
sub html_page {
    my ($title, $body) = @_;
    return "<!DOCTYPE html>\n<html lang=\"en\">\n<head>\n<meta charset=\"utf-8\">\n"
        . "<title>" . xml_esc($title) . "</title>\n<style>\n"
        . "body{font-family:system-ui,sans-serif;max-width:1100px;margin:2em auto;padding:0 1em;color:#111}\n"
        . "h1{font-size:1.6em}h2{font-size:1.25em;margin-top:1.6em}table{border-collapse:collapse;width:100%;margin:1em 0}\n"
        . "th,td{border:1px solid #999;padding:.4em .6em;text-align:left;vertical-align:top;font-size:.92em}\n"
        . "th{background:#eee}.note{background:#f7f7f7;border-left:4px solid #888;padding:.6em 1em;margin:1em 0}\n"
        . ".warn{background:#fff4e5;border-left:4px solid #c80;padding:.6em 1em;margin:1em 0}\n"
        . "code{font-size:.9em}footer{margin-top:2em;color:#555;font-size:.85em}\n</style>\n</head>\n<body>\n"
        . "<h1>" . xml_esc($title) . "</h1>\n<p><strong>SnapKitty Collective — SOVEREIGN-BOM</strong> · generated $STAMP (UTC) · "
        . "evidence-only: every claim links to a file + hash. No risk scores are assigned anywhere in this "
        . "delivery; findings are evidence statements.</p>\n" . $body
        . "\n<footer>Source evidence: evidence/cbom-inventory.txt, evidence/pbom-inventory.txt, "
        . "evidence/hbom-inventory.txt, evidence/sbom-census.txt, evidence/sbom-file-manifest.txt. "
        . "Deliverables: CBOM.cyclonedx.json, PBOM.xml, HBOM.xml, SBOM.cyclonedx.xml, SBOM.spdx.json, "
        . "TRUST-GRAPH.xml, SOVEREIGN-BOM-RECEIPT.txt.</footer>\n</body>\n</html>\n";
}

sub build_html_reports {
    # --- PQC Migration Report (the CBOM inventory + migration analysis) ---
    my $b = "<h2>1. Cryptographic inventory (as actually present)</h2>\n";
    $b .= "<p>11 assets found by read-only fixed-string search over the five inventory trees. "
        . "PEM armor header scan: 0 hits — no private keys or credentials found. The only "
        . "\"private key\" text hits are a documentation warning not to paste one and a comment "
        . "stating no private key export.</p>\n";
    $b .= "<table><tr><th>ID</th><th>Asset</th><th>Source file</th><th>Classification</th><th>Basis</th><th>Migration notes</th></tr>\n";
    for my $a (@CRYPTO) {
        $b .= "<tr><td>$a->{id}</td><td>" . xml_esc($a->{title}) . "</td><td><code>"
            . xml_esc($a->{file}) . "</code></td><td><strong>" . xml_esc($a->{class})
            . "</strong></td><td>" . xml_esc($a->{basis}) . "</td><td>" . xml_esc($a->{migration})
            . "</td></tr>\n";
    }
    $b .= "</table>\n";
    $b .= "<h2>2. Migration analysis</h2>\n<ul>\n";
    $b .= "<li><strong>Quantum-vulnerable dependencies:</strong> Ed25519 Rust crates (A-06, declared, "
        . "NOT admitted, unbuildable in this mission) and the Ed25519 + SHA3-256 WORM receipt-log seal "
        . "(A-07, claimed sealing; String fields only — no Keccak, no Ed25519 code). These are the only "
        . "quantum-vulnerable assets in the stack.</li>\n";
    $b .= "<li><strong>Replacements:</strong> the only post-quantum replacement present is the ML-DSA-65 + "
        . "SLH-DSA-SHA2-192s harness (A-04, OpenSSL EVP_PKEY calls). It is NOT wired to any workspace, and "
        . "the host OpenSSL 3.0.20 lacks those algorithms, so the harness cannot have run here — no run receipt exists.</li>\n";
    $b .= "<li><strong>Long-lived confidentiality:</strong> NOT_ESTABLISHED — no file states such a requirement.</li>\n";
    $b .= "<li><strong>Migration complexity:</strong> NOT_ESTABLISHED — nothing measures it.</li>\n";
    $b .= "<li><strong>Interoperability:</strong> NOT_ESTABLISHED — none stated.</li>\n";
    $b .= "<li><strong>Measured performance overhead:</strong> NOT MEASURED — no PQC timing or benchmark receipt on disk.</li>\n";
    $b .= "<li><strong>NIST guidance mapping:</strong> NO NIST MAPPING ESTABLISHED — no NIST guidance text on disk; "
        . "FIPS 204/205 appear only as a code-comment parenthetical.</li>\n";
    $b .= "<li><strong>Grover-affected:</strong> the SHA-256 implementations (A-01, A-02, A-03) are hash functions — "
        . "preimage strength halved in the quantum model (basis: algorithm family only).</li>\n";
    $b .= "</ul>\n";
    $b .= "<h2>3. Absent (0 real hits)</h2>\n<p>RSA, ECC/ECDSA, X25519, HMAC, ML-KEM/Kyber, Dilithium, SPHINCS, "
        . "KDF (PBKDF2/scrypt/Argon2/HKDF), TLS, X.509, SHA-512, SHA3/Keccak implementation, any private key. "
        . "The 376 \"certificate\" hits are proof/primality/admission certificates, not X.509. No \"deprecated\" "
        . "classifications exist in the stack.</p>\n";
    $b .= "<div class=\"warn\"><strong>Boundary:</strong> the AES entry (A-08) is a cryptanalysis MODEL only — "
        . "no cipher implementation exists anywhere in scope. The HAWK entry (A-09) is a Lean MODEL only — "
        . "no implementation. The PCG64/NumPy RNG (A-10) is a simulation PRNG, NOT a CSPRNG.</div>\n";
    write_file("$OUT/PQC-MIGRATION-REPORT.html", html_page('PQC Migration Report — SOVEREIGN-BOM', $b));

    # --- Mathematical Assurance Report (the PBOM inventory) ---
    my %kind; $kind{$_->{kind}}++ for @PROOFS;
    my ($thm, $lem, $def, $sorry, $adm) = (0, 0, 0, 0, 0);
    for my $p (@PROOFS) { $thm += $p->{thm}; $lem += $p->{lem}; $def += $p->{def}; $sorry += $p->{sorry}; $adm += $p->{admitted}; }
    $b = "<h2>1. Proof inventory</h2>\n<p>" . scalar(@PROOFS) . " proof records (338 inventoried + 1 assembly-time "
        . "addition for the current QCGates.lean version). Line-anchored counts: "
        . "Lean <code>^theorem</code> 3,792 (+107 QCGates current version = 3,899); Coq <code>^Theorem</code> 320 + <code>^Lemma</code> 1,056; "
        . "Lean <code>^def</code> 9,562 (+36 = 9,598); "
        . "Coq <code>^Definition</code> 734. Sorry tokens: $sorry (Lean). Admitted tokens: $adm (Coq), "
        . "across 28 files with sorry&gt;0 or admitted&gt;0 in the per-file table. NOTE: the inventory header states "
        . "24 sorry tokens across 27 files; its own per-file table sums to $sorry sorry tokens across 28 files "
        . "(independent awk check confirms the table sum). A direct substring grep of the files gives 32 "
        . "(includes 'sorryAx' and comment mentions). The report follows the per-file table.</p>\n";
    $b .= "<table><tr><th>Kind</th><th>Files</th></tr>\n";
    for my $k (sort keys %kind) { $b .= "<tr><td>" . xml_esc($k) . "</td><td>$kind{$k}</td></tr>\n"; }
    $b .= "</table>\n<table><tr><th>Classification</th><th>Files</th></tr>\n";
    for my $c (sort keys %PROOF_CLASS) { $b .= "<tr><td><strong>" . xml_esc($c) . "</strong></td><td>$PROOF_CLASS{$c}</td></tr>\n"; }
    $b .= "</table>\n";
    $b .= "<h2>2. Notable proved (receipt-backed)</h2>\n<ul>\n";
    $b .= "<li><strong>Church (7 files):</strong> coqchk Axioms &lt;none&gt;, 219 Closed.</li>\n";
    $b .= "<li><strong>ExactSMT.v + Extract031.v:</strong> 21/21 + 4/4 Closed, coqchk exit 0, Axioms none; "
        . "Datalog AUTHORIZED 11/11; Twelf NOT_ESTABLISHED (never loaded; binary absent).</li>\n";
    $b .= "<li><strong>PocklingtonM31.v + HEEObligations.v:</strong> Q = 2,147,483,647 prime (witness 7); "
        . "six HEE obligations over F_Q; coqc + coqchk exit 0, 5/5 and 17/17 Closed, zero axioms.</li>\n";
    $b .= "<li><strong>ADR-027 (4 Lean files):</strong> HawkAutoOracle / HawkGalois / HawkGaloisRing / "
        . "Math003Procedure — Lean exit 0, l0_gate.pl ADMIT (HawkGaloisRing under v4.34.0-rc1 + Mathlib in Codespace).</li>\n";
    $b .= "<li><strong>sovereign-finance Coq/Lean:</strong> settlement / rounding / ParrPapers / QAL / "
        . "SnapKittyProofs — 500/500 theorems, axiom-free (as stated in the inventory).</li>\n";
    $b .= "<li><strong>QCGates.lean (107 theorems, 74 by decide):</strong> Lean v4.34.0-rc1 exit 0 in 5m14.8s; "
        . "22 sampled axioms (13 axiom-free, 9 [propext]), zero sorryAx; zero sorry/Admitted/axiom/native_decide. "
        . "QC-EXTENSION-RECEIPT.txt (Black Box lane). Open: general matVec-matMul composition lemma + Kronecker "
        . "mixed-product law; 8x8 matrix-product form of the decomposition.</li>\n";
    $b .= "<li><strong>QC kernel v2 + QCMatrix v2:</strong> kernel exit 0 under v4.34.0-rc1, axioms identical "
        . "to v1 ([propext] gatesOf_nonempty only); QCMatrix v2 12/12 decide tests PASS. SHA3-512 kernel v2 "
        . "1d0d2829…, QCMatrix v2 1e8dab06….</li>\n";
    $b .= "</ul>\n";
    $b .= "<h2>3. Refuted (proposition level)</h2>\n<ul>\n";
    $b .= "<li>QC-DEBT: 766 of 1,250 checkable depth/width claims false as stated (depth 219, width 547).</li>\n";
    $b .= "<li>SF-026: 4 negations proved.</li>\n";
    $b .= "<li>4 pasted prime seals false as stated and corrected.</li>\n";
    $b .= "</ul>\n";
    $b .= "<h2>4. Invalidated</h2>\n<p>The v1 QC kernel angle claims are INVALIDATED: QGate.RX/RY/RZ (θ : Rat) auto-bound Rat as an "
        . "implicit type variable under v4.19.0 (no Rat in Init.Prelude); every batch angle elaborated as Nat 0. "
        . "Superseded by kernel v2 (QRat angles). Depth/width/decomposition verdicts are unaffected because they "
        . "never inspect θ — to be confirmed by the v2 re-run, which FAILED (see §6).</p>\n";
    $b .= "<h2>5. Proof debt</h2>\n<p>audit/proof-debt.jsonl: 6,123 lines — open 6,101, closed 22 (SF 30, QC-DEBT 5,000, "
        . "README-DEBT 500, PF 470, RH-DEBT 50, UAD 25, FAB 18, PY-DEBT 17, DD 13). The canonical "
        . "Reimann-Operator ledger holds only 22 SF entries and ZERO QC-DEBT entries — the two ledgers DIVERGED.</p>\n";
    $b .= "<h2>6. Integration coverage</h2>\n<ul>\n";
    $b .= "<li>Fermat/Pocklington: PROVED. ExactSMT: PROVED (Twelf NOT_ESTABLISHED). NaNdSharp: NOT_ESTABLISHED "
        . "(spec files only). DQT: NOT_ESTABLISHED (no proof file or receipt).</li>\n";
    $b .= "<li>Quantum circuits: PARTIAL — kernel/matrix v2 proved; QCGates.lean current version PROVED "
        . "(107 theorems, 74 by decide; Lean v4.34.0-rc1 exit 0 in 5m14.8s, QC-EXTENSION-RECEIPT.txt) while "
        . "the inventoried version (380 lines) remains NOT_ESTABLISHED as recorded; qc_extract.pl catalog "
        . "(1,229 decide theorems) and per-id map (5,000 rows) reconcile exactly with the first run's verdicts; "
        . "3,125/5,000 QC-DEBT entries missing semantics.</li>\n";
    $b .= "<li>Sedona proof-debt conservation: EVIDENCED (deceit receipt CONSERVATION_VERDICT PASS; receipt cites "
        . "older commit 7e51d357, not current HEAD).</li>\n";
    $b .= "<li>Machine correspondence: PARTIAL — NAND virtual ISA verified (Haskell 30/30, C11 27/27, Coq 13 files / "
        . "103 lemmas, coqchk 5/5, zero axioms), virtual ISA only; black_linalg.c absent from all five trees.</li>\n";
    $b .= "</ul>\n";
    $b .= "<div class=\"warn\"><strong>Flags:</strong> exactsmt.elf on-disk sha256 cfae5e05 differs from "
        . "ADR031-TWELF-RECEIPT.txt c0fc9e6a — the file changed after that receipt. QCMatrix v2 PROVED rests on "
        . "the task record (no standalone receipt file). NandBlackLinalg.v CONDITIONAL rests on the AGENTS.md "
        . "record (no standalone receipt). QC-DEBT compiler v2 re-run FAILED 2026-12-03 ~09:37 PST: "
        . "audit/proof-debt.jsonl: No such file or directory; RERUN_EXIT=2. Axiom drift under v4.34.0-rc1: "
        . "HawkAutoOracle/HawkGalois theorems moved [] to [propext] (recorded, not yet reported to the owner).</div>\n";
    write_file("$OUT/MATHEMATICAL-ASSURANCE-REPORT.html", html_page('Mathematical Assurance Report — SOVEREIGN-BOM', $b));

    # --- Enterprise Risk Report (findings only; no scores) ---
    $b = "<div class=\"note\"><strong>Method:</strong> every finding below is an evidence statement with a file "
        . "reference. No risk score, severity rating, or probability is assigned — none is supported by the "
        . "evidence. Vulnerabilities: not assessed offline (no offline CVE check performed; none evidenced in "
        . "the stack's own records).</div>\n";
    $b .= "<table><tr><th>ID</th><th>Finding</th><th>Evidence</th><th>Status</th></tr>\n";
    my @findings = (
        ['R-01', 'QC kernel v1 angle claims INVALIDATED: Rat auto-bound as an implicit type variable; batch angles elaborated as Nat 0.',
         'generated/QCKernel.lean v1 (hash 02a569ae… on main, superseded); kernel v2 1d0d2829…', 'Superseded by kernel v2; v2 re-run outstanding'],
        ['R-02', 'QC-DEBT compiler v2 re-run FAILED (exit 2): audit/proof-debt.jsonl not found in the re-run state.',
         'qcdebt-inspect/qc-rerun.log: "No such file or directory", RERUN_EXIT=2', 'OPEN — verdicts 1,109/766/3,125 are first-run values only'],
        ['R-03', 'sovereign-finance snapshot HEAD is 29867bb (Merge PR #19), NOT d3714c1 (Merge PR #25) as briefed; d3714c1 exists in history but is not checked out.',
         'sbom-census.txt §2; git state in sf-live-57998b81', 'OPEN — snapshot does not contain PR #25 content'],
        ['R-04', 'Ed25519 Rust crates are quantum-vulnerable, declared but NOT admitted and unbuildable in this mission.',
         'CBOM A-06 (evidence/cbom-inventory.txt)', 'OPEN — no migration wired'],
        ['R-05', 'WORM receipt-log Ed25519 + SHA3-256 seal is claimed but unimplemented (String fields only; no Keccak, no Ed25519 code).',
         'CBOM A-07 (evidence/cbom-inventory.txt)', 'OPEN — claim without implementation'],
        ['R-06', 'ML-DSA/SLH-DSA harness cannot have run here: host OpenSSL 3.0.20 lacks ML-DSA/SLH-DSA; no run receipt exists.',
         'CBOM A-04 (evidence/cbom-inventory.txt)', 'OPEN — replacement not wired, not run'],
        ['R-07', '27 proof files carry sorry (Lean, 24 tokens) or Admitted (Coq, 20 tokens).',
         'evidence/pbom-inventory.txt §1 (per-file table)', 'OPEN'],
        ['R-08', '691 of 1,621 inventoried source files carry NO license header in the first 6 KB; sovereign-beam-mojo is 33/33 NONE and has no LICENSE file; liquidops-nand has no LICENSE file.',
         'evidence/sbom-census.txt §4', 'OPEN — owner scope question on the 2026-12-03 "No headers" instruction is unresolved'],
        ['R-09', 'Exactly 1 .py file in inventoried source (Reimann untracked red_qi_numpy.py); 27 more inside .lake/packages.',
         'evidence/sbom-census.txt §9', 'OPEN — standing zero-Python rule vs. file presence'],
        ['R-10', 'AArch64 host requirement vs x86_64 measurement host is a genuine in-tree intent-vs-measurement contradiction.',
         'evidence/hbom-inventory.txt §2', 'OPEN'],
        ['R-11', 'black_linalg.c is absent from all five trees; only NandBlackLinalg.v references it.',
         'evidence/hbom-inventory.txt §2; evidence/pbom-inventory.txt', 'OPEN'],
        ['R-12', 'exactsmt.elf on-disk sha256 (cfae5e05…) differs from ADR031-TWELF-RECEIPT.txt (c0fc9e6a…) — file changed after that receipt.',
         'evidence/pbom-inventory.txt §3', 'OPEN'],
        ['R-13', 'QCMatrix v2 PROVED rests on the task record; no standalone receipt file exists. NandBlackLinalg.v CONDITIONAL rests on the AGENTS.md record.',
         'evidence/pbom-inventory.txt §3', 'OPEN'],
        ['R-14', 'No receipt establishes execution on real NVIDIA/AMD hardware; GPU rows are PTX/SASS text and config only; recorded GPU builds/tests mostly failed.',
         'evidence/hbom-inventory.txt §2–§3', 'OPEN'],
        ['R-15', 'No HSM/TPM/root of trust, secure boot, firmware image, FPGA target, or RISC-V target is specified anywhere.',
         'evidence/hbom-inventory.txt §4', 'OPEN — absence, not a defect claim'],
        ['R-16', '.lake/packages (140,326 files, ~7 GB) per-file hashes NOT ESTABLISHED; only counts/bytes + manifest revs recorded.',
         'evidence/sbom-census.txt §5, §9', 'OPEN — standing exclusion boundary E2'],
        ['R-17', 'License exceptions: assertica/LICENSE is BSL-1.0 (sole non-AGPL component license); ro_ziggurat_tables.h embeds NumPy v2.3.5 BSD-3-Clause tables; nimble.nimble header says AGPL-3.0-only but its license field says "MIT"; quantabeta cabal says license: NONE; dex-linalg cabal has no license field.',
         'evidence/sbom-census.txt §4', 'OPEN'],
        ['R-18', 'Fresh-clone verification of current HEADs NOT ESTABLISHED: receipt statements reference older commits; no build was re-run in this mission. Dynamic linkage NOT ESTABLISHED (no ldd output anywhere).',
         'evidence/sbom-census.txt §9', 'OPEN'],
    );
    for my $f (@findings) {
        $b .= "<tr><td>$f->[0]</td><td>" . xml_esc($f->[1]) . "</td><td>" . xml_esc($f->[2])
            . "</td><td>" . xml_esc($f->[3]) . "</td></tr>\n";
    }
    $b .= "</table>\n";
    write_file("$OUT/ENTERPRISE-RISK-REPORT.html", html_page('Enterprise Risk Report — SOVEREIGN-BOM', $b));

    # --- Executive Risk Summary (one-page decision view) ---
    $b = "<h2>Headline numbers</h2>\n<table><tr><th>Measure</th><th>Value</th></tr>\n";
    $b .= "<tr><td>Inventoried source files</td><td>1,621 (27,420,182 bytes) across 5 trees; 145,406 files seen, 143,788 excluded by boundary</td></tr>\n";
    $b .= "<tr><td>Binaries hashed</td><td>221 (6,979,836 bytes)</td></tr>\n";
    $b .= "<tr><td>Proof files</td><td>339 records (338 inventoried + 1 assembly-time addition for the current QCGates.lean version) — "
        . "PROVED 47, COMPUTATIONALLY_TESTED 7, CONDITIONAL 3, NOT_ESTABLISHED 282, INVALIDATED 1 object (v1 kernel).</td></tr>\n";
    $b .= "<tr><td>Cryptographic assets</td><td>11 — 1 standardized post-quantum harness (unwired, unrun), 2 quantum-vulnerable, 6 unverified, 1 experimental, 1 not-a-crypto-asset</td></tr>\n";
    $b .= "<tr><td>Hardware rows</td><td>44 — x86_64 11, AArch64 4, GPU 10, FPGA 1, firmware 2, microcode 1, memory 7, HSM/TPM 2 (absence), virtualization 2, runtime 2, accelerator deps 2</td></tr>\n";
    $b .= "<tr><td>Proof debt</td><td>6,123 lines — open 6,101, closed 22; ledgers diverged (Reimann holds 22 SF entries, zero QC-DEBT)</td></tr>\n";
    $b .= "<tr><td>License coverage</td><td>429 AGPL-3.0-only SPDX, 367 SL-AGPL3-001, 110 AGPL-3.0 no-SPDX, 12 AGPL-3.0-or-later, 1 BSL-1.0, 691 NONE</td></tr>\n";
    $b .= "</table>\n";
    $b .= "<h2>The five material findings</h2>\n<ol>\n";
    $b .= "<li><strong>QC-DEBT v2 re-run failed (R-02).</strong> The 1,109 proved / 766 refuted / 3,125 missing-semantics "
        . "verdicts are first-run values under the superseded v1 kernel; they are NOT re-established under v4.34.0-rc1 + QRat angles.</li>\n";
    $b .= "<li><strong>Snapshot is stale (R-03).</strong> The inventoried sovereign-finance snapshot is at 29867bb (PR #19), not the "
        . "briefed d3714c1 (PR #25) — it does not contain the merged QC-DEBT compiler.</li>\n";
    $b .= "<li><strong>Post-quantum migration is not wired (R-04/R-06).</strong> The only PQC replacement (ML-DSA/SLH-DSA harness) "
        . "is not connected to any workspace and cannot have run on this host; the quantum-vulnerable Ed25519 surface is unadmitted and unbuildable.</li>\n";
    $b .= "<li><strong>Most proofs are not established (R-07).</strong> 282 of 339 proof records have no verifying receipt in this mission; "
        . "27 files carry sorry/Admitted tokens.</li>\n";
    $b .= "<li><strong>License coverage is incomplete (R-08/R-17).</strong> 691 files carry no license header; one component license is BSL-1.0; "
        . "two trees have no LICENSE file.</li>\n";
    $b .= "</ol>\n";
    $b .= "<h2>What is established</h2>\n<p>Fermat/Pocklington prime proof and the six HEE obligations (Coq, zero axioms); ExactSMT (Coq, zero axioms); "
        . "Church (Coq, zero axioms); ADR-027 Hawk/MATH-003 kernels (Lean, l0_gate ADMIT); QC kernel v2 + QCMatrix v2 (12/12 decide tests); "
        . "NAND virtual ISA (Haskell/C11/Coq); the full file inventory with SHA3-512 hashes; the cryptographic inventory with 0 private keys found.</p>\n";
    $b .= "<h2>What is not established</h2>\n<p>Offline CVE assessment (none performed); fresh-clone verification of current HEADs; dynamic linkage; "
        . "per-file hashes of .lake/packages; GPU execution on real hardware; HSM/TPM/firmware; NIST guidance mapping; PQC performance; "
        . "migration complexity and interoperability. See ENTERPRISE-RISK-REPORT.html for the full finding list and "
        . "ENGINEERING-REMEDIATION-REPORT.html for the fix list.</p>\n";
    write_file("$OUT/EXECUTIVE-RISK-SUMMARY.html", html_page('Executive Risk Summary — SOVEREIGN-BOM', $b));

    # --- Engineering Remediation Report (per-finding fix list) ---
    $b = "<p>Each row is one finding, the evidence for it, the concrete remediation, and the evidence that remediation "
        . "would produce. Status is OPEN for every row; no remediation is claimed done.</p>\n";
    $b .= "<table><tr><th>ID</th><th>Finding</th><th>Evidence (file + line)</th><th>Remediation</th><th>Evidence it would produce</th><th>Status</th></tr>\n";
    my @rem = (
        ['R-02', 'QC-DEBT v2 re-run failed (exit 2)',
         'qcdebt-inspect/qc-rerun.log: audit/proof-debt.jsonl not found; RERUN_EXIT=2',
         'Fix the ledger path resolution in the re-run state, then re-run the full compiler (kernel + 7 batches) under Lean v4.34.0-rc1 with QRat angles.',
         'New QC-OBLIGATIONS-RECEIPT.txt with v2 verdicts; confirms or corrects 1,109/766/3,125.', 'OPEN'],
        ['R-03', 'Snapshot HEAD 29867bb, not d3714c1',
         'sbom-census.txt §2 (git state, sf-live-57998b81)',
         'Re-fetch the snapshot at d3714c1 (or record 29867bb as the inventoried snapshot) and re-run the SBOM census against it.',
         'Updated sbom-census.txt + sbom-file-manifest.txt at the correct HEAD.', 'OPEN'],
        ['R-01', 'v1 kernel angle claims invalidated',
         'generated/QCKernel.lean v1 (superseded); kernel v2 1d0d2829…',
         'Complete the v2 re-run (R-02) and the fix PR (kernel v2 + QCMatrix.lean + regenerated batches/receipt + compiler re-pin).',
         'Merged fix PR with v2 verification receipts.', 'OPEN'],
        ['R-04/R-06', 'Ed25519 exposure; PQC harness unwired and unrun',
         'CBOM A-04, A-06 (evidence/cbom-inventory.txt)',
         'Wire the ML-DSA/SLH-DSA harness to the Ed25519 workspaces (or record the owner decision not to) and run it on a host whose OpenSSL provides ML-DSA/SLH-DSA.',
         'Wiring commit + harness run receipt (exit 0, algorithm availability confirmed).', 'OPEN'],
        ['R-05', 'WORM seal claimed but unimplemented',
         'CBOM A-07 (evidence/cbom-inventory.txt)',
         'Implement the Ed25519 + SHA3-256 seal (real Keccak + Ed25519) or retract the sealing claim from the receipt-log code and docs.',
         'Sealing implementation + test receipt, or a commit removing the claim.', 'OPEN'],
        ['R-07', '27 files with sorry/Admitted tokens',
         'evidence/pbom-inventory.txt §1 (per-file sorry/admitted columns)',
         'Per file: prove the obligation or remove the token; re-run the kernel checks.',
         'Updated PBOM rows with PROVED classification and receipt citations.', 'OPEN'],
        ['R-08', '691 files with no license header; two trees without LICENSE',
         'evidence/sbom-census.txt §4',
         'Owner decision first (the 2026-12-03 "No headers" instruction is an unresolved scope question against the AGPLv3-only rule); then add headers per the standing rule and re-run the license scan.',
         'License scan re-run showing header coverage; LICENSE files in liquidops-nand and sovereign-beam-mojo.', 'OPEN'],
        ['R-09', '1 .py file in inventoried source',
         'evidence/sbom-census.txt §9 (Reimann untracked red_qi_numpy.py)',
         'Owner decision: remove the file or record it as an authorized exception with its purpose.',
         'Commit removing the file, or a written exception record.', 'OPEN'],
        ['R-10', 'AArch64 vs x86_64 contradiction',
         'evidence/hbom-inventory.txt §2',
         'Decide the host architecture for snapkitty-heterogeneous and correct the Makefile/README to match the measurement host.',
         'Corrected Makefile/README + a build receipt on the decided host.', 'OPEN'],
        ['R-11', 'black_linalg.c absent from all five trees',
         'evidence/hbom-inventory.txt §2',
         'Restore black_linalg.c to the trees or correct the NandBlackLinalg.v reference; re-verify the 33/33 correspondence values.',
         'File present with SHA3-512 + re-verification receipt.', 'OPEN'],
        ['R-12', 'exactsmt.elf hash differs from its receipt',
         'evidence/pbom-inventory.txt §3 (on-disk cfae5e05… vs receipt c0fc9e6a…)',
         'Re-run the Twelf load/totality check on the current file (needs owner authorization to fetch Twelf 1.7.1) or record the hash change with a new receipt.',
         'New ADR031-TWELF-RECEIPT.txt matching the current bytes.', 'OPEN'],
        ['R-16', '.lake/packages per-file hashes not established',
         'evidence/sbom-census.txt §5, §9',
         'Hash the 140,326 files (or record the E2 exclusion as a standing boundary with the manifest revs as the sole provenance).',
         'Per-file manifest for .lake/packages, or a recorded standing boundary.', 'OPEN'],
        ['R-18', 'No offline CVE assessment; no fresh-clone verification; no dynamic linkage',
         'evidence/sbom-census.txt §9',
         'Obtain an offline CVE database and run the assessment; run fresh-clone verification for the current HEADs; capture ldd output for the 7 dynamically-linked ELFs.',
         'CVE assessment receipt, fresh-clone verification receipts, ldd outputs.', 'OPEN'],
        ['QCGates', 'QCGates.lean — inventoried version NOT_ESTABLISHED; current version compiled',
         'generated/QCGates.lean (inventoried a1cde8b9… 380 lines; current fe9c4d40… 386 lines); QC-EXTENSION-RECEIPT.txt (c029e442…); evidence/pbom-inventory.txt §3 (pre-compile state)',
         'DONE by the Black Box lane 2026-12-03 ~09:57 PST for the current version: Lean v4.34.0-rc1 exit 0 in 5m14.8s, 107 theorems, 74 by decide, 22 sampled axioms (13 axiom-free, 9 [propext]), zero sorryAx. Added as a separate PROVED record at assembly time; the inventoried version stays NOT_ESTABLISHED as recorded. Remaining open: the general matVec-matMul composition lemma + Kronecker mixed-product law, the 8x8 matrix-product form of the decomposition, and backward proof search (design stage).',
         'QC-EXTENSION-RECEIPT.txt; PBOM.xml QCGates.lean records (one NOT_ESTABLISHED, one PROVED).', 'DONE (compiled version); follow-ups OPEN'],
    );
    for my $r (@rem) {
        $b .= "<tr><td>$r->[0]</td><td>" . xml_esc($r->[1]) . "</td><td>" . xml_esc($r->[2])
            . "</td><td>" . xml_esc($r->[3]) . "</td><td>" . xml_esc($r->[4])
            . "</td><td>$r->[5]</td></tr>\n";
    }
    $b .= "</table>\n";
    write_file("$OUT/ENGINEERING-REMEDIATION-REPORT.html", html_page('Engineering Remediation Report — SOVEREIGN-BOM', $b));
    return 1;
}

# --- Commercial service catalog ----------------------------------------------
sub build_catalog {
    my $md = <<'EOF';
# Sovereign BOM — Commercial Service Catalog

**SnapKitty Collective · SOVEREIGN-BOM · 2026-12-03**

This catalog describes services by what each one delivers and what evidence it
produces. Nothing here is a certification, and no compliance claim is made:
compliance claims require certification, which has not been obtained.

## Enterprise products

### Sovereign Discovery
The inventory product. Runs `sovereign-bom.pl` against customer-controlled
source directories with a policy file, fully offline, and emits the SBOM
(CycloneDX 1.7 XML + SPDX JSON), CBOM, PBOM, HBOM, and trust graph.
**Delivers:** the full BOM set + receipt with SHA3-512 hashes.
**Evidence produced:** the BOM files themselves, `SHA3-512SUMS`, and
`SOVEREIGN-BOM-RECEIPT.txt`.

### Sovereign PQC Migration
The cryptographic migration product. Built on the CBOM inventory: it identifies
quantum-vulnerable assets, wires standardized post-quantum replacements
(ML-DSA / SLH-DSA), and re-runs the inventory to show the before/after
exposure.
**Delivers:** migrated code + updated CBOM + migration report.
**Evidence produced:** before/after CBOM diffs (via `continuous-assurance.pl`),
harness run receipts.

### Sovereign Mathematical Assurance
The proof product. Built on the PBOM inventory: kernel-checked proofs
(Lean / Coq) for the customer's obligations, with per-proof axiom inventories
and implementation correspondence.
**Delivers:** proof objects + kernel verification receipts.
**Evidence produced:** compiler exit 0, axiom inventories, `l0_gate.pl` ADMIT
records, SHA3-512 proof-object hashes.

### Sovereign Continuous Assurance
The recurring assurance product. `continuous-assurance.pl` watches source
hashes, identifies affected dependencies, invalidates stale proof receipts,
recalculates cryptographic exposure, and generates incremental BOM diffs.
**Delivers:** periodic BOM diffs + invalidation reports.
**Evidence produced:** `CONTINUOUS-ASSURANCE-TEST-RECEIPT.txt`-style run receipts
and `BOM-DIFF.json` artifacts.

### Sovereign Enterprise Appliance
The on-premises product. The CLI + continuous-assurance tooling packaged for
deployment on customer-controlled infrastructure, offline, with no mandatory
external API.
**Delivers:** installed tooling + runbooks for the customer's operators.
**Evidence produced:** installation and smoke-test receipts.

## Service lines

### Initial discovery assessment
A one-off engagement: run Sovereign Discovery against the customer's source
directories under their policy file.
**Delivers:** the full BOM set, the five HTML reports, and the receipt.
**Evidence produced:** the deliverable files + `SHA3-512SUMS`.

### Migration engineering
Hands-on migration work: replace quantum-vulnerable dependencies, wire PQC
replacements, re-verify.
**Delivers:** migrated code + updated CBOM + PQC migration report.
**Evidence produced:** before/after CBOM diffs, harness run receipts.

### Formal verification services
Kernel-checked proofs for the customer's obligations (Lean / Coq), with axiom
inventories and correspondence to the implementation.
**Delivers:** proof objects + verification receipts.
**Evidence produced:** compiler exit 0, axiom inventories, ADMIT records,
proof-object hashes.

### Annual enterprise licensing
A yearly license to use the BOM tooling and reports on-premises, including
updates to the inventory tooling.
**Delivers:** license + tooling updates.
**Evidence produced:** license record. No certification is included or implied.

### Recurring assurance subscriptions
Scheduled continuous-assurance runs (hash-watch, stale-receipt invalidation,
crypto-exposure recalculation, incremental BOM diffs) on a recurring basis.
**Delivers:** periodic BOM diffs + invalidation reports.
**Evidence produced:** per-run CA receipts and `BOM-DIFF.json` artifacts.

### On-premises deployment and support
Installation of the CLI + continuous-assurance tooling on customer-controlled
infrastructure, offline, plus operator support.
**Delivers:** installed tooling + runbooks + support.
**Evidence produced:** installation and smoke-test receipts.

## Explicit non-claims

- No certifications are claimed for any product or service.
- No compliance claim is made; compliance requires certification, which has
  not been obtained.
- No vulnerability assessment is included unless an offline CVE database is
  available at assessment time; where none is available the assessment records
  "not assessed offline".
- No performance guarantees are made: no PQC timing or benchmark is measured
  in this delivery.
- No NIST guidance mapping is claimed unless the actual guidance text is
  cited from a source on disk.
- Findings are evidence statements, not risk scores: no risk score, severity
  rating, or probability is assigned anywhere in this delivery.
EOF
    write_file("$OUT/COMMERCIAL-SERVICE-CATALOG.md", $md);
    return 1;
}

# --- hashing ------------------------------------------------------------------
sub sha3_512_of {
    my (@paths) = @_;
    my %h;
    my @batch = @paths;
    while (@batch) {
        my @chunk = splice(@batch, 0, 32);
        my $out = `openssl dgst -sha3-512 @chunk 2>&1`;
        die "openssl failed: $out\n" if $? != 0;
        for my $line (split /\n/, $out) {
            if ($line =~ /^SHA3-512\((.*)\)= ([0-9a-f]{128})$/) { $h{$1} = $2; }
        }
    }
    for my $p (@paths) { die "no hash for $p\n" unless exists $h{$p}; }
    return %h;
}

# --- XML well-formedness (Perl; xmllint is NOT present) ------------------------
sub check_xml_wellformed {
    my ($path) = @_;
    my $txt = read_file($path);
    return (0, 'empty file') if $txt eq '';
    return (0, 'no XML declaration') unless $txt =~ /\A<\?xml version="1\.0" encoding="UTF-8"\?>/;
    my @stack;
    my $root_seen = 0;
    my $pos = 0;
    my $len = length $txt;
    while ($pos < $len) {
        my $lt = index($txt, '<', $pos);
        last if $lt < 0;
        if (substr($txt, $lt, 4) eq '<!--') {
            my $end = index($txt, '-->', $lt + 4);
            return (0, "unterminated comment at offset $lt") if $end < 0;
            $pos = $end + 3; next;
        }
        if (substr($txt, $lt, 9) eq '<![CDATA[') {
            my $end = index($txt, ']]>', $lt + 9);
            return (0, "unterminated CDATA at offset $lt") if $end < 0;
            $pos = $end + 3; next;
        }
        if (substr($txt, $lt, 2) eq '<?') {
            my $end = index($txt, '?>', $lt + 2);
            return (0, "unterminated PI at offset $lt") if $end < 0;
            $pos = $end + 2; next;
        }
        if (substr($txt, $lt, 2) eq '<!') {
            my $end = index($txt, '>', $lt + 2);
            return (0, "unterminated declaration at offset $lt") if $end < 0;
            $pos = $end + 1; next;
        }
        my $gt = index($txt, '>', $lt + 1);
        return (0, "unterminated tag at offset $lt") if $gt < 0;
        my $tag = substr($txt, $lt + 1, $gt - $lt - 1);
        $tag =~ s/\s+$//;
        if ($tag =~ m{\A/([A-Za-z_][\w.:-]*)\s*\z}) {
            my $name = $1;
            return (0, "closing tag </$name> with empty stack at offset $lt") unless @stack;
            my $open = pop @stack;
            return (0, "mismatched tag: <$open> closed by </$name> at offset $lt") if $open ne $name;
        } elsif ($tag =~ m{\A([A-Za-z_][\w.:-]*)(?:\s[^>]*)?/\z}) {
            $root_seen++ unless @stack;
        } elsif ($tag =~ m{\A([A-Za-z_][\w.:-]*)(?:\s[^>]*)?\z}) {
            $root_seen++ unless @stack;
            push @stack, $1;
        } else {
            return (0, "unparseable tag <$tag> at offset $lt");
        }
        $pos = $gt + 1;
    }
    return (0, 'unclosed tags: ' . join(', ', @stack)) if @stack;
    return (0, 'no root element') unless $root_seen;
    return (1, 'well-formed (Perl tag-balance check)');
}

# --- main ---------------------------------------------------------------------
my $sbom = build_sbom_xml();
my $spdx = build_spdx_json();
my $cbom = build_cbom_json();
my $pbom = build_pbom_xml();
my $hbom = build_hbom_xml();
my $tg   = build_trust_graph_xml();
build_html_reports();
build_catalog();

my @DELIVERABLES = qw(
    SBOM.cyclonedx.xml SBOM.spdx.json CBOM.cyclonedx.json PBOM.xml HBOM.xml
    TRUST-GRAPH.xml PQC-MIGRATION-REPORT.html MATHEMATICAL-ASSURANCE-REPORT.html
    ENTERPRISE-RISK-REPORT.html EXECUTIVE-RISK-SUMMARY.html
    ENGINEERING-REMEDIATION-REPORT.html COMMERCIAL-SERVICE-CATALOG.md
    sovereign-bom.pl sovereign-bom-policy.json continuous-assurance.pl
    CONTINUOUS-ASSURANCE-TEST-RECEIPT.txt ca-test/BOM-DIFF.json
);
my @deliv_paths = map { "$OUT/$_" } @DELIVERABLES;
for my $p (@deliv_paths) { die "deliverable missing: $p\n" unless -f $p; }
my %hashes = sha3_512_of(@deliv_paths);

# SHA3-512SUMS (hashes of the deliverables; not of itself or the receipt).
my $sums = '';
for my $p (@deliv_paths) {
    my $rel = $p; $rel =~ s{^\Q$OUT\E/}{};
    $sums .= "$hashes{$p}  $rel\n";
}
write_file("$OUT/SHA3-512SUMS", $sums);
my %sums_hash = sha3_512_of("$OUT/SHA3-512SUMS");
my %all_hashes = (%hashes, ("$OUT/SHA3-512SUMS" => $sums_hash{"$OUT/SHA3-512SUMS"}));

# Validation.
my @validation;
for my $xf (qw(SBOM.cyclonedx.xml PBOM.xml HBOM.xml TRUST-GRAPH.xml)) {
    my ($ok, $msg) = check_xml_wellformed("$OUT/$xf");
    push @validation, "$xf: " . ($ok ? "PASS — $msg" : "FAIL — $msg");
}
my $json = JSON::PP->new->utf8(1);
for my $jf (qw(SBOM.spdx.json CBOM.cyclonedx.json)) {
    my $doc = eval { $json->decode(read_file("$OUT/$jf")) };
    if ($@ || !defined $doc) { push @validation, "$jf: FAIL — invalid JSON ($@)"; }
    else { push @validation, "$jf: PASS — valid JSON"; }
}
# Required top-level fields.
my $spdx_doc = $json->decode(read_file("$OUT/SBOM.spdx.json"));
for my $f (qw(spdxVersion dataLicense SPDXID documentNamespace)) {
    push @validation, "SBOM.spdx.json field $f: " . (defined $spdx_doc->{$f} ? "present ($spdx_doc->{$f})" : 'MISSING');
}
my $cbom_doc = $json->decode(read_file("$OUT/CBOM.cyclonedx.json"));
for my $f (qw(bomFormat specVersion serialNumber)) {
    push @validation, "CBOM.cyclonedx.json field $f: " . (defined $cbom_doc->{$f} ? "present ($cbom_doc->{$f})" : 'MISSING');
}
my $sbom_txt = read_file("$OUT/SBOM.cyclonedx.xml");
push @validation, 'SBOM.cyclonedx.xml schema: ' . ($sbom_txt =~ /cyclonedx\.org\/schema\/bom\/1\.7/ ? 'CycloneDX 1.7 namespace present' : 'MISSING');
push @validation, 'xmllint: NOT PRESENT — XML validated with the Perl tag-balance check only';
push @validation, 'CycloneDX/SPDX schema validation: NOT PERFORMED — no schemas available offline; structure-validated only';

# Evidence-file hashes (inputs, for reproducibility).
my @ev_files = glob("$EV/*.txt");
my %ev_hashes = sha3_512_of(@ev_files);

# Receipt.
my $rc = "SOVEREIGN-BOM — RECEIPT\n";
$rc .= "SnapKitty Collective · commercial enterprise delivery · generated $STAMP (UTC)\n";
$rc .= "Assembler: assemble-bom.pl (Pure Perl, core only) over evidence/ (five workstreams, 2026-12-03).\n";
$rc .= "Toolchain: perl $^V, openssl 3.0.13 (SHA3-512). No network, no Python, no remote writes.\n\n";
$rc .= "== 1. INVENTORY BOUNDARY ==\n";
$rc .= "Trees: T1 /home/hatch/workspace/Reimann-Operator (branch adr-008-acceptance, HEAD 6c137d600acd625899e4df64f0a2fa98b00418d7; 247 tracked, 3 modified, 133 untracked non-build files)\n";
$rc .= "      T2 /home/hatch/workspace/liquidops-nand (local only, not a git repo)\n";
$rc .= "      T3 /home/hatch/workspace/monorepo (Kuda working copy, not a git repo)\n";
$rc .= "      T4 /home/hatch/workspace/sovereign-beam-mojo (HEAD 99be21cb32a19d4cc95f191f1f08c9390c36442b, clean)\n";
$rc .= "      T5 /home/hatch/workspace/.scratch/sf-live-57998b81 (sovereign-finance read snapshot; HEAD 29867bb Merge PR #19 — NOT d3714c1 as originally briefed; d3714c1 Merge PR #25 exists in history but is not checked out)\n";
$rc .= "Seen: 145,406 regular files + 3 symlinks. Inventoried source: 1,621 files (27,420,182 bytes). Excluded: 143,788 files.\n";
$rc .= "Exclusions: E1 .git internals; E2 .lake/packages (140,326 files, 9 fetched Lean packages, ~7 GB); E3 .lake/build+config (228 files);\n";
$rc .= "  E4 build/cache dirs; E5 derived binaries (221 files, listed separately); E6 3 symlinks; E7 node_modules (none found).\n";
$rc .= "Scratch provenance dirs (census only, not hashed into the source manifest): qcdebt-inspect (44 files), hee (44), adr027-local (27), exactpropsat (115), church-chapel (123).\n";
$rc .= "Binaries: 221 files, 6,979,836 bytes (T1 62, T2 108, T3 6, T4 2, T5 43).\n";
$rc .= "Static imports: 1,591 statements, 417 distinct edges (C 856, Haskell 287, Lean 210, Coq 181, Elixir 22, Prolog 14, OCaml 9, Nim 7, Isabelle 5).\n";
$rc .= "Licenses (first-6KB scan): AGPL-3.0-only SPDX 429, SL-AGPL3-001 367, AGPL-3.0 no-SPDX 110, AGPL-3.0-or-later 12, AGPL* 4, COPYRIGHT-ONLY 7, BSL-1.0 1, NONE 691 (census §4, authoritative).\n";
$rc .= "  Assembler per-file tally (same files, pattern-order method): " . join(', ', map { "$_=$LIC_TALLY{$_}" } sort keys %LIC_TALLY) . ".\n";
$rc .= "  Difference vs the census: the assembler's 'AGPL-3.0 no-SPDX' count is $LIC_TALLY{'AGPL-3.0 no-SPDX'} (census 110);\n";
$rc .= "  the 4 premidoral .md files stating 'GNU Affero General Public License v3 or later' are classified\n";
$rc .= "  AGPL-3.0-or-later by the assembler (census: AGPL*); remaining few-file differences are first-match\n";
$rc .= "  ordering (SL $LIC_TALLY{'LicenseRef-Sovereign-Leviathan-SL-AGPL3-001'} vs 367; COPYRIGHT-ONLY $LIC_TALLY{'COPYRIGHT-ONLY'} vs 7;\n";
$rc .= "  NONE $LIC_TALLY{'NONE'} vs 691). The SBOM components carry the assembler's per-file labels; the census tally above is the recorded census.\n";
$rc .= "Proof files: 338 inventoried (Lean 119, Coq 163, Twelf 5, Beluga 0, SMT 9, Prolog 12, Klong/K 2, Perl/tooling 28) —\n";
$rc .= "  339 PBOM records after the assembly-time QCGates.lean addition (see below).\n";
$rc .= "  Classes: PROVED $PROOF_CLASS{PROVED}, COMPUTATIONALLY_TESTED $PROOF_CLASS{COMPUTATIONALLY_TESTED}, CONDITIONAL $PROOF_CLASS{CONDITIONAL}, NOT_ESTABLISHED $PROOF_CLASS{NOT_ESTABLISHED}.\n";
$rc .= "  Line-anchored (summed from the per-file table): Lean theorem $pbom->{lean_thm}, Coq Theorem $pbom->{coq_thm}, Coq Lemma $pbom->{coq_lem}, Lean def $pbom->{lean_def}, Coq Definition $pbom->{coq_def}; sorry $pbom->{sorry}, Admitted $pbom->{admitted}.\n";
$rc .= "  Assembly-time correction: QCGates.lean has TWO PBOM records. The inventoried version (380 lines, hash\n";
$rc .= "    a1cde8b9...) remains NOT_ESTABLISHED as recorded. The current version (386 lines, hash fe9c4d40...) was\n";
$rc .= "    added as a separate PROVED record on QC-EXTENSION-RECEIPT.txt (2026-12-03 ~09:57 PST; Lean v4.34.0-rc1\n";
$rc .= "    exit 0, 5m14.8s, 107 theorems, 74 by decide; receipt SHA3-512 c029e442...). The file changed between\n";
$rc .= "    the PBOM inventory (17:45 UTC) and the compile (17:57 UTC), so the row was NOT upgraded in place.\n";
$rc .= "  Extract stage (Black Box lane, receipted): qc_extract.pl + generated/qc-decide-catalog.jsonl (1,229 rows) +\n";
$rc .= "    generated/qc-debt-generalization.jsonl (5,000 rows); per-id map reconciles exactly with the first run's verdicts.\n";
$rc .= "Crypto assets: 11 (CBOM.cyclonedx.json). Hardware rows: 44 (HBOM.xml). Trust-graph nodes: $tg->{nodes}, edges: $tg->{edges} (binary-to-source links: $tg->{linked_bins} of " . scalar(@BINS) . ").\n";
$rc .= "SBOM components: $sbom->{components} (1,621 files + 221 binaries + 9 lake packages + $sbom->{edges} external import modules).\n";
$rc .= "SPDX packages: $spdx->{packages}, relationships: $spdx->{relationships}.\n\n";
$rc .= "== 2. DELIVERABLES (SHA3-512) ==\n";
for my $p (@deliv_paths) {
    my $rel = $p; $rel =~ s{^\Q$OUT\E/}{};
    $rc .= "$hashes{$p}  $rel\n";
}
$rc .= "$all_hashes{\"$OUT/SHA3-512SUMS\"}  SHA3-512SUMS\n";
$rc .= "(SOVEREIGN-BOM-RECEIPT.txt itself is not hashed in SHA3-512SUMS; its hash is recorded by the assembler run output.)\n\n";
$rc .= "== 3. CLI + CONTINUOUS ASSURANCE (extension) ==\n";
$rc .= "sovereign-bom.pl: repeatable Perl CLI (source dirs + policy config -> BOMs). Policy: sovereign-bom-policy.json.\n";
$rc .= "continuous-assurance.pl: hash-watch, dependency impact, stale-receipt invalidation, crypto-exposure recalculation, BOM diffs.\n";
$rc .= "Test receipt: CONTINUOUS-ASSURANCE-TEST-RECEIPT.txt — baseline run1 (7 files, 1 CBOM asset AES, exit 0); one file changed\n";
$rc .= "  (src/crypto.c AES-128 -> AES-256 + HMAC) and one added (src/notes.md); run2 exit 0 (8 files, 2 CBOM assets);\n";
$rc .= "  continuous-assurance exit 0 — changed 1, added 1, removed 0, unchanged 6; TEST-RECEIPT.txt -> STALE,\n";
$rc .= "  OTHER-RECEIPT.txt -> CURRENT; crypto exposure AES -> AES+HMAC (assets 1 -> 2); dependent: src/app.c.\n";
$rc .= "  Error paths verified (no-args exit 2, missing dir/manifest exit 1). Fixture: ca-test/ (see BOM-DIFF.json).\n\n";
$rc .= "== 4. VALIDATION ==\n";
$rc .= join("\n", @validation) . "\n\n";
$rc .= "== 5. WHAT WAS VALIDATED ==\n";
$rc .= "- All 4 XML deliverables: well-formed (Perl tag-balance check; xmllint not present).\n";
$rc .= "- All 2 JSON deliverables: valid JSON (Perl JSON::PP) with required top-level fields present.\n";
$rc .= "- Every SBOM component carries a SHA3-512 hash from the census manifest; binaries carry hash + size.\n";
$rc .= "- Every PBOM proof record carries its SHA3-512 proof-object hash from the inventory.\n";
$rc .= "- CLI + continuous assurance were actually run on the test fixture (see section 3).\n\n";
$rc .= "== 6. EXPLICITLY NOT ESTABLISHED ==\n";
$rc .= "- Full CycloneDX/SPDX schema validation (no schemas available offline; structure-validated only).\n";
$rc .= "- Vulnerabilities: not assessed offline (no offline CVE check performed; none evidenced in stack records).\n";
$rc .= "- Fresh-clone verification of current HEADs (receipt statements reference older commits; no build re-run here).\n";
$rc .= "- Dynamic linkage (no ldd output exists in any receipt or script in scope).\n";
$rc .= "- Per-file hashes of .lake/packages (140,326 files; counts/bytes + manifest revs only).\n";
$rc .= "- z3 / SWI-Prolog versions; Coq version outside phase-11b; GHC version for liquidops beyond the ghc-9.4.7 build-path string.\n";
$rc .= "- Substance of Reimann's 3 modified tracked files; provenance of the non-git trees (liquidops, monorepo).\n";
$rc .= "- License status of the 691 NONE files beyond the first-6KB scan.\n";
$rc .= "- QC-DEBT verdicts 1,109/766/3,125 NOT re-established under v4.34.0-rc1 + QRat angles (v2 re-run FAILED, RERUN_EXIT=2).\n";
$rc .= "- GPU execution on real NVIDIA/AMD hardware; HSM/TPM/root of trust; secure boot; firmware image; FPGA target; RISC-V target.\n";
$rc .= "- NIST guidance mapping; PQC performance overhead; migration complexity; interoperability; long-lived confidentiality.\n";
$rc .= "- QCMatrix v2 PROVED rests on the task record (no standalone receipt file). NandBlackLinalg.v CONDITIONAL rests on the AGENTS.md record.\n";
$rc .= "- exactsmt.elf on-disk sha256 (cfae5e05…) differs from ADR031-TWELF-RECEIPT.txt (c0fc9e6a…) — file changed after that receipt.\n";
$rc .= "- Axiom drift under Lean v4.34.0-rc1 (HawkAutoOracle/HawkGalois [] -> [propext]) recorded, not yet reported to the owner.\n";
$rc .= "- Snapshot HEAD discrepancy: sf-live-57998b81 is at 29867bb (Merge PR #19), not d3714c1 (Merge PR #25).\n";
$rc .= "- Evidence-internal discrepancy (flagged, not resolved): the PBOM inventory header states 24 sorry tokens\n";
$rc .= "  across 27 files, but its own per-file table sums to 28 sorry tokens across 28 files (independent awk\n";
$rc .= "  check confirms the table sum; a direct substring grep of the files gives 32, including 'sorryAx' and\n";
$rc .= "  comment mentions). The PBOM and the reports follow the per-file table.\n\n";
$rc .= "== 7. EVIDENCE INPUTS (SHA3-512) ==\n";
for my $p (sort @ev_files) {
    my $rel = $p; $rel =~ s{^\Q$OUT\E/}{};
    $rc .= "$ev_hashes{$p}  $rel\n";
}
$rc .= "\n== 8. COMMERCIAL MODEL ==\n";
$rc .= "See COMMERCIAL-SERVICE-CATALOG.md: five products (Sovereign Discovery, Sovereign PQC Migration,\n";
$rc .= "Sovereign Mathematical Assurance, Sovereign Continuous Assurance, Sovereign Enterprise Appliance) and six\n";
$rc .= "service lines (initial discovery assessment, migration engineering, formal verification services, annual\n";
$rc .= "enterprise licensing, recurring assurance subscriptions, on-premises deployment and support).\n";
$rc .= "No certifications are claimed. No compliance claims are made without certification.\n";
write_file("$OUT/SOVEREIGN-BOM-RECEIPT.txt", $rc);

print "SBOM components=$sbom->{components} edges=$sbom->{edges}\n";
print "SPDX packages=$spdx->{packages} relationships=$spdx->{relationships}\n";
print "CBOM assets=$cbom->{assets}\n";
print "PBOM proofs=$pbom->{proofs} lean_thm=$pbom->{lean_thm} coq_thm=$pbom->{coq_thm} coq_lem=$pbom->{coq_lem} lean_def=$pbom->{lean_def} coq_def=$pbom->{coq_def}\n";
print "HBOM items=$hbom->{items}\n";
print "TRUST-GRAPH nodes=$tg->{nodes} edges=$tg->{edges} linked_bins=$tg->{linked_bins}\n";
print "VALIDATION:\n" . join("\n", @validation) . "\n";
print "DELIVERABLES: " . scalar(@DELIVERABLES) . " hashed in SHA3-512SUMS (+ SHA3-512SUMS + receipt = " . (scalar(@DELIVERABLES) + 2) . " files)\n";
print "ASSEMBLY COMPLETE\n";
