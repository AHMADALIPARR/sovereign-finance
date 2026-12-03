# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# qc_circuit_unitary.pl — mapper for the 625 circuitEquivalence
# obligations. Each id is mapped to its applicable evidence and
# discharged ONLY when actually established. Two routes:
#   proved_by_reference: both circuits reduce, by the established
#     gate-identity rewrite rules (QCGates squares/inverses), to the
#     SAME gate list. The rewrite trace is the evidence; the operator
#     correspondence is QCCircuitUnitary.circuitUnitary.
#   lemma_needed: the equivalence is small enough for a hand-written
#     lemma proof via circuitUnitary (n <= 3 distinct qubits after the
#     sorted renumbering, all 2-qubit gates adjacent in that order),
#     but no such lemma proof exists yet — recorded as missing, never
#     claimed proved. No `decide` is used anywhere: the proof must be
#     a hand-written lemma (composition + Kronecker + basis-action
#     correspondence), built on the AlgC ring laws.
#   unsupported: anything else (n > 3, non-adjacent 2-qubit gate after
#     renumbering, rotation phase) — missing, fail closed.
# The simplifier is a stack reduction (free-group style): adjacent
# inverse pairs cancel, S.S rewrites to Z, T.T rewrites to S. No
# reordering is attempted (diagonal-gate commutation is NOT assumed),
# so a missed equivalence is a false negative, never a false positive.
# Pure Perl. Fail closed: any unparsable claim, wrong-arity gate, or
# count other than 625 dies. Usage:
#   perl qc_circuit_unitary.pl <qc-obligations.jsonl> <out.jsonl>
use strict;
use warnings;
my ($in, $out) = @ARGV;
die "usage: $0 <qc-obligations.jsonl> <out.jsonl>\n" unless defined $in && defined $out;
# Rewrite rules: [gate_a, gate_b] -> result ('REMOVE' or a gate name).
# Evidence theorem per rule (QCGates.lean).
my %RULE = (
    'X|X'       => ['REMOVE', 'x_sq_gate'],
    'Y|Y'       => ['REMOVE', 'y_sq_gate'],
    'Z|Z'       => ['REMOVE', 'z_sq_gate'],
    'H|H'       => ['REMOVE', 'h_sq_gate'],
    'S|Sdg'     => ['REMOVE', 's_sdg_gate'],
    'Sdg|S'     => ['REMOVE', 'sdg_s_gate'],
    'T|Tdg'     => ['REMOVE', 't_tdg_gate'],
    'Tdg|T'     => ['REMOVE', 'tdg_t_gate'],
    'CNOT|CNOT' => ['REMOVE', 'cnot_sq_gate'],
    'CH|CH'     => ['REMOVE', 'ch_sq_gate'],
    'S|S'       => ['Z', 's_sq_gate'],
    'T|T'       => ['S', 't_sq_gate'],
);
my %ARITY = (X=>1, Y=>1, Z=>1, H=>1, S=>1, T=>1, Sdg=>1, Tdg=>1,
             CNOT=>2, CH=>2, RX=>1, RY=>1, RZ=>1);
