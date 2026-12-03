#!/usr/bin/env perl
# SPDX-License-Identifier: AGPL-3.0-only
# hee-oracle.pl — faithful oracle for hee-theorems.kg (Klong semantics).
# Klong % is INTEGER DIVISION; mp(x;y) = x - y*(x%y) is the mod.
# Pure Perl. Check only — the proof is HEEObligations.v (Coq).
use strict; use warnings; use integer;
my $Q = 2147483647;
sub idiv { my ($a,$b)=@_; return $a/$b; }
sub mp   { my ($x,$y)=@_; return $x - $y*idiv($x,$y); }
sub B { my ($r,$i)=@_; return [$r,$i]; }
sub Beq { my ($a,$b)=@_; return $a->[0]==$b->[0] && $a->[1]==$b->[1]; }
sub badd { my ($x,$y)=@_; return [mp($x->[0]+$y->[0],$Q), mp($x->[1]+$y->[1],$Q)]; }
sub bsub { my ($x,$y)=@_; return [mp($Q+$x->[0]-$y->[0],$Q), mp($Q+$x->[1]-$y->[1],$Q)]; }
sub bmul { my ($x,$y,$d)=@_;
  my ($a,$b,$c,$e)=($x->[0],$x->[1],$y->[0],$y->[1]);
  my $ac=mp($a*$c,$Q); my $bd=mp($b*$e,$Q);
  my $ad=mp($a*$e,$Q); my $bc=mp($b*$c,$Q);
  my $qmd=$Q-$d;
  my $re=mp($ac+$Q-mp($qmd*$bd,$Q),$Q);
  my $im=mp($ad+$bc,$Q);
  return [$re,$im]; }
sub bconj { my ($x)=@_; return [$x->[0], mp($Q-$x->[1],$Q)]; }
sub bsc { my ($x,$s)=@_; return [mp($x->[0]*$s,$Q), mp($x->[1]*$s,$Q)]; }
my $MID = [[B(1,0),B(0,0)],[B(0,0),B(1,0)]];
my $MZERO = [[B(0,0),B(0,0)],[B(0,0),B(0,0)]];
sub MatEq { my ($A,$B)=@_; for my $r (0,1){ for my $c (0,1){ return 0 unless Beq($A->[$r][$c],$B->[$r][$c]); } } return 1; }
sub mmul { my ($A,$B,$d)=@_;
  return [[badd(bmul($A->[0][0],$B->[0][0],$d), bmul($A->[0][1],$B->[1][0],$d)),
           badd(bmul($A->[0][0],$B->[0][1],$d), bmul($A->[0][1],$B->[1][1],$d))],
          [badd(bmul($A->[1][0],$B->[0][0],$d), bmul($A->[1][1],$B->[1][0],$d)),
           badd(bmul($A->[1][0],$B->[0][1],$d), bmul($A->[1][1],$B->[1][1],$d))]]; }
sub madd { my ($A,$B)=@_; return [[badd($A->[0][0],$B->[0][0]), badd($A->[0][1],$B->[0][1])],
                                 [badd($A->[1][0],$B->[1][0]), badd($A->[1][1],$B->[1][1])]]; }
sub msub { my ($A,$B)=@_; return [[bsub($A->[0][0],$B->[0][0]), bsub($A->[0][1],$B->[0][1])],
                                 [bsub($A->[1][0],$B->[1][0]), bsub($A->[1][1],$B->[1][1])]]; }
sub msc { my ($A,$s)=@_; return [[bsc($A->[0][0],$s), bsc($A->[0][1],$s)],
                                [bsc($A->[1][0],$s), bsc($A->[1][1],$s)]]; }
sub madj { my ($A)=@_; return [[bconj($A->[0][0]), bconj($A->[1][0])],
                              [bconj($A->[0][1]), bconj($A->[1][1])]]; }
sub fact { my ($n)=@_; my $r=1; $r*=$_ for 2..$n; return $r; }
sub powmod { my ($b,$e)=@_;
  return 1 if $e==0;
  if (mp($e,2)==0) { return powmod(mp($b*$b,$Q), idiv($e,2)); }
  return mp($b*powmod(mp($b*$b,$Q), idiv($e,2)), $Q); }
sub ifact { my ($n)=@_; return powmod(fact($n), $Q-2); }
sub hsme_taylor { my ($A,$M,$m,$E,$term,$d)=@_;
  while ($m <= $M) {
    $E = madd($E, msc(mmul($term,$A,$d), ifact($m)));
    $term = mmul($term,$A,$d); $m++;
  }
  return $E; }
