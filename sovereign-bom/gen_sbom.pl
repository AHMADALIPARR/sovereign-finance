#!/usr/bin/env perl
use strict;
use warnings;
use JSON::PP;
use Digest::SHA qw(sha256_hex);
use File::Basename qw(basename dirname);
use POSIX qw(strftime);

my $OUT = shift @ARGV || 'sovereign-bom/sbom.cdx.json';

# Retrieve tracked files strictly from git index
open my $git, '-|', 'git', 'ls-files', '-z'
    or die "ERROR: git ls-files failed: $!\n";
local $/ = "\0";
my @files = map { s/\0$//r } <$git>;
close $git;

die "ERROR: no tracked files found.\n" unless @files;

# Deterministic timestamp from HEAD commit (fallback to UTC now)
chomp(my $head_sha = `git rev-parse HEAD 2>/dev/null` || 'UNKNOWN');
chomp(my $head_iso = `git log -1 --format=%cI 2>/dev/null`
    || strftime('%Y-%m-%dT%H:%M:%SZ', gmtime));

# Classify domain label strictly from top-level path
sub classify_domain {
    my ($path) = @_;
    return 'math'     if $path =~ m{^math/};
    return 'compiler' if $path =~ m{^compiler/};
    return 'gates'    if $path =~ m{^gates/};
    return 'hkdsl'    if $path =~ m{^hkdsl/};
    return 'docs'     if $path =~ m{^docs/};
    return 'root';
}

my @components;
for my $path (sort @files) {
    next if $path eq $OUT;
    next unless -f $path;

    open my $fh, '<:raw', $path or do {
        warn "SKIP unreadable: $path ($!)\n";
        next;
    };
    local $/;
    my $bytes = <$fh>;
    close $fh;

    my $digest = sha256_hex($bytes);
    my $size   = length($bytes);
    my $domain = classify_domain($path);

    push @components, {
        type       => 'file',
        'bom-ref'  => "sf:$path",
        name       => basename($path),
        group      => $domain,
        hashes     => [
            {
                alg     => 'SHA-256',
                content => $digest,
            }
        ],
        properties => [
            { name => 'path',   value => $path },
            { name => 'domain', value => $domain },
            { name => 'bytes',  value => "$size" },
        ],
    };
}

my $sbom = {
    bomFormat    => 'CycloneDX',
    specVersion  => '1.5',
    serialNumber => "urn:uuid:$head_sha",
    version      => 1,
    metadata     => {
        timestamp => $head_iso,
        component => {
            type    => 'application',
            name    => 'sovereign-finance',
            version => substr($head_sha, 0, 12),
        },
        tools => [
            {
                vendor => 'sovereign-finance',
                name   => 'gen_sbom.pl',
            }
        ],
    },
    components => \@components,
};

my $json = JSON::PP->new->utf8->pretty->canonical->encode($sbom);

open my $out, '>:raw', $OUT or die "ERROR: cannot write $OUT: $!\n";
print {$out} $json;
close $out;

printf "OK: %s written (%d components, commit %s)\n",
    $OUT, scalar(@components), substr($head_sha, 0, 12);
