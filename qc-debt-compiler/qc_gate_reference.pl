# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# qc_gate_reference.pl — by-reference discharge map for the 625
# gateCorrectness obligations. Each entry maps to the INDEPENDENT gate
# specifications in QCGates.lean (basis-state actions, proved by closed
# computation), NOT to a fresh decide on the gateMatrix table (that
# equality is definitional and proves nothing — see the
# STOP_RECURSIVE_VERIFICATION_WASTE directive, 2026-12-03).
# The gateMatrix table entry is recorded as a definition (cited, not
# claimed as proof); the QCGates theorems are the evidence. Adjoint,
# unitarity, and composition correspondence remain open (recorded per
# entry as open_correspondence, never claimed). Pure Perl. Fail closed:
# any gateCorrectness circuit that is not a single known gate, or any
# angle outside 1/2 and 1/4, dies with the id. Usage:
#   perl qc_gate_reference.pl <qc-obligations.jsonl> <out.jsonl>
use strict;
use warnings;
my ($in, $out) = @ARGV;
die "usage: $0 <qc-obligations.jsonl> <out.jsonl>\n" unless defined $in && defined $out;
my %SPEC = (
    'X'          => ['x_ket0', 'x_ket1'],
    'Y'          => ['y_ket0', 'y_ket1'],
    'Z'          => ['z_ket0', 'z_ket1'],
    'H'          => ['h_ket0', 'h_ket1'],
    'S'          => ['s_ket0', 's_ket1'],
    'Sdg'        => ['sdg_ket0', 'sdg_ket1'],
    'T'          => ['t_ket0', 't_ket1'],
    'Tdg'        => ['tdg_ket0', 'tdg_ket1'],
    'RX|1/2'     => ['rx_half_ket0', 'rx_half_ket1'],
    'RX|1/4'     => ['rx_quarter_ket0', 'rx_quarter_ket1'],
    'RY|1/2'     => ['ry_half_ket0', 'ry_half_ket1'],
    'RY|1/4'     => ['ry_quarter_ket0', 'ry_quarter_ket1'],
    'RZ|1/2'     => ['rz_half_ket0', 'rz_half_ket1'],
    'RZ|1/4'     => ['rz_quarter_ket0', 'rz_quarter_ket1'],
    'CNOT'       => ['cnot_ket00', 'cnot_ket01', 'cnot_ket10', 'cnot_ket11'],
    'CH'         => ['ch_ket00', 'ch_ket01', 'ch_ket10', 'ch_ket11'],
);
my %TABLE = (
    'X' => 'matX', 'Y' => 'matY', 'Z' => 'matZ', 'H' => 'matH',
    'S' => 'matS', 'Sdg' => 'matSdg', 'T' => 'matT', 'Tdg' => 'matTdg',
    'RX|1/2' => 'matRXHalf', 'RX|1/4' => 'matRXQuarter',
    'RY|1/2' => 'matRYHalf', 'RY|1/4' => 'matRYQuarter',
    'RZ|1/2' => 'matRZHalf', 'RZ|1/4' => 'matRZQuarter',
    'CNOT' => 'matCNOT', 'CH' => 'matCH',
);
open my $fh, '<:raw', $in or die "$in: $!\n";
open my $of, '>:raw', $out or die "$out: $!\n";
my $n = 0;
while (my $line = <$fh>) {
    next if $line =~ /^\s*$/;
    my ($id) = $line =~ /"id"\s*:\s*"([^"]+)"/;
    my ($kind) = $line =~ /"kind"\s*:\s*"([^"]+)"/;
    next unless defined $kind && $kind eq 'gateCorrectness';
    my ($circ) = $line =~ /"circuit"\s*:\s*"([^"]+)"/;
    die "$id: no circuit\n" unless defined $circ;
    my ($g, $param) = $circ =~ /\A([A-Za-z]+)(?:\(pi\/(\d+)\))?\(q\d+(?:,q\d+)*\)\z/;
    die "$id: unparsable circuit $circ\n" unless defined $g;
    my $key = defined $param ? "$g|1/$param" : $g;
    my $spec = $SPEC{$key} or die "$id: no QCGates specification for $key\n";
    my $tab = $TABLE{$key} or die "$id: no table literal for $key\n";
    my $thms = join(',', map { "\"$_\"" } @$spec);
    print $of "{\"id\":\"$id\",\"kind\":\"gateCorrectness\",\"gate\":\"$key\",\"gate_matrix_table\":\"QCMatrix.$tab\",\"table_status\":\"definition_not_proof\",\"evidence_theorems\":[$thms],\"evidence_file\":\"qc-debt-compiler/generated/QCGates.lean\",\"verdict\":\"proved_by_reference\",\"open_correspondence\":[\"adjoint\",\"unitarity\",\"sequential_composition\",\"tensor_composition\"]}\n";
    $n++;
}
close $fh; close $of;
print STDERR "qc_gate_reference: mapped $n gateCorrectness entries\n";
exit($n == 625 ? 0 : 1);
