# Phase 11.B — Makefile
# Pinned toolchain (observed on this host, 2026-12-02):
#   ocamlc/ocamlopt 4.14.1, coqc/coqchk 8.18.0, g++ 13.3.0, guile 3.0.9.
# racket is NOT present on this host; the Scheme leg is NOT_RUN
# (see verify.sh and receipts/scheme-not-run-2026-12-02.log).
# No toolchains are installed by this Makefile.

COQC := coqc
COQCHK := coqchk
OCAMLC := ocamlc
CXX := g++
CXXFLAGS := -std=c++17 -O2 -Wall -Wextra -Werror

COQ_FILES := MachineState Int64Semantics TypedIR SchemeSemantics \
  OperationalSemantics CompilerCorrectness TranslationValidation \
  CloqBridge FinanceRefinement Admission Extraction
COQ_CHECK_MODULES := CompilerCorrectness TranslationValidation \
  CloqBridge Admission FinanceRefinement SchemeSemantics
ML_FILES := ast int64_checked types effects normalize ir lowering \
  obligations certificate cloq_bridge
ML_CMO := $(ML_FILES:%=ml/%.cmo)

.PHONY: all coq ml cpp scheme diff verify clean extract

all: coq ml cpp scheme

# Extraction: compile Extraction.v (regenerates
# generated/extracted/phase11b.ml and .mli) and build the
# extracted-machine test driver (PH11B-EXT-001).
extract:
	@cd coq && $(COQC) -Q . Phase11B Extraction.v
	@cd generated/extracted && $(OCAMLC) -c phase11b.mli && $(OCAMLC) -c phase11b.ml
	$(OCAMLC) -I generated/extracted generated/extracted/phase11b.cmo tests/extracted_driver.ml -o tests/extracted_driver

# Coq: fresh compile of all 11 theories in dependency order, copy the
# fresh .vo objects to generated/vo/, then coqchk the 5 admitted
# closures. Zero axioms is the gate (see receipts/coqchk-*.log).
coq:
	@cd coq && for f in $(COQ_FILES); do \
	  echo "coqc $$f"; \
	  $(COQC) -Q . Phase11B $$f.v || exit 1; \
	done
	@mkdir -p generated/vo
	@cp coq/*.vo generated/vo/
	@cd coq && for m in $(COQ_CHECK_MODULES); do \
	  echo "coqchk $$m"; \
	  $(COQCHK) -Q . Phase11B -o Phase11B.$$m || exit 1; \
	done

# ML: compile the 10 compiler modules, then link the test driver.
# The driver is test-only (tests/ml_driver.ml); the compiler tree
# itself stays exactly the 10 specified files.
ml: $(ML_CMO) tests/ml_driver

ml/%.cmo: ml/%.ml
	$(OCAMLC) -I ml -c -o $@ $<

tests/ml_driver: tests/ml_driver.ml $(ML_CMO)
	$(OCAMLC) -I ml $(ML_CMO) tests/ml_driver.ml -o $@

# Scheme: run the reference selftest with Racket. Fails closed when
# racket is absent; verify.sh records that case as NOT_RUN instead.
scheme:
	@if command -v racket >/dev/null 2>&1; then \
	  echo "racket scheme/reference.scm"; \
	  (cd scheme && racket reference.scm) || exit 1; \
	else \
	  echo "racket absent: Scheme leg NOT_RUN (PH11B-SCM-001)"; exit 1; \
	fi

# C++: build the differential driver against the real P-machine.
cpp: tests/differential

tests/differential: tests/differential.cpp ../src/pmachine.hpp
	$(CXX) $(CXXFLAGS) -I../src tests/differential.cpp -o $@

# Differential harness: ML fixtures -> C++ P-machine, compared
# against hand-written expectations. Scheme leg NOT_RUN (no racket).
diff: ml cpp
	tests/differential.sh

verify:
	./verify.sh

clean:
	rm -f ml/*.cmi ml/*.cmo ml/*.cmx ml/*.o
	rm -f tests/ml_driver tests/differential tests/extracted_driver
	rm -f generated/extracted/*.cmi generated/extracted/*.cmo
	rm -f coq/*.vo coq/*.vos coq/*.vok coq/*.glob coq/.*.aux
	rm -f generated/vo/*.vo
	rm -rf tests/work
