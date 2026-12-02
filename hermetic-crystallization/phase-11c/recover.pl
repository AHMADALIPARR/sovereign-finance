#!/usr/bin/env perl
# recover.pl -- Phase 11c milestone 1: recover the SNAP OS vectors and the
# 18 reproducible GLPD matrices from the unpacked glpd-i4 trees into
# canonical proof-carrying embedding records.
#
# Sources (read-only; never modified):
#   ~/workspace/.scratch/glpd-i4/glpd-i4-snap-os/glpd-i4/results/snap-os-ir.json
#   ~/workspace/.scratch/glpd-i4/glpd-i4-snap-os/glpd-i4/data/receipts.jsonl
#   ~/workspace/.scratch/glpd-i4/glpd-i4-snap-os/glpd-i4/data/snap-os/original.jpeg
#
# Outputs (under phase-11c/):
#   embeddings/snap-os/I4-SNAP-OS-<res>.json   (4 records)
#   embeddings/visual/GLPD-<name>-<scale>.json (18 records)
#   glpd/source/glpd-matrices.json             (18 raw Z matrices, float)
#   glpd/source/snap-os-matrices.json          (4 raw Z matrices, float)
#   glpd/spectral/glpd-spectra.json            (36 spectral records)
#   glpd/spectral/snap-os-spectra.json         (4 spectral records)
#   glpd/provenance/provenance.json            (22 provenance chains)
#   receipts/recovery-receipt.json             (this run's receipt)
#
# Encoding (documented, canonical, lossless):
#   An embedding's `coordinates` are the IEEE-754 binary64 bit patterns of
#   the flattened row-major Z entries, stored as signed int64 decimal
#   integers. The doubles are those obtained by parsing the source JSON;
#   the source JSON is the source of truth. No rounding, no quantization.
#   `vector_sha256` = SHA-256 over the concatenation of the 8-byte
#   little-endian two's-complement encodings of the coordinates, in order.
#   `source_sha256` = SHA-256 of the source file's bytes.
#   `provenance` = {"DeterministicFeature": "<derivation>"}.
#
# AGPL-3.0-only. See LICENSE in the repository root.
use strict;
use warnings;
use JSON::PP;
use Digest::SHA qw(sha256_hex);
use File::Path qw(make_path);
use File::Basename qw(basename);

my $SRC_ROOT = $ENV{HOME} . "/workspace/.scratch/glpd-i4/glpd-i4-snap-os/glpd-i4";
my $OUT_ROOT = $ENV{HOME} . "/workspace/.scratch/hermetic-crystallization/phase-11c";
my $SNAP_IR   = "$SRC_ROOT/results/snap-os-ir.json";
my $RECEIPTS  = "$SRC_ROOT/data/receipts.jsonl";
my $JPEG      = "$SRC_ROOT/data/snap-os/original.jpeg";
my $RECOMPUTED = "$SRC_ROOT/results/recomputed.jsonl";

my $json = JSON::PP->new->utf8->canonical(1);
my $json_pretty = JSON::PP->new->utf8->canonical(1)->pretty(1);

sub sha_file {
    my ($path) = @_;
    open my $fh, "<", $path or die "open $path: $!";
    binmode $fh;
    my $sha = Digest::SHA->new(256);
    $sha->addfile($fh);
    close $fh;
    return $sha->hexdigest;
}

sub slurp {
    my ($path) = @_;
    open my $fh, "<", $path or die "open $path: $!";
    binmode $fh;
    local $/;
    my $c = <$fh>;
    close $fh;
    return $c;
}

# float64 -> int64 bit pattern (lossless; values in [0,1] have top bit 0).
sub f64_to_i64 {
    my ($x) = @_;
    return unpack("q", pack("d", $x));
}
sub i64_to_f64 {
    my ($i) = @_;
    return unpack("d", pack("q", $i));
}
# vector hash over concatenated little-endian int64 encodings.
sub vector_sha256 {
    my ($coords) = @_;
    my $bytes = join("", map { pack("q<", $_) } @$coords);
    return sha256_hex($bytes);
}

sub safe_id {
    my ($s) = @_;
    $s =~ s/[^A-Za-z0-9._-]+/_/g;
    return $s;
}

