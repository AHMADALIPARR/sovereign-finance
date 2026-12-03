#!/usr/bin/env perl
# translate_comments.pl — mechanical comment-syntax translation for Klong.
# Input : the verbatim dropped file (hee-theorems.kg).
# Output: a scratch run copy whose comments use Klong's own forms.
# Klong facts (measured against ~/workspace/.tools/klong/kg, 2026-12-03):
#   * `:"..."` (shifted string) is a comment ONLY at top level, on its own line.
#   * `//` is NOT a comment in Klong; `====` separator lines do not parse.
#   * No comment form parses inside a `{...}` body (:"...", .comment() both :eof).
# Rules (code lines are never altered except stripping a trailing comment):
#   * top-level full-line `//...` or all-`=` line  -> `:"..."` in place (" doubled).
#   * top-level trailing ` //...` after code       -> `:"..."` on the line above, code unchanged.
#   * `//...` inside a `{...}` body                -> DROPPED (listed on stderr); code kept.
# Usage: perl translate_comments.pl hee-theorems.kg hee-run.kg
use strict;
use warnings;

die "usage: $0 <in.kg> <out.kg>\n" unless @ARGV == 2;
my ($in, $out) = @ARGV;
open my $fh, '<', $in or die "open $in: $!";
open my $of, '>', $out or die "open $out: $!";

my $depth = 0;
my @dropped;
my $lineno = 0;

# Strip double-quoted string literals ("" is an escaped quote) for brace counting.
sub strip_strings {
    my ($s) = @_;
    $s =~ s/"(?:[^"]|"")*"/""/g;
    return $s;
}

# Net brace change of a code fragment (strings removed first).
sub net_braces {
    my ($s) = @_;
    $s = strip_strings($s);
    my $o = () = $s =~ /\{/g;
    my $c = () = $s =~ /\}/g;
    return $o - $c;
}

# Double embedded quotes for a Klong string literal.
sub esc {
    my ($s) = @_;
    $s =~ s/"/""/g;
    return $s;
}

while (my $line = <$fh>) {
    $lineno++;
    chomp $line;
    my $code = strip_strings($line);
    # Full-line comment (optional leading whitespace) or all-= separator.
    if ($line =~ /^\s*\/\/(.*)$/) {
        my $text = $1;
        if ($depth == 0) {
            print $of ':"' . esc($text) . "\"\n";
        } else {
            push @dropped, "$lineno: $line";
        }
        next;
    }
    if ($line =~ /^(=+)$/) {
        print $of ':"' . $1 . "\"\n";
        next;
    }
    # Trailing comment: find ` //` outside string literals by scanning.
    my $pos = -1;
    {
        my $in_str = 0;
        for (my $i = 0; $i < length($line) - 1; $i++) {
            my $ch = substr($line, $i, 1);
            if ($in_str) {
                if ($ch eq '"') {
                    if (substr($line, $i + 1, 1) eq '"') { $i++; }
                    else { $in_str = 0; }
                }
            } else {
                if ($ch eq '"') { $in_str = 1; }
                elsif ($ch eq '/' && substr($line, $i + 1, 1) eq '/' && $i > 0
                       && substr($line, $i - 1, 1) eq ' ') { $pos = $i; last; }
            }
        }
    }
    if ($pos >= 0) {
        my $orig_code = substr($line, 0, $pos);
        $orig_code =~ s/\s+$//;
        my $comment = substr($line, $pos + 2);
        my $d_at = $depth + net_braces($orig_code);
        if ($d_at == 0) {
            print $of ':"' . esc($comment) . "\"\n";
            print $of "$orig_code\n";
        } else {
            print $of "$orig_code\n";
            push @dropped, "$lineno: [tail] $comment";
        }
        $depth += net_braces($orig_code);
        next;
    }
    print $of "$line\n";
    $depth += net_braces($line);
}

close $fh;
close $of;
print STDERR "dropped comment fragments:\n";
print STDERR "  $_\n" for @dropped;
print STDERR "final brace depth: $depth\n";
die "unbalanced braces (depth $depth)\n" if $depth != 0;
