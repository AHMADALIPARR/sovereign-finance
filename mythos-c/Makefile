# Makefile — mythos-c (C11, no Python)
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR

CC ?= gcc
CFLAGS ?= -O2 -std=c11 -Wall -Wextra -Werror

all: workman

workman: mythos.o workman.o
	$(CC) $(CFLAGS) -o $@ mythos.o workman.o

mythos.o: mythos.c mythos.h
	$(CC) $(CFLAGS) -c mythos.c -o mythos.o

workman.o: workman.c mythos.h
	$(CC) $(CFLAGS) -c workman.c -o workman.o

test: workman
	./test_workman.sh

clean:
	rm -f workman mythos.o workman.o

.PHONY: all test clean
