#!/usr/bin/env perl
# SPDX-License-Identifier: AGPL-3.0-only
use strict;
use warnings;
no warnings 'recursion';
use FindBin qw($Bin);
use Digest::SHA qw(sha256_hex);
use Math::BigInt;
# Parser/compiler for named untyped lambda terms. Only abstraction/application
# and previously defined names are accepted. Perl arithmetic is not exposed.
open my $fh, '<', "$Bin/flt_church_agc_rope.lc" or die $!;
local $/; my $source=<$fh>; close $fh;
$source =~ s/\#[^\n]*//g;
my @tok;
while ($source =~ /\G\s*(?:([A-Za-z_][A-Za-z_0-9]*|[\\.();=])|\z)/gc) { last unless defined $1; push @tok,$1; }
die 'invalid source token' unless (pos($source)//0)==length($source);
my ($at,$serial)=(0,0); my %defs;
sub peek { $tok[$at] // '' }
sub take { die 'unexpected EOF' unless $at<@tok; $tok[$at++] }
sub expect { my($s)=@_; my $t=take(); die "expected $s, got $t at $at" if $t ne $s; }
sub expr;
sub atom {
  my ($env)=@_; my $t=take();
  if ($t eq '(') { my $v=expr($env); expect(')'); return $v; }
  if ($t eq '\\') {
    my %e=%$env; my @v;
    until (peek() eq '.') { my $n=take(); die "invalid binder $n" unless $n =~ /^[A-Za-z_]\w*$/; my $v='\$v'.++$serial; $v =~ s/^\\//; $e{$n}=$v; push @v,$v; }
    expect('.'); die 'empty lambda' unless @v;
    my $body=expr(\%e);
    for my $v (reverse @v) { $body='sub { my ('.$v.')=@_; '.$body.' }'; }
    return $body;
  }
  die "unknown name $t at $at" unless exists $env->{$t} || exists $defs{$t};
  return exists $env->{$t} ? $env->{$t} : '$defs{'."'$t'".'}';
}
sub expr {
  my ($env)=@_; my $a=atom($env);
  while (peek() =~ /^(?:[A-Za-z_]\w*|\(|\\)$/) { my $b=atom($env); $a='('.$a.')->('.$b.')'; }
  return $a;
}
while ($at<@tok) {
  my $name=take(); die "invalid/duplicate definition $name" unless $name =~ /^[A-Z][A-Z_0-9]*$/ && !exists $defs{$name};
  expect('='); my $code=expr({}); expect(';');
  my $v=eval $code; die "$name: $@\n$code" if $@; die "$name not lambda" unless ref($v) eq 'CODE'; $defs{$name}=$v;
}
sub app { my $f=shift; $f=$f->($_) for @_; $f }
sub term { my $n=shift; die 'nonnegative decimal expected' unless $n =~ /\A\d+\z/; my $v=$defs{ZERO}; $v=app($defs{SUCC},$v) for 1..$n; $v }
sub num { app($_[0],sub {$_[0]+1},0) }
sub bool { app($_[0],1,0) }
sub list { my $v=shift; my @a; while (1) { my $cell=app($v,sub {undef},sub {my $h=shift; sub {[$h,$_[0]]}}); last unless defined $cell; push @a,$cell->[0]; $v=$cell->[1]; } @a }
sub bnum { my $v=Math::BigInt->new(0); for my $b (reverse list($_[0])) { $v->blsft(1)->badd(bool($b)); } $v }
sub check { my($name,$actual,$expected)=@_; die "FAIL $name: $actual != $expected\n" unless "$actual" eq "$expected"; print "PASS $name\n"; }
if (@ARGV && $ARGV[0] eq '--test') {
  check('Church add',num(app($defs{ADD},term(2),term(3))),5);
  check('Church mul',num(app($defs{MUL},term(2),term(3))),6);
  check('Church pow',num(app($defs{POW},term(2),term(5))),32);
  for my $a (0,1,2,3,7,15,31) { for my $b (0,1,2,5,13) {
    my ($x,$y)=map {app($defs{NTOB},term($_))} ($a,$b);
    die 'binary add' unless bnum(app($defs{BADD},$x,$y))==$a+$b;
    die 'binary mul' unless bnum(app($defs{BMUL},$x,$y))==$a*$b;
    die 'binary lt' unless bool(app($defs{BLT},$x,$y))==($a<$b?1:0);
    die 'binary sub' if $a >= $b && bnum(app($defs{BSUB},$x,$y))!=$a-$b;
    die 'binary mod' if $b && bnum(app($defs{BMOD},$x,$y))!=$a%$b;
  }}
  print "PASS 35 binary operand pairs (add/mul/compare/sub/mod where defined)\n";
  my $positive=app($defs{SEARCH_A},term(2),app($defs{POWER_ROW},term(2),app($defs{RANGE},term(5))));
  check("positive search control n=2",join(",",map {num($_)} list(app($defs{SND},$positive))),"3,4,5,2");
  check("empty FLT range",bool(app($defs{FST},app($defs{PROBE},term(2),term(5)))),0);
  my $w=app($defs{SOME},map {term($_)} (3,4,5,2));
  my $bits=join '',map {bool($_)} list(app($defs{CERT},$w));
  check('witness certificate encoding',$bits,'11111110100000011000001000000010100000010');
  my $a=app($defs{WEAVE_BITS},app($defs{CERT},$defs{NONE}),$defs{NIL});
  my $b=app($defs{WEAVE_BITS},app($defs{CERT},$defs{NONE}),app($defs{NTOB},term(7)));
  check('ER positive',bool(app($defs{ER_BRIDGE},$a,$b)),1);
  check('ER negative',bool(app($defs{ER_BRIDGE},$a,$defs{NIL})),0);
  exit 0;
}
my $entry=$defs{PIPE};
if (@ARGV && $ARGV[0] eq "--raw") {
  shift @ARGV;
  open my $rf,"<","$Bin/flt_church_agc_rope.lambda" or die $!;
  my $raw=<$rf>; close $rf;
  @tok=(); $at=0;
  while ($raw =~ /\G\s*(?:([A-Za-z_][A-Za-z_0-9]*|[\\.();=])|\z)/gc) { last unless defined $1; push @tok,$1; }
  die "invalid raw token" unless (pos($raw)//0)==length($raw);
  my %saved=%defs; %defs=();
  my $rawcode=expr({}); die "trailing raw tokens" unless $at==@tok;
  $entry=eval $rawcode; die $@ if $@;
  %defs=%saved;
}
my ($maxn,$maxval)=@ARGV ? @ARGV : (5,15); die 'usage: run.pl [max_n max_val] | --test' unless !@ARGV || @ARGV==2;
my $p=app($entry,term($maxn),term($maxval));
my $rope=app($defs{FST},$p); my $pair=app($defs{SND},$p);
my $h=bnum(app($defs{FST},$pair)); my $clean=bool(app($defs{SND},$pair));
my $bits=app($defs{CONTENT},$rope);
my $rope2=app($defs{WEAVE_BITS},$bits,app($defs{NTOB},term(7)));
my $hex=$h->as_hex; $hex=~s/^0x//; $hex=('0'x(16-length($hex))).$hex;
print "FLT probe (n<=$maxn, val<=$maxval): no counterexample = ",($clean?'True':'False'),"\n";
print "Rope bits: ",join('',map {bool($_)} list($bits)),"\nInductive rope hash: $hex\n";
print "Ropes content-equivalent: ",bool(app($defs{EQUIVALENT},$rope,$rope2)),"\nER Bridge holds: ",bool(app($defs{ER_BRIDGE},$rope,$rope2)),"\n";
# Original final seal is deliberately at the I/O boundary, not a lambda primitive.
print "Final sealed certificate: ",substr(sha256_hex($h->bstr.':'.($clean?'True':'False')),0,16),"\n";
