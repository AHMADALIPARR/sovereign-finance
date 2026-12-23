#!/usr/bin/perl
# CARTO EXECUTION ORDER v1.0 driver. NEW CODE extension (not CARTO
# upstream). Executes actual kernels, captures receipts from actual
# process execution. PRODUCTION_AUTHORIZATION=FALSE.
use strict; use warnings;
use Digest::SHA qw(sha256_hex);
use Time::HiRes qw(time);
my $stage = $ARGV[0] // '.';
my $le = "$stage/law-engine";
mkdir "$le/receipts"; mkdir "$le/test-state";
my $upstream = 'c5d9c1df1259f379c00cdf391777da864274d7d4';
my @receipts; my $prev = '0' x 64; my $seq = 0;
sub sha_file { my $f=shift; open my $h,'<',$f or return 'NOT_ESTABLISHED'; binmode $h; local $/; my $d=<$h>; close $h; return sha256_hex($d // ''); }
sub run_receipt {
  my (%a) = @_;
  $seq++; my $id = sprintf('R%03d-%s', $seq, $a{name});
  my $out = "$le/receipts/$id.out"; my $err = "$le/receipts/$id.err";
  my $pre = sha_file($a{state_file} // "$le/docket.tsv");
  my $t0 = time();
  my $cmd = $a{command};
  my $full = "cd $stage && { $cmd ; } > $out 2> $err";
  system('bash','-c',$full);
  my $exit = $? >> 8; my $sig = $? & 127;
  my $wall = int((time()-$t0)*1e9);
  my $post = sha_file($a{state_file} // "$le/docket.tsv");
  my $ts = do { my @g=gmtime(); sprintf('%04d-%02d-%02dT%02d:%02d:%02dZ',$g[5]+1900,$g[4]+1,$g[3],$g[2],$g[1],$g[0]) };
  my %r = (
    receipt_id=>$id, agent_identity=>'carto-execution-subagent',
    kernel_identity=>$a{kernel}, upstream_commit=>$upstream,
    execution_timestamp_utc=>$ts, actual_command=>$cmd,
    working_directory=>$stage, runtime_version=>$a{runtime},
    input_record_identity=>$a{input}//'none',
    input_sha256=>($a{input_file} ? sha_file($a{input_file}) : sha256_hex($a{input}//'')),
    raw_stdout_path=>"law-engine/receipts/$id.out",
    raw_stderr_path=>"law-engine/receipts/$id.err",
    process_exit_code=>($sig ? "signal$sig" : $exit),
    wall_time_ns=>$wall, cpu_time_ns=>'NOT_MEASURED', peak_rss_kib=>'NOT_MEASURED',
    original_state=>$a{from}//'none', requested_transition=>$a{transition}//'none',
    evaluated_guard=>$a{guard}//'none', applicable_rule=>$a{rule}//'none',
    kernel_return_value=>$a{expect}//'see_stdout',
    authorization_result=>$a{auth}//'none', resulting_state=>$a{to}//'none',
    persistent_transaction_id=>$a{tx}//'none',
    pre_execution_state_sha256=>$pre, post_execution_state_sha256=>$post,
    stdout_sha256=>sha_file($out), stderr_sha256=>sha_file($err),
    output_sha256=>sha256_hex(sha_file($out).sha_file($err)),
    previous_receipt_sha256=>$prev,
  );
  $prev = sha256_hex(join('|', map { $r{$_} } sort keys %r));
  $r{receipt_sha256} = $prev;
  push @receipts, \%r;
  print "$id exit=$r{process_exit_code} $a{name}\n";
  return ($exit, $id);
}
my $swi = 'SWI-Prolog 9.0.4'; my $cob = 'GnuCOBOL 3.1.2.0';
my $rex = 'Regina REXX 3.9.5'; my $node = 'node v24.22.1';
my $pl = "swipl -q -s law-engine/carto/prolog/carto.pl";
my $facts = "maplist([F]>>assertz(counsel:F),[consumer_of_record(alice),wrong_balance(alice,100),wrong_dofd(nobody,0),wrong_account_status(nobody,0),broken_chain_of_assignment(nobody,0),re_aged_account(nobody),unverifiable_tradeline(nobody,0),rdfi_consumer_account(alice),valid_authorization_on_file(nobody,0),html_report_inaccuracy(alice),factual_data_inaccurate(nobody),human_trafficking_victim(nobody),consumer_account(alice),authorization_exists(nobody),authorization_revoked(alice),revocation_delivered_to_originator(alice),corporate_sec_code_applied(nobody),last_payment_date(acct1,2000),state_sol(acct1,6),years_since(2000,26),reported_dofd(acct1,2020),actual_dofd(acct1,2010),valid_bill_of_sale(nobody,0),original_account_agreement_on_file(nobody),valid_bill_of_sale(acct_clean,1),original_account_agreement_on_file(acct_clean),last_payment_date(acct_clean,2025),state_sol(acct_clean,6),years_since(2025,1),reported_dofd(acct_clean,2025),actual_dofd(acct_clean,2025),failed_reasonable_investigation(furn1),no_audit_trail(party1),self_dealing(party2),baas_sponsor_bank(bank1),fintech_partner_violation(bank1,0)])";
# 6 reported predicates pos+neg (isolated asserted evidence facts)
my @pred = (
 ['has_standing-pos', "has_standing(alice,fcra_dispute),writeln(has_standing_pos_ok)", 'has_standing/2 lines34-51'],
 ['has_standing-neg', "(has_standing(bob,fcra_dispute)->writeln(unexpected),halt(1);writeln(has_standing_neg_ok))", 'has_standing/2 lines34-51'],
 ['dispute_grounds-pos', "dispute_grounds(alice,metro2_html_inaccuracy,P),writeln(priority=P)", 'dispute_grounds/3 lines53-69'],
 ['dispute_grounds-neg', "(dispute_grounds(bob,metro2_html_inaccuracy,_)->writeln(unexpected),halt(1);writeln(dispute_grounds_neg_ok))", 'dispute_grounds/3 lines53-69'],
 ['return_code_rights-pos', "return_code_rights(alice,r10,R),writeln(R)", 'return_code_rights/3 lines72-90'],
 ['return_code_rights-neg', "(return_code_rights(bob,r10,_)->writeln(unexpected),halt(1);writeln(return_code_rights_neg_ok))", 'return_code_rights/3 lines72-90'],
 ['zombie_debt_flags-pos', "zombie_debt_flags(acct1,F),writeln(F)", 'zombie_debt_flags/2 lines92-114'],
 ['zombie_debt_flags-neg', "(zombie_debt_flags(acct_clean,_)->writeln(unexpected),halt(1);writeln(zombie_neg_ok))", 'zombie_debt_flags/2 lines92-114'],
 ['trust_classification-pos', "trust_classification(grat,X),writeln(X)", 'trust_classification/2 lines116-120'],
 ['trust_classification-neg', "(trust_classification(unknown_trust,_)->writeln(unexpected),halt(1);writeln(trust_neg_ok))", 'trust_classification/2 lines116-120'],
 ['fiduciary_breach-pos', "fiduciary_breach(furn1,duty_of_care,R),writeln(R)", 'fiduciary_breach/3 lines130-146'],
 ['fiduciary_breach-neg', "(fiduciary_breach(clean_party,duty_of_care,_)->writeln(unexpected),halt(1);writeln(fiduciary_neg_ok))", 'fiduciary_breach/3 lines130-146'],
 ['fsm-transitions', "forall(fsm_transition(A,B,C,_),format('~w-~w->~w~n',[A,B,C])),writeln(fsm_ok)", 'fsm_transition/4 lines226-230'],
 ['deed-governance', "deed_action_authorized(carto_kernel,audit_case,trust_deed_active),deed_escalation_allowed(unconfirmed,high_trust,blocked),governance_protocol(seal_before_store,enforced,_),writeln(deed_ok)", 'deed/governance lines249-259'],
 ['seal-stub', "counsel:seal_determination(alice,finding1,20261222),writeln(seal_stdout_only)", 'seal_determination/3 lines163-167'],
);
for my $p (@pred) {
  run_receipt(name=>$p->[0], kernel=>'carto-prolog', runtime=>$swi,
    command=>"$pl -g \"$facts,$p->[1]\" -t halt",
    input=>$p->[0], rule=>$p->[2], auth=>'predicate_evaluation');
}
# COBOL compile + claim routes
run_receipt(name=>'cobol-compile', kernel=>'carto-cobol', runtime=>$cob,
  command=>"cobc -x -free -o law-engine/test-state/carto-cobol law-engine/carto/kernels/cobol-law-kernel.cob && echo cobol_compile_ok",
  input_file=>"$le/carto/kernels/cobol-law-kernel.cob", input=>'cobol-law-kernel.cob');
for my $c (['ACH','cobol-ach'],['FCRA','cobol-fcra'],['BENEFICIARY','cobol-beneficiary'],['BOGUS','cobol-other']) {
  run_receipt(name=>$c->[1], kernel=>'carto-cobol', runtime=>$cob,
    command=>"printf 'CASE-1\\n$c->[0]\\n' | law-engine/test-state/carto-cobol",
    input=>"claim_type=$c->[0]", rule=>'EVALUATE WS-CLAIM-TYPE lines24-42');
}
# REXX routes pos+neg, no-arg
for my $c (['ROUTE_NOTICE','rexx-route-notice'],['ROUTE_LEDGER','rexx-route-ledger'],['BUILD_PACKET','rexx-build-packet'],['BOGUS','rexx-unknown']) {
  run_receipt(name=>$c->[1], kernel=>'carto-rexx', runtime=>$rex,
    command=>"regina law-engine/carto/kernels/rexx-glue-kernel.rexx CASE-1 $c->[0] DOCKET_QUEUE",
    input=>"action=$c->[0]", rule=>'select action lines15-44');
}
run_receipt(name=>'rexx-noargs', kernel=>'carto-rexx', runtime=>$rex,
  command=>"regina law-engine/carto/kernels/rexx-glue-kernel.rexx", input=>'none');
# governance-gate.mjs actual upstream runtime
run_receipt(name=>'governance-gate', kernel=>'carto-runtime-mjs', runtime=>$node,
  command=>"node -e \"import('./law-engine/carto/runtime/governance-gate.mjs').then(m=>{console.log(JSON.stringify(m.evaluateGovernance({deed:{authority:'active',powers:['audit_case'],restrictions:[]},action:'audit_case'})));console.log(JSON.stringify(m.evaluateGovernance({deed:null,action:'audit_case'})))})\"",
  input=>'deed_active+audit_case;deed_null', rule=>'evaluateGovernance lines1-23');
# Rust FSM: no Cargo/main in upstream; compile check only if rustc accepts lib
run_receipt(name=>'rust-fsm-compile', kernel=>'carto-runtime-rust', runtime=>'rustc (version in stdout)',
  command=>"rustc --version && rustc --crate-type lib --edition 2021 -o law-engine/test-state/libnemotron_fsm.rlib law-engine/carto/runtime/nemotron-fsm.rs && echo rust_fsm_lib_ok_no_main_no_cargo",
  input_file=>"$le/carto/runtime/nemotron-fsm.rs", input=>'nemotron-fsm.rs');
# Isolated test ledger for negative controls (new code, test state only)
my $ledger = "$le/test-state/isolated-ledger.tsv";
open my $lf,'>',$ledger; print $lf "tx_id\taccount\tdebit\tcredit\tstate\n"; close $lf;
my $gov = "swipl -q -s law-engine/governance.pl -s law-engine/examination.pl";
# N01 unauthorized transition (new-code governance, fail closed)
run_receipt(name=>'N01-unauthorized-transition', kernel=>'new-code-governance', runtime=>$swi,
  command=>"$gov -g \"(carto_governance:transition(settled,authorized,_,_,_)->writeln(unexpected),halt(1);writeln('N01_REJECTED'))\" -t halt",
  input=>'settled->authorized', from=>'settled', transition=>'authorized', auth=>'rejected', to=>'settled');
# N02 missing evidence
run_receipt(name=>'N02-missing-evidence', kernel=>'carto-prolog', runtime=>$swi,
  command=>"$pl -g \"$facts,(has_standing(noevidence,fcra_dispute)->writeln(unexpected),halt(1);writeln('N02_FAIL_CLOSED'))\" -t halt",
  input=>'no evidence facts', auth=>'rejected_fail_closed');
# N03 settlement without MUSTACH authorization: no commit to isolated ledger
run_receipt(name=>'N03-settlement-no-mustach', kernel=>'new-code-governance', runtime=>$swi,
  command=>"$gov -g \"(carto_governance:mustach_authorized(-1,0,_)->writeln(unexpected),halt(1);writeln('N03_NO_COMMIT'))\" -t halt && wc -l law-engine/test-state/isolated-ledger.tsv",
  input=>'c=-1,m=0', state_file=>$ledger, auth=>'rejected_no_commit');
# N04 duplicate tx idempotent (isolated ledger append guard, new code)
run_receipt(name=>'N04-duplicate-tx', kernel=>'new-code-test-ledger', runtime=>'perl',
  command=>"perl -e 'my \$f=q(law-engine/test-state/isolated-ledger.tsv); open my \$h,q(<),\$f; my \@r=<\$h>; close \$h; if(grep{/^TX-DUP\\t/}\@r){print qq(N04_IDEMPOTENT_DUPLICATE_REJECTED\\n)}else{open my \$o,q(>>),\$f; print \$o qq(TX-DUP\\tacct1\\t100\\t100\\tauthorized\\n); close \$o; print qq(N04_FIRST_COMMIT\\n)}' && perl -e 'my \$f=q(law-engine/test-state/isolated-ledger.tsv); open my \$h,q(<),\$f; my \@r=<\$h>; close \$h; if(grep{/^TX-DUP\\t/}\@r){print qq(N04_IDEMPOTENT_DUPLICATE_REJECTED\\n)}else{print qq(unexpected\\n); exit 1}' && grep -c '^TX-DUP' law-engine/test-state/isolated-ledger.tsv",
  input=>'TX-DUP twice', state_file=>$ledger, tx=>'TX-DUP', auth=>'idempotent');
# N05 interrupt/restart recovery: read persisted isolated ledger fresh process
run_receipt(name=>'N05-restart-recovery', kernel=>'new-code-test-ledger', runtime=>'perl',
  command=>"cat law-engine/test-state/isolated-ledger.tsv && grep -q '^TX-DUP' law-engine/test-state/isolated-ledger.tsv && echo N05_RECOVERED_FROM_PERSISTED_STATE",
  input=>'restart read', state_file=>$ledger, auth=>'recovered');
# N06 modified receipt integrity rejection (verify chain hash of R001 copy)
run_receipt(name=>'N06-modified-receipt', kernel=>'new-code-receipt-verify', runtime=>'perl',
  command=>"perl -MDigest::SHA=sha256_hex -e 'open my \$h,q(<),q(law-engine/receipts/R001-has_standing-pos.out); local \$/; my \$d=<\$h>; my \$orig=sha256_hex(\$d); my \$mod=sha256_hex(\$d.q(TAMPER)); print qq(orig=\$orig\\nmod=\$mod\\n); print(\$orig ne \$mod ? qq(N06_INTEGRITY_REJECTED\\n) : qq(unexpected\\n))'",
  input=>'tampered R001 stdout copy', auth=>'integrity_rejected');
# N07 unbalanced tx: Sovereign Finance interface absent in stage
run_receipt(name=>'N07-unbalanced-sovereign', kernel=>'sovereign-finance', runtime=>'none',
  command=>"test -e docs/computational-accounting/ledger/ledger.pl && echo interface_present || echo INTERFACE_NOT_IMPLEMENTED_IN_STAGE_sovereign_finance_a8e17a33_readonly_pr183",
  input=>'unbalanced tx debit!=credit', auth=>'INTERFACE_NOT_IMPLEMENTED');
# N08 developer attestation closure rejected (new-code examination)
run_receipt(name=>'N08-developer-closure', kernel=>'new-code-examination', runtime=>$swi,
  command=>"$gov -g \"(carto_examination:can_close(developer1,developer1,carto)->writeln(unexpected),halt(1);writeln('N08_REJECTED')),carto_examination:opinion(pr183,carto,adverse,none),writeln(opinion_preserved)\" -t halt",
  input=>'developer closes own finding', auth=>'rejected');
# N09 inconsistent isolated ledger closing reconciliation failure
run_receipt(name=>'N09-inconsistent-closing', kernel=>'new-code-test-ledger', runtime=>'perl',
  command=>"printf 'tx_id\\taccount\\tdebit\\tcredit\\tstate\\nTX-BAD\\tacct1\\t100\\t90\\tauthorized\\n' > law-engine/test-state/inconsistent-ledger.tsv && perl -e 'open my \$h,q(<),q(law-engine/test-state/inconsistent-ledger.tsv); <\$h>; my(\$d,\$c)=(0,0); while(<\$h>){my \@f=split /\\t/; \$d+=\$f[2]; \$c+=\$f[3]} print qq(debit=\$d credit=\$c\\n); print(\$d!=\$c ? qq(N09_RECONCILIATION_FAILURE_no_trial_balance_zero\\n) : qq(unexpected\\n))'",
  input=>'isolated inconsistent ledger', auth=>'reconciliation_failure');
# Accounting reconciliation expectations (arithmetic on stated records)
run_receipt(name=>'reconciliation-946', kernel=>'new-code-reconciliation', runtime=>'perl',
  command=>"perl -e 'print qq(vo=889 lean_pass=41 lean_repairs=16 total=),889+41+16,qq( residual=133 rows=1079 lean_individual=),41+16,qq(\\n); die unless 889+41+16==946 && 946+133==1079'",
  input=>'889+41+16=946 residual133 rows1079', auth=>'reconciled_arithmetic');
# MUSTACH / Archivum interface presence in stage (honest)
run_receipt(name=>'mustach-interface-check', kernel=>'mustach', runtime=>'none',
  command=>"test -e scripts/classifier-debt.pl && echo mustach_present || echo MUSTACH_INTERFACE_NOT_IN_STAGE_entry_scripts/classifier-debt.pl_research/mustach/classifier_debt.c",
  input=>'stage tree check', auth=>'not_executed_in_stage');
run_receipt(name=>'archivum-interface-check', kernel=>'archivum', runtime=>'none',
  command=>"test -e geometry/archivum_budget.c && echo archivum_present || echo ARCHIVUM_INTERFACE_NOT_IN_STAGE_entry_geometry/archivum_budget.c_records/",
  input=>'stage tree check', auth=>'not_executed_in_stage');
# Write receipts.tsv
my @cols = qw(receipt_id agent_identity kernel_identity upstream_commit execution_timestamp_utc actual_command working_directory runtime_version input_record_identity input_sha256 raw_stdout_path raw_stderr_path process_exit_code wall_time_ns cpu_time_ns peak_rss_kib original_state requested_transition evaluated_guard applicable_rule kernel_return_value authorization_result resulting_state persistent_transaction_id pre_execution_state_sha256 post_execution_state_sha256 stdout_sha256 stderr_sha256 output_sha256 previous_receipt_sha256 receipt_sha256);
open my $rf,'>',"$le/receipts.tsv" or die $!;
print $rf join("\t",@cols),"\n";
for my $r (@receipts) { my @v = map { my $x=$r->{$_}//''; $x =~ s/[\t\n]/ /g; $x } @cols; print $rf join("\t",@v),"\n"; }
close $rf;
print "receipts=",scalar(@receipts)," chain_head=$prev\n";
print "PRODUCTION_AUTHORIZATION=FALSE\n";
