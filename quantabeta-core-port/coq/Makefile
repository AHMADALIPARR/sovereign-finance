# Coq port of quantabeta-core: coqc in dependency order, stdlib only.
# SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
# Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.

COQC ?= coqc
FLAGS = -R . QuantaBeta
MODULES = QBStr Sha256 Features Backtest Worm Partition Hecke QSeries Mpfr TrueEntropy \
          InvariantSearch VerifiedEntropy Validation EntropyBridge FactorSynthesis Main Tests

all:
	@for m in $(MODULES); do echo "coqc $$m.v"; $(COQC) $(FLAGS) $$m.v || exit 1; done

test: all
	@echo "Tests.v: all Examples checked"

clean:
	rm -f *.vo *.vok *.vos *.glob .*.aux .lia.cache

.PHONY: all test clean