sub sq_loop { my ($E,$k,$d)=@_; while ($k>0){ $E=mmul($E,$E,$d); $k--; } return $E; }
sub hsme { my ($H,$t,$d,$ks,$M)=@_;
  my $sc = idiv($t, 2**$ks);
  my $A = [[bsc([$Q-$H->[0][0][1], $H->[0][0][0]], $sc), bsc([$Q-$H->[0][1][1], $H->[0][1][0]], $sc)],
           [bsc([$Q-$H->[1][0][1], $H->[1][0][0]], $sc), bsc([$Q-$H->[1][1][1], $H->[1][1][0]], $sc)]];
  my $E = hsme_taylor($A,$M,1,$MID,$MID,$d);
  return sq_loop($E,$ks,$d); }
sub hash_to_ham { my ($ch)=@_; my $n=scalar @$ch;
  my $e0 = $n>0 ? $ch->[0] : B(0,0); my $e1 = $n>1 ? $ch->[1] : B(0,0);
  my $e2 = $n>2 ? $ch->[2] : B(0,0); my $e3 = $n>3 ? $ch->[3] : B(0,0);
  return [[$e0,$e1],[$e2,$e3]]; }
sub chunk4 { my ($lst)=@_; my $n=scalar @$lst; my $nc=idiv($n,4); my @out;
  for my $x (0..$nc-1){ push @out, [$lst->[4*$x],$lst->[4*$x+1],$lst->[4*$x+2],$lst->[4*$x+3]]; }
  return \@out; }
sub anomaly_op { my ($ledger,$d,$alpha,$omega,$phi)=@_;
  my $n=scalar @$ledger; my $sixinv=powmod(6,$Q-2); my $twoinv=powmod(2,$Q-2);
  my @out;
  for my $i (0..$n-1){ my $ell=$ledger->[$i];
    my $x=mp($omega*$i+$phi,$Q); my $x2=mp($x*$x,$Q); my $x3=mp($x2*$x,$Q);
    my $sinx=mp($x+$Q-mp($x3*$sixinv,$Q),$Q);
    my $ph=mp($alpha*$sinx,$Q); my $ph2=mp($ph*$ph,$Q);
    my $cosp=mp(1+$Q-mp($ph2*$twoinv,$Q),$Q);
    push @out, bmul($ell,[$cosp,$ph],$d); }
  return \@out; }
sub metric_tensor { my ($A,$B,$d)=@_; my $AtB=mmul(madj($A),$B,$d);
  return badd($AtB->[0][0],$AtB->[1][1]); }
sub isqrt_loop { my ($n,$lo,$hi)=@_;
  while (1){ return $hi if $lo>$hi; my $mid=idiv($lo+$hi,2);
    if ($mid*$mid <= $n){ $lo=$mid+1; } else { $hi=$mid-1; } } }
sub isqrt { my ($n)=@_; return isqrt_loop($n,0,$n); }
# Klong @ indexing (measured on kg): index == length returns the LAST
# element (a@2 on [10;20] is 20; a@5 is a range error). Clamp to last.
sub kidx { my ($i,$l)=@_; my $n=scalar @$l; return $l->[$i<$n ? $i : $n-1]; }
sub er_bridge { my ($tau,$kappa,$bulk)=@_;
  my $fk=isqrt($kappa);
  my $Mk=kidx($kappa,$bulk);
  my $hsh=mp($Mk->[0][0][0] + $Mk->[1][1][0], scalar @$bulk);
  my $knext=mp($kappa+$hsh, scalar @$bulk);
  return [mp($tau+$fk,$Q), $knext]; }
sub fp_loop { my ($bulk,$d,$S,$i,$psi,$tau,$kappa)=@_;
  while ($i < $S){ my $u=kidx($kappa,$bulk); my $psi1=mmul($u,$psi,$d);
    my $tk=er_bridge($tau,$kappa,$bulk);
    ($psi,$tau,$kappa)=(madj($psi1),$tk->[0],$tk->[1]); $i++; }
  return $psi; }
