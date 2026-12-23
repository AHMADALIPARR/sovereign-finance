# SPDX-License-Identifier: AGPL-3.0-only
RUST_BIN := rust/target/debug/carto-nemotron-fsm-adapter
COBOL_BIN := cobol/carto-dspy-ledger
all: rust cobol
rust:
	cd rust && cargo build
cobol:
	cd cobol && cobc -x -I. carto-dspy-ledger.cob -o carto-dspy-ledger
test: all
	printf 'AttachEngine e\nAuditCase c\nSummonKernel k\nSpawnMetaLawyer p\nSealReceipt r\n' | $(RUST_BIN)
	node node/governance-adapter.mjs --generate '{"deedId":"d1","deedClass":"c","trustee":"t","beneficiary":"b","powers":["audit_case"],"restrictions":[]}' audit_case
	LC_ALL=C.UTF-8 swipl -q -s ../carto/prolog/carto.pl -g "fsm_transition(idle,attach_engine,engines_attached,_),writeln(prolog_ok)" -t halt
	regina ../carto/kernels/rexx-glue-kernel.rexx CASE1 ROUTE_LEDGER LEDGER
clean:
	rm -rf rust/target $(COBOL_BIN)
.PHONY: all rust cobol test clean
