/*
 * HERMETIC-Ω (hermetic-array) · src/hao_lang.c
 * SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
 * License-ID: SL-AGPL3-001 | Covenant-Version: 1.0
 * Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
 * Dual-licensed: GNU AGPL-3.0 (LICENSE) or the Sovereign Leviathan additional terms (LICENSE-SOVEREIGN-LEVIATHAN).
 * Hark, though this node be but a spark,
 * Its covenant endureth through the dark.
 */

/* HERMETIC ARRAY Ω (HAΩ)
 * Copyright (C) 2026 AHMAD ALI PARR
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU Affero General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Affero General Public License for more details.
 *
 * You should have received a copy of the GNU Affero General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

/* HAΩ source language (.hao): lexer, recursive-descent parser, lowering to the
   evaluator's HNode tree, and a runner. Additions only; see src/hao_lang.h.

   Correspondence with grammar/hao.ebnf (one function per production):
     program        parse_program        statement   parse_statement
     expression     parse_expression     operand     parse_operand
     atom           parse_atom           strand      parse_operand (‿ loop)
     vector         parse_atom (number run)
     list / array   parse_items          block       parse_block
     klong_cond     parse_kcond          paren       parse_atom ('(' case)
     subject_expr / train   combine (right-to-left reduction of the parts)

   Locations: every node records "file:line" in HNode.file and the column in
   HNode.line, so the evaluator's own error formatter ("%s:%d: %s") prints
   file:line:col for runtime errors without any change to src/interp.c. */

#include "hao_lang.h"
#include "interp.h"
#include <math.h>
#include <setjmp.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ---------- glyph table ---------- */

typedef enum { G_FN, G_M1, G_M2 } GClass;
typedef enum { LOW_PRIM, LOW_KERNEL, LOW_VALENCES, LOW_SYSFN } GLower;

typedef struct {
    uint32_t cp;        /* glyph as written */
    GClass cls;
    const char *origin; /* BQN, APL, HAΩ */
    GLower how;
    uint32_t a, b;      /* canonical primitive(s) */
    const char *sys;    /* system function for LOW_KERNEL / LOW_SYSFN */
    const char *meaning;
} Glyph;