sub fp_recur { my ($bulk,$d,$S)=@_; return fp_loop($bulk,$d,$S,0,$MID,0,0); }
sub hee { my ($ledger,$d,$alpha,$omega,$S)=@_;
  my $bulk=[map { hsme(hash_to_ham($_),1,$d,3,10) } @{chunk4($ledger)}];
  my $pl=anomaly_op($ledger,$d,$alpha,$omega,0);
  my $pbulk=[map { hsme(hash_to_ham($_),1,$d,3,10) } @{chunk4($pl)}];
  my $anomaly=0;
  for my $x (0..scalar(@$bulk)-1){ $anomaly=1 if Beq(metric_tensor($bulk->[$x],$pbulk->[$x],$d), B(0,0)); }
  my $psi=fp_recur($bulk,$d,$S);
  return [$bulk,$anomaly,$psi]; }
sub mat_str { my ($M)=@_;
  return sprintf("((%d,%d),(%d,%d),(%d,%d),(%d,%d))",
    $M->[0][0][0],$M->[0][0][1],$M->[0][1][0],$M->[0][1][1],
    $M->[1][0][0],$M->[1][0][1],$M->[1][1][0],$M->[1][1][1]); }
sub ledger_eq { my ($a,$b)=@_; return 0 unless scalar(@$a)==scalar(@$b);
  for my $i (0..$#$a){ return 0 unless Beq($a->[$i],$b->[$i]); } return 1; }
sub bulk_eq { my ($a,$b)=@_; return 0 unless scalar(@$a)==scalar(@$b);
  for my $i (0..$#$a){ return 0 unless MatEq($a->[$i],$b->[$i]); } return 1; }

# --- Theorem 1 ---
my $ledger1=[B(1,0),B(2,0),B(3,0),B(4,0)];
my $r1=hee($ledger1,0,0,0,50); my $r2=hee($ledger1,0,0,0,50);
my $t1 = bulk_eq($r1->[0],$r2->[0]) && $r1->[1]==$r2->[1] && MatEq($r1->[2],$r2->[2]);
print "O1 determinism: ", $t1 ? "PASS" : "FAIL", " anomaly=", $r1->[1], " psi=", mat_str($r1->[2]), "\n";
# --- Theorem 2 ---
my $Ua=hsme($MID,1,1,3,10); my $Da=msub($Ua,$MID); my $Da2=mmul($Da,$Da,1);
my $Ub=hsme($MID,8,0,3,10); my $Db=msub($Ub,$MID); my $Db2=mmul($Db,$Db,0);
print "O2a Ua=", mat_str($Ua), " Da2=", mat_str($Da2), " zero=", (MatEq($Da2,$MZERO)?"YES":"NO"), "\n";
print "O2b Ub=", mat_str($Ub), " Db2=", mat_str($Db2), " zero=", (MatEq($Db2,$MZERO)?"YES":"NO"), "\n";
print "O2: ", (MatEq($Da2,$MZERO) && MatEq($Db2,$MZERO)) ? "PASS" : "FAIL", "\n";
# --- Theorem 3 ---
my $pl=anomaly_op($ledger1,0,0,7,0);
print "O3 identity: ", ledger_eq($ledger1,$pl) ? "PASS" : "FAIL", "\n";
# --- Theorem 4 ---
my @imgs = map { mp($_+3,16) } (0..15);
my @sorted = sort { $a <=> $b } @imgs;
my $t4 = join(",",@sorted) eq join(",",0..15);
print "O4 sorted=[", join(",",@sorted), "] ", $t4 ? "PASS" : "FAIL", "\n";
# --- Theorem 5 ---
my $ledger5=[map { B($_,0) } (1..8)];
my $bulk5=[map { hsme(hash_to_ham($_),1,0,3,5) } @{chunk4($ledger5)}];
print "O5 bulk chunks=", scalar(@$bulk5), "\n";
my $psi5=fp_recur($bulk5,0,500);
print "O5 psi=", mat_str($psi5), "\n";
print "O5 shape 2x2: PASS (by construction; value above)\n";
# --- Theorem 6 ---
my $tk1=er_bridge(0,2,$bulk5); my $tk2=er_bridge(1000,2,$bulk5);
print "O6 tk1=($tk1->[0],$tk1->[1]) tk2=($tk2->[0],$tk2->[1]) kappa-equal=",
  ($tk1->[1]==$tk2->[1]?"YES":"NO"), " ", ($tk1->[1]==$tk2->[1]?"PASS":"FAIL"), "\n";
# --- ifact spot checks ---
for my $m (1..10){ my $f=fact($m); print "ifact $m: fact=$f ifact=", ifact($m),
  " check=", (mp($f*ifact($m),$Q)==1?"OK":"BAD"), "\n"; }