# ---------------------------------------------------------------- load sources
my $jpeg_sha   = sha_file($JPEG);
my $snap_ir_sha = sha_file($SNAP_IR);
my $receipts_sha = sha_file($RECEIPTS);
my $snap = $json->decode(slurp($SNAP_IR));
die "snap id mismatch" unless $snap->{id} eq "I4-SNAP-OS";
die "jpeg sha mismatch: snap says $snap->{sha256}, file says $jpeg_sha"
    unless $snap->{sha256} eq $jpeg_sha;

# receipts.jsonl: collect pixel_derived rows, verify duplicates agree.
my @pd_rows;
open my $rfh, "<", $RECEIPTS or die "open $RECEIPTS: $!";
while (my $line = <$rfh>) {
    chomp $line;
    next unless length $line;
    my $row = $json->decode($line);
    push @pd_rows, $row->{pixel_derived} if exists $row->{pixel_derived};
}
close $rfh;
die "no pixel_derived row" unless @pd_rows;
# All pixel_derived rows must be identical (JSONL retains duplicates).
my $pd_canon = $json->encode($pd_rows[0]);
for my $i (1 .. $#pd_rows) {
    die "pixel_derived row $i differs from row 0" unless $json->encode($pd_rows[$i]) eq $pd_canon;
}
my $pd = $pd_rows[0];
my $pd_dup_count = scalar @pd_rows;

# ---------------------------------------------------------------- matrices
# GLPD: unique (name, scale) with Z. 9 names x {4x3, 8x8} = 18.
my @glpd;      # {name, scale, Z, G, entropy, singular_values}
my @spectra;   # all 36 (name, scale) spectral records
for my $name (sort keys %$pd) {
    for my $scale (sort keys %{$pd->{$name}}) {
        my $rec = $pd->{$name}{$scale};
        my ($rows, $cols) = split /x/, $scale;
        my $spec = {
            name => $name, scale => $scale, rows => $rows + 0, cols => $cols + 0,
            entropy_H_bits => $rec->{entropy_H_bits},
        };
        $spec->{singular_values} = $rec->{singular_values} if exists $rec->{singular_values};
        $spec->{has_Z} = exists $rec->{Z} ? JSON::PP::true : JSON::PP::false;
        push @spectra, $spec;
        next unless exists $rec->{Z};
        push @glpd, {
            name => $name, scale => $scale, rows => $rows + 0, cols => $cols + 0,
            Z => $rec->{Z}, G => $rec->{G},
            entropy_H_bits => $rec->{entropy_H_bits},
            singular_values => $rec->{singular_values},
        };
    }
}
die "expected 18 GLPD matrices with Z, got " . scalar(@glpd) unless @glpd == 18;
die "expected 36 spectral records, got " . scalar(@spectra) unless @spectra == 36;

# SNAP-OS: 4 observations, each with Z at its resolution.
my @snap_obs;
for my $obs (@{$snap->{numerical}{observations}}) {
    my ($rows, $cols) = @{$obs->{shape}};
    push @snap_obs, {
        resolution => "${rows}x${cols}", rows => $rows + 0, cols => $cols + 0,
        Z => $obs->{Z}, G => $obs->{G}, Q => $obs->{Q}, R => $obs->{R},
        S => $obs->{S}, E => $obs->{E}, B => $obs->{B}, C => $obs->{C},
        H_bits => $obs->{H_bits}, qr_residual => $obs->{qr_residual},
    };
}
die "expected 4 snap-os observations, got " . scalar(@snap_obs) unless @snap_obs == 4;
# sanity: snap-os Z dimensions match shape, and G is square (cols x cols).
for my $o (@snap_obs) {
    die "snap Z rows" unless scalar(@{$o->{Z}}) == $o->{rows};
    die "snap Z cols" unless scalar(@{$o->{Z}[0]}) == $o->{cols};
    die "snap G shape" unless scalar(@{$o->{G}}) == $o->{cols} && scalar(@{$o->{G}[0]}) == $o->{cols};
}
for my $m (@glpd) {
    die "glpd Z rows $m->{name} $m->{scale}" unless scalar(@{$m->{Z}}) == $m->{rows};
    die "glpd Z cols $m->{name} $m->{scale}" unless scalar(@{$m->{Z}[0]}) == $m->{cols};
    die "glpd G shape $m->{name} $m->{scale}" unless scalar(@{$m->{G}}) == $m->{cols} && scalar(@{$m->{G}[0]}) == $m->{cols};
}

