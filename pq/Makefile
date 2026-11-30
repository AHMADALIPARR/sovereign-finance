# PQ twin harness — requires OpenSSL 3.5+ with ML-DSA and SLH-DSA.
# This environment has OpenSSL 3.0.20 without these algorithms.
CC ?= cc
CFLAGS ?= -std=c11 -O2 -Wall -Wextra -Werror
.PHONY: check clean
pq_twin: pq_twin.c
	$(CC) $(CFLAGS) $$(pkg-config --cflags openssl) $< -o $@ $$(pkg-config --libs openssl)
check: pq_twin
	./pq_twin
clean:
	rm -f pq_twin
