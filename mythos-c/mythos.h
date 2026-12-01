/* mythos.h — Mythos binary semantics (C11, no Python).
 * SPDX-License-Identifier: AGPL-3.0-only
 * Copyright (C) 2026 AHMADALIPARR
 *
 * The Mythos compiler, stripped to binary semantics. An expression is a
 * byte buffer: a post-order (RPN) stream of tagged nodes. The parser
 * produces bytes; the evaluator consumes bytes. There is no text
 * representation inside the compiler core.
 *
 * Binary layout (all integers big-endian, matching the KSB+ layer-0
 * canonical big-endian binary contract in k/binary.k):
 *   0x01 CONST  int64 num, int64 den   (den > 0, gcd(|num|,den) = 1)
 *   0x02 ADD
 *   0x03 SUB
 *   0x04 MUL
 *   0x05 DIV
 *   0x06 NEG
 *   0x07 POW    (integer exponent; the exponent is the top of stack)
 * Rationals are exact. No floats anywhere.
 */
#ifndef MYTHOS_H
#define MYTHOS_H

#include <stdint.h>
#include <stddef.h>

/* --- exact rational: num/den, den > 0, gcd(|num|, den) = 1, 0 = 0/1 --- */
typedef struct { int64_t num; int64_t den; } Rat;

/* Returns 0 on success, -1 on overflow / den == 0. */
int rat_make(int64_t num, int64_t den, Rat *out);
int rat_add(Rat a, Rat b, Rat *out);
int rat_sub(Rat a, Rat b, Rat *out);
int rat_mul(Rat a, Rat b, Rat *out);
int rat_div(Rat a, Rat b, Rat *out);   /* -1 if b.num == 0 */
int rat_neg(Rat a, Rat *out);
int rat_pow(Rat a, int64_t exp, Rat *out); /* -1 on 0 to negative power / overflow */
int rat_cmp(Rat a, Rat b);            /* <0, 0, >0 */
/* Print as "num/den" (or "num" when den == 1). Returns chars written. */
int rat_print(Rat a, char *buf, size_t bufsz);

/* --- binary buffer (growable byte vector) --- */
typedef struct { uint8_t *data; size_t len; size_t cap; } Bytes;
int bytes_init(Bytes *b);
void bytes_free(Bytes *b);
int bytes_put_u8(Bytes *b, uint8_t v);
int bytes_put_i64be(Bytes *b, int64_t v);
int bytes_put_const(Bytes *b, Rat r);   /* tag 0x01 + num + den */
int bytes_put_op(Bytes *b, uint8_t tag); /* 0x02..0x07 */

/* --- evaluator: run a binary buffer, produce the exact rational result.
 * Returns 0 on success, -1 on malformed bytes, stack underflow, div by
 * zero, or overflow. */
int mythos_eval(const uint8_t *code, size_t len, Rat *out);

/* --- opcode tags --- */
#define MYTHOS_CONST 0x01
#define MYTHOS_ADD   0x02
#define MYTHOS_SUB   0x03
#define MYTHOS_MUL   0x04
#define MYTHOS_DIV   0x05
#define MYTHOS_NEG   0x06
#define MYTHOS_POW   0x07

#endif /* MYTHOS_H */
