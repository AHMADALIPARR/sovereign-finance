use strict;
use warnings;
sub power { my ($n,$e)=@_; return [$e%$n, int($e/$n)%2 ? -1 : 1]; }
sub product { my ($n,$a,$b)=@_; my $r=power($n,$a->[0]+$b->[0]); $r->[1]*=$a->[1]*$b->[1]; return $r; }
sub image { my ($n,$k,$a)=@_; my $r=power($n,$k*$a->[0]); $r->[1]*=$a->[1]; return $r; }
sub same_vec { return join(',',@{$_[0]}) eq join(',',@{$_[1]}); }
sub matrix { my ($n,$k)=@_; return [map { my $i=$_; [map {my $r=power($n,$k*$_); $r->[0]==$i ? $r->[1] : 0} 0..$n-1] } 0..$n-1]; }
sub mm {my ($a,$b)=@_; my $n=@$a; return [map {my $i=$_; [map {my $j=$_; my $s=0; $s += $a->[$i][$_]*$b->[$_][$j] for 0..$n-1; $s} 0..$n-1]} 0..$n-1];}
sub flat {return join(';',map {join(',',@$_)} @{$_[0]});}
sub poly {my ($x,$y)=@_; my ($a,$b,$c,$d)=@$x;my ($e,$f,$g,$h)=@$y;return [$a*$e-$b*$h-$c*$g-$d*$f,$a*$f+$b*$e-$c*$h-$d*$g,$a*$g+$b*$f+$c*$e-$d*$h,$a*$h+$b*$g+$c*$f+$d*$e];}
sub sigma {my ($x)=@_;return [$x->[0],$x->[3],-$x->[2],$x->[1]];}
my $count=0;
sub ck {my ($cond,$label)=@_; die "FAIL $label\n" unless $cond; ++$count;}
for my $i (0..3) {for my $j (0..3) {ck(same_vec(image(4,3,product(4,[$i,1],[$j,1])),product(4,image(4,3,[$i,1]),image(4,3,[$j,1]))),"basis $i $j");}}
my $m=matrix(4,3);my $id=matrix(4,1);my $mt=[map {my $j=$_; [map {$m->[$_][$j]} 0..3]} 0..3];
ck(flat(mm($m,$m)) eq flat($id),'involution');
ck(flat(mm($mt,$m)) eq flat($id),'identity Gram');
ck(flat($m) ne flat($id),'nonidentity');
my @vs=([0,0,0,0],[1,0,0,0],[2,-3,5,-7],[-11,13,-17,19]);
for my $a (@vs) {for my $b (@vs) {ck(same_vec(sigma(poly($a,$b)),poly(sigma($a),sigma($b))),'coefficient multiplication');}}
print "PASS $count independent arithmetic checks; not Lean verification\n";
