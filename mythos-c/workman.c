/* workman.c — the workman's calculator.
 * SPDX-License-Identifier: AGPL-3.0-only
 * Copyright (C) 2026 AHMADALIPARR
 *
 * Reads expressions (one per line) on stdin, parses them by the grammar
 * in grammar.ebnf into Mythos binary form, evaluates the bytes to an
 * exact rational, and prints the result. No floats. No Python.
 *
 * Usage:
 *   workman              read expressions from stdin, print one result per line
 *   workman --lean       also print a Lean `def` for each result on stdout
 *   workman --dump       print the binary bytes (hex) instead of the result
 * Exit 0 when every line evaluates; exit 1 on any parse or eval error
 * (the offending line is reported on stderr, processing continues).
 *
 * Grammar (see grammar.ebnf):
 *   program := expr
 *   expr    := term (('+' | '-') term)*
 *   term    := factor (('*' | '/') factor)*
 *   factor  := power
 *   power   := atom ('^' power)?
 *   atom    := number | '(' expr ')' | '-' atom
 *   number  := integer ('/' integer)?
 */
#include "mythos.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>

typedef struct {
    const char *src;   /* input line */
    size_t pos;        /* current offset */
    Bytes *out;        /* binary form being built */
    int err;           /* set on first error */
    char msg[128];
} Parser;

static void perr(Parser *p, const char *msg) {
    if (!p->err) {
        p->err = 1;
        snprintf(p->msg, sizeof(p->msg), "%s at column %zu", msg, p->pos + 1);
    }
}

static void skip_ws(Parser *p) {
    while (p->src[p->pos] == ' ' || p->src[p->pos] == '\t') p->pos++;
}

static int peek(Parser *p) {
    skip_ws(p);
    return (unsigned char)p->src[p->pos];
}

static int eat(Parser *p, char c) {
    if (peek(p) == (unsigned char)c) { p->pos++; return 1; }
    return 0;
}

static void parse_expr(Parser *p);

static int parse_int(Parser *p, int64_t *v) {
    skip_ws(p);
    if (!isdigit((unsigned char)p->src[p->pos])) { perr(p, "expected integer"); return -1; }
    int64_t n = 0;
    while (isdigit((unsigned char)p->src[p->pos])) {
        int d = p->src[p->pos] - '0';
        if (n > (INT64_MAX - d) / 10) { perr(p, "integer overflow"); return -1; }
        n = n * 10 + d;
        p->pos++;
    }
    *v = n;
    return 0;
}

static void parse_atom(Parser *p) {
    if (p->err) return;
    int c = peek(p);
    if (c == '(') {
        p->pos++;
        parse_expr(p);
        if (p->err) return;
        if (!eat(p, ')')) { perr(p, "expected ')'"); return; }
        return;
    }
    if (c == '-') {
        p->pos++;
        parse_atom(p);
        if (p->err) return;
        if (bytes_put_op(p->out, MYTHOS_NEG) != 0) perr(p, "out of memory");
        return;
    }
    if (isdigit(c)) {
        int64_t num, den = 1;
        if (parse_int(p, &num) != 0) return;
        if (peek(p) == '/') {
            /* Rational literal: integer '/' integer. Only consume the
             * '/' as part of the literal when an integer follows it;
             * otherwise it is the division operator. */
            size_t save = p->pos;
            p->pos++; /* consume '/' */
            skip_ws(p);
            if (isdigit((unsigned char)p->src[p->pos])) {
                if (parse_int(p, &den) != 0) return;
            } else {
                p->pos = save; /* not a literal; leave '/' for term */
            }
        }
        Rat r;
        if (rat_make(num, den, &r) != 0) { perr(p, "bad rational literal"); return; }
        if (bytes_put_const(p->out, r) != 0) perr(p, "out of memory");
        return;
    }
    perr(p, "expected number, '(' or '-'");
}

static void parse_power(Parser *p) {
    if (p->err) return;
    parse_atom(p);
    if (p->err) return;
    if (eat(p, '^')) {
        parse_power(p); /* right-associative */
        if (p->err) return;
        if (bytes_put_op(p->out, MYTHOS_POW) != 0) perr(p, "out of memory");
    }
}