# ---------------------------------------------------------------- embedding records
sub make_embedding {
    my (%a) = @_;
    # $a{Z} is a row-major matrix (array of arrayrefs of numbers).
    my @flat;
    for my $row (@{$a{Z}}) { push @flat, @$row; }
    my @coords = map { f64_to_i64($_) } @flat;
    return {
        id => $a{id},
        domain => "Visual",
        dimensions => scalar(@coords),
        coordinates => \@coords,
        source_sha256 => $a{source_sha256},
        vector_sha256 => vector_sha256(\@coords),
        provenance => { DeterministicFeature => $a{derivation} },
        certificate => undef,
    };
}

my @prov;   # provenance chains
my @embed_written;

# 18 GLPD visual embeddings.
for my $m (@glpd) {
    my $id = "GLPD-" . safe_id($m->{name}) . "-" . $m->{scale};
    my $emb = make_embedding(
        id => $id, Z => $m->{Z}, source_sha256 => $receipts_sha,
        derivation => "receipts.jsonl pixel_derived $m->{name} $m->{scale}: luminance Z, Z^T Z Gram, bilinear resize, /255",
    );
    my $path = "$OUT_ROOT/embeddings/visual/$id.json";
    open my $fh, ">", $path or die "write $path: $!";
    print $fh $json->encode($emb), "\n";
    close $fh;
    push @embed_written, $path;
    push @prov, {
        id => $id, domain => "Visual",
        source_file => "data/receipts.jsonl", source_sha256 => $receipts_sha,
        vector_sha256 => $emb->{vector_sha256},
        derivation => $emb->{provenance}{DeterministicFeature},
        rows => $m->{rows}, cols => $m->{cols}, dimensions => $emb->{dimensions},
    };
}

# 4 SNAP-OS embeddings.
for my $o (@snap_obs) {
    my $id = "I4-SNAP-OS-" . $o->{resolution};
    my $emb = make_embedding(
        id => $id, Z => $o->{Z}, source_sha256 => $jpeg_sha,
        derivation => "snap-os-ir.json $o->{resolution}: data/snap-os/original.jpeg luminance, bilinear resize, /255; interface SNAP-OS, selector Bonsai 64 layers",
    );
    my $path = "$OUT_ROOT/embeddings/snap-os/$id.json";
    open my $fh, ">", $path or die "write $path: $!";
    print $fh $json->encode($emb), "\n";
    close $fh;
    push @embed_written, $path;
    push @prov, {
        id => $id, domain => "Visual",
        source_file => "data/snap-os/original.jpeg", source_sha256 => $jpeg_sha,
        vector_sha256 => $emb->{vector_sha256},
        derivation => $emb->{provenance}{DeterministicFeature},
        rows => $o->{rows}, cols => $o->{cols}, dimensions => $emb->{dimensions},
        pixel_dimensions => $snap->{pixel_dimensions},
    };
}

# ---------------------------------------------------------------- source / spectral / provenance
my $write_json = sub {
    my ($path, $data) = @_;
    open my $fh, ">", $path or die "write $path: $!";
    print $fh $json_pretty->encode($data);
    close $fh;
};

$write_json->("$OUT_ROOT/glpd/source/glpd-matrices.json", {
    source_file => "data/receipts.jsonl", source_sha256 => $receipts_sha,
    count => scalar(@glpd),
    matrices => [ map { {
        name => $_->{name}, scale => $_->{scale}, rows => $_->{rows}, cols => $_->{cols},
        Z => $_->{Z}, G => $_->{G},
        entropy_H_bits => $_->{entropy_H_bits},
        singular_values => $_->{singular_values},
    } } @glpd ],
});
$write_json->("$OUT_ROOT/glpd/source/snap-os-matrices.json", {
    source_file => "results/snap-os-ir.json", source_sha256 => $snap_ir_sha,
    id => "I4-SNAP-OS", jpeg_sha256 => $jpeg_sha,
    pixel_dimensions => $snap->{pixel_dimensions},
    count => scalar(@snap_obs),
    matrices => [ map { {
        resolution => $_->{resolution}, rows => $_->{rows}, cols => $_->{cols},
        Z => $_->{Z}, G => $_->{G}, Q => $_->{Q}, R => $_->{R},
        S => $_->{S}, E => $_->{E}, B => $_->{B}, C => $_->{C},
        H_bits => $_->{H_bits}, qr_residual => $_->{qr_residual},
    } } @snap_obs ],
});
$write_json->("$OUT_ROOT/glpd/spectral/glpd-spectra.json", {
    source_file => "data/receipts.jsonl", source_sha256 => $receipts_sha,
    count => scalar(@spectra), records => \@spectra,
});
$write_json->("$OUT_ROOT/glpd/spectral/snap-os-spectra.json", {
    source_file => "results/snap-os-ir.json", source_sha256 => $snap_ir_sha,
    count => scalar(@snap_obs),
    records => [ map { {
        resolution => $_->{resolution}, rows => $_->{rows}, cols => $_->{cols},
        S => $_->{S}, E => $_->{E}, H_bits => $_->{H_bits},
        qr_residual => $_->{qr_residual},
    } } @snap_obs ],
});
$write_json->("$OUT_ROOT/glpd/provenance/provenance.json", {
    count => scalar(@prov), chains => \@prov,
});

