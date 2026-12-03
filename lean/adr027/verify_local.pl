use strict;
use warnings;
use FindBin;
chdir $FindBin::Bin or die $!;
my $gate=$ENV{L0_GATE} // '';
my $lean=$ENV{LEAN_BIN} // 'lean';
$ENV{LEAN_PATH} = "." . (defined $ENV{LEAN_PATH} && length $ENV{LEAN_PATH} ? ":$ENV{LEAN_PATH}" : '');
sub run {
    my (@cmd)=@_;
    print '+ ',join(' ',@cmd),"\n";
    my $r=system(@cmd);
    if ($r != 0) { print "REJECT: command status=$r\n"; exit 1; }
}
run($^X,'check_basis.pl');
run($lean,'--version');
for my $m (qw(Math003Procedure HawkAutoOracle HawkGalois HawkGaloisRing)) {
    run($lean,'-o',"$m.olean","$m.lean");
}
if (!length($gate) || !-f $gate) { print "REJECT: original L0_GATE not supplied\n"; exit 1; }
for my $m (qw(Math003Procedure HawkAutoOracle HawkGalois HawkGaloisRing)) {run($^X,$gate,"$m.lean");}
print "Compiler and gate calls returned zero; inspect printed axioms and original interface correspondence before admission.\n";
# This runner cannot certify the missing original interface correspondence.
exit 1;
