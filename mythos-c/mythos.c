/* mythos.c — exact rational arithmetic + binary buffer + evaluator.
 * SPDX-License-Identifier: AGPL-3.0-only
 * Copyright (C) 2026 AHMADALIPARR
 *
 * Intermediates use __int128 so a product of two int64 values cannot
 * silently wrap; any result outside int64 range is an overflow error.
 */
#include "mythos.h"
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

/* Reduce num/den (den != 0) into *out. Returns 0, or -1 on den == 0. */
static int rat_reduce(__int128 num, __int128 den, Rat *out) {
    if (den == 0) return -1;
    if (den < 0) { num = -num; den = -den; }
    if (num == 0) { out->num = 0; out->den = 1; return 0; }
    /* gcd on the (possibly wide) values: reduce via int64 gcd after
     * confirming both fit; the caller guarantees |num|,|den| < 2^127,
     * but a gcd needs the values in range. Use the standard algorithm
     * on __int128. */
    __int128 a = num < 0 ? -num : num;
    __int128 b = den;
    while (b != 0) { __int128 t = a % b; a = b; b = t; }
    __int128 g = a;
    num /= g; den /= g;
    if (num > INT64_MAX || num < INT64_MIN || den > INT64_MAX) return -1;
    out->num = (int64_t)num;
    out->den = (int64_t)den;
    return 0;
}

int rat_make(int64_t num, int64_t den, Rat *out) {
    if (den == 0) return -1;
    return rat_reduce((__int128)num, (__int128)den, out);
}

int rat_add(Rat a, Rat b, Rat *out) {
    __int128 n = (__int128)a.num * b.den + (__int128)b.num * a.den;
    __int128 d = (__int128)a.den * b.den;
    return rat_reduce(n, d, out);
}

int rat_sub(Rat a, Rat b, Rat *out) {
    __int128 n = (__int128)a.num * b.den - (__int128)b.num * a.den;
    __int128 d = (__int128)a.den * b.den;
    return rat_reduce(n, d, out);
}

int rat_mul(Rat a, Rat b, Rat *out) {
    __int128 n = (__int128)a.num * b.num;
    __int128 d = (__int128)a.den * b.den;
    return rat_reduce(n, d, out);
}

int rat_div(Rat a, Rat b, Rat *out) {
    if (b.num == 0) return -1;
    __int128 n = (__int128)a.num * b.den;
    __int128 d = (__int128)a.den * b.num;
    return rat_reduce(n, d, out);
}

int rat_neg(Rat a, Rat *out) {
    if (a.num == INT64_MIN) return -1;
    out->num = -a.num;
    out->den = a.den;
    return 0;
}

int rat_pow(Rat a, int64_t exp, Rat *out) {
    if (exp == 0) { out->num = 1; out->den = 1; return 0; }
    if (a.num == 0 && exp < 0) return -1;
    Rat base = a;
    if (exp < 0) {
        if (rat_div((Rat){1, 1}, base, &base) != 0) return -1;
        exp = -exp;
    }
    Rat acc = {1, 1};
    while (exp > 0) {
        if (exp & 1) {
            if (rat_mul(acc, base, &acc) != 0) return -1;
        }
        exp >>= 1;
        if (exp > 0) {
            if (rat_mul(base, base, &base) != 0) return -1;
        }
    }
    *out = acc;
    return 0;
}

int rat_cmp(Rat a, Rat b) {
    __int128 l = (__int128)a.num * b.den;
    __int128 r = (__int128)b.num * a.den;
    if (l < r) return -1;
    if (l > r) return 1;
    return 0;
}

int rat_print(Rat a, char *buf, size_t bufsz) {
    if (a.den == 1) return snprintf(buf, bufsz, "%lld", (long long)a.num);
    return snprintf(buf, bufsz, "%lld/%lld", (long long)a.num, (long long)a.den);
}

/* --- binary buffer --- */

int bytes_init(Bytes *b) {
    b->data = NULL; b->len = 0; b->cap = 0;
    return 0;
}

void bytes_free(Bytes *b) {
    free(b->data);
    b->data = NULL; b->len = 0; b->cap = 0;
}

static int bytes_reserve(Bytes *b, size_t need) {
    if (b->len + need <= b->cap) return 0;
    size_t ncap = b->cap ? b->cap : 64;
    while (ncap < b->len + need) ncap *= 2;
    uint8_t *nd = realloc(b->data, ncap);
    if (!nd) return -1;
    b->data = nd; b->cap = ncap;
    return 0;
}

int bytes_put_u8(Bytes *b, uint8_t v) {
    if (bytes_reserve(b, 1) != 0) return -1;
    b->data[b->len++] = v;
    return 0;
}

int bytes_put_i64be(Bytes *b, int64_t v) {
    if (bytes_reserve(b, 8) != 0) return -1;
    uint64_t u = (uint64_t)v;
    for (int i = 7; i >= 0; i--) b->data[b->len++] = (uint8_t)(u >> (i * 8));
    return 0;
}

int bytes_put_const(Bytes *b, Rat r) {
    if (bytes_put_u8(b, MYTHOS_CONST) != 0) return -1;
    if (bytes_put_i64be(b, r.num) != 0) return -1;
    if (bytes_put_i64be(b, r.den) != 0) return -1;
    return 0;
}

int bytes_put_op(Bytes *b, uint8_t tag) {
    return bytes_put_u8(b, tag);
}

/* --- evaluator (stack machine over the binary buffer) --- */

#define EVAL_STACK_MAX 256

int mythos_eval(const uint8_t *code, size_t len, Rat *out) {
    Rat stack[EVAL_STACK_MAX];
    int sp = 0;
    size_t pc = 0;
    while (pc < len) {
        uint8_t tag = code[pc++];
        Rat a, b, r;
        switch (tag) {
        case MYTHOS_CONST: {
            if (len - pc < 16) return -1;
            int64_t num = 0, den = 0;
            for (int i = 0; i < 8; i++) num = (num << 8) | code[pc++];
            for (int i = 0; i < 8; i++) den = (den << 8) | code[pc++];
            if (rat_make(num, den, &r) != 0) return -1;
            if (sp >= EVAL_STACK_MAX) return -1;
            stack[sp++] = r;
            break;
        }
        case MYTHOS_ADD:
        case MYTHOS_SUB:
        case MYTHOS_MUL:
        case MYTHOS_DIV:
        case MYTHOS_POW: {
            if (sp < 2) return -1;
            b = stack[--sp];
            a = stack[--sp];
            int rc;
            if (tag == MYTHOS_ADD) rc = rat_add(a, b, &r);
            else if (tag == MYTHOS_SUB) rc = rat_sub(a, b, &r);
            else if (tag == MYTHOS_MUL) rc = rat_mul(a, b, &r);
            else if (tag == MYTHOS_DIV) rc = rat_div(a, b, &r);
            else {
                /* POW: exponent must be an integer (den == 1). */
                if (b.den != 1) return -1;
                rc = rat_pow(a, b.num, &r);
            }
            if (rc != 0) return -1;
            stack[sp++] = r;
            break;
        }
        case MYTHOS_NEG: {
            if (sp < 1) return -1;
            a = stack[--sp];
            if (rat_neg(a, &r) != 0) return -1;
            stack[sp++] = r;
            break;
        }
        default:
            return -1; /* unknown opcode */
        }
    }
    if (sp != 1) return -1;
    *out = stack[0];
    return 0;
}
