# SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
# Zero external dependencies: ocamlopt + the unix library shipped with the compiler.
OCAMLOPT ?= ocamlopt
UNIX_INC := $(shell test -d "$$(ocamlopt -where)/unix" && echo "-I +unix")
FLAGS := -w +a-4-9-40-41-42-44-45-70 -warn-error -a $(UNIX_INC)
LIB := bigint.ml rational.ml sha256.ml features.ml backtest.ml worm.ml partition.ml hecke.ml \
       qseries.ml mpfr.ml true_entropy.ml invariant_search.ml verified_entropy.ml \
       validation.ml entropy_bridge.ml factor_synthesis.ml

all: quantabeta-backtest test_main

quantabeta-backtest: $(LIB) main.ml
	$(OCAMLOPT) $(FLAGS) unix.cmxa $(LIB) main.ml -o $@

test_main: $(LIB) test_main.ml
	$(OCAMLOPT) $(FLAGS) unix.cmxa $(LIB) test_main.ml -o $@

test: test_main
	./test_main

clean:
	rm -f *.cm[ioxt] *.cmti *.o quantabeta-backtest test_main

.PHONY: all test clean
