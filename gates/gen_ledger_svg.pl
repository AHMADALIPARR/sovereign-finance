#!/usr/bin/env perl
use strict;
use warnings;

# Data: README Artifact Ledger rows and ledger addendum counts.
my @artifact = (['ACTIVE', 15, '#1a7f37'], ['MISSING', 2, '#cf222e']);
my @baseline = (
    ['vo_credit', 889, '#0969da'],
    ['lean_credit', 41, '#8250df'],
    ['lean_repaired', 16, '#bf8700'],
    ['residual', 133, '#cf222e'],
);

sub esc { my $s = shift; $s =~ s/&/&amp;/g; $s =~ s/</&lt;/g; return $s; }

sub chart {
    my ($title, $rows, $out) = @_;
    my $max = 0;
    $max = $_->[1] > $max ? $_->[1] : $max for @$rows;
    my $h = 70 + 34 * @$rows;
    my @svg = (
        qq{<svg xmlns="http://www.w3.org/2000/svg" width="720" height="$h" viewBox="0 0 720 $h">},
        qq{<rect width="720" height="$h" fill="#ffffff"/>},
        qq{<text x="24" y="34" font-family="monospace" font-size="18" fill="#111111">} . esc($title) . q{</text>},
    );
    my $y = 58;
    for my $r (@$rows) {
        my ($label, $value, $color) = @$r;
        my $w = $max ? int(420 * $value / $max) : 0;
        push @svg,
            qq{<text x="24" y="} . ($y + 15) . qq{" font-family="monospace" font-size="14" fill="#111111">} . esc($label) . q{</text>},
            qq{<rect x="190" y="$y" width="$w" height="20" fill="$color"/>},
            qq{<text x="} . (200 + $w) . qq{" y="} . ($y + 15) . qq{" font-family="monospace" font-size="14" fill="#111111">$value</text>};
        $y += 34;
    }
    push @svg, q{</svg>};
    open my $fh, '>', $out or die "$out: $!";
    print {$fh} join("\n", @svg), "\n";
    close $fh;
    print "OK $out\n";
}

chart('Artifact Ledger status (17 rows)', \@artifact, 'docs/readme/artifact-ledger.svg');
chart('Ledger baseline (889 + 41 + 16 + 133 = 1079)', \@baseline, 'docs/readme/ledger-baseline.svg');
