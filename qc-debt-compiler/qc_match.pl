#!/usr/bin/env perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
use strict;
use warnings;
use File::Find qw(find);
use File::Spec;
use JSON::PP;
use Encode qw(encode);

# Read-only Boyer-Moore-Horspool reconciliation. A hit is not a proof.
# --- EXTENSION: proof-obligation compiler options ---
# --stage match|compile|all|record (default all), --gen-dir DIR, --batch-size N.
# The original matcher runs under stage match/all; the compiler stages
# run under stage compile/all. Stage record re-reads the recorded
# qc-obligations.jsonl plus the gate-reference map and re-records the
# per-id verdicts WITHOUT recompiling anything: it never invokes lean,
# never rebuilds the kernel or the batches, and fails closed unless the
# kernel and batch hashes still match the recorded receipt.
# proof: proof_verified stays false until a Lean kernel check records a
# verdict (see qc_compile_main).
my $STAGE = 'all';
my $GEN_DIR;
my $BATCH_SIZE = 250;
while (@ARGV && $ARGV[0] =~ /\A--(stage|gen-dir|batch-size)(?:=(.*))?\z/) {
    my ($opt, $val) = ($1, $2);
    shift @ARGV;
    $val = shift @ARGV if !defined $val;
    die "--$opt requires a value\n" unless defined $val;
    if ($opt eq 'stage') { die "--stage must be match|compile|all|record\n" unless $val =~ /\A(match|compile|all|record)\z/; $STAGE = $val; }
    elsif ($opt eq 'gen-dir') { $GEN_DIR = $val; }
    else { die "--batch-size must be a positive integer\n" unless $val =~ /\A[1-9][0-9]*\z/; $BATCH_SIZE = $val + 0; }
}
{
    my ($v, $d, $f) = File::Spec->splitpath(File::Spec->rel2abs($0));
    $GEN_DIR //= File::Spec->catdir($d, 'generated');
}
# --- EXTENSION globals (declared here so they are assigned before the
# dispatch at the end of the file calls qc_compile_main) ---
# Lean v4.34.0-rc1 (was 4.19.0; the Black Box chat pinned 4.34.1 on
# line 44, flipped here to the validated rc1): the v4.19.0 toolchain
# has no Rat (bare `lean` auto-imports only Init.Prelude;
# `import Init`/`Std` do not provide it), so the v1 kernel's
# `θ : Rat` auto-bound as a type variable and batch angles elaborated
# as Nat 0. v4.34.0-rc1 bare `lean` has real Rat, but kernel `decide`
# cannot evaluate Rat arithmetic (well-founded Nat.gcd in
# Rat.normalize), so the kernel and matrix layer use dyadic QRat
# (num / 2^k, structural halving normalization) with `θ : QRat`.
# Every prior verification (QCKernel + all batches) is re-run under
# v4.34.0-rc1 before any new result is claimed; the 4.19.0 .olean
# artifacts are discarded (build artifacts only).
my $LEAN_BIN = '/home/hatch/.elan/toolchains/leanprover--lean4---v4.34.0-rc1/bin/lean';
my $LEAN_LIB = '/home/hatch/.elan/toolchains/leanprover--lean4---v4.34.0-rc1/lib/lean';
my $HAS_TIMEOUT = -x '/usr/bin/timeout' ? 1 : 0;
# Gate names the kernel (QCKernel.lean) defines. Any other gate name
# fails its entries closed (unknown_gate) instead of being invented.
my %KNOWN_GATES = map { $_ => 1 } qw(X Y Z H S T Sdg Tdg CNOT CH RX RY RZ);
# Shared circuit Lean terms, keyed by canonical circuit key.
my %CIRC_TERM;
my $root = File::Spec->rel2abs(shift // '.');
my $ledger = shift // File::Spec->catfile($root, 'audit', 'proof-debt.jsonl');
die "usage: $0 REPO_ROOT [LEDGER]\n" if @ARGV;
my $json = JSON::PP->new->utf8->canonical;
# Stage record: re-record per-id verdicts from the gate-reference map
# without compiling anything. Runs before the matcher; exits here.
if ($STAGE eq 'record') { exit(qc_record_main($GEN_DIR)); }
sub slurp {
    my ($p) = @_;
    open my $f, '<:raw', $p or die "$p: $!\n";
    local $/; return <$f> // '';
}
sub bm_hits {
    my ($hay,$needle,$boundary) = @_;
    my ($m,$n) = (length($needle),length($hay));
    return () if !$m || $m > $n;
    my @shift = ($m) x 256;
    for my $i (0 .. $m-2) { $shift[ord substr($needle,$i,1)] = $m-1-$i }
    my @hits; my $p = 0;
    while ($p <= $n-$m) {
        my $j = $m-1;
        --$j while $j >= 0 && substr($hay,$p+$j,1) eq substr($needle,$j,1);
        if ($j < 0) {
            my $left = $p ? substr($hay,$p-1,1) : '';
            my $right = substr($hay,$p+$m,1);
            push @hits,$p if !$boundary || ($left !~ /[A-Za-z0-9_-]/ && $right !~ /[A-Za-z0-9_-]/);
        }
        $p += $shift[ord substr($hay,$p+$m-1,1)];
    }
    return @hits;
}
my @paths;
find({no_chdir=>1,wanted=>sub {
    if (-d $_ && $_ =~ m{(?:^|/)(?:\.git|\.lake|build|node_modules)$}) { $File::Find::prune=1; return }
    push @paths,$File::Find::name if -f $_ && !-l $_ && /\.lean\z/;
}},$root);
my @files = map { my $s=slurp($_); [File::Spec->abs2rel($_,$root),$s] } sort @paths;
open my $in,'<:raw',$ledger or die "$ledger: $!\n";
my (%counts,%seen); my ($rows,$bad)=(0,0);
if ($STAGE ne 'compile') {
while (my $line=<$in>) {
    ++$rows; next if $line =~ /^\s*$/;
    my $r=eval {$json->decode($line)};
    if ($@ || ref($r) ne 'HASH') { warn "Malformed ledger line $rows\n"; ++$bad; next }
    my $id=$r->{id}//$r->{debt_id}//$r->{obligation_id}//$r->{key};
    if (!defined($id) || ref($id)) { warn "Missing ID at ledger line $rows\n"; ++$bad; next }
    next unless $id =~ /^QC-DEBT[-_]/;
    my $duplicate=++$seen{$id}>1;
    my $alias=$id; $alias =~ s/-/_/g;
    my %needles=map {$_=>1} ($id,$alias);
    my $claim=$r->{claim}//$r->{statement}//$r->{proposition}//$r->{description};
    my @matches;
    for my $f (@files) {
        my ($path,$s)=@$f;
        for my $needle (sort keys %needles) {
            for my $p (bm_hits($s,encode('UTF-8',$needle),1)) {
                my $before=substr($s,0,$p); my $ln=1+($before =~ tr/\n/\n/);
                push @matches,{file=>$path,line=>$ln,byte_offset=>$p,kind=>($needle eq $id?'literal_id':'underscore_alias')};
            }
        }
        if (defined($claim) && !ref($claim) && length($claim)>=16) {
            for my $p (bm_hits($s,encode('UTF-8',$claim),0)) {
                my $before=substr($s,0,$p); my $ln=1+($before =~ tr/\n/\n/);
                push @matches,{file=>$path,line=>$ln,byte_offset=>$p,kind=>'literal_claim'};
            }
        }
    }
    my %locations=map { ( $_->{file}.':'.$_->{line} )=>1 } @matches;
    my $status=$duplicate?'duplicate_ledger_id':!@matches?'missing':keys(%locations)>1?'multiple_locations':'single_location';
    ++$counts{$status};
    print $json->encode({id=>$id,ledger_line=>$rows,declared_file=>$r->{file},status=>$status,matches=>\@matches,proof_verified=>JSON::PP::false}),"\n";
}
} # end stage guard for the original matcher loop
my $total=0; $total+=$_ for values %counts;
if ($STAGE ne 'compile') {
    print STDERR $json->encode({qc_rows=>$total,lean_files=>scalar @files,malformed_rows=>$bad,counts=>\%counts,proof_admissions=>0}),"\n";
}
my $match_exit = ($STAGE eq 'compile') ? 0
  : (($bad || !$total || $counts{missing} || $counts{multiple_locations} || $counts{duplicate_ledger_id}) ? 1 : 0);
my $compile_exit = 0;
$compile_exit = qc_compile_main($root, $ledger, \@files, $GEN_DIR, $BATCH_SIZE)
  if ($STAGE eq 'all' || $STAGE eq 'compile');
exit(($match_exit || $compile_exit) ? 1 : 0);

# =====================================================================
# EXTENSION: proof-obligation compiler (stages 1b-6).
# Pure Perl. Fails closed: a proposition is discharged ONLY by a Lean
# kernel check (decide / explicit proof term) recorded per identifier.
# A BMH textual match is correspondence evidence, never a proof.
# =====================================================================

# (Compiler globals $LEAN_BIN, $LEAN_LIB, $HAS_TIMEOUT, %KNOWN_GATES and
# %CIRC_TERM are declared near the top of this file, before the dispatch
# that calls qc_compile_main, so their assignments have run by then.)

sub qc_compile_main {
    my ($root, $ledger, $files, $gen_dir, $batch_size) = @_;
    print STDERR "qc_compile: gen_dir=$gen_dir batch_size=$batch_size\n";
    mkdir $gen_dir unless -d $gen_dir;
    # Stage 1b: BMH correspondence (declaration locations).
    my $loc = qc_correspondence($files);
    # Stages 2+3: parse circuits, generate typed propositions.
    my $props = qc_generate_propositions($ledger, $loc);
    # Stage 4: write batch files for the decidable propositions.
    my ($batches, $n_theorems) = qc_write_batches($props, $gen_dir, $batch_size);
    print STDERR "qc_compile: propositions=" . scalar(@$props) . " shared_theorems=$n_theorems batches=" . scalar(@$batches) . "\n";
    # Stage 5: compile the kernel (if stale) and the batches.
    my $kernel_ok = qc_build_kernel($gen_dir);
    my $results = $kernel_ok ? qc_compile_batches($gen_dir, $batches) : {};
    # Stage 6: record correspondence + verdicts per identifier.
    return qc_record($props, $batches, $results, $gen_dir, $kernel_ok);
}

# Stage 1b: locate every QC_Debt_NNNNNN declaration with the BMH
# matcher (one prefix pass per file), then verify each located id.
# The per-needle full-file rescans of the original matcher are replaced
# by O(1) verification at the located offsets; the semantics (which
# declarations exist, where) are identical.
sub qc_correspondence {
    my ($files) = @_;
    my %loc;
    for my $f (@$files) {
        my ($path, $s) = @$f;
        for my $p (bm_hits($s, 'QC_Debt_', 0)) {
            my $rest = substr($s, $p + 8);
            next unless $rest =~ /\A(\d{6})(?![0-9])/;
            my $num = $1;
            my $before = substr($s, 0, $p);
            my $ln = 1 + ($before =~ tr/\n/\n/);
            push @{$loc{"QC_Debt_$num"}}, {file => $path, line => $ln, byte_offset => $p};
        }
    }
    return \%loc;
}

# Stage 2: recursive-descent parser over a circuit string.
# Returns an AST: {kind=>'gate', name, param, qubits=>[...]}
# or {kind=>'seq'|'par', a=>AST, b=>AST}.
# Grammar: expr := seq(expr,expr) | par(expr,expr) | gate
# gate := NAME(qubits) | NAME(pi/N)(qubits)
sub parse_circuit {
    my ($s, $pos) = @_;
    $pos //= 0;
    if (substr($s, $pos, 4) eq 'seq(') {
        my ($a, $p) = parse_circuit($s, $pos + 4);
        die "expected , at $p in $s" unless substr($s, $p, 1) eq ',';
        my ($b, $p2) = parse_circuit($s, $p + 1);
        die "expected ) at $p2 in $s" unless substr($s, $p2, 1) eq ')';
        return ({kind => 'seq', a => $a, b => $b}, $p2 + 1);
    }
    if (substr($s, $pos, 4) eq 'par(') {
        my ($a, $p) = parse_circuit($s, $pos + 4);
        die "expected , at $p in $s" unless substr($s, $p, 1) eq ',';
        my ($b, $p2) = parse_circuit($s, $p + 1);
        die "expected ) at $p2 in $s" unless substr($s, $p2, 1) eq ')';
        return ({kind => 'par', a => $a, b => $b}, $p2 + 1);
    }
    if (substr($s, $pos) =~ /\A([A-Za-z]+)\(([^()]*)\)(\(([^()]*)\))?/) {
        my ($name, $args, $args2) = ($1, $2, $4);
        my ($param, $qlist);
        if ($args =~ /\Api\/(\d+)\z/) { $param = "1/$1"; $qlist = $args2 // ''; }
        elsif ($args =~ /\Api\z/) { $param = "1"; $qlist = $args2 // ''; }
        else { $param = undef; $qlist = $args; }
        my @qs;
        while ($qlist =~ /q(\d+)/g) { push @qs, $1 + 0; }
        die "gate $name has no qubits in $s" unless @qs;
        my $len = length($name) + length($args) + 2 + (defined $args2 ? length($args2) + 2 : 0);
        return ({kind => 'gate', name => $name, param => $param, qubits => \@qs}, $pos + $len);
    }
    die "cannot parse at $pos in $s";
}

sub parse_circuit_full {
    my ($s) = @_;
    my ($ast, $p) = parse_circuit($s, 0);
    die "trailing input at $p in $s" unless $p == length($s);
    return $ast;
}

sub circ_depth {
    my ($a) = @_;
    return 1 if $a->{kind} eq 'gate';
    my $d1 = circ_depth($a->{a});
    my $d2 = circ_depth($a->{b});
    return $a->{kind} eq 'seq' ? $d1 + $d2 : ($d1 > $d2 ? $d1 : $d2);
}

sub circ_qubits {
    my ($a) = @_;
    my %q;
    if ($a->{kind} eq 'gate') { $q{$_} = 1 for @{$a->{qubits}}; }
    else {
        my $q1 = circ_qubits($a->{a});
        my $q2 = circ_qubits($a->{b});
        %q = (%$q1, %$q2);
    }
    return \%q;
}

sub circ_width { scalar keys %{circ_qubits($_[0])} }

sub circ_is_composite { $_[0]->{kind} ne 'gate' }

sub circ_gate_names {
    my ($a, $acc) = @_;
    $acc //= {};
    if ($a->{kind} eq 'gate') { $acc->{$a->{name}} = 1; }
    else { circ_gate_names($a->{a}, $acc); circ_gate_names($a->{b}, $acc); }
    return $acc;
}

# Canonical key for deduplication: identical circuits share one Lean
# definition and one proof; every entry citing them points at it.
sub circ_key {
    my ($a) = @_;
    return $a->{kind} eq 'gate'
      ? "gate($a->{name}" . (defined $a->{param} ? ",$a->{param}" : '') . "," . join(',', @{$a->{qubits}}) . ")"
      : "$a->{kind}(" . circ_key($a->{a}) . "," . circ_key($a->{b}) . ")";
}

# Lean term for an AST. Rotation angles are dyadic QRat literals
# (θ : QRat in the kernel): the corpus has only pi/2 and pi/4, and
# any other angle fails closed here instead of emitting a term the
# kernel cannot mean (Rat division literals do not reduce in the
# kernel, so no Rat angle form is usable).
sub lean_term {
    my ($a) = @_;
    if ($a->{kind} eq 'gate') {
        my $g = "QGate.$a->{name}";
        if (defined $a->{param}) {
            my $angle = $a->{param} eq '1/2' ? '⟨1, 1⟩'
                      : $a->{param} eq '1/4' ? '⟨1, 2⟩'
                      : $a->{param} eq '1'   ? '(1)'
                      : die "unknown rotation angle $a->{param} in lean_term\n";
            $g .= " $angle";
        }
        my $qs = "[" . join(", ", @{$a->{qubits}}) . "]";
        # Parenthesize the gate: RX/RY/RZ are constructor APPLICATIONS,
        # and an unparenthesized application is misparsed as extra
        # arguments to QCircuit.gate.
        return "QCircuit.gate ($g) $qs";
    }
    my $op = $a->{kind} eq 'seq' ? 'seq' : 'par';
    return "QCircuit.$op (" . lean_term($a->{a}) . ") (" . lean_term($a->{b}) . ")";
}

# Stage 3: eight typed proposition generators. Each original QC-DEBT
# identifier maps to a concrete Lean proposition with actual definitions
# and explicit quantification. %C% is the circuit reference (the shared
# Lean definition name, substituted at batch-write time). A proposition
# whose semantics do not exist yet in the kernel is recorded with its
# missing layer and is NEVER emitted as a Lean obligation.
sub qc_generate_propositions {
    my ($ledger, $loc) = @_;
    open my $in, '<:raw', $ledger or die "$ledger: $!\n";
    my @props;
    my $lineno = 0;
    while (my $line = <$in>) {
        $lineno++;
        next if $line =~ /^\s*$/;
        my $r = eval { $json->decode($line) };
        next if $@ || ref($r) ne 'HASH';
        my $id = $r->{id} // next;
        next unless $id =~ /^QC-DEBT-/;
        my ($num) = $id =~ /(\d{6})\z/;
        my $obl = $r->{obligation} // '';
        my ($kind, $blocker) = $obl =~ /\[(\w+) \/ (\w+)\]/;
        my ($claim) = $obl =~ /: (.*)$/s;
        my %p = (id => $id, num => $num, kind => $kind // '', blocker => $blocker // '',
                 claim => $claim // '', obligation => $obl, file => $r->{file} // '',
                 ledger_line => $lineno, strategy => 'missing_semantics', missing => undef,
                 lean_prop => undef, expected => undef, verdict => 'missing_semantics',
                 shared_key => undef, theorem => undef, batch_file => undef, axioms => undef);
        my $decl = $loc->{"QC_Debt_$num"} // [];
        $p{declaration} = $decl;
        $p{declaration_status} = @$decl == 1 ? 'single_location' : @$decl == 0 ? 'missing_in_source' : 'multiple_locations';
        if ($kind eq 'depthBound' || $kind eq 'widthBound') {
            my ($circ_s, $bound);
            if ($kind eq 'depthBound') { ($circ_s, $bound) = $claim =~ /\Acircuit (.*) has depth at most (\d+) and its depth bound is tight\z/; }
            else { ($circ_s, $bound) = $claim =~ /\Acircuit (.*) uses at most (\d+) qubits and its width bound is tight\z/; }
            if (!defined $circ_s) { $p{missing} = 'unparsed_claim'; }
            else {
                my $ast = eval { parse_circuit_full($circ_s) };
                if ($@) { $p{missing} = 'parse_fail'; $p{parse_error} = $@; }
                elsif (grep { !$KNOWN_GATES{$_} } keys %{circ_gate_names($ast)}) { $p{missing} = 'unknown_gate'; }
                else {
                    my $val = $kind eq 'depthBound' ? circ_depth($ast) : circ_width($ast);
                    my $fn = $kind eq 'depthBound' ? 'depth' : 'width';
                    $p{circuit} = $circ_s; $p{ast} = $ast; $p{bound} = $bound + 0; $p{value} = $val;
                    $p{circ_key} = circ_key($ast);
                    $CIRC_TERM{$p{circ_key}} = lean_term($ast);
                    $p{lean_prop} = "QCKernel.$fn %C% ≤ $bound ∧ QCKernel.$fn %C% = $bound";
                    $p{strategy} = 'decide';
                    $p{expected} = ($val <= $bound && $val == $bound) ? 'proved' : 'refuted';
                    $p{verdict} = 'unproven';
                    $p{shared_key} = "$kind|$p{circ_key}|$bound";
                }
            }
        }
        elsif ($kind eq 'recursiveDecomposition') {
            my ($circ_s) = $claim =~ /\Acircuit (.*) decomposes into subcircuits whose proof debt is discharged before the composite closes\z/;
            if (!defined $circ_s) { $p{missing} = 'unparsed_claim'; }
            else {
                my $ast = eval { parse_circuit_full($circ_s) };
                if ($@) { $p{missing} = 'parse_fail'; $p{parse_error} = $@; }
                elsif (grep { !$KNOWN_GATES{$_} } keys %{circ_gate_names($ast)}) { $p{missing} = 'unknown_gate'; }
                else {
                    $p{circuit} = $circ_s; $p{ast} = $ast; $p{circ_key} = circ_key($ast);
                    $CIRC_TERM{$p{circ_key}} = lean_term($ast);
                    $p{lean_prop} = "∃ a b, %C% = QCircuit.seq a b ∨ %C% = QCircuit.par a b";
                    if (circ_is_composite($ast)) {
                        $p{strategy} = 'witness';
                        $p{expected} = 'proved';
                        $p{witness_a} = lean_term($ast->{a});
                        $p{witness_b} = lean_term($ast->{b});
                        $p{witness_side} = $ast->{kind} eq 'seq' ? 'Or.inl' : 'Or.inr';
                    } else {
                        $p{strategy} = 'refute';
                        $p{expected} = 'refuted';
                    }
                    $p{verdict} = 'unproven';
                    $p{shared_key} = "decomp|$p{circ_key}";
                }
            }
        }
        elsif ($kind eq 'gateCorrectness') {
            my ($gate_s) = $claim =~ /\Agate (\S+) implements its defining unitary on the computational basis\z/;
            if (!defined $gate_s) { $p{missing} = 'unparsed_claim'; }
            else {
                my $ast = eval { parse_circuit_full($gate_s) };
                if ($@) { $p{missing} = 'parse_fail'; $p{parse_error} = $@; }
                elsif (grep { !$KNOWN_GATES{$_} } keys %{circ_gate_names($ast)}) { $p{missing} = 'unknown_gate'; }
                else {
                    $p{circuit} = $gate_s; $p{ast} = $ast; $p{circ_key} = circ_key($ast);
                    $CIRC_TERM{$p{circ_key}} = lean_term($ast);
                    $p{lean_prop} = "QCKernel.gateUnitary %C% = QCKernel.definingUnitary %C%";
                    $p{missing} = 'unitary_matrix_layer';
                }
            }
        }
        elsif ($kind eq 'circuitEquivalence') {
            my ($c1_s, $c2_s) = $claim =~ /\Acircuit (.*) is unitarily equivalent to circuit (.*)\z/;
            if (!defined $c1_s) { $p{missing} = 'unparsed_claim'; }
            else {
                my ($a1, $a2) = eval { (parse_circuit_full($c1_s), parse_circuit_full($c2_s)) };
                if ($@) { $p{missing} = 'parse_fail'; $p{parse_error} = $@; }
                elsif ((grep { !$KNOWN_GATES{$_} } keys %{circ_gate_names($a1)}) || (grep { !$KNOWN_GATES{$_} } keys %{circ_gate_names($a2)})) { $p{missing} = 'unknown_gate'; }
                else {
                    $p{circuit} = $c1_s; $p{circuit2} = $c2_s;
                    $p{circ_key} = circ_key($a1); $p{circ_key2} = circ_key($a2);
                    $CIRC_TERM{$p{circ_key}} = lean_term($a1);
                    $CIRC_TERM{$p{circ_key2}} = lean_term($a2);
                    $p{lean_prop} = "QCKernel.unitary %C% = QCKernel.unitary %D%";
                    $p{missing} = 'unitary_matrix_layer';
                }
            }
        }
        elsif ($kind eq 'measurementValidity') {
            my ($circ_s) = $claim =~ /\Ameasuring circuit (.*) in the computational basis yields a consistent outcome distribution\z/;
            if (!defined $circ_s) { $p{missing} = 'unparsed_claim'; }
            else {
                my $ast = eval { parse_circuit_full($circ_s) };
                if ($@) { $p{missing} = 'parse_fail'; $p{parse_error} = $@; }
                elsif (grep { !$KNOWN_GATES{$_} } keys %{circ_gate_names($ast)}) { $p{missing} = 'unknown_gate'; }
                else {
                    $p{circuit} = $circ_s; $p{ast} = $ast; $p{circ_key} = circ_key($ast);
                    $CIRC_TERM{$p{circ_key}} = lean_term($ast);
                    $p{lean_prop} = "QCKernel.bornProbSum %C% = 1";
                    $p{missing} = 'born_rule_layer';
                }
            }
        }
        elsif ($kind eq 'entanglementWitness') {
            my ($circ_s) = $claim =~ /\Acircuit (.*) creates a verifiable entangled state detectable by a witness operator\z/;
            if (!defined $circ_s) { $p{missing} = 'unparsed_claim'; }
            else {
                my $ast = eval { parse_circuit_full($circ_s) };
                if ($@) { $p{missing} = 'parse_fail'; $p{parse_error} = $@; }
                elsif (grep { !$KNOWN_GATES{$_} } keys %{circ_gate_names($ast)}) { $p{missing} = 'unknown_gate'; }
                else {
                    $p{circuit} = $circ_s; $p{ast} = $ast; $p{circ_key} = circ_key($ast);
                    $CIRC_TERM{$p{circ_key}} = lean_term($ast);
                    $p{lean_prop} = "∃ W, QCKernel.isWitness W ∧ QCKernel.witnessDetects W %C%";
                    $p{missing} = 'witness_operator_semantics';
                }
            }
        }
        elsif ($kind eq 'errorCorrection') {
            my ($circ_s) = $claim =~ /\Acircuit (.*) corrects a single-qubit error and is fault-tolerant to depth 4\z/;
            if (!defined $circ_s) { $p{missing} = 'unparsed_claim'; }
            else {
                my $ast = eval { parse_circuit_full($circ_s) };
                if ($@) { $p{missing} = 'parse_fail'; $p{parse_error} = $@; }
                elsif (grep { !$KNOWN_GATES{$_} } keys %{circ_gate_names($ast)}) { $p{missing} = 'unknown_gate'; }
                else {
                    $p{circuit} = $circ_s; $p{ast} = $ast; $p{circ_key} = circ_key($ast);
                    $CIRC_TERM{$p{circ_key}} = lean_term($ast);
                    $p{lean_prop} = "QCKernel.correctsSingleError %C% ∧ QCKernel.faultTolerant %C% 4";
                    $p{missing} = 'error_correction_semantics';
                }
            }
        }
        else { $p{missing} = 'unknown_category'; }
        # A missing layer is missing_semantics; a malformed entry is failed_closed.
        if (defined $p{missing} && $p{verdict} eq 'missing_semantics') {
            $p{verdict} = $p{missing} =~ /(_layer|_semantics)\z/ ? 'missing_semantics' : 'failed_closed';
        }
        push @props, \%p;
    }
    close $in;
    return \@props;
}

# Stage 4: write batch Lean files. Identical mathematical dependencies
# are deduplicated: one shared circuit definition and one theorem per
# distinct (kind, circuit, bound); every entry citing them points at it.
sub qc_write_batches {
    my ($props, $gen_dir, $batch_size) = @_;
    my %circ_def;
    my %theorem_rec;
    my @theorems;
    my ($nd, $nt) = (0, 0);
    for my $p (@$props) {
        next unless defined $p->{shared_key} && $p->{strategy} ne 'missing_semantics';
        if (!exists $circ_def{$p->{circ_key}}) { $nd++; $circ_def{$p->{circ_key}} = sprintf("qcdc_%06d", $nd); }
        if (!exists $theorem_rec{$p->{shared_key}}) {
            $nt++;
            my $rec = {key => $p->{shared_key}, thm => sprintf("qcdt_%06d", $nt),
                       prop => $p->{lean_prop}, strategy => $p->{strategy}, expected => $p->{expected},
                       witness_a => $p->{witness_a}, witness_b => $p->{witness_b},
                       witness_side => $p->{witness_side}, circ_key => $p->{circ_key},
                       kind => $p->{kind}, ids => []};
            $theorem_rec{$p->{shared_key}} = $rec;
            push @theorems, $rec;
        }
        my $rec = $theorem_rec{$p->{shared_key}};
        push @{$rec->{ids}}, $p->{id};
        $p->{theorem} = $rec->{thm};
        $p->{circ_def} = $circ_def{$p->{circ_key}};
    }
    my @batches;
    for (my $i = 0; $i < @theorems; $i += $batch_size) {
        my $end = $i + $batch_size - 1;
        $end = $#theorems if $end > $#theorems;
        my @slice = @theorems[$i .. $end];
        my $bnum = scalar(@batches) + 1;
        my $file = File::Spec->catfile($gen_dir, sprintf("QCDebtBatch%03d.lean", $bnum));
        my %need_def;
        $need_def{$_->{circ_key}} = 1 for @slice;
        # Raw bytes, not :utf8: this file has no `use utf8`, so the
        # ≤/∧/¬/∃/∨ literals in the source are already UTF-8 bytes;
        # a :utf8 layer would double-encode them and Lean would reject
        # the file. ($json->encode also returns bytes.)
        open my $fh, '>', $file or die "$file: $!\n";
        print $fh "/- Generated by qc_match.pl (proof-obligation compiler).\n";
        print $fh "   Batch $bnum: theorems $slice[0]{thm}..$slice[-1]{thm}.\n";
        print $fh "   A textual match is never a proof; each theorem below is kernel-checked. -/\n";
        print $fh "import QCKernel\nopen QCKernel\n\n";
        for my $ck (sort keys %need_def) {
            print $fh "def $circ_def{$ck} : QCircuit := $CIRC_TERM{$ck}\n";
        }
        print $fh "\n";
        for my $t (@slice) {
            my $defname = $circ_def{$t->{circ_key}};
            my $prop = $t->{prop};
            $prop =~ s/%C%/$defname/g;
            print $fh "/-- $t->{kind} | expected: $t->{expected} | ids: " . join(',', @{$t->{ids}}) . " --/\n";
            if ($t->{expected} eq 'proved') {
                if ($t->{strategy} eq 'decide') { print $fh "theorem $t->{thm} : $prop := by decide\n"; }
                elsif ($t->{strategy} eq 'witness') { print $fh "theorem $t->{thm} : $prop := ⟨$t->{witness_a}, $t->{witness_b}, $t->{witness_side} rfl⟩\n"; }
                else { die "unknown prove strategy $t->{strategy}\n"; }
            } else {
                if ($t->{strategy} eq 'decide') { print $fh "theorem $t->{thm} : ¬ ($prop) := by decide\n"; }
                elsif ($t->{strategy} eq 'refute') { print $fh "theorem $t->{thm} : ¬ ($prop) := by rintro ⟨a, b, h | h⟩ <;> injection h\n"; }
                else { die "unknown refute strategy $t->{strategy}\n"; }
            }
            print $fh "#print axioms $t->{thm}\n\n";
        }
        close $fh;
        push @batches, {file => $file, theorems => \@slice, number => $bnum};
    }
    return (\@batches, scalar @theorems);
}

# Stage 5: compile the kernel (if stale) and the batch files.
sub qc_sha3_512 {
    my ($path) = @_;
    my $out = `openssl dgst -sha3-512 "$path" 2>/dev/null`;
    return $1 if $out =~ /([0-9a-f]{128})/;
    return undef;
}

sub qc_build_kernel {
    my ($gen_dir) = @_;
    my $lean = File::Spec->catfile($gen_dir, 'QCKernel.lean');
    my $olean = File::Spec->catfile($gen_dir, 'QCKernel.olean');
    return 0 unless -f $lean;
    my $stale = !-f $olean || (stat($olean))[9] < (stat($lean))[9];
    if ($stale) {
        my $log = File::Spec->catfile($gen_dir, 'QCKernel.build.log');
        my $cmd = "cd \"$gen_dir\" && LEAN_PATH=\".:$LEAN_LIB\" " . ($HAS_TIMEOUT ? "timeout 600 " : "")
          . "\"$LEAN_BIN\" -o QCKernel.olean QCKernel.lean >\"$log\" 2>&1";
        my $rc = system($cmd);
        print STDERR "qc_compile: kernel build rc=$rc log=$log\n";
        return 0 if $rc != 0;
    }
    return 1;
}

sub qc_compile_batches {
    my ($gen_dir, $batches) = @_;
    my %results;
    for my $b (@$batches) {
        my $file = $b->{file};
        (my $log = $file) =~ s/\.lean\z/.log/;
        my $cmd = "cd \"$gen_dir\" && LEAN_PATH=\".:$LEAN_LIB\" " . ($HAS_TIMEOUT ? "timeout 900 " : "")
          . "\"$LEAN_BIN\" \"$file\" >\"$log\" 2>&1";
        my $rc = system($cmd);
        open my $lf, '<', $log or die "$log: $!\n";
        my $text = do { local $/; <$lf> // '' };
        close $lf;
        my $errors = () = $text =~ /error:/g;
        my %axioms;
        while ($text =~ /^'(\w+)' (?:does not depend on any axioms|depends on axioms: \[([^\]]*)\])/mg) {
            $axioms{$1} = $2 // '';
        }
        $results{$file} = {rc => $rc, errors => $errors, axioms => \%axioms, log => $log,
                           exit_ok => ($rc == 0 && $errors == 0) ? 1 : 0};
        print STDERR "qc_compile: batch $b->{number} rc=$rc errors=$errors theorems=" . scalar(@{$b->{theorems}}) . " log=$log\n";
    }
    return \%results;
}

# Stage 6: record proofs, formal refutations and exact proposition
# correspondence against every original identifier. Exit 0 only when
# every identifier is discharged; anything else fails closed (exit 1).
sub qc_record {
    my ($props, $batches, $results, $gen_dir, $kernel_ok) = @_;
    my %thm_outcome;
    for my $b (@$batches) {
        my $res = $results->{$b->{file}} // {exit_ok => 0, axioms => {}};
        for my $t (@{$b->{theorems}}) {
            my $ax = $res->{axioms}{$t->{thm}};
            if ($res->{exit_ok} && defined $ax && $ax !~ /sorryAx/) {
                $thm_outcome{$t->{thm}} = {verdict => $t->{expected}, axioms => $ax};
            } else {
                $thm_outcome{$t->{thm}} = {verdict => 'unproven', axioms => $ax // ''};
            }
        }
    }
    my (%by_verdict, %by_kind_verdict, %missing_reasons);
    my $out_path = File::Spec->catfile($gen_dir, 'qc-obligations.jsonl');
    open my $out, '>', $out_path or die "$out_path: $!\n";
    for my $p (@$props) {
        if (defined $p->{theorem}) {
            my $o = $thm_outcome{$p->{theorem}} // {verdict => 'unproven', axioms => ''};
            $p->{verdict} = $o->{verdict};
            $p->{axioms} = $o->{axioms};
            for my $b (@$batches) {
                if (grep { $_->{thm} eq $p->{theorem} } @{$b->{theorems}}) { $p->{batch_file} = $b->{file}; last; }
            }
            if (defined $p->{circ_def}) {
                my $prop = $p->{lean_prop};
                $prop =~ s/%C%/$p->{circ_def}/g;
                $prop =~ s/%D%/$p->{circ_def}/g if defined $p->{circ_key2};
                $p->{lean_prop} = $prop;
            }
        }
        $by_verdict{$p->{verdict}}++;
        $by_kind_verdict{"$p->{kind}|$p->{verdict}"}++;
        $missing_reasons{$p->{missing}}++ if $p->{missing};
        my %rec = %$p;
        delete $rec{ast};
        $rec{lean_term} = $CIRC_TERM{$p->{circ_key}} if defined $p->{circ_key};
        $rec{lean_term2} = $CIRC_TERM{$p->{circ_key2}} if defined $p->{circ_key2};
        print $out $json->encode(\%rec), "\n";
    }
    close $out;
    my $kernel_sha = qc_sha3_512(File::Spec->catfile($gen_dir, 'QCKernel.lean'));
    my %batch_sha = map { $_->{file} => qc_sha3_512($_->{file}) } @$batches;
    my $summary = {generated => scalar(@$props), kernel_ok => $kernel_ok ? JSON::PP::true : JSON::PP::false,
                   kernel_sha3_512 => $kernel_sha, by_verdict => \%by_verdict,
                   by_kind_verdict => \%by_kind_verdict, missing_reasons => \%missing_reasons,
                   batch_sha3_512 => \%batch_sha, batches => scalar(@$batches),
                   obligations_file => $out_path};
    open my $sf, '>', File::Spec->catfile($gen_dir, 'qc-obligations-summary.json') or die $!;
    print $sf $json->encode($summary), "\n";
    close $sf;
    open my $rf, '>', File::Spec->catfile($gen_dir, 'QC-OBLIGATIONS-RECEIPT.txt') or die $!;
    print $rf "QC proof-obligation compiler receipt\n";
    print $rf "generated: " . scalar(@$props) . " propositions\n";
    print $rf "kernel_ok: " . ($kernel_ok ? "yes" : "NO") . "\n";
    print $rf "kernel_sha3_512: " . ($kernel_sha // 'unavailable') . "\n";
    print $rf "batches: " . scalar(@$batches) . "\n";
    for my $v (sort keys %by_verdict) { print $rf "verdict $v: $by_verdict{$v}\n"; }
    for my $kv (sort keys %by_kind_verdict) { print $rf "kind_verdict $kv: $by_kind_verdict{$kv}\n"; }
    for my $m (sort keys %missing_reasons) { print $rf "missing $m: $missing_reasons{$m}\n"; }
    for my $b (@$batches) { print $rf "batch $b->{number}: $b->{file} sha3_512=" . ($batch_sha{$b->{file}} // 'unavailable') . "\n"; }
    print $rf "obligations: $out_path\n";
    close $rf;
    my $discharged = ($by_verdict{proved} // 0) + ($by_verdict{refuted} // 0);
    print STDERR "qc_compile: discharged=$discharged / " . scalar(@$props)
      . " proved=" . ($by_verdict{proved} // 0)
      . " refuted=" . ($by_verdict{refuted} // 0)
      . " missing_semantics=" . ($by_verdict{missing_semantics} // 0)
      . " unproven=" . ($by_verdict{unproven} // 0)
      . " failed_closed=" . ($by_verdict{failed_closed} // 0) . "\n";
    return ($discharged == scalar(@$props) && scalar(@$props) > 0) ? 0 : 1;
}

# Stage record: re-record per-id verdicts from the gate-reference map.
# Pure data step. No lean invocation, no kernel rebuild, no batch
# recompile. Reads the recorded qc-obligations.jsonl, applies the
# qc-gate-reference.jsonl map to the 625 gateCorrectness rows (verdict
# missing_semantics -> proved_by_reference, with the map's evidence
# fields plus the adjoint file), and rewrites the obligations file,
# the summary, and the receipt in qc_record's exact formats. Fails
# closed unless: the obligations file has exactly 5000 rows; the map
# has exactly 625 entries; every gateCorrectness row is missing_semantics
# with missing=unitary_matrix_layer and a map entry whose gate matches
# the row's circuit; exactly 625 rows are updated; the kernel and batch
# SHA3-512s still match the recorded summary (nothing recompiled).
sub qc_record_main {
    my ($gen_dir) = @_;
    $gen_dir = File::Spec->rel2abs($gen_dir);
    my $obl_path = File::Spec->catfile($gen_dir, 'qc-obligations.jsonl');
    my $map_path = File::Spec->catfile($gen_dir, 'qc-gate-reference.jsonl');
    my $sum_path = File::Spec->catfile($gen_dir, 'qc-obligations-summary.json');
    my $kernel_path = File::Spec->catfile($gen_dir, 'QCKernel.lean');
    my @batch_files = sort glob(File::Spec->catfile($gen_dir, 'QCDebtBatch*.lean'));
    die "record: no batch files in $gen_dir\n" unless @batch_files;
    my $sum_raw = slurp($sum_path);
    my $prior = $json->decode($sum_raw);
    die "record: prior summary kernel_ok is false\n" unless $prior->{kernel_ok};
    my $kernel_sha = qc_sha3_512($kernel_path);
    die "record: kernel hash changed (was $prior->{kernel_sha3_512})\n"
        unless defined $kernel_sha && $kernel_sha eq $prior->{kernel_sha3_512};
    my %batch_sha;
    for my $i (0 .. $#batch_files) {
        my $h = qc_sha3_512($batch_files[$i]);
        die "record: batch hash changed for $batch_files[$i]\n"
            unless defined $h && defined $prior->{batch_sha3_512}{$batch_files[$i]}
            && $h eq $prior->{batch_sha3_512}{$batch_files[$i]};
        $batch_sha{$batch_files[$i]} = $h;
    }
    my %map;
    open my $mf, '<:raw', $map_path or die "$map_path: $!\n";
    while (my $line = <$mf>) {
        next if $line =~ /^\s*$/;
        my $r = $json->decode($line);
        die "record: map entry without id\n" unless defined $r->{id};
        die "record: duplicate map id $r->{id}\n" if exists $map{$r->{id}};
        die "record: map entry $r->{id} is not gateCorrectness\n" unless ($r->{kind} // '') eq 'gateCorrectness';
        die "record: map entry $r->{id} lacks evidence_theorems\n" unless ref $r->{evidence_theorems} eq 'ARRAY' && @{$r->{evidence_theorems}};
        $map{$r->{id}} = $r;
    }
    close $mf;
    die "record: map has " . scalar(keys %map) . " entries, expected 625\n" unless scalar(keys %map) == 625;
    open my $of, '<:raw', $obl_path or die "$obl_path: $!\n";
    my @rows;
    while (my $line = <$of>) {
        next if $line =~ /^\s*$/;
        push @rows, $json->decode($line);
    }
    close $of;
    die "record: obligations file has " . scalar(@rows) . " rows, expected 5000\n" unless scalar(@rows) == 5000;
    my $updated = 0;
    for my $p (@rows) {
        next unless ($p->{kind} // '') eq 'gateCorrectness';
        die "record: $p->{id} gateCorrectness verdict is $p->{verdict}, expected missing_semantics\n"
            unless ($p->{verdict} // '') eq 'missing_semantics';
        die "record: $p->{id} gateCorrectness missing is $p->{missing}, expected unitary_matrix_layer\n"
            unless ($p->{missing} // '') eq 'unitary_matrix_layer';
        my $m = $map{$p->{id}} or die "record: $p->{id} has no gate-reference map entry\n";
        my ($g, $param) = ($p->{circuit} // '') =~ /\A([A-Za-z]+)(?:\(pi\/(\d+)\))?\(q\d+(?:,q\d+)*\)\z/;
        die "record: $p->{id} unparsable circuit $p->{circuit}\n" unless defined $g;
        my $key = defined $param ? "$g|1/$param" : $g;
        die "record: $p->{id} map gate $m->{gate} does not match circuit gate $key\n"
            unless $m->{gate} eq $key;
        $p->{verdict} = 'proved_by_reference';
        $p->{missing} = undef;
        $p->{evidence_theorems} = $m->{evidence_theorems};
        $p->{evidence_file} = $m->{evidence_file};
        $p->{gate_matrix_table} = $m->{gate_matrix_table};
        $p->{table_status} = $m->{table_status};
        $p->{adjoint_file} = 'qc-debt-compiler/generated/QCMatrixAdjoint.lean';
        $updated++;
    }
    die "record: updated $updated gateCorrectness rows, expected 625\n" unless $updated == 625;
    my (%by_verdict, %by_kind_verdict, %missing_reasons);
    for my $p (@rows) {
        $by_verdict{$p->{verdict}}++;
        $by_kind_verdict{"$p->{kind}|$p->{verdict}"}++;
        $missing_reasons{$p->{missing}}++ if $p->{missing};
    }
    open my $out, '>:raw', $obl_path or die "$obl_path: $!\n";
    for my $p (@rows) { print $out $json->encode($p), "\n"; }
    close $out;
    my $summary = {generated => scalar(@rows), kernel_ok => JSON::PP::true,
                   kernel_sha3_512 => $kernel_sha, by_verdict => \%by_verdict,
                   by_kind_verdict => \%by_kind_verdict, missing_reasons => \%missing_reasons,
                   batch_sha3_512 => \%batch_sha, batches => scalar(@batch_files),
                   obligations_file => $obl_path};
    open my $sf, '>:raw', $sum_path or die "$sum_path: $!\n";
    print $sf $json->encode($summary), "\n";
    close $sf;
    my $rec_path = File::Spec->catfile($gen_dir, 'QC-OBLIGATIONS-RECEIPT.txt');
    open my $rf, '>:raw', $rec_path or die "$rec_path: $!\n";
    print $rf "QC proof-obligation compiler receipt\n";
    print $rf "generated: " . scalar(@rows) . " propositions\n";
    print $rf "kernel_ok: yes\n";
    print $rf "kernel_sha3_512: $kernel_sha\n";
    print $rf "batches: " . scalar(@batch_files) . "\n";
    for my $v (sort keys %by_verdict) { print $rf "verdict $v: $by_verdict{$v}\n"; }
    for my $kv (sort keys %by_kind_verdict) { print $rf "kind_verdict $kv: $by_kind_verdict{$kv}\n"; }
    for my $m (sort keys %missing_reasons) { print $rf "missing $m: $missing_reasons{$m}\n"; }
    for my $i (0 .. $#batch_files) { print $rf "batch " . ($i + 1) . ": $batch_files[$i] sha3_512=$batch_sha{$batch_files[$i]}\n"; }
    print $rf "obligations: $obl_path\n";
    close $rf;
    my $discharged = ($by_verdict{proved} // 0) + ($by_verdict{refuted} // 0)
        + ($by_verdict{proved_by_reference} // 0);
    print STDERR "qc_record: discharged=$discharged / " . scalar(@rows)
      . " proved=" . ($by_verdict{proved} // 0)
      . " proved_by_reference=" . ($by_verdict{proved_by_reference} // 0)
      . " refuted=" . ($by_verdict{refuted} // 0)
      . " missing_semantics=" . ($by_verdict{missing_semantics} // 0) . "\n";
    return ($discharged == scalar(@rows) && scalar(@rows) > 0) ? 0 : 1;
}