sub gate_key {
    my ($g) = @_;
    return $g->{name} . '(' . join(',', @{$g->{qs}}) . ')'
        . (defined $g->{angle} ? "[$g->{angle}]" : '');
}
sub parse_circuit {
    my ($s, $pos) = @_;
    my $rest = substr($s, $pos);
    if ($rest =~ /\A(seq|par)\(/) {
        my $kind = $1;
        my $p = $pos + length($kind) + 1;
        my ($g1, $p2) = parse_circuit($s, $p);
        die "expected ',' at $p2 in $s\n" unless substr($s, $p2, 1) eq ',';
        my ($g2, $p3) = parse_circuit($s, $p2 + 1);
        die "expected ')' at $p3 in $s\n" unless substr($s, $p3, 1) eq ')';
        return ([@$g1, @$g2], $p3 + 1);
    }
    if ($rest =~ /\A([A-Za-z]+)(?:\(pi\/(\d+)\))?\(q(\d+(?:,q\d+)*)\)/) {
        my ($name, $angle, $qs) = ($1, $2, $3);
        die "unknown gate $name\n" unless exists $ARITY{$name};
        my @q = map { $_ + 0 } split(/,q/, $qs);
        die "wrong arity for $name: got " . scalar(@q) . "\n"
            unless scalar(@q) == $ARITY{$name};
        my $len = length($&);
        return ([{name => $name, angle => $angle, qs => \@q}], $pos + $len);
    }
    die "unparsable circuit at $pos in $s\n";
}
sub reduce_gates {
    my ($gates) = @_;
    my @stack;
    my @trace;
    for my $g (@$gates) {
        push @stack, $g;
        # Repeatedly reduce the top pair while a rule applies. A rewrite
        # (S.S -> Z, T.T -> S) can expose a new cancellation below it,
        # so the loop re-checks after every push.
        while (@stack >= 2) {
            my $a = $stack[-2];
            my $b = $stack[-1];
            my $rule = $RULE{"$a->{name}|$b->{name}"};
            last unless $rule;
            last unless $a->{qs}[0] == $b->{qs}[0]
                && (@{$a->{qs}} == 1 || $a->{qs}[1] == $b->{qs}[1])
                && !defined $a->{angle} && !defined $b->{angle};
            pop @stack; pop @stack;
            push @trace, $rule->[1];
            if ($rule->[0] ne 'REMOVE') {
                push @stack, {name => $rule->[0], angle => undef, qs => $a->{qs}};
            }
        }
    }
    return (\@stack, \@trace);
}
sub supported_shapes {
    my ($gates, $rank) = @_;
    for my $g (@$gates) {
        if (@{$g->{qs}} == 2) {
            return 0 unless abs($rank->{$g->{qs}[1]} - $rank->{$g->{qs}[0]}) == 1;
        }
    }
    return 1;
}
open my $fh, '<:raw', $in or die "$in: $!\n";
open my $of, '>:raw', $out or die "$out: $!\n";
my ($n, $proved, $ready, $unsupported) = (0, 0, 0, 0);
while (my $line = <$fh>) {
    next if $line =~ /^\s*$/;
    my ($id) = $line =~ /"id"\s*:\s*"([^"]+)"/;
    my ($kind) = $line =~ /"kind"\s*:\s*"([^"]+)"/;
    next unless defined $kind && $kind eq 'circuitEquivalence';
    my ($claim) = $line =~ /"claim"\s*:\s*"([^"]+)"/;
    die "$id: no claim\n" unless defined $claim;
    my ($c1s, $c2s) = $claim =~ /\Acircuit (.*) is unitarily equivalent to circuit (.*)\z/s;
    die "$id: unparsable claim $claim\n" unless defined $c1s && defined $c2s;
    my ($g1, $e1) = parse_circuit($c1s, 0);
    die "$id: trailing input in C1\n" unless $e1 == length($c1s);
    my ($g2, $e2) = parse_circuit($c2s, 0);
    die "$id: trailing input in C2\n" unless $e2 == length($c2s);
    my ($r1, $t1) = reduce_gates($g1);
    my ($r2, $t2) = reduce_gates($g2);
    my $s1 = join(';', map { gate_key($_) } @$r1);
    my $s2 = join(';', map { gate_key($_) } @$r2);
    my $maxq = -1;
    my %seen;
    for my $g (@$g1, @$g2) { for my $q (@{$g->{qs}}) { $seen{$q} = 1; } }
    # Renumbering (QCMatrix design decision): the sorted distinct qubits
    # map to 0..n-1, so the decide size is the distinct count, and a
    # 2-qubit gate is adjacent when its qubits are consecutive in that
    # sorted order (not when their raw indices differ by 1).
    my @sorted = sort { $a <=> $b } keys %seen;
    my $qn = scalar(@sorted);
    my %rank; @rank{@sorted} = (0 .. $#sorted);
    my $rec;
    if ($s1 eq $s2) {
        my %thms;
        $thms{$_} = 1 for (@$t1, @$t2);
        my @ev = sort keys %thms;
        my $evj = join(',', map { "\"$_\"" } @ev);
        my $trj = join(',', map { "\"$_\"" } (@$t1, @$t2));
        $rec = "{\"id\":\"$id\",\"kind\":\"circuitEquivalence\",\"route\":\"proved_by_reference\",\"verdict\":\"proved_by_reference\",\"evidence_theorems\":[$evj],\"evidence_files\":[\"qc-debt-compiler/generated/QCGates.lean\",\"qc-debt-compiler/generated/QCCircuitUnitary.lean\"],\"rewrite_trace\":[$trj],\"reduced_form\":\"$s1\"}";
        $proved++;
    } elsif ($qn <= 3 && supported_shapes($g1, \%rank) && supported_shapes($g2, \%rank)) {
        $rec = "{\"id\":\"$id\",\"kind\":\"circuitEquivalence\",\"route\":\"lemma_needed\",\"verdict\":\"missing_semantics\",\"missing\":\"unitary_matrix_layer\",\"reason\":\"needs_lemma_proof\",\"lemma_n\":$qn,\"evidence_files\":[\"qc-debt-compiler/generated/QCCircuitUnitary.lean\"]}";
        $ready++;
    } else {
        my $why = $qn > 3 ? 'n_too_large' : 'nonadjacent_two_qubit';
        $rec = "{\"id\":\"$id\",\"kind\":\"circuitEquivalence\",\"route\":\"unsupported\",\"verdict\":\"missing_semantics\",\"missing\":\"unitary_matrix_layer\",\"reason\":\"$why\"}";
        $unsupported++;
    }
    print $of "$rec\n";
    $n++;
}
close $fh; close $of;
print STDERR "qc_circuit_unitary: mapped $n circuitEquivalence (proved_by_reference=$proved lemma_needed=$ready unsupported=$unsupported)\n";
exit($n == 625 ? 0 : 1);
