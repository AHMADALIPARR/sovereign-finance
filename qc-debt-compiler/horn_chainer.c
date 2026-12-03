/* SPDX-License-Identifier: AGPL-3.0-only
 * Copyright (C) 2026 AHMADALIPARR */
#define _POSIX_C_SOURCE 200809L
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/*
 * Recursive Markov-style Horn-clause chainer with <=3-qubit `decide` oracle
 * and verified lemma synthesis (zero external dependencies, C11).
 *
 * Semantics:
 *   - Base Axioms: sound 1- and 2-qubit gate identities (involution, Clifford,
 *     phase-power).
 *   - Horn Clauses: P1 /\ ... /\ Pk -> C, ordered by Markov priority.
 *   - `decide` Oracle: exact 2^n x 2^n complex matrix equivalence check for n <= 3
 *     qubits (up to global phase or exact, configurable; exact here).
 *   - Lemma Synthesis: whenever a sub-window of <= 3 qubits is closed by `decide`
 *     or a Horn chain, a derived lemma is memoized and reused at higher levels,
 *     enabling 4+ qubit circuits to close recursively.
 */

#define MAX_GATES   64
#define MAX_LEMMAS  128
#define MAX_QUBITS  6
#define DECIDE_MAXQ 3
#define MAX_DIM     (1u << DECIDE_MAXQ) /* 8x8 */
#define TOL         1e-12

typedef struct {
    double re;
    double im;
} c64_t;

static inline c64_t c_mk(double r, double i) { c64_t z = {r, i}; return z; }
static inline c64_t c_add(c64_t a, c64_t b) { return c_mk(a.re + b.re, a.im + b.im); }
static inline c64_t c_mul(c64_t a, c64_t b) {
    return c_mk(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re);
}

typedef enum {
    G_I = 0, G_X, G_Y, G_Z, G_H, G_S, G_SDG, G_T, G_CNOT
} gate_kind_t;

typedef struct {
    gate_kind_t kind;
    uint8_t q0;
    uint8_t q1; /* used only for G_CNOT (control=q0, target=q1) */
} gate_t;

typedef struct {
    gate_t g[MAX_GATES];
    size_t len;
} circ_t;

typedef struct {
    uint32_t id;
    circ_t lhs;
    circ_t rhs;
    uint8_t n_qubits;
    char origin[64]; /* e.g., "axiom:involution", "decide:3q", "horn:chain" */
} lemma_t;

typedef struct {
    lemma_t items[MAX_LEMMAS];
    size_t count;
    size_t decide_calls;
    size_t horn_steps;
} kb_t;

static const char *gate_name(gate_kind_t k) {
    switch (k) {
        case G_I:    return "I";
        case G_X:    return "X";
        case G_Y:    return "Y";
        case G_Z:    return "Z";
        case G_H:    return "H";
        case G_S:    return "S";
        case G_SDG:  return "Sdg";
        case G_T:    return "T";
        case G_CNOT: return "CNOT";
    }
    return "?";
}

static int gate_eq(gate_t a, gate_t b) {
    if (a.kind != b.kind || a.q0 != b.q0) return 0;
    if (a.kind == G_CNOT && a.q1 != b.q1) return 0;
    return 1;
}

static int circ_eq_syntax(const circ_t *a, const circ_t *b) {
    if (a->len != b->len) return 0;
    for (size_t i = 0; i < a->len; ++i) {
        if (!gate_eq(a->g[i], b->g[i])) return 0;
    }
    return 1;
}

static void circ_print(const circ_t *c) {
    if (c->len == 0) { printf("[]"); return; }
    for (size_t i = 0; i < c->len; ++i) {
        if (i) printf(" ; ");
        if (c->g[i].kind == G_CNOT) {
            printf("CNOT(%u,%u)", c->g[i].q0, c->g[i].q1);
        } else {
            printf("%s(%u)", gate_name(c->g[i].kind), c->g[i].q0);
        }
    }
}

/* Compute active qubit mask and renumber compactly if <= DECIDE_MAXQ */
static uint32_t circ_qubit_mask(const circ_t *c) {
    uint32_t m = 0;
    for (size_t i = 0; i < c->len; ++i) {
        m |= (1u << c->g[i].q0);
        if (c->g[i].kind == G_CNOT) m |= (1u << c->g[i].q1);
    }
    return m;
}

static uint8_t popcount32(uint32_t x) {
    uint8_t n = 0;
    while (x) { n += (uint8_t)(x & 1u); x >>= 1; }
    return n;
}

