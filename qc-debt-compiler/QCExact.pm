#!/usr/bin/env perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
#
# QCExact — exact executable quantum algebra reference.
# No floating-point coefficients.
# Basis: 1, s, a, sa, i, si, ai, sai
#   s = sqrt(2), a = sqrt(2+s), i^2 = -1
#
# This is a standalone Perl implementation, not a Lean kernel proof.
# It is the independent numerical oracle for the QCKernel / QCMatrix /
# AlgCRing formalization under qc-debt-compiler/generated/.
#
# Usage:
#   perl QCExact.pm --self-test
#   perl QCExact.pm --circuit < circuit.json

package QCExact;
use strict;
use warnings;
use Math::BigRat;
use JSON::PP;

sub rat { my ($x)=@_; my $r=Math::BigRat->new("$x"); die "invalid rational: $x" if $r->is_nan || $r->is_inf; return $r }
sub alg { die 'too many coefficients' if @_>8; my @c=@_; return [map {rat($c[$_] // 0)} 0..7] }
sub coeff { alg($_[0]) }
sub zero { alg() }
sub one { alg(1) }
sub sqrt2 { alg(0,1) }
sub alpha { alg(0,0,1) }
sub ii { alg(0,0,0,0,1) }
sub eqv { my ($x,$y)=@_; for(0..7){return 0 unless $x->[$_]==$y->[$_]} return 1 }
sub is_zero { my ($x)=@_; for(@$x){return 0 unless $_->is_zero} return 1 }
sub add { my ($x,$y)=@_; return [map {$x->[$_]+$y->[$_]} 0..7] }
sub neg { my ($x)=@_; return [map {-$_} @$x] }
sub subtr { add($_[0],neg($_[1])) }
sub conj { my ($x)=@_; return [map {$_<4 ? $x->[$_]->copy : -$x->[$_]} 0..7] }
# Multiply basis monomials by reducing i^2, a^2, then s^2.
sub mul {
    my ($x,$y)=@_; my $r=zero();
    for my $j (0..7) { next if $x->[$j]->is_zero;
        for my $k (0..7) { next if $y->[$k]->is_zero;
            my $v=$x->[$j]*$y->[$k];
            my $es=($j&1)+($k&1);
            my $ea=(($j>>1)&1)+(($k>>1)&1);
            my $ei=(($j>>2)&1)+(($k>>2)&1);
            if($ei==2){$ei=0;$v=-$v}
            my @terms=$ea==2 ? ([$es,0,$v*2],[$es+1,0,$v]) : ([$es,$ea,$v]);
            for my $t (@terms){my($p,$q,$w)=@$t; if($p>=2){$p-=2;$w=$w*2} my $idx=$p+2*$q+4*$ei; $r->[$idx]=$r->[$idx]+$w}
        }
    } return $r;
}
sub scale { mul($_[0],coeff($_[1])) }
sub norm2 { mul(conj($_[0]),$_[0]) }
# Exact sign in the chosen real embedding, using comparisons of squares.
sub sign_rat { $_[0] <=> 0 }
sub sign_s2 {
    my($x,$y)=@_; my $sx=sign_rat($x); my $sy=sign_rat($y);
    return $sy unless $sx; return $sx unless $sy; return $sx if $sx==$sy;
    return $sx*sign_rat($x*$x-2*$y*$y);
}
sub sign_real {
    my($z)=@_; die 'not a real coefficient' if grep {!$_->is_zero} @$z[4..7];
    my $sx=sign_s2(@$z[0,1]); my $sy=sign_s2(@$z[2,3]);
    return $sy unless $sx; return $sx unless $sy; return $sx if $sx==$sy;
    my $x=alg(@$z[0,1]); my $y=alg(@$z[2,3]);
    my $d=subtr(mul($x,$x),mul(alg(2,1),mul($y,$y)));
    return $sx*sign_s2(@$d[0,1]);
}
sub show { return [map {$_->bstr} @{$_[0]}] }
sub shape {my($m)=@_; die 'empty matrix' unless ref($m) eq 'ARRAY' && @$m && ref($m->[0]) eq 'ARRAY' && @{$m->[0]}; my $n=@{$m->[0]}; die 'ragged matrix' if grep {ref($_) ne 'ARRAY' || @$_!=$n} @$m; return (scalar(@$m),$n)}
sub mat { return [map {[map {ref($_) eq 'ARRAY' ? $_ : coeff($_)} @$_]} @_] }
sub ident { my($n)=@_; die 'bad dimension' unless $n>0; return [map {my $j=$_; [map {coeff($_==$j?1:0)} 0..$n-1]} 0..$n-1] }
sub meq {my($a,$b)=@_; my($m,$n)=shape($a); my($p,$q)=shape($b); return 0 if $m!=$p || $n!=$q; for my $i(0..$m-1){for my $j(0..$n-1){return 0 unless eqv($a->[$i][$j],$b->[$i][$j])}} return 1}
sub veq {my($a,$b)=@_;return 0 unless @$a==@$b;for(0..$#$a){return 0 unless eqv($a->[$_],$b->[$_])}return 1}
sub mmul {my($a,$b)=@_; my($m,$k)=shape($a); my($p,$n)=shape($b); die 'matrix dimension mismatch' unless $k==$p; my @r; for my $i(0..$m-1){my @row=map {zero()} 1..$n;for my $t(0..$k-1){next if is_zero($a->[$i][$t]);for my $j(0..$n-1){next if is_zero($b->[$t][$j]);$row[$j]=add($row[$j],mul($a->[$i][$t],$b->[$t][$j]))}}push @r,\@row}return \@r}
sub mv {my($a,$v)=@_;my($m,$n)=shape($a);die 'vector dimension mismatch' unless @$v==$n;my @r;for my $row(@$a){my $z=zero();for(0..$n-1){$z=add($z,mul($row->[$_],$v->[$_])) unless is_zero($row->[$_]) || is_zero($v->[$_])}push @r,$z}return \@r}
sub adj {my($a)=@_;my($m,$n)=shape($a);return [map {my $j=$_;[map {conj($a->[$_][$j])}0..$m-1]}0..$n-1]}
sub kron {my($a,$b)=@_;my($m,$n)=shape($a);my($p,$q)=shape($b);my @r;for my $i(0..$m-1){for my $k(0..$p-1){my @row;for my $j(0..$n-1){for my $l(0..$q-1){push @row,mul($a->[$i][$j],$b->[$k][$l])}}push @r,\@row}}return \@r}
sub tensor_vec {my($a,$b)=@_;return [map {my $v=$_;map {mul($v,$_)} @$b} @$a]}
sub inner {my($a,$b)=@_;die 'inner dimension mismatch' unless @$a==@$b;my $z=zero();for(0..$#$a){$z=add($z,mul(conj($a->[$_]),$b->[$_]))}return $z}
sub outer {my($a,$b)=@_;return [map {my $x=$_;[map {mul($x,conj($_))} @$b]} @$a]}
sub trace {my($a)=@_;my($m,$n)=shape($a);die 'trace needs square matrix' unless $m==$n;my $z=zero();for(0..$m-1){$z=add($z,$a->[$_][$_])}return $z}
sub msub {my($a,$b)=@_;my($m,$n)=shape($a);my($p,$q)=shape($b);die 'shape mismatch' unless $m==$p && $n==$q;return [map {my $i=$_;[map {subtr($a->[$i][$_],$b->[$i][$_])}0..$n-1]}0..$m-1]}
sub mscale {my($a,$c)=@_;return [map {[map {scale($_,$c)} @$_]} @$a]}
sub unitary {my($a)=@_;my($m,$n)=shape($a);return $m==$n && meq(mmul(adj($a),$a),ident($n))}
sub ket {my($n,$j)=@_;die 'basis index out of range' unless $n>0 && $j>=0 && $j<$n && int($j)==$j;return [map {coeff($_==$j?1:0)}0..$n-1]}
sub half_s {scale(sqrt2(),'1/2')}
sub cos8 {scale(alpha(),'1/2')}
sub sin8 {scale(mul(subtr(sqrt2(),one()),alpha()),'1/2')}
sub phase8 {add(cos8(),mul(ii(),sin8()))}
sub phase4 {mul(add(one(),ii()),half_s())}
sub gate_matrix {
    my($g,$angle)=@_; my $h=half_s();my $i=ii();
    return mat([0,1],[1,0]) if $g eq 'X';
    return mat([0,neg($i)],[$i,0]) if $g eq 'Y';
    return mat([1,0],[0,-1]) if $g eq 'Z';
    return mat([$h,$h],[$h,neg($h)]) if $g eq 'H';
    return mat([1,0],[0,$i]) if $g eq 'S';
    return mat([1,0],[0,neg($i)]) if $g eq 'Sdg';
    return mat([1,0],[0,phase4()]) if $g eq 'T';
    return mat([1,0],[0,conj(phase4())]) if $g eq 'Tdg';
    return mat([1,0,0,0],[0,1,0,0],[0,0,0,1],[0,0,1,0]) if $g eq 'CNOT';
    return mat([1,0,0,0],[0,1,0,0],[0,0,$h,$h],[0,0,$h,neg($h)]) if $g eq 'CH';
    die "unsupported gate: $g" unless $g =~ /\AR[XYZ]\z/;
    die 'rotation angle must be 1/2 or 1/4 (in units of pi)' unless defined($angle) && ($angle eq '1/2' || $angle eq '1/4');
    my ($c,$t)=$angle eq '1/2' ? ($h,$h) : (cos8(),sin8());
    return mat([$c,neg(mul($i,$t))],[neg(mul($i,$t)),$c]) if $g eq 'RX';
    return mat([$c,neg($t)],[$t,$c]) if $g eq 'RY';
    my $p=add($c,mul($i,$t));return mat([conj($p),0],[0,$p]);
}
sub bit {my($x,$n,$q)=@_;return ($x>>($n-1-$q))&1}
sub embed {
    my($u,$n,$qs)=@_;die 'qubit count must be integer 1..8' unless defined($n) && $n=~/\A[1-8]\z/;die 'qubits must be nonempty array' unless ref($qs) eq 'ARRAY' && @$qs;
    my %seen;for(@$qs){die 'invalid/repeated qubit' unless defined($_) && /\A\d+\z/ && $_<$n && !$seen{$_}++}
    my($m,$k)=shape($u);die 'gate arity mismatch' unless $m==$k && $m==(1<<@$qs);
    my $d=1<<$n;my @out=map {[map {zero()}1..$d]}1..$d;
    for my $j(0..$d-1){my $local=0;for my $q(@$qs){$local=2*$local+bit($j,$n,$q)}for my $i(0..$m-1){next if is_zero($u->[$i][$local]);my $dest=$j;for my $t(0..$#$qs){my $shift=$n-1-$qs->[$t];$dest=($dest&~(1<<$shift))|(bit($i,scalar(@$qs),$t)<<$shift)}$out[$dest][$j]=$u->[$i][$local]}}
    return \@out;
}
sub support {
    my($c)=@_;die 'invalid circuit node' unless ref($c) eq 'HASH';my $op=$c->{op}//'';return @{$c->{qs}} if $op eq 'gate' && ref($c->{qs}) eq 'ARRAY';die 'invalid composite' unless $op eq 'seq' || $op eq 'par';my %q;return grep {!$q{$_}++} (support($c->{a}),support($c->{b}));
}
sub circuit {
    my($c,$n)=@_;die 'invalid circuit node' unless ref($c) eq 'HASH';my $op=$c->{op}//'';
    return embed(gate_matrix($c->{gate}//'', $c->{angle}),$n,$c->{qs}) if $op eq 'gate';
    die 'invalid circuit operation' unless $op eq 'seq' || $op eq 'par';
    if($op eq 'par'){my %s=map {$_=>1} support($c->{a});die 'parallel circuits overlap' if grep {$s{$_}} support($c->{b})}
    return mmul(circuit($c->{b},$n),circuit($c->{a},$n)); # first a, then b
}
sub gate {my($name,@qs)=@_;return {op=>'gate',gate=>$name,qs=>\@qs}}
sub seq {return {op=>'seq',a=>$_[0],b=>$_[1]}}
sub par {return {op=>'par',a=>$_[0],b=>$_[1]}}
sub born {
    my($v)=@_;die 'state is not normalized' unless eqv(inner($v,$v),one());my @p=map {norm2($_)} @$v;my $sum=zero();for(@p){die 'probability out of bounds' if sign_real($_)<0 || sign_real(subtr(one(),$_))<0;$sum=add($sum,$_)}die 'probability sum mismatch' unless eqv($sum,one());return \@p;
}
sub bell_state {return [half_s(),zero(),zero(),half_s()]}
sub bell_witness {my $v=bell_state();return msub(mscale(ident(4),'1/2'),outer($v,$v))}
sub expectation {my($w,$v)=@_;return inner($v,mv($w,$v))}
sub density_from_mixture {
    my($mix)=@_;die 'empty mixture' unless ref($mix) eq 'ARRAY' && @$mix;my $total=rat(0);my $out;
    for my $entry(@$mix){my($p,$v)=@$entry;my $q=rat($p);die 'negative mixture weight' if $q<0;die 'unnormalized pure state' unless eqv(inner($v,$v),one());my $term=mscale(outer($v,$v),$q);if(!defined $out){$out=$term}else{$out=msub($out,mscale($term,-1))}$total+=$q}die 'mixture weights do not sum to one' unless $total==1;return $out;
}
sub kl_matrix_element {my($a,$b,$ea,$eb)=@_;return inner(mv($ea,$a),mv($eb,$b))}
sub syndrome {my($v,@stabilizers)=@_;return [map {my $w=mv($_,$v);veq($w,$v)?1:veq($w,[map {neg($_)} @$v])?-1:die 'not a stabilizer eigenstate'} @stabilizers]}
sub nand {my($a,$b)=@_;die 'not a bit' unless defined($a)&&defined($b)&&$a=~/\A[01]\z/&&$b=~/\A[01]\z/;return 1-($a&$b)}
sub bnot {nand($_[0],$_[0])}
sub band {bnot(nand($_[0],$_[1]))}
sub bor {nand(bnot($_[0]),bnot($_[1]))}
sub bxor {my($a,$b)=@_;return bor(band($a,bnot($b)),band(bnot($a),$b))}
sub bmux {my($s,$a,$b)=@_;return bor(band($s,$a),band(bnot($s),$b))}

sub self_test {
    require Test::More; Test::More->import();
    my $ok=\&Test::More::ok; my $is=\&Test::More::is;
    $ok->(eqv(mul(sqrt2(),sqrt2()),coeff(2)),'s squared');
    $ok->(eqv(mul(alpha(),alpha()),alg(2,1)),'alpha squared');
    $ok->(eqv(mul(ii(),ii()),coeff(-1)),'i squared');
    my $p=phase8();$ok->(eqv(mul($p,$p),phase4()),'ePi8_sq');$ok->(eqv(mul($p,conj($p)),one()),'ePi8_mul_eNegPi8');
    my $rx=gate_matrix('RX','1/2');$ok->(meq(mmul($rx,$rx),mat([0,neg(ii())],[neg(ii()),0])),'rx_half_sq');
    my $rz=gate_matrix('RZ','1/4');$ok->(meq(mmul($rz,$rz),gate_matrix('RZ','1/2')),'rz_quarter_sq');
    my @g=map {[$_]} qw(X Y Z H S Sdg T Tdg CNOT CH);push @g,map {my $r=$_;map {[$r,$_]} ('1/2','1/4')} qw(RX RY RZ);
    for(@g){$ok->(unitary(gate_matrix(@$_)),"unitary @$_")}
    # Nontrivial ring samples and real order checks, not universal proofs.
    my($x,$y,$z)=(alg(1,'1/2',-2,3,0,1,-1,2),alg(-3,1,2,0,1,2,3,0),alg(2,0,1,-1,2,0,1,1));
    $ok->(eqv(mul(mul($x,$y),$z),mul($x,mul($y,$z))),'sample associativity');
    $ok->(eqv(mul($x,add($y,$z)),add(mul($x,$y),mul($x,$z))),'sample distributivity');
    $ok->(eqv(mul($x,$y),mul($y,$x)),'sample commutativity');
    $ok->(eqv(mul($x,one()),$x),'sample identity');
    $is->(sign_real(subtr(sqrt2(),one())),1,'sqrt2 > 1');$is->(sign_real(subtr(sqrt2(),coeff(2))),-1,'sqrt2 < 2');
    $is->(sign_real(subtr(alpha(),sqrt2())),1,'alpha > sqrt2');
    $is->(sign_real(subtr(alpha(),coeff(2))),-1,'alpha < 2');
    my($a,$b,$c,$d)=map {gate_matrix($_)} qw(H X Z S);
    my $v=[half_s(),mul(ii(),half_s())];
    $ok->(veq(mv(mmul($a,$b),$v),mv($a,mv($b,$v))),'sample matVec composition');
    $ok->(meq(mmul(kron($a,$b),kron($c,$d)),kron(mmul($a,$c),mmul($b,$d))),'sample Kronecker mixed product');
    $ok->(meq(adj(adj(mat([1,2,3],[ii(),0,-1]))),mat([1,2,3],[ii(),0,-1])),'rectangular adjoint involution');
    $ok->(meq(circuit(par(gate('H',0),gate('X',1)),2),kron($a,$b)),'parallel equals tensor');
    $ok->(veq(mv(circuit(gate('CNOT',0,2),3),ket(8,4)),ket(8,5)),'nonadjacent CNOT');
    $ok->(veq(mv(circuit(gate('CNOT',2,0),3),ket(8,1)),ket(8,5)),'reversed nonadjacent CNOT');
    my $bell=mv(circuit(seq(gate('H',0),gate('CNOT',0,1)),2),ket(4,0));
    $ok->(veq($bell,bell_state()),'Bell circuit action');
    my $pr=born($bell);for my $j(0..3){$ok->(eqv($pr->[$j],coeff($j==0||$j==3?'1/2':0)),"Bell probability $j")}
    my $w=bell_witness();$ok->(meq(adj($w),$w),'witness Hermitian');
    $ok->(eqv(expectation($w,$bell),coeff('-1/2')),'Bell witness expectation');
    for my $j(0..3){$ok->(sign_real(expectation($w,ket(4,$j)))>=0,"witness product basis $j")}
    my $rho=density_from_mixture([['1/2',ket(4,0)],['1/2',ket(4,3)]]);$ok->(eqv(trace($rho),one()),'density trace');$ok->(eqv(trace(mmul($w,$rho)),zero()),'separable mixture witness');
    my @err=(ident(8),map {embed(gate_matrix('X'),3,[$_])}0..2);my @logical=(ket(8,0),ket(8,7));
    my @st=(embed(kron(gate_matrix('Z'),gate_matrix('Z')),3,[0,1]),embed(kron(gate_matrix('Z'),gate_matrix('Z')),3,[1,2]));
    my @sy=([1,1],[-1,1],[-1,-1],[1,-1]);
    for my $a(0..3){for my $b(0..3){for my $i(0..1){for my $j(0..1){$ok->(eqv(kl_matrix_element($logical[$i],$logical[$j],$err[$a],$err[$b]),coeff($a==$b&&$i==$j?1:0)),"KL $a $b $i $j")}}}for my $i(0..1){$is->(join(',',@{syndrome(mv($err[$a],$logical[$i]),@st)}),join(',',@{$sy[$a]}),"syndrome $a $i")}}
    for my $a(0..1){for my $b(0..1){$is->(bxor($a,$b),$a^$b,"NAND XOR $a $b");for my $s(0..1){$is->(bmux($s,$a,$b),$s?$a:$b,"NAND MUX $s $a $b")}}}
    for my $bad (sub{gate_matrix('RZ','1/3')},sub{embed(gate_matrix('X'),2,[2])},sub{circuit(par(gate('X',0),gate('H',0)),2)},sub{born([one(),one()])},sub{mmul(mat([1,2]),mat([1,2]))}){my $accepted=eval{$bad->();1};$ok->(!$accepted,'invalid input rejected')}
    Test::More::done_testing();
}
sub main {
    my $mode=shift(@ARGV)//'';
    if($mode eq '--self-test'){self_test();return}
    if($mode eq '--circuit'){local $/;my $in=JSON::PP::decode_json(<STDIN>);my $u=circuit($in->{circuit},$in->{qubits});my $v=mv($u,ket(1<<$in->{qubits},$in->{basis}//0));my $p=born($v);print JSON::PP->new->canonical->pretty->encode({basis_order=>[qw(1 s a sa i si ai sai)],unitary=>unitary($u)?JSON::PP::true:JSON::PP::false,matrix=>[map {[map {show($_)} @$_]} @$u],state=>[map {show($_)} @$v],probabilities=>[map {show($_)} @$p]});return}
    die "Usage: perl $0 --self-test | --circuit < circuit.json\n";
}
main() unless caller;
1;
