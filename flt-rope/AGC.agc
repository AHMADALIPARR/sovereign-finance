# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# AGC.agc
# Apollo Guidance Computer assembly for the inductive rope hash
# and weave primitive. Block II instruction set.
#
# Entry points expected by FLTRope.hpp:
#   agc_inductive_hash
#   agc_weave
#
# Registers used:
#   A  = accumulator
#   L  = low order
#   Q  = return address
#   Z  = program counter

        SETLOC  04000

# agc_inductive_hash
# Input:  A = nbits, L = pointer to bit words
# Output: A = hash (mod 2^14 for AGC word size; host extends)
agc_inductive_hash:
        TS      NBITS           # save count
        LXCH    L               # L holds pointer
        CAF     SEED            # A = 0x5A17 low
        TS      HASH
        INDEX   NBITS
        CCS     A               # count down
        TC      LOOP
        TC      DONE
LOOP:
        CA      HASH
        EXTEND
        MP      K131            # * 131
        TS      HASH
        INDEX   L
        CA      0               # load next bit word
        MASK    ONE
        ADS     HASH            # add bit
        INCR    L
        CCS     NBITS
        TC      LOOP
DONE:
        CA      HASH
        MASK    MOD14           # fit in 14-bit AGC word
        TC      Q               # return

# agc_weave
# Input: A = bit (0/1), L = core_id
# Side effect: stores into erasable rope buffer
agc_weave:
        TS      BIT
        LXCH    L
        INDEX   ROPEPTR
        CA      BIT
        TS      ROPEBUF
        INCR    ROPEPTR
        TC      Q

# Constants
SEED    OCT     26427           # 0x5A17
K131    DEC     131
ONE     OCT     1
MOD14   OCT     17777           # 14-bit mask
NBITS   ERASE
HASH    ERASE
BIT     ERASE
ROPEPTR ERASE
ROPEBUF ERASE   +200            # 200-word erasable buffer

        SETLOC  04000