static void mat_eye(size_t dim, c64_t M[MAX_DIM][MAX_DIM]) {
    for (size_t r = 0; r < dim; ++r)
        for (size_t c = 0; c < dim; ++c)
            M[r][c] = (r == c) ? c_mk(1.0, 0.0) : c_mk(0.0, 0.0);
}

static void mat_mul(size_t dim, const c64_t A[MAX_DIM][MAX_DIM],
                    const c64_t B[MAX_DIM][MAX_DIM], c64_t Out[MAX_DIM][MAX_DIM]) {
    c64_t tmp[MAX_DIM][MAX_DIM];
    for (size_t r = 0; r < dim; ++r) {
        for (size_t c = 0; c < dim; ++c) {
            c64_t acc = c_mk(0.0, 0.0);
            for (size_t k = 0; k < dim; ++k) {
                acc = c_add(acc, c_mul(A[r][k], B[k][c]));
            }
            tmp[r][c] = acc;
        }
    }
    memcpy(Out, tmp, sizeof(tmp));
}

static void single_gate_2x2(gate_kind_t k, c64_t U[2][2]) {
    const double s2 = 1.0 / sqrt(2.0);
    switch (k) {
        case G_I:
            U[0][0]=c_mk(1,0); U[0][1]=c_mk(0,0); U[1][0]=c_mk(0,0); U[1][1]=c_mk(1,0); break;
        case G_X:
            U[0][0]=c_mk(0,0); U[0][1]=c_mk(1,0); U[1][0]=c_mk(1,0); U[1][1]=c_mk(0,0); break;
        case G_Y:
            U[0][0]=c_mk(0,0); U[0][1]=c_mk(0,-1); U[1][0]=c_mk(0,1); U[1][1]=c_mk(0,0); break;
        case G_Z:
            U[0][0]=c_mk(1,0); U[0][1]=c_mk(0,0); U[1][0]=c_mk(0,0); U[1][1]=c_mk(-1,0); break;
        case G_H:
            U[0][0]=c_mk(s2,0); U[0][1]=c_mk(s2,0); U[1][0]=c_mk(s2,0); U[1][1]=c_mk(-s2,0); break;
        case G_S:
            U[0][0]=c_mk(1,0); U[0][1]=c_mk(0,0); U[1][0]=c_mk(0,0); U[1][1]=c_mk(0,1); break;
        case G_SDG:
            U[0][0]=c_mk(1,0); U[0][1]=c_mk(0,0); U[1][0]=c_mk(0,0); U[1][1]=c_mk(0,-1); break;
        case G_T:
            U[0][0]=c_mk(1,0); U[0][1]=c_mk(0,0); U[1][0]=c_mk(0,0); U[1][1]=c_mk(s2,s2); break;
        default:
            U[0][0]=c_mk(1,0); U[0][1]=c_mk(0,0); U[1][0]=c_mk(0,0); U[1][1]=c_mk(1,0); break;
    }
}

/* Embed circuit unitary over compact qubit map (<= 3 qubits) */
static int circuit_unitary_small(const circ_t *c, const uint8_t map[MAX_QUBITS],
                                 uint8_t nq, c64_t Out[MAX_DIM][MAX_DIM]) {
    if (nq > DECIDE_MAXQ) return 0;
    size_t dim = (size_t)1u << nq;
    mat_eye(dim, Out);

    for (size_t gi = 0; gi < c->len; ++gi) {
        gate_t g = c->g[gi];
        c64_t G[MAX_DIM][MAX_DIM];
        memset(G, 0, sizeof(G));
        if (g.kind == G_CNOT) {
            uint8_t ctrl = map[g.q0];
            uint8_t targ = map[g.q1];
            for (size_t col = 0; col < dim; ++col) {
                size_t row = ((col >> ctrl) & 1u) ? (col ^ (1u << targ)) : col;
                G[row][col] = c_mk(1.0, 0.0);
            }
        } else {
            uint8_t q = map[g.q0];
            c64_t U2[2][2];
            single_gate_2x2(g.kind, U2);
            for (size_t col = 0; col < dim; ++col) {
                size_t b_col = (col >> q) & 1u;
                size_t row0 = col & ~((size_t)1u << q);
                size_t row1 = row0 | ((size_t)1u << q);
                G[row0][col] = U2[0][b_col];
                G[row1][col] = U2[1][b_col];
            }
        }
        /* Sequence composition: Out = G * Out */
        mat_mul(dim, G, Out, Out);
    }
    return 1;
}