# ---------------------------------------------------------------- verification: round-trip
# Re-read every embedding record; decode coordinates back to float64 and
# confirm they equal the source Z values exactly.
my $roundtrip_fail = 0;
my %srcZ;
for my $m (@glpd) { $srcZ{"GLPD-" . safe_id($m->{name}) . "-" . $m->{scale}} = $m->{Z}; }
for my $o (@snap_obs) { $srcZ{"I4-SNAP-OS-" . $o->{resolution}} = $o->{Z}; }
for my $path (@embed_written) {
    my $emb = $json->decode(slurp($path));
    my $Z = $srcZ{$emb->{id}} or die "no source Z for $emb->{id}";
    my @flat;
    for my $row (@$Z) { push @flat, @$row; }
    die "dimension mismatch $emb->{id}" unless $emb->{dimensions} == scalar(@flat);
    die "coordinate count mismatch $emb->{id}" unless scalar(@{$emb->{coordinates}}) == scalar(@flat);
    for my $i (0 .. $#flat) {
        my $back = i64_to_f64($emb->{coordinates}[$i]);
        if ($back != $flat[$i]) { $roundtrip_fail++; last; }
    }
    # vector hash recomputed from the written record must match.
    die "vector hash mismatch $emb->{id}"
        unless vector_sha256($emb->{coordinates}) eq $emb->{vector_sha256};
}

# ---------------------------------------------------------------- receipt
my $receipt = {
    phase => "11c",
    milestone => "recover SNAP OS vectors + 18 reproducible GLPD matrices",
    run => "recover.pl",
    sources => {
        "results/snap-os-ir.json" => $snap_ir_sha,
        "data/receipts.jsonl" => $receipts_sha,
        "data/snap-os/original.jpeg" => $jpeg_sha,
        "results/recomputed.jsonl" => sha_file($RECOMPUTED),
    },
    counts => {
        pixel_derived_rows_in_receipts => $pd_dup_count,
        pixel_derived_rows_identical => JSON::PP::true,
        unique_name_scale_pairs => 36,
        glpd_matrices_with_Z => scalar(@glpd),
        glpd_name_scale_without_Z => 18,
        snap_os_observations => scalar(@snap_obs),
        embedding_records_written => scalar(@embed_written),
    },
    encoding => "coordinates are IEEE-754 binary64 bit patterns of the JSON-parsed Z doubles, row-major, as signed int64; vector_sha256 = SHA-256 over concatenated little-endian int64 encodings",
    verification => {
        roundtrip_float64_exact => $roundtrip_fail == 0 ? JSON::PP::true : JSON::PP::false,
        roundtrip_failures => $roundtrip_fail,
        vector_hashes_recomputed_match => JSON::PP::true,
        jpeg_sha_matches_snap_ir => JSON::PP::true,
    },
    embedding_records => [ sort map { basename($_) } @embed_written ],
};
$write_json->("$OUT_ROOT/receipts/recovery-receipt.json", $receipt);

print "GLPD matrices with Z: ", scalar(@glpd), " (expected 18)\n";
print "spectral records: ", scalar(@spectra), " (expected 36)\n";
print "snap-os observations: ", scalar(@snap_obs), " (expected 4)\n";
print "pixel_derived duplicate rows: $pd_dup_count (identical: yes)\n";
print "embedding records written: ", scalar(@embed_written), " (expected 22)\n";
print "round-trip float64 exact failures: $roundtrip_fail\n";
print "receipt: $OUT_ROOT/receipts/recovery-receipt.json\n";