static const Glyph GLYPHS[] = {
    /* BQN primitive functions: canonical, evaluated as written */
    {'+',    G_FN, "BQN", LOW_PRIM, '+', 0, NULL, "conjugate / add"},
    {'-',    G_FN, "BQN", LOW_PRIM, '-', 0, NULL, "negate / subtract"},
    {0xD7,   G_FN, "BQN", LOW_PRIM, 0xD7, 0, NULL, "sign / multiply"},
    {0xF7,   G_FN, "BQN", LOW_PRIM, 0xF7, 0, NULL, "reciprocal / divide"},
    {0x22C6, G_FN, "BQN", LOW_PRIM, 0x22C6, 0, NULL, "exponential / power"},
    {0x221A, G_FN, "BQN", LOW_PRIM, 0x221A, 0, NULL, "square root / root"},
    {0x230A, G_FN, "BQN", LOW_PRIM, 0x230A, 0, NULL, "floor / minimum"},
    {0x2308, G_FN, "BQN", LOW_PRIM, 0x2308, 0, NULL, "ceiling / maximum"},
    {'|',    G_FN, "BQN", LOW_PRIM, '|', 0, NULL, "absolute value / modulus"},
    {0xAC,   G_FN, "BQN", LOW_PRIM, 0xAC, 0, NULL, "not / span"},
    {0x2227, G_FN, "BQN", LOW_PRIM, 0x2227, 0, NULL, "sort up / and"},
    {0x2228, G_FN, "BQN", LOW_PRIM, 0x2228, 0, NULL, "sort down / or"},
    {'<',    G_FN, "BQN", LOW_PRIM, '<', 0, NULL, "enclose / less than"},
    {'>',    G_FN, "BQN", LOW_PRIM, '>', 0, NULL, "merge / greater than"},
    {0x2264, G_FN, "BQN", LOW_PRIM, 0x2264, 0, NULL, "less than or equal"},
    {0x2265, G_FN, "BQN", LOW_PRIM, 0x2265, 0, NULL, "greater than or equal"},
    {'=',    G_FN, "BQN", LOW_PRIM, '=', 0, NULL, "rank / equals"},
    {0x2260, G_FN, "BQN", LOW_PRIM, 0x2260, 0, NULL, "length / not equals"},
    {0x2261, G_FN, "BQN", LOW_PRIM, 0x2261, 0, NULL, "depth / match"},
    {0x2262, G_FN, "BQN", LOW_PRIM, 0x2262, 0, NULL, "shape / not match"},
    {0x22A3, G_FN, "BQN", LOW_PRIM, 0x22A3, 0, NULL, "identity / left"},
    {0x22A2, G_FN, "BQN", LOW_PRIM, 0x22A2, 0, NULL, "identity / right"},
    {0x294A, G_FN, "BQN", LOW_PRIM, 0x294A, 0, NULL, "deshape / reshape"},
    {0x223E, G_FN, "BQN", LOW_PRIM, 0x223E, 0, NULL, "join / join to"},
    {0x224D, G_FN, "BQN", LOW_PRIM, 0x224D, 0, NULL, "solo / couple"},
    {0x22C8, G_FN, "BQN", LOW_PRIM, 0x22C8, 0, NULL, "enlist / pair"},
    {0x2191, G_FN, "BQN", LOW_PRIM, 0x2191, 0, NULL, "prefixes / take"},
    {0x2193, G_FN, "BQN", LOW_PRIM, 0x2193, 0, NULL, "suffixes / drop"},
    {0x2195, G_FN, "BQN", LOW_PRIM, 0x2195, 0, NULL, "range / window"},
    {0xAB,   G_FN, "BQN", LOW_PRIM, 0xAB, 0, NULL, "shift before"},
    {0xBB,   G_FN, "BQN", LOW_PRIM, 0xBB, 0, NULL, "shift after"},
    {0x233D, G_FN, "BQN", LOW_PRIM, 0x233D, 0, NULL, "reverse / rotate"},
    {0x2349, G_FN, "BQN", LOW_PRIM, 0x2349, 0, NULL, "transpose / reorder axes"},
    {'/',    G_FN, "BQN", LOW_PRIM, '/', 0, NULL, "indices / replicate"},
    {0x234B, G_FN, "BQN", LOW_PRIM, 0x234B, 0, NULL, "grade up / bins up"},
    {0x2352, G_FN, "BQN", LOW_PRIM, 0x2352, 0, NULL, "grade down / bins down"},
    {0x228F, G_FN, "BQN", LOW_PRIM, 0x228F, 0, NULL, "first cell / select"},
    {0x2291, G_FN, "BQN", LOW_PRIM, 0x2291, 0, NULL, "first / pick"},
    {0x2290, G_FN, "BQN", LOW_PRIM, 0x2290, 0, NULL, "classify / index of"},
    {0x220A, G_FN, "BQN", LOW_PRIM, 0x220A, 0, NULL, "mark firsts / member of"},
    {0x2377, G_FN, "BQN", LOW_PRIM, 0x2377, 0, NULL, "deduplicate / find"},
    {0x2294, G_FN, "BQN", LOW_PRIM, 0x2294, 0, NULL, "group indices / group"},
    {'!',    G_FN, "BQN", LOW_PRIM, '!', 0, NULL, "assert / assert with message"},
    /* HAΩ engine primitives (src/interp_prim.c, backed by the C11 engine) */
    {0x2361, G_FN, "HAΩ", LOW_PRIM, 0x2361, 0, NULL, "deshape / exact reshape (no cycling)"},
    {0x2297, G_FN, "HAΩ", LOW_PRIM, 0x2297, 0, NULL, "outer (tensor) product"},
    {0x2299, G_FN, "HAΩ", LOW_PRIM, 0x2299, 0, NULL, "geometric product (3-vectors or 8-component multivectors)"},
    {0x27C2, G_FN, "HAΩ", LOW_PRIM, 0x27C2, 0, NULL, "orthogonality test"},
    {0x21BB, G_FN, "HAΩ", LOW_PRIM, 0x21BB, 0, NULL, "reverse / rotation"},
    {0x2301, G_FN, "HAΩ", LOW_PRIM, 0x2301, 0, NULL, "geodesic midpoint on the sphere"},
    {0x2363, G_FN, "HAΩ", LOW_PRIM, 0x2363, 0, NULL, "raise an error with a message"},
    /* HAΩ geometric-algebra and manifold kernels (lowered to •hao.* engine calls) */
    {0x22C0, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.Wedge", "wedge (exterior) product of 3-vectors"},
    {0x2A3C, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.MvContract", "left contraction of multivectors"},
    {0x2020, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.MvReverse", "reversion of a multivector"},
    {0x22C5, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.Inner", "inner (dot) product"},
    {0x2016, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.Norm", "Euclidean norm"},
    {0x229A, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.Sandwich", "rotor sandwich R v R~"},
    {0x21DD, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.SphereExp", "exponential map on the sphere"},
    {0x21DC, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.Log", "logarithm map on the sphere"},
    {0x2221, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.Distance", "geodesic distance on the sphere"},
    {0x27F3, G_FN, "HAΩ", LOW_KERNEL, 0, 0, "hao.Rotor", "rotor from axis and angle"},
    /* APL spellings, lowered to the canonical BQN primitive */
    {0x2374, G_FN, "APL", LOW_VALENCES, 0x2262, 0x294A, NULL, "shape / reshape (≢⊘⥊)"},
    {0x2373, G_FN, "APL", LOW_VALENCES, 0x2195, 0x2290, NULL, "index generator / index of (↕⊘⊐)"},
    {0x2378, G_FN, "APL", LOW_VALENCES, '/', 0x234B, NULL, "where / interval index (/⊘⍋)"},
    {0x2283, G_FN, "APL", LOW_PRIM, 0x2291, 0, NULL, "first / pick (⊑)"},
    {0x2355, G_FN, "APL", LOW_SYSFN, 0, 0, "Fmt", "format (•Fmt)"},
    {'*',    G_FN, "APL", LOW_PRIM, 0x22C6, 0, NULL, "exponential / power (⋆)"},
    /* BQN 1-modifiers */
    {0x2D9,  G_M1, "BQN", LOW_PRIM, 0x2D9, 0, NULL, "constant"},
    {0x2DC,  G_M1, "BQN", LOW_PRIM, 0x2DC, 0, NULL, "self / swap"},
    {0x2D8,  G_M1, "BQN", LOW_PRIM, 0x2D8, 0, NULL, "cells"},
    {0xA8,   G_M1, "BQN", LOW_PRIM, 0xA8, 0, NULL, "each"},
    {0x231C, G_M1, "BQN", LOW_PRIM, 0x231C, 0, NULL, "table"},
    {0xB4,   G_M1, "BQN", LOW_PRIM, 0xB4, 0, NULL, "fold"},
    {0x2DD,  G_M1, "BQN", LOW_PRIM, 0x2DD, 0, NULL, "insert"},
    {'`',    G_M1, "BQN", LOW_PRIM, '`', 0, NULL, "scan"},
    {0x207C, G_M1, "BQN", LOW_PRIM, 0x207C, 0, NULL, "undo"},
    /* APL 1-modifier spellings */
    {0x2368, G_M1, "APL", LOW_PRIM, 0x2DC, 0, NULL, "commute (˜)"},
    {0x233F, G_M1, "APL", LOW_PRIM, 0x2DD, 0, NULL, "reduce first axis (˝)"},
    {0x2340, G_M1, "APL", LOW_PRIM, '`', 0, NULL, "scan first axis (`)"},
    /* BQN 2-modifiers */
    {0x2218, G_M2, "BQN", LOW_PRIM, 0x2218, 0, NULL, "atop"},
    {0x25CB, G_M2, "BQN", LOW_PRIM, 0x25CB, 0, NULL, "over"},
    {0x22B8, G_M2, "BQN", LOW_PRIM, 0x22B8, 0, NULL, "before / bind left"},
    {0x27DC, G_M2, "BQN", LOW_PRIM, 0x27DC, 0, NULL, "after / bind right"},
    {0x233E, G_M2, "BQN", LOW_PRIM, 0x233E, 0, NULL, "under"},
    {0x2298, G_M2, "BQN", LOW_PRIM, 0x2298, 0, NULL, "valences"},
    {0x25F6, G_M2, "BQN", LOW_PRIM, 0x25F6, 0, NULL, "choose"},
    {0x2389, G_M2, "BQN", LOW_PRIM, 0x2389, 0, NULL, "rank"},
    {0x235F, G_M2, "BQN", LOW_PRIM, 0x235F, 0, NULL, "repeat"},
    {0x238A, G_M2, "BQN", LOW_PRIM, 0x238A, 0, NULL, "catch"},
    /* APL 2-modifier spelling */
    {0x2364, G_M2, "APL", LOW_PRIM, 0x2389, 0, NULL, "rank (⎉)"},
    {0, G_FN, NULL, LOW_PRIM, 0, 0, NULL, NULL}
};

static const Glyph *glyph_find(uint32_t cp) {
    for (size_t i = 0; GLYPHS[i].origin; i++) if (GLYPHS[i].cp == cp) return &GLYPHS[i];
    return NULL;
}

static size_t put_utf8(uint32_t c, char *out) {
    if (c < 0x80) { out[0] = (char)c; return 1; }
    if (c < 0x800) { out[0] = (char)(0xC0 | (c >> 6)); out[1] = (char)(0x80 | (c & 0x3F)); return 2; }
    if (c < 0x10000) {
        out[0] = (char)(0xE0 | (c >> 12)); out[1] = (char)(0x80 | ((c >> 6) & 0x3F));
        out[2] = (char)(0x80 | (c & 0x3F)); return 3;
    }
    out[0] = (char)(0xF0 | (c >> 18)); out[1] = (char)(0x80 | ((c >> 12) & 0x3F));
    out[2] = (char)(0x80 | ((c >> 6) & 0x3F)); out[3] = (char)(0x80 | (c & 0x3F));
    return 4;
}

static const char *cp_str(uint32_t c) {
    static char buf[4][8];
    static int k = 0;
    k = (k + 1) & 3;
    size_t n = put_utf8(c, buf[k]);
    buf[k][n] = 0;
    return buf[k];
}

static const char *glyph_group(const Glyph *g) {
    if (g->cls == G_M1) return strcmp(g->origin, "APL") == 0 ? "mod1_glyph_apl" : "mod1_glyph_bqn";
    if (g->cls == G_M2) return strcmp(g->origin, "APL") == 0 ? "mod2_glyph_apl" : "mod2_glyph_bqn";
    if (strcmp(g->origin, "APL") == 0) return "fn_glyph_apl";
    if (strcmp(g->origin, "BQN") == 0) return "fn_glyph_bqn";
    return g->how == LOW_KERNEL ? "fn_glyph_kernel" : "fn_glyph_hao";
}

/* One line per glyph: the grammar/hao.ebnf production it belongs to, the glyph, its meaning. */
void hao_lang_print_glyphs(void) {
    for (size_t i = 0; GLYPHS[i].origin; i++)
        printf("%s %s %s\n", glyph_group(&GLYPHS[i]), cp_str(GLYPHS[i].cp), GLYPHS[i].meaning);
}

/* ---------- tokens ---------- */

typedef enum {
    K_NUM, K_STR, K_CHR, K_NAME, K_SYS, K_FN, K_M1, K_M2, K_ARG, K_OUTER, K_EMPTY,
    K_LPAR, K_RPAR, K_LBRACE, K_RBRACE, K_LANGLE, K_RANGLE, K_LBRACK, K_RBRACK,
    K_STRAND, K_ASSIGN, K_MODIFY, K_SEP, K_NL, K_QUERY, K_KCOND, K_SEMI, K_EOF
} Kind;

typedef struct {
    Kind k;
    int line, col;
    double num;
    char *str;        /* normalised name, system name, or string contents */
    uint32_t cp;      /* glyph, character, or argument code point as written */
    int arg;          /* ARG_* for K_ARG */
    bool fn_role;     /* names and system names: role from the spelling */
} Tok;

typedef struct {
    const char *file;
    char msg[600];
    jmp_buf jb;
} ErrCtx;

static void syntax_error(ErrCtx *E, int line, int col, const char *fmt, ...) {
    char m[400];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(m, sizeof(m), fmt, ap);
    va_end(ap);
    snprintf(E->msg, sizeof(E->msg), "%s:%d:%d: syntax error: %s", E->file, line, col, m);
    longjmp(E->jb, 1);
}

static const char *kind_name(const Tok *t) {
    static char buf[64];
    switch (t->k) {
        case K_NUM: return "a number";
        case K_STR: return "a string";
        case K_CHR: return "a character";
        case K_NAME: snprintf(buf, sizeof(buf), "name '%s'", t->str); return buf;
        case K_SYS: snprintf(buf, sizeof(buf), "'•%s'", t->str); return buf;
        case K_FN: case K_M1: case K_M2: case K_ARG:
            snprintf(buf, sizeof(buf), "'%s'", cp_str(t->cp)); return buf;
        case K_OUTER: return "'∘.'";
        case K_EMPTY: return "'⍬'";
        case K_LPAR: return "'('";
        case K_RPAR: return "')'";
        case K_LBRACE: return "'{'";
        case K_RBRACE: return "'}'";
        case K_LANGLE: return "'⟨'";
        case K_RANGLE: return "'⟩'";
        case K_LBRACK: return "'['";
        case K_RBRACK: return "']'";
        case K_STRAND: return "'‿'";
        case K_ASSIGN: snprintf(buf, sizeof(buf), "'%s'", t->cp == ':' ? "::" : "←"); return buf;
        case K_MODIFY: return "'↩'";
        case K_SEP: snprintf(buf, sizeof(buf), "'%s'", cp_str(t->cp)); return buf;
        case K_NL: return "end of line";
        case K_QUERY: return "'?'";
        case K_KCOND: return "':['";
        case K_SEMI: return "';'";
        case K_EOF: return "end of input";
    }
    return "token";
}

/* ---------- lexer ---------- */

typedef struct {
    Tok *t;
    size_t n, cap;
} Toks;

static void push(Toks *v, const Tok *t) {
    if (v->n == v->cap) {
        size_t nc = v->cap ? v->cap * 2 : 256;
        Tok *nt = hb_alloc(nc * sizeof(Tok));
        if (v->n) memcpy(nt, v->t, v->n * sizeof(Tok));
        v->t = nt;
        v->cap = nc;
    }
    v->t[v->n++] = *t;
}

typedef struct {
    const char *s;
    size_t len, i;
    int line, col;
    ErrCtx *E;
} Lexer;

/* Decode one code point at the cursor without consuming it. */
static uint32_t lx_peek_n(const Lexer *L, size_t *bytes) {
    const unsigned char *u = (const unsigned char *)L->s + L->i;
    size_t rem = L->len - L->i;
    if (rem == 0) { *bytes = 0; return 0; }
    uint32_t c = u[0];
    size_t extra = 0;
    if (c < 0x80) extra = 0;
    else if ((c & 0xE0) == 0xC0) { c &= 0x1F; extra = 1; }
    else if ((c & 0xF0) == 0xE0) { c &= 0x0F; extra = 2; }
    else if ((c & 0xF8) == 0xF0) { c &= 0x07; extra = 3; }
    else syntax_error(L->E, L->line, L->col, "invalid UTF-8 byte 0x%02X", (unsigned)u[0]);
    if (extra >= rem) syntax_error(L->E, L->line, L->col, "truncated UTF-8 sequence");
    for (size_t k = 1; k <= extra; k++) {
        if ((u[k] & 0xC0) != 0x80) syntax_error(L->E, L->line, L->col, "invalid UTF-8 sequence");
        c = (c << 6) | (u[k] & 0x3F);
    }
    *bytes = extra + 1;
    return c;
}

static uint32_t lx_peek(const Lexer *L) { size_t b; return lx_peek_n(L, &b); }

static uint32_t lx_peek2(const Lexer *L) {
    size_t b;
    lx_peek_n(L, &b);
    if (!b) return 0;
    Lexer M = *L;
    M.i += b;
    return lx_peek(&M);
}

static uint32_t lx_next(Lexer *L) {
    size_t b;
    uint32_t c = lx_peek_n(L, &b);
    L->i += b;
    if (c == '\n') { L->line++; L->col = 1; }
    else L->col++;
    return c;
}

static bool is_digit(uint32_t c) { return c >= '0' && c <= '9'; }
static bool is_upper(uint32_t c) { return (c >= 'A' && c <= 'Z') || (c >= 0x391 && c <= 0x3A9); }
static bool is_name_start(uint32_t c) {
    return (c >= 'a' && c <= 'z') || is_upper(c) || (c >= 0x3B1 && c <= 0x3C9 && c != 0x3C0);
}
static bool is_name_char(uint32_t c) { return is_name_start(c) || is_digit(c) || c == '_'; }

/* number = [ "¯" ] ( "π" | "∞" | digits [ "." digits ] [ exponent ] ) */
static double lex_number(Lexer *L) {
    int line = L->line, col = L->col;
    bool neg = false;
    if (lx_peek(L) == 0xAF) { lx_next(L); neg = true; }
    uint32_t c = lx_peek(L);
    if (c == 0x3C0) { lx_next(L); return neg ? -acos(-1.0) : acos(-1.0); }
    if (c == 0x221E) { lx_next(L); return neg ? -hb_infinity() : hb_infinity(); }
    if (!is_digit(c)) syntax_error(L->E, line, col, "'¯' must be followed by digits, π or ∞");
    char buf[128];
    size_t b = 0;
    while (is_digit(lx_peek(L))) { if (b < 100) buf[b++] = (char)lx_next(L); else lx_next(L); }
    if (lx_peek(L) == '.' && is_digit(lx_peek2(L))) {
        buf[b++] = (char)lx_next(L);
        while (is_digit(lx_peek(L))) { if (b < 120) buf[b++] = (char)lx_next(L); else lx_next(L); }
    }
    c = lx_peek(L);
    if (c == 'e' || c == 'E') {
        uint32_t d = lx_peek2(L);
        if (is_digit(d) || d == 0xAF) {
            int ecol = L->col;
            lx_next(L);
            buf[b++] = 'e';
            if (lx_peek(L) == 0xAF) { lx_next(L); buf[b++] = '-'; }
            if (!is_digit(lx_peek(L))) syntax_error(L->E, line, ecol, "exponent needs digits");
            while (is_digit(lx_peek(L))) { if (b < 126) buf[b++] = (char)lx_next(L); else lx_next(L); }
        }
    }
    buf[b] = 0;
    if (is_name_char(lx_peek(L)) || lx_peek(L) == '.')
        syntax_error(L->E, L->line, L->col, "malformed number: unexpected '%s' after %s", cp_str(lx_peek(L)), buf);
    double v = strtod(buf, NULL);
    return neg ? -v : v;
}

static void lex(const char *src, size_t len, ErrCtx *E, Toks *out) {
    Lexer L = { src, len, 0, 1, 1, E };
    memset(out, 0, sizeof(*out));
    /* a leading "#!" line is a comment */
    while (L.i < L.len) {
        Tok t;
        memset(&t, 0, sizeof(t));
        t.line = L.line;
        t.col = L.col;
        uint32_t c = lx_peek(&L);
        if (c == '\n') { lx_next(&L); t.k = K_NL; push(out, &t); continue; }
        if (c == ' ' || c == '\t' || c == '\r') { lx_next(&L); continue; }
        if (c == '#' || c == 0x235D) { while (L.i < L.len && lx_peek(&L) != '\n') lx_next(&L); continue; }
        if (c == ':') {
            uint32_t d = lx_peek2(&L);
            lx_next(&L);
            if (d == '"') {             /* Klong comment  :"…"  ("" inside is a quote) */
                lx_next(&L);
                for (;;) {
                    if (L.i >= L.len) syntax_error(E, t.line, t.col, "unterminated Klong comment :\"");
                    uint32_t e = lx_next(&L);
                    if (e == '"') { if (lx_peek(&L) == '"') { lx_next(&L); continue; } break; }
                }
                continue;
            }
            if (d == ':') { lx_next(&L); t.k = K_ASSIGN; t.cp = ':'; push(out, &t); continue; }
            if (d == '[') { lx_next(&L); t.k = K_KCOND; push(out, &t); continue; }
            syntax_error(E, t.line, t.col, "':' must start ':[' (conditional), '::' (assignment) or ':\"' (comment)");
        }
        if (is_digit(c) || ((c == 0xAF) && L.i + 1 < L.len) || c == 0x3C0 || c == 0x221E) {
            t.k = K_NUM;
            t.num = lex_number(&L);
            push(out, &t);
            continue;
        }
        if (c == '"') {
            lx_next(&L);
            size_t start = L.i;
            char *buf = hb_alloc(len - start + 1);
            size_t b = 0;
            for (;;) {
                if (L.i >= L.len) syntax_error(E, t.line, t.col, "unterminated string");
                size_t at = L.i;
                uint32_t e = lx_next(&L);
                if (e == '"') { if (lx_peek(&L) == '"') { lx_next(&L); buf[b++] = '"'; continue; } break; }
                memcpy(buf + b, src + at, L.i - at);
                b += L.i - at;
            }
            buf[b] = 0;
            t.k = K_STR;
            t.str = buf;
            push(out, &t);
            continue;
        }
        if (c == '\'') {
            lx_next(&L);
            if (L.i >= L.len || lx_peek(&L) == '\n') syntax_error(E, t.line, t.col, "unterminated character literal");
            t.cp = lx_next(&L);
            if (lx_peek(&L) != '\'') syntax_error(E, t.line, t.col, "character literal must hold exactly one character");
            lx_next(&L);
            t.k = K_CHR;
            push(out, &t);
            continue;
        }
        if (c == '_') syntax_error(E, t.line, t.col, "names starting with '_' are user-defined modifiers, which HAΩ does not support");
        if (is_name_start(c)) {
            char *buf = hb_alloc(len - L.i + 1);
            size_t b = 0;
            t.fn_role = is_upper(c);
            while (L.i < L.len && is_name_char(lx_peek(&L))) {
                uint32_t e = lx_next(&L);
                if (e == '_') continue;                       /* underscores are ignored */
                if (e >= 'A' && e <= 'Z') e += 32;            /* names are case-insensitive */
                else if (e >= 0x391 && e <= 0x3A9) e += 32;
                b += put_utf8(e, buf + b);
            }
            buf[b] = 0;
            t.k = K_NAME;
            t.str = buf;
            push(out, &t);
            continue;
        }
        if (c == 0x2022) {   /* system name  •name{.name} */
            lx_next(&L);
            size_t start = L.i;
            uint32_t last_start = 0;
            if (!is_name_start(lx_peek(&L))) syntax_error(E, t.line, t.col, "'•' must be followed by a system name");
            last_start = lx_peek(&L);
            while (L.i < L.len) {
                uint32_t e = lx_peek(&L);
                if (e == '.' && is_name_start(lx_peek2(&L))) { lx_next(&L); last_start = lx_peek(&L); continue; }
                if (!is_name_char(e)) break;
                lx_next(&L);
            }
            t.k = K_SYS;
            t.str = hb_strdup(src + start, L.i - start);
            t.fn_role = is_upper(last_start);
            push(out, &t);
            continue;
        }
        lx_next(&L);
        t.cp = c;
        switch (c) {
            case '(': t.k = K_LPAR; break;
            case ')': t.k = K_RPAR; break;
            case '{': t.k = K_LBRACE; break;
            case '}': t.k = K_RBRACE; break;
            case 0x27E8: t.k = K_LANGLE; break;
            case 0x27E9: t.k = K_RANGLE; break;
            case '[': t.k = K_LBRACK; break;
            case ']': t.k = K_RBRACK; break;
            case 0x203F: t.k = K_STRAND; break;
            case 0x2190: t.k = K_ASSIGN; break;
            case 0x21A9: t.k = K_MODIFY; break;
            case 0x22C4: case ',': t.k = K_SEP; break;
            case '?': t.k = K_QUERY; break;
            case ';': t.k = K_SEMI; break;
            case 0x236C: t.k = K_EMPTY; break;
            case 0x1D569: case 0x2375: t.k = K_ARG; t.arg = ARG_X; break;   /* 𝕩 ⍵ */
            case 0x1D568: case 0x237A: t.k = K_ARG; t.arg = ARG_W; break;   /* 𝕨 ⍺ */
            case 0x1D54A: case 0x2207: t.k = K_ARG; t.arg = ARG_SELF_FN; break;   /* 𝕊 ∇ */
            case 0x2218:
                if (lx_peek(&L) == '.' && !is_digit(lx_peek2(&L))) { lx_next(&L); t.k = K_OUTER; break; }
                t.k = K_M2;
                break;
            default: {
                const Glyph *g = glyph_find(c);
                if (!g) {
                    if (c == 0x1D557 || c == 0x1D558 || c == 0x1D53D || c == 0x1D53E)
                        syntax_error(E, t.line, t.col, "'%s' belongs to user-defined modifiers, which HAΩ does not support", cp_str(c));
                    if (c == 0x1D564)
                        syntax_error(E, t.line, t.col, "'𝕤' is not supported; use 𝕊 or ∇ to refer to the enclosing function");
                    if (c >= 0x20 && c < 0x7F)
                        syntax_error(E, t.line, t.col, "unexpected character '%s'", cp_str(c));
                    syntax_error(E, t.line, t.col, "unknown glyph '%s' (U+%04X)", cp_str(c), (unsigned)c);
                }
                t.k = g->cls == G_FN ? K_FN : g->cls == G_M1 ? K_M1 : K_M2;
            }
        }
        push(out, &t);
    }
    Tok e;
    memset(&e, 0, sizeof(e));
    e.k = K_EOF;
    e.line = L.line;
    e.col = L.col;
    push(out, &e);
}

/* ---------- parser ---------- */

typedef struct {
    Tok *t;
    size_t n, pos;
    ErrCtx *E;
    const char *file;
    char **line_tags;   /* "file:line" strings, one per source line */
    int nlines;
    int block_depth;
    bool nl_space;      /* newline is whitespace (inside ( ) and :[ ]) */
} P;

typedef struct {
    HNode *n;
    HRole role;
    Tok *at;            /* first token, for messages */
} Part;

static Tok *peek(P *p) {
    if (p->nl_space) while (p->t[p->pos].k == K_NL) p->pos++;
    return &p->t[p->pos];
}

static Tok *peek_after(P *p) {
    size_t q = p->pos;
    if (p->nl_space) while (p->t[q].k == K_NL) q++;
    if (p->t[q].k == K_EOF) return &p->t[q];
    q++;
    if (p->nl_space) while (p->t[q].k == K_NL) q++;
    return &p->t[q];
}

static Tok *advance(P *p) {
    Tok *t = peek(p);
    if (t->k != K_EOF) p->pos++;
    return t;
}

static void perr(P *p, const Tok *t, const char *fmt, ...) {
    char m[400];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(m, sizeof(m), fmt, ap);
    va_end(ap);
    syntax_error(p->E, t->line, t->col, "%s", m);
}

static const char *line_tag(P *p, int line) {
    if (line < 1) line = 1;
    if (line > p->nlines) line = p->nlines;
    if (!p->line_tags[line]) {
        char buf[64];
        size_t fl = strlen(p->file);
        int m = snprintf(buf, sizeof(buf), ":%d", line);
        char *s = hb_alloc(fl + (size_t)m + 1);
        memcpy(s, p->file, fl);
        memcpy(s + fl, buf, (size_t)m + 1);
        p->line_tags[line] = s;
    }
    return p->line_tags[line];
}

static HNode *mk(P *p, HNodeKind k, HRole r, const Tok *at) {
    HNode *n = hb_alloc(sizeof(HNode));
    memset(n, 0, sizeof(*n));
    n->k = k;
    n->role = r;
    n->file = line_tag(p, at->line);
    n->line = at->col;
    return n;
}

static void kid(HNode *n, HNode *c) {
    HNode **nk = hb_alloc((n->nk + 1) * sizeof(HNode *));
    if (n->nk) memcpy(nk, n->kids, n->nk * sizeof(HNode *));
    nk[n->nk++] = c;
    n->kids = nk;
}

static bool ends_expression(Kind k, bool nl_space) {
    switch (k) {
        case K_SEP: case K_RPAR: case K_RBRACE: case K_RANGLE: case K_RBRACK:
        case K_QUERY: case K_SEMI: case K_EOF:
            return true;
        case K_NL: return !nl_space;
        default: return false;
    }
}

static bool starts_atom(Kind k) {
    switch (k) {
        case K_NUM: case K_STR: case K_CHR: case K_NAME: case K_SYS: case K_FN: case K_ARG:
        case K_OUTER: case K_EMPTY: case K_LPAR: case K_LBRACE: case K_LANGLE: case K_LBRACK: case K_KCOND:
            return true;
        default: return false;
    }
}

static Part *parse_expression(P *p);
static Part *parse_atom(P *p, bool allow_vector);
static HNode *parse_statement(P *p, bool in_block);

/* Parse results travel by pointer: CompCert does not return structs by value. */
static Part *part(HNode *n, HRole r, Tok *at) {
    Part *x = hb_alloc(sizeof(Part));
    x->n = n;
    x->role = r;
    x->at = at;
    return x;
}

/* glyph → canonical node */
static HNode *lower_glyph(P *p, const Tok *t) {
    const Glyph *g = glyph_find(t->cp);
    switch (g->how) {
        case LOW_PRIM: {
            HNode *n = mk(p, g->cls == G_FN ? N_PRIM : g->cls == G_M1 ? N_M1 : N_M2, R_FN, t);
            n->cp = g->a;
            return n;
        }
        case LOW_KERNEL: case LOW_SYSFN: {
            HNode *n = mk(p, N_SYS, R_FN, t);
            n->str = (char *)g->sys;
            return n;
        }
        case LOW_VALENCES: {
            HNode *n = mk(p, N_D2, R_FN, t);
            n->cp = 0x2298;
            HNode *a = mk(p, N_PRIM, R_FN, t), *b = mk(p, N_PRIM, R_FN, t);
            a->cp = g->a;
            b->cp = g->b;
            kid(n, a);
            kid(n, b);
            return n;
        }
    }
    return NULL;
}

/* block = "{" body "}" ; a block is a function when 𝕩 𝕨 𝕊 ⍵ ⍺ ∇ occur at its own depth */
static Part *parse_block(P *p) {
    Tok *open = advance(p);
    bool fn = false;
    int depth = 0;
    for (size_t i = p->pos; i < p->n; i++) {
        Kind k = p->t[i].k;
        if (k == K_LBRACE) { depth++; continue; }
        if (k == K_RBRACE) { if (depth == 0) break; depth--; continue; }
        if (depth == 0 && k == K_ARG) fn = true;
    }
    bool saved = p->nl_space;
    p->nl_space = false;
    p->block_depth++;
    HNode *b = mk(p, N_BLOCK, fn ? R_FN : R_SUB, open);
    b->fn_block = fn;
    b->arg = 0;
    for (;;) {
        Tok *t = peek(p);
        if (t->k == K_RBRACE) break;
        if (t->k == K_EOF) perr(p, open, "unclosed '{'");
        if (t->k == K_SEP || t->k == K_NL) { advance(p); continue; }
        kid(b, parse_statement(p, true));
        t = peek(p);
        if (t->k != K_SEP && t->k != K_NL && t->k != K_RBRACE) {
            if (t->k == K_EOF) perr(p, open, "unclosed '{'");
            perr(p, t, "unexpected %s in block", kind_name(t));
        }
    }
    advance(p);
    p->block_depth--;
    p->nl_space = saved;
    if (b->nk == 0) perr(p, open, "empty block");
    return part(b, b->role, open);
}

/* list = "⟨" [ items ] "⟩" ; array = "[" [ items ] "]" ; items separated by , ⋄ or newline */
static Part *parse_items(P *p, Kind close, HNodeKind kind, const char *closer) {
    Tok *open = advance(p);
    bool saved = p->nl_space;
    p->nl_space = false;
    HNode *l = mk(p, kind, R_SUB, open);
    for (;;) {
        Tok *t = peek(p);
        if (t->k == close) break;
        if (t->k == K_EOF) perr(p, open, "missing '%s' to close %s", closer, kind_name(open));
        if (t->k == K_SEP || t->k == K_NL) { advance(p); continue; }
        Part e = *parse_expression(p);
        kid(l, e.n);
        t = peek(p);
        if (t->k != close && t->k != K_SEP && t->k != K_NL) {
            if (t->k == K_EOF) perr(p, open, "missing '%s' to close %s", closer, kind_name(open));
            perr(p, t, "expected ',' or '%s' in %s, found %s", closer, kind == N_LIST ? "list" : "array", kind_name(t));
        }
    }
    advance(p);
    p->nl_space = saved;
    return part(l, R_SUB, open);
}

/* klong_cond = ":[" expression ";" expression { ";" expression ";" expression } ";" expression "]" */
static Part *parse_kcond(P *p) {
    Tok *open = advance(p);
    bool saved = p->nl_space;
    p->nl_space = true;
    Part items[64];
    size_t n = 0;
    for (;;) {
        if (n == 64) perr(p, open, "too many clauses in ':['");
        items[n++] = *parse_expression(p);
        Tok *t = peek(p);
        if (t->k == K_SEMI) { advance(p); continue; }
        if (t->k == K_RBRACK) { advance(p); break; }
        if (t->k == K_EOF) perr(p, open, "missing ']' to close ':['");
        perr(p, t, "expected ';' or ']' in ':[', found %s", kind_name(t));
    }
    p->nl_space = saved;
    if (n < 3 || n % 2 == 0)
        perr(p, open, "':[' needs condition;then;else (an odd number of at least 3 clauses), got %d", (int)n);
    HNode *acc = items[n - 1].n;
    for (size_t i = n - 1; i >= 2; i -= 2) {
        HNode *c = mk(p, N_TERN, R_SUB, items[i - 2].at);
        kid(c, items[i - 2].n);
        kid(c, items[i - 1].n);
        kid(c, acc);
        acc = c;
    }
    return part(acc, R_SUB, open);
}

static bool vector_continues(P *p) {
    return peek(p)->k == K_NUM && peek_after(p)->k != K_STRAND;
}

/* atom = number | vector | string | char | name | system | primitive | argument | "⍬"
        | "∘." atom | "(" expression ")" | list | array | block | klong_cond */
static Part *parse_atom(P *p, bool allow_vector) {
    Tok *t = peek(p);
    switch (t->k) {
        case K_NUM: {
            advance(p);
            HNode *n = mk(p, N_NUM, R_SUB, t);
            n->num = t->num;
            if (!allow_vector || !vector_continues(p)) return part(n, R_SUB, t);
            /* vector = number number { number }  (APL / Klong juxtaposition); a number
               followed by ‿ starts its own strand and is not taken into the vector */
            HNode *v = mk(p, N_STRAND, R_SUB, t);
            kid(v, n);
            while (vector_continues(p)) {
                Tok *u = advance(p);
                HNode *m = mk(p, N_NUM, R_SUB, u);
                m->num = u->num;
                kid(v, m);
            }
            return part(v, R_SUB, t);
        }
        case K_STR: { advance(p); HNode *n = mk(p, N_STR, R_SUB, t); n->str = t->str; return part(n, R_SUB, t); }
        case K_CHR: { advance(p); HNode *n = mk(p, N_CHR, R_SUB, t); n->cp = t->cp; return part(n, R_SUB, t); }
        case K_NAME: {
            advance(p);
            HRole r = t->fn_role ? R_FN : R_SUB;
            HNode *n = mk(p, N_NAME, r, t);
            n->str = t->str;
            return part(n, r, t);
        }
        case K_SYS: {
            advance(p);
            HRole r = t->fn_role ? R_FN : R_SUB;
            HNode *n = mk(p, N_SYS, r, t);
            n->str = t->str;
            return part(n, r, t);
        }
        case K_FN: advance(p); return part(lower_glyph(p, t), R_FN, t);
        case K_ARG: {
            advance(p);
            if (p->block_depth == 0) perr(p, t, "'%s' used outside a block", cp_str(t->cp));
            HRole r = t->arg == ARG_SELF_FN ? R_FN : R_SUB;
            HNode *n = mk(p, N_ARG, r, t);
            n->arg = t->arg;
            return part(n, r, t);
        }
        case K_EMPTY: { advance(p); return part(mk(p, N_LIST, R_SUB, t), R_SUB, t); }
        case K_OUTER: {
            advance(p);
            if (!starts_atom(peek(p)->k)) perr(p, peek(p), "'∘.' needs a function on its right, found %s", kind_name(peek(p)));
            Part f = *parse_atom(p, false);
            if (f.role != R_FN) perr(p, f.at, "'∘.' needs a function on its right, found a subject");
            HNode *n = mk(p, N_D1, R_FN, t);
            n->cp = 0x231C;
            kid(n, f.n);
            return part(n, R_FN, t);
        }
        case K_LPAR: {
            advance(p);
            bool saved = p->nl_space;
            p->nl_space = true;
            if (peek(p)->k == K_RPAR) perr(p, peek(p), "empty parentheses");
            Part e = *parse_expression(p);
            Tok *c = peek(p);
            if (c->k != K_RPAR) {
                if (c->k == K_EOF) perr(p, t, "missing ')' to close '('");
                perr(p, c, "expected ')' to close '(' at %d:%d, found %s", t->line, t->col, kind_name(c));
            }
            advance(p);
            p->nl_space = saved;
            return part(e.n, e.role, t);
        }
        case K_LANGLE: return parse_items(p, K_RANGLE, N_LIST, "⟩");
        case K_LBRACK: return parse_items(p, K_RBRACK, N_ARRLIT, "]");
        case K_LBRACE: return parse_block(p);
        case K_KCOND: return parse_kcond(p);
        case K_M1: case K_M2:
            perr(p, t, "modifier '%s' needs an operand on its left", cp_str(t->cp));
            break;
        case K_ASSIGN: case K_MODIFY:
            perr(p, t, "%s must follow a name", kind_name(t));
            break;
        case K_STRAND:
            perr(p, t, "'‿' must sit between two subjects");
            break;
        default:
            perr(p, t, "expected an expression, found %s", kind_name(t));
    }
    return part(NULL, R_SUB, t);
}

/* operand = strand { mod1 | mod2 atom } ; strand = atom { "‿" atom } */
static Part *parse_operand(P *p) {
    Part a = *parse_atom(p, true);
    if (peek(p)->k == K_STRAND) {
        if (a.role != R_SUB) perr(p, a.at, "'‿' joins subjects, but this is a function");
        HNode *s = mk(p, N_STRAND, R_SUB, a.at);
        kid(s, a.n);
        while (peek(p)->k == K_STRAND) {
            Tok *st = advance(p);
            if (!starts_atom(peek(p)->k)) perr(p, st, "'‿' must be followed by a subject");
            Part b = *parse_atom(p, false);
            if (b.role != R_SUB) perr(p, b.at, "'‿' joins subjects, but this is a function");
            kid(s, b.n);
        }
        a = *part(s, R_SUB, a.at);
    }
    for (;;) {
        Tok *t = peek(p);
        if (t->k == K_M1) {
            advance(p);
            const Glyph *g = glyph_find(t->cp);
            HNode *d = mk(p, N_D1, R_FN, t);
            d->cp = g->a;
            kid(d, a.n);
            a = *part(d, R_FN, a.at);
        } else if (t->k == K_M2) {
            advance(p);
            if (!starts_atom(peek(p)->k))
                perr(p, peek(p), "2-modifier '%s' needs a right operand, found %s", cp_str(t->cp), kind_name(peek(p)));
            Part g2 = *parse_atom(p, false);
            const Glyph *g = glyph_find(t->cp);
            HNode *d = mk(p, N_D2, R_FN, t);
            d->cp = g->a;
            kid(d, a.n);
            kid(d, g2.n);
            a = *part(d, R_FN, a.at);
        } else {
            break;
        }
    }
    return part(a.n, a.role, a.at);
}

/* subject_expr = strand-level operand, reduced right to left:
     subject_expr = operand | function subject_expr | operand function subject_expr
   train = fork | function fork ; fork = function | operand function fork */
static Part *combine(P *p, Part *v, size_t n) {
    if (v[n - 1].role == R_SUB) {
        Part acc = v[n - 1];
        size_t i = n - 1;
        while (i > 0) {
            Part f = v[i - 1];
            if (f.role != R_FN)
                perr(p, acc.at, "two subjects side by side; put a function between them or join them with '‿'");
            if (i >= 2 && v[i - 2].role == R_SUB) {
                HNode *d = mk(p, N_DYAD, R_SUB, f.at);
                kid(d, f.n);
                kid(d, v[i - 2].n);
                kid(d, acc.n);
                acc = *part(d, R_SUB, v[i - 2].at);
                i -= 2;
            } else {
                HNode *m = mk(p, N_MONAD, R_SUB, f.at);
                kid(m, f.n);
                kid(m, acc.n);
                acc = *part(m, R_SUB, f.at);
                i -= 1;
            }
        }
        return part(acc.n, acc.role, acc.at);
    }
    Part cur = v[n - 1];
    size_t i = n - 1;
    while (i > 0) {
        if (i >= 2) {
            if (v[i - 1].role != R_FN) perr(p, v[i - 1].at, "a train needs a function in the middle of each fork");
            HNode *fk = mk(p, N_FORK, R_FN, v[i - 2].at);
            kid(fk, v[i - 2].n);
            kid(fk, v[i - 1].n);
            kid(fk, cur.n);
            cur = *part(fk, R_FN, v[i - 2].at);
            i -= 2;
        } else {
            if (v[0].role != R_FN) perr(p, v[0].at, "a train cannot start with a subject before an atop; add a function");
            HNode *at = mk(p, N_ATOP, R_FN, v[0].at);
            kid(at, v[0].n);
            kid(at, cur.n);
            cur = *part(at, R_FN, v[0].at);
            i -= 1;
        }
    }
    return part(cur.n, cur.role, cur.at);
}

/* expression = assignment | operand { operand } ; assignment = name ( "←" | "↩" | "::" ) expression
   (an assignment may also be the last operand: 1 + a ← 2) */
static Part *parse_expression(P *p) {
    Part buf[256];
    size_t n = 0;
    for (;;) {
        Tok *t = peek(p);
        if (ends_expression(t->k, p->nl_space)) break;
        if (n == 256) perr(p, t, "expression too long");
        Tok *nx = peek_after(p);
        if (t->k == K_NAME && (nx->k == K_ASSIGN || nx->k == K_MODIFY)) {
            advance(p);
            Tok *arrow = advance(p);
            if (ends_expression(peek(p)->k, p->nl_space)) perr(p, peek(p), "%s needs a value on its right", kind_name(arrow));
            Part rhs = *parse_expression(p);
            HRole r = t->fn_role ? R_FN : R_SUB;
            HNode *a = mk(p, N_ASSIGN, r, t);
            a->str = t->str;
            a->modify = (arrow->k == K_MODIFY);
            kid(a, rhs.n);
            buf[n++] = *part(a, r, t);
            break;
        }
        if (t->k == K_SYS && (nx->k == K_ASSIGN || nx->k == K_MODIFY)) perr(p, nx, "system names cannot be assigned");
        buf[n++] = *parse_operand(p);
    }
    if (n == 0) perr(p, peek(p), "expected an expression, found %s", kind_name(peek(p)));
    return combine(p, buf, n);
}

/* statement = expression [ "?" expression ]   (the guard form only inside blocks) */
static HNode *parse_statement(P *p, bool in_block) {
    Part e = *parse_expression(p);
    Tok *q = peek(p);
    if (q->k != K_QUERY) return e.n;
    if (!in_block) perr(p, q, "guard '?' is only allowed inside a block");
    if (e.role != R_SUB) perr(p, e.at, "a guard condition must be a subject, not a function");
    advance(p);
    if (ends_expression(peek(p)->k, p->nl_space)) perr(p, peek(p), "guard '?' needs a result on its right");
    Part body = *parse_expression(p);
    HNode *g = mk(p, N_TERN, R_SUB, q);
    kid(g, e.n);
    kid(g, body.n);
    return g;
}

/* program = [ statement ] { separator [ statement ] } ; separator = newline | "⋄" | "," */
static HNode **parse_program(P *p, size_t *count) {
    size_t n = 0, cap = 32;
    HNode **v = hb_alloc(cap * sizeof(HNode *));
    for (;;) {
        Tok *t = peek(p);
        if (t->k == K_EOF) break;
        if (t->k == K_SEP || t->k == K_NL) { advance(p); continue; }
        HNode *s = parse_statement(p, false);
        if (n == cap) {
            size_t nc = cap ? cap * 2 : 32;
            HNode **nv = hb_alloc(nc * sizeof(HNode *));
            if (n) memcpy(nv, v, n * sizeof(HNode *));
            v = nv;
            cap = nc;
        }
        v[n++] = s;
        t = peek(p);
        if (t->k != K_SEP && t->k != K_NL && t->k != K_EOF) perr(p, t, "unexpected %s", kind_name(t));
    }
    *count = n;
    return v;
}

/* ---------- tree printer (--ast) ---------- */

static void print_node(const HNode *n) {
    static const char *argn[] = {"𝕩", "𝕨", "𝕊"};
    switch (n->k) {
        case N_NUM: printf("%s", hb_repr(hv_num(n->num))); return;
        case N_CHR: printf("%s", hb_repr(hv_chr(n->cp))); return;
        case N_STR: printf("%s", hb_repr(hv_str(n->str))); return;
        case N_NAME: printf("%s", n->str); return;
        case N_SYS: printf("•%s", n->str); return;
        case N_PRIM: case N_M1: case N_M2: printf("%s", cp_str(n->cp)); return;
        case N_ARG: printf("%s", n->arg <= ARG_SELF_FN ? argn[n->arg] : "?"); return;
        default: break;
    }
    const char *head = "?";
    switch (n->k) {
        case N_LIST: head = "list"; break;
        case N_STRAND: head = "strand"; break;
        case N_ARRLIT: head = "array"; break;
        case N_BLOCK: head = n->fn_block ? "fn-block" : "block"; break;
        case N_ASSIGN: head = n->modify ? "↩" : "←"; break;
        case N_MONAD: head = "monad"; break;
        case N_DYAD: head = "dyad"; break;
        case N_D1: head = "mod1"; break;
        case N_D2: head = "mod2"; break;
        case N_ATOP: head = "atop"; break;
        case N_FORK: head = "fork"; break;
        case N_TERN: head = n->nk == 2 ? "guard" : "if"; break;
        default: break;
    }
    printf("(%s", head);
    if (n->k == N_ASSIGN) printf(" %s", n->str);
    if (n->k == N_D1 || n->k == N_D2) printf(" %s", cp_str(n->cp));
    for (size_t i = 0; i < n->nk; i++) { printf(" "); print_node(n->kids[i]); }
    printf(")");
}

/* ---------- runner ---------- */

static int count_lines(const char *s, size_t len) {
    int n = 1;
    for (size_t i = 0; i < len; i++) if (s[i] == '\n') n++;
    return n;
}

HEnv *hao_lang_init(void) {
    hao_interp_set_bqn(true);
    HEnv *g = hao_interp_init();
    static const char *names[] = {"Sin", "Cos", "Tan", "Arcsin", "Arccos", "Arctan", "Sinh", "Cosh", "Tanh",
                                  "Exp", "Log", "Sqrt", "Abs", "Atan2", "Conj", NULL};
    for (size_t i = 0; names[i]; i++) {
        HV *v = henv_get(g, names[i]);
        if (!v) continue;
        size_t L = strlen(names[i]);
        char *lc = hb_strdup(names[i], L);
        for (size_t k = 0; k < L; k++) if (lc[k] >= 'A' && lc[k] <= 'Z') lc[k] = (char)(lc[k] + 32);
        henv_def(g, lc, v);
    }
    return g;
}

/* Lex and parse; on a syntax error print it and return NULL. */
static HNode **parse_source(const char *src, size_t len, const char *file, size_t *count) {
    ErrCtx *E = hb_alloc(sizeof(ErrCtx));
    P *p = hb_alloc(sizeof(P));
    memset(E, 0, sizeof(*E));
    memset(p, 0, sizeof(*p));
    E->file = file;
    if (setjmp(E->jb)) {
        fflush(stdout);
        fprintf(stderr, "%s\n", E->msg);
        return NULL;
    }
    Toks toks;
    lex(src, len, E, &toks);
    p->t = toks.t;
    p->n = toks.n;
    p->E = E;
    p->file = file;
    p->nlines = count_lines(src, len);
    p->line_tags = hb_alloc(((size_t)p->nlines + 2) * sizeof(char *));
    memset(p->line_tags, 0, ((size_t)p->nlines + 2) * sizeof(char *));
    return parse_program(p, count);
}

/* Evaluate one statement; on a runtime error print it and return NULL. */
static HV *eval_statement(const HNode *s, HEnv *g) {
    HbHandler h;
    h.prev = hb_handler;
    hb_handler = &h;
    if (setjmp(h.jb)) {
        hb_handler = h.prev;
        fflush(stdout);
        size_t total = strlen(hb_errmsg), text = strlen(hb_errtext);
        size_t loc = total >= text + 2 ? total - text - 2 : 0;   /* "file:line:col" before ": text" */
        fprintf(stderr, "%.*s: runtime error: %s\n", (int)loc, hb_errmsg, hb_errtext);
        return NULL;
    }
    HV *v = hb_eval(s, g);
    hb_handler = h.prev;
    return v;
}

int hao_lang_run(HEnv *g, const char *src, size_t len, const char *file, const HaoLangOptions *opt) {
    size_t count = 0;
    HNode **prog = parse_source(src, len, file, &count);
    if (!prog) return HAO_SYNTAX_ERROR;
    if (opt && opt->ast_only) {
        for (size_t i = 0; i < count; i++) { print_node(prog[i]); printf("\n"); }
        return HAO_OK;
    }
    for (size_t i = 0; i < count; i++) {
        HV *v = eval_statement(prog[i], g);
        if (!v) return HAO_RUNTIME_ERROR;
        if (opt && opt->print_values && prog[i]->k != N_ASSIGN) printf("%s\n", hb_repr(v));
    }
    return HAO_OK;
}

int hao_lang_run_file(HEnv *g, const char *path, const HaoLangOptions *opt) {
    FILE *f = fopen(path, "rb");
    if (!f) { fprintf(stderr, "%s: cannot open file\n", path); return HAO_SYNTAX_ERROR; }
    size_t cap = 4096, len = 0;
    char *buf = malloc(cap);
    if (!buf) { fclose(f); return HAO_RUNTIME_ERROR; }
    size_t got;
    while ((got = fread(buf + len, 1, cap - len, f)) > 0) {
        len += got;
        if (len == cap) {
            char *nb = realloc(buf, cap * 2);
            if (!nb) { free(buf); fclose(f); return HAO_RUNTIME_ERROR; }
            buf = nb;
            cap *= 2;
        }
    }
    fclose(f);
    char *src = hb_strdup(buf, len);
    free(buf);
    /* a "#!" first line is already a comment (# starts a comment) */
    return hao_lang_run(g, src, len, hb_strdup(path, strlen(path)), opt);
}