/* Exact matrix-equivalence oracle (`decide` for <= 3 qubits) */
static int decide_equiv_small(kb_t *kb, const circ_t *a, const circ_t *b, double *max_err_out) {
    uint32_t mask = circ_qubit_mask(a) | circ_qubit_mask(b);
    uint8_t nq = popcount32(mask);
    if (nq > DECIDE_MAXQ) return 0;
    if (nq == 0) { *max_err_out = 0.0; return 1; }

    uint8_t map[MAX_QUBITS] = {0};
    uint8_t idx = 0;
    for (uint8_t q = 0; q < MAX_QUBITS; ++q) {
        if (mask & (1u << q)) map[q] = idx++;
    }

    c64_t Ua[MAX_DIM][MAX_DIM], Ub[MAX_DIM][MAX_DIM];
    circuit_unitary_small(a, map, nq, Ua);
    circuit_unitary_small(b, map, nq, Ub);

    kb->decide_calls++;
    size_t dim = (size_t)1u << nq;
    double max_err = 0.0;
    for (size_t r = 0; r < dim; ++r) {
        for (size_t c = 0; c < dim; ++c) {
            double err = hypot(Ua[r][c].re - Ub[r][c].re, Ua[r][c].im - Ub[r][c].im);
            if (err > max_err) max_err = err;
        }
    }
    if (max_err_out) *max_err_out = max_err;
    return max_err <= TOL;
}

static void kb_add_lemma(kb_t *kb, const circ_t *lhs, const circ_t *rhs,
                         uint8_t nq, const char *origin) {
    if (kb->count >= MAX_LEMMAS) return;
    for (size_t i = 0; i < kb->count; ++i) {
        if (circ_eq_syntax(&kb->items[i].lhs, lhs) &&
            circ_eq_syntax(&kb->items[i].rhs, rhs)) {
            return;
        }
    }
    lemma_t *lm = &kb->items[kb->count];
    lm->id = (uint32_t)(kb->count + 1);
    lm->lhs = *lhs;
    lm->rhs = *rhs;
    lm->n_qubits = nq;
    snprintf(lm->origin, sizeof(lm->origin), "%s", origin);
    kb->count++;
}

static void circ_replace_slice(circ_t *c, size_t pos, size_t old_len, const circ_t *rep) {
    circ_t out;
    out.len = 0;
    for (size_t i = 0; i < pos; ++i) out.g[out.len++] = c->g[i];
    for (size_t i = 0; i < rep->len; ++i) out.g[out.len++] = rep->g[i];
    for (size_t i = pos + old_len; i < c->len; ++i) out.g[out.len++] = c->g[i];
    *c = out;
}

/* Markov Priority 0: Ground Axiom Rules (involution & identity elimination) */
static int markov_step_axioms(kb_t *kb, circ_t *c) {
    for (size_t i = 0; i < c->len; ++i) {
        if (c->g[i].kind == G_I) {
            circ_t empty = { .len = 0 };
            circ_replace_slice(c, i, 1, &empty);
            kb->horn_steps++;
            return 1;
        }
        if (i + 1 < c->len && gate_eq(c->g[i], c->g[i + 1])) {
            gate_kind_t k = c->g[i].kind;
            if (k == G_X || k == G_Y || k == G_Z || k == G_H || k == G_CNOT) {
                circ_t empty = { .len = 0 };
                circ_replace_slice(c, i, 2, &empty);
                kb->horn_steps++;
                return 1;
            }
        }
    }
    return 0;
}

/* Markov Priority 1: Apply memoized Horn/decide lemmas */
static int markov_step_lemmas(kb_t *kb, circ_t *c) {
    for (size_t li = 0; li < kb->count; ++li) {
        const lemma_t *lm = &kb->items[li];
        if (lm->lhs.len == 0 || lm->lhs.len > c->len) continue;
        for (size_t pos = 0; pos + lm->lhs.len <= c->len; ++pos) {
            int match = 1;
            for (size_t k = 0; k < lm->lhs.len; ++k) {
                if (!gate_eq(c->g[pos + k], lm->lhs.g[k])) { match = 0; break; }
            }
            if (match && lm->rhs.len <= lm->lhs.len) {
                circ_replace_slice(c, pos, lm->lhs.len, &lm->rhs);
                kb->horn_steps++;
                return 1;
            }
        }
    }
    return 0;
}

/* Markov Priority 2: Disjoint-qubit commutation (tensor naturality) */
static int gates_disjoint(gate_t a, gate_t b) {
    uint32_t ma = (1u << a.q0) | (a.kind == G_CNOT ? (1u << a.q1) : 0u);
    uint32_t mb = (1u << b.q0) | (b.kind == G_CNOT ? (1u << b.q1) : 0u);
    return (ma & mb) == 0;
}