static void parse_factor(Parser *p) { parse_power(p); }

static void parse_term(Parser *p) {
    if (p->err) return;
    parse_factor(p);
    while (!p->err) {
        int c = peek(p);
        if (c == '*') {
            p->pos++;
            parse_factor(p);
            if (p->err) return;
            if (bytes_put_op(p->out, MYTHOS_MUL) != 0) perr(p, "out of memory");
        } else if (c == '/') {
            p->pos++;
            parse_factor(p);
            if (p->err) return;
            if (bytes_put_op(p->out, MYTHOS_DIV) != 0) perr(p, "out of memory");
        } else break;
    }
}

static void parse_expr(Parser *p) {
    if (p->err) return;
    parse_term(p);
    while (!p->err) {
        int c = peek(p);
        if (c == '+') {
            p->pos++;
            parse_term(p);
            if (p->err) return;
            if (bytes_put_op(p->out, MYTHOS_ADD) != 0) perr(p, "out of memory");
        } else if (c == '-') {
            p->pos++;
            parse_term(p);
            if (p->err) return;
            if (bytes_put_op(p->out, MYTHOS_SUB) != 0) perr(p, "out of memory");
        } else break;
    }
}

/* Parse one line into binary form. Returns 0 on success. */
static int parse_line(const char *line, Bytes *out, char *errbuf, size_t errsz) {
    Parser p;
    p.src = line; p.pos = 0; p.out = out; p.err = 0; p.msg[0] = '\0';
    parse_expr(&p);
    if (!p.err) {
        skip_ws(&p);
        if (p.src[p.pos] != '\0' && p.src[p.pos] != '\n' && p.src[p.pos] != '\r')
            perr(&p, "trailing input");
    }
    if (p.err) {
        snprintf(errbuf, errsz, "%s", p.msg);
        return -1;
    }
    return 0;
}

static void print_hex(const uint8_t *data, size_t len) {
    for (size_t i = 0; i < len; i++) printf("%02x", data[i]);
    printf("\n");
}

/* Print Lean defs stating the computed value. `Rat` is not in core
 * Lean v4.19.0 (bare file: unknown identifier), so the value is stated
 * as its numerator and denominator — exactly how the binary CONST
 * payload stores it (int64 num, int64 den). `Int` and `Nat` are in the
 * prelude and compile. */
static void print_lean(Rat r, int index) {
    printf("def workman_result_%d_num : Int := %lld\n", index, (long long)r.num);
    printf("def workman_result_%d_den : Nat := %lld\n", index, (long long)r.den);
}

int main(int argc, char **argv) {
    int lean_mode = 0, dump_mode = 0;
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--lean") == 0) lean_mode = 1;
        else if (strcmp(argv[i], "--dump") == 0) dump_mode = 1;
        else {
            fprintf(stderr, "usage: %s [--lean] [--dump]\n", argv[0]);
            return 2;
        }
    }
    char line[4096];
    int index = 0, failures = 0;
    while (fgets(line, sizeof(line), stdin) != NULL) {
        /* Skip blank lines and comment lines. */
        const char *s = line;
        while (*s == ' ' || *s == '\t') s++;
        if (*s == '\0' || *s == '\n' || *s == '\r' || *s == '#') continue;
        index++;
        Bytes code;
        bytes_init(&code);
        char errbuf[160];
        if (parse_line(line, &code, errbuf, sizeof(errbuf)) != 0) {
            fprintf(stderr, "line %d: parse error: %s\n", index, errbuf);
            failures++;
            bytes_free(&code);
            continue;
        }
        Rat result;
        if (mythos_eval(code.data, code.len, &result) != 0) {
            fprintf(stderr, "line %d: evaluation error\n", index);
            failures++;
            bytes_free(&code);
            continue;
        }
        if (dump_mode) {
            print_hex(code.data, code.len);
        } else {
            char buf[64];
            rat_print(result, buf, sizeof(buf));
            printf("%s\n", buf);
        }
        if (lean_mode) print_lean(result, index);
        bytes_free(&code);
    }
    return failures ? 1 : 0;
}