static void markov_normalize(kb_t *kb, circ_t *c) {
    int changed = 1;
    while (changed) {
        changed = 0;
        if (markov_step_axioms(kb, c)) { changed = 1; continue; }
        if (markov_step_lemmas(kb, c)) { changed = 1; continue; }
        /* Canonicalize disjoint adjacent gates by lowest qubit index */
        for (size_t i = 0; i + 1 < c->len; ++i) {
            if (gates_disjoint(c->g[i], c->g[i + 1]) && c->g[i].q0 > c->g[i + 1].q0) {
                gate_t tmp = c->g[i];
                c->g[i] = c->g[i + 1];
                c->g[i + 1] = tmp;
                kb->horn_steps++;
                changed = 1;
                break;
            }
        }
    }
}

/*
 * Recursive Markov-Horn Solver:
 *   Horn Clause 1: decide_equiv_small(A, B) -> A == B  (and synthesize lemma)
 *   Horn Clause 2: A == A' /\ B == B' /\ prove(A', B') -> prove(A, B)
 *   Horn Clause 3 (Recursive window chaining for 4+ qubits):
 *     Find matching prefix/suffix or <=3-qubit sub-windows (A[i..j], B[i..k])
 *     killed by `decide`, synthesize lemma, rewrite, and recurse!
 */
static int prove_equiv_recursive(kb_t *kb, circ_t a, circ_t b, int depth) {
    if (depth > 16) return 0;

    markov_normalize(kb, &a);
    markov_normalize(kb, &b);

    if (circ_eq_syntax(&a, &b)) return 1;

    double err = 0.0;
    if (decide_equiv_small(kb, &a, &b, &err)) {
        uint8_t nq = popcount32(circ_qubit_mask(&a) | circ_qubit_mask(&b));
        if (a.len >= b.len) kb_add_lemma(kb, &a, &b, nq, "decide:direct");
        else                kb_add_lemma(kb, &b, &a, nq, "decide:direct");
        return 1;
    }

    /* Strip common prefix and suffix (Horn congruence) */
    while (a.len > 0 && b.len > 0 && gate_eq(a.g[0], b.g[0])) {
        circ_t empty = { .len = 0 };
        circ_replace_slice(&a, 0, 1, &empty);
        circ_replace_slice(&b, 0, 1, &empty);
        kb->horn_steps++;
    }
    while (a.len > 0 && b.len > 0 && gate_eq(a.g[a.len - 1], b.g[b.len - 1])) {
        a.len--;
        b.len--;
        kb->horn_steps++;
    }
    if (circ_eq_syntax(&a, &b)) return 1;

    /* Recursive <= 3-qubit window extraction & lemma synthesis */
    for (size_t win = a.len; win >= 2; --win) {
        for (size_t pos = 0; pos + win <= a.len; ++pos) {
            circ_t sub_a = { .len = 0 };
            for (size_t k = 0; k < win; ++k) sub_a.g[sub_a.len++] = a.g[pos + k];
            uint32_t m_a = circ_qubit_mask(&sub_a);
            if (popcount32(m_a) > DECIDE_MAXQ) continue;

            /* Search candidate sub-window in b on the same qubit mask */
            for (size_t win_b = 1; win_b <= b.len && win_b <= win; ++win_b) {
                for (size_t pos_b = 0; pos_b + win_b <= b.len; ++pos_b) {
                    circ_t sub_b = { .len = 0 };
                    for (size_t k = 0; k < win_b; ++k) sub_b.g[sub_b.len++] = b.g[pos_b + k];
                    if ((circ_qubit_mask(&sub_b) | m_a) != m_a) continue;
                    if (circ_eq_syntax(&sub_a, &sub_b)) continue;

                    double sub_err = 0.0;
                    if (decide_equiv_small(kb, &sub_a, &sub_b, &sub_err)) {
                        uint8_t nq = popcount32(m_a);
                        kb_add_lemma(kb, &sub_a, &sub_b, nq, "horn:window_decide");
                        circ_replace_slice(&a, pos, win, &sub_b);
                        kb->horn_steps++;
                        if (prove_equiv_recursive(kb, a, b, depth + 1)) {
                            return 1;
                        }
                    }
                }
            }
        }
    }

    return 0;
}

static void seed_base_axioms(kb_t *kb) {
    /* Base Clifford & Phase Axioms */
    circ_t hxh = { .g = {{G_H,0,0},{G_X,0,0},{G_H,0,0}}, .len = 3 };
    circ_t z0  = { .g = {{G_Z,0,0}}, .len = 1 };
    kb_add_lemma(kb, &hxh, &z0, 1, "axiom:HXH=Z");

    circ_t hzh = { .g = {{G_H,0,0},{G_Z,0,0},{G_H,0,0}}, .len = 3 };
    circ_t x0  = { .g = {{G_X,0,0}}, .len = 1 };
    kb_add_lemma(kb, &hzh, &x0, 1, "axiom:HZH=X");

    circ_t ss  = { .g = {{G_S,0,0},{G_S,0,0}}, .len = 2 };
    kb_add_lemma(kb, &ss, &z0, 1, "axiom:S^2=Z");

    circ_t tt  = { .g = {{G_T,0,0},{G_T,0,0}}, .len = 2 };
    circ_t s0  = { .g = {{G_S,0,0}}, .len = 1 };
    kb_add_lemma(kb, &tt, &s0, 1, "axiom:T^2=S");
}

int main(void) {
    kb_t kb;
    memset(&kb, 0, sizeof(kb));
    seed_base_axioms(&kb);

    /* Case 1 (<= 3 qubits, killed directly by decide + lemma synthesis):
     * (H x H) CNOT(0,1) (H x H) == CNOT(1,0)
     */
    circ_t c1_a = {
        .g = {{G_H,0,0},{G_H,1,0},{G_CNOT,0,1},{G_H,0,0},{G_H,1,0}},
        .len = 5
    };
    circ_t c1_b = { .g = {{G_CNOT,1,0}}, .len = 1 };
    int ok1 = prove_equiv_recursive(&kb, c1_a, c1_b, 0);
    printf("Case 1 (2q CNOT flip via decide) : %s\n", ok1 ? "PROVED" : "FAIL");

    /* Case 2 (4 qubits - previously unsupported by 3q decide alone):
     * Uses Case 1's synthesized lemma + qubit-3 HZH=X + qubit-2 involution
     * in a single 4-qubit circuit:
     *   LHS: H(0) H(1) CNOT(0,1) H(0) H(1) ; X(2) X(2) ; H(3) Z(3) H(3)
     *   RHS: CNOT(1,0) ; X(3)
     */
    circ_t c2_a = {
        .g = {
            {G_H,0,0},{G_H,1,0},{G_CNOT,0,1},{G_H,0,0},{G_H,1,0},
            {G_X,2,0},{G_X,2,0},
            {G_H,3,0},{G_Z,3,0},{G_H,3,0}
        },
        .len = 10
    };
    circ_t c2_b = {
        .g = {{G_CNOT,1,0},{G_X,3,0}},
        .len = 2
    };
    int ok2 = prove_equiv_recursive(&kb, c2_a, c2_b, 0);
    printf("Case 2 (4q recursive Horn chain) : %s\n", ok2 ? "PROVED" : "FAIL");

    /* Case 3 (5 qubits - chained <=3q decide window + Horn congruence):
     *   LHS: CNOT(0,1) CNOT(1,2) CNOT(0,1) ; S(4) S(4) ; T(3) T(3)
     *   RHS: CNOT(0,1) CNOT(1,2) CNOT(0,1) rewritten via <=3q decide?
     *   Specifically: H(0) H(2) H(0) H(2) CNOT(2,0) -> CNOT(2,0) with H(1)Z(1)H(1)
     *   on qubits {0,1,2} plus S(3)S(3) Z(3) and H(4)H(4).
     */
    circ_t c3_a = {
        .g = {
            {G_H,0,0},{G_H,2,0},{G_CNOT,0,2},{G_H,0,0},{G_H,2,0},
            {G_S,3,0},{G_S,3,0},{G_Z,3,0},
            {G_H,4,0},{G_H,4,0}
        },
        .len = 10
    };
    circ_t c3_b = {
        .g = {{G_CNOT,2,0}},
        .len = 1
    };
    int ok3 = prove_equiv_recursive(&kb, c3_a, c3_b, 0);
    printf("Case 3 (5q window-decide + Horn) : %s\n", ok3 ? "PROVED" : "FAIL");

    printf("\nStats: lemmas=%zu (seeded=4, synthesized=%zu) | decide_calls=%zu | horn_steps=%zu\n",
           kb.count, kb.count - 4, kb.decide_calls, kb.horn_steps);
    printf("\nSynthesized / Active Lemmas:\n");
    for (size_t i = 0; i < kb.count; ++i) {
        printf("  [L%u | %uq | %-18s] ", kb.items[i].id, kb.items[i].n_qubits, kb.items[i].origin);
        circ_print(&kb.items[i].lhs);
        printf("  ==>  ");
        circ_print(&kb.items[i].rhs);
        printf("\n");
    }

    return (ok1 && ok2 && ok3) ? 0 : 1;
}
