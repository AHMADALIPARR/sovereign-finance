/* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <math.h>

/* ============================================================================
 * BLACK-LINALG INDEPENDENT MATHEMATICAL REFERENCE
 * Independent verification of native/black_linalg.c (Ahmad's code) against
 * separately implemented references. This file does NOT modify
 * black_linalg.c: it includes it (renaming its main) only to reach the
 * static functions under test. Every reference below is an independent
 * algorithm:
 *   - F_p arithmetic: unsigned __int128 modular arithmetic + extended
 *     Euclidean inverse (NOT Fermat / NOT the double-and-add of the
 *     implementation under test).
 *   - Linear solves: dense Gaussian elimination (F_p exact, FP64 with
 *     partial pivoting), independent of Wiedemann / CG.
 *   - Operator applies: dense matrices assembled explicitly from the
 *     same defining data, independent of the matrix-free applies.
 * Each CHECK enforces one contract of spec/black-linalg.fsl (named
 * FSL-*). Exit 0 only if every check passes; any failure exits 1.
 * Zero-dependency C11 (-std=c11 -O3 -Wall -Wextra -Werror).
 * ============================================================================ */

#define main black_linalg_disabled_main
#include "black_linalg.c"
#undef main

static int g_checks = 0;
static int g_passed = 0;

#define CHECK(name, cond) do { \
    g_checks++; \
    if (cond) { g_passed++; printf("CHECK %s: PASS\n", name); } \
    else { printf("CHECK %s: FAIL\n", name); } \
} while (0)

/* ---------- Independent F_p reference (unsigned __int128 + Euclid) ---------- */

static uint64_t ref_mod_add(uint64_t a, uint64_t b, uint64_t p) {
    return (uint64_t)(((unsigned __int128)(a % p) + (b % p)) % p);
}

static uint64_t ref_mod_sub(uint64_t a, uint64_t b, uint64_t p) {
    uint64_t x = a % p, y = b % p;
    return (x >= y) ? (x - y) : (p - (y - x));
}

static uint64_t ref_mod_mul(uint64_t a, uint64_t b, uint64_t p) {
    return (uint64_t)(((unsigned __int128)(a % p) * (b % p)) % p);
}

static uint64_t ref_mod_pow(uint64_t base, uint64_t exp, uint64_t p) {
    uint64_t res = 1 % p;
    base %= p;
    while (exp > 0) {
        if (exp & 1u) res = ref_mod_mul(res, base, p);
        base = ref_mod_mul(base, base, p);
        exp >>= 1;
    }
    return res;
}

static uint64_t ref_mod_inv(uint64_t a, uint64_t p) {
    __int128 t = 0, newt = 1;
    uint64_t r = p, newr = a % p;
    if (newr == 0) return 0;
    while (newr != 0) {
        uint64_t q = r / newr;
        uint64_t tmp = newr; newr = r - q * newr; r = tmp;
        __int128 ttmp = newt; newt = t - (__int128)q * newt; t = ttmp;
    }
    if (r != 1) return 0;
    if (t < 0) t += p;
    return (uint64_t)t;
}

/* Deterministic LCG for test data (fixed seed, no randomness). */
static uint64_t g_rng = 0x123456789abcdefULL;
static uint64_t next_rand(void) {
    g_rng = g_rng * 6364136223846793005ULL + 1442695040888963407ULL;
    return g_rng >> 11;
}

/* ---------- Independent dense solvers ---------- */

/* Exact Gauss-Jordan over F_p with Euclid pivots. Returns 1 if the
   system has a unique solution (x filled), 0 if singular. */
static int ge_solve_fp(size_t n, const uint64_t *A_in, const uint64_t *b_in,
                       uint64_t p, uint64_t *x) {
    uint64_t *A = malloc(n * n * sizeof(uint64_t));
    uint64_t *b = malloc(n * sizeof(uint64_t));
    if (!A || !b) exit(1);
    memcpy(A, A_in, n * n * sizeof(uint64_t));
    memcpy(b, b_in, n * sizeof(uint64_t));
    for (size_t col = 0; col < n; col++) {
        size_t piv = col;
        while (piv < n && A[piv * n + col] % p == 0) piv++;
        if (piv == n) { free(A); free(b); return 0; }
        if (piv != col) {
            for (size_t k = 0; k < n; k++) {
                uint64_t t = A[col * n + k]; A[col * n + k] = A[piv * n + k]; A[piv * n + k] = t;
            }
            uint64_t t = b[col]; b[col] = b[piv]; b[piv] = t;
        }
        uint64_t inv = ref_mod_inv(A[col * n + col], p);
        for (size_t k = 0; k < n; k++) A[col * n + k] = ref_mod_mul(A[col * n + k], inv, p);
        b[col] = ref_mod_mul(b[col], inv, p);
        for (size_t r = 0; r < n; r++) {
            if (r == col) continue;
            uint64_t f = A[r * n + col] % p;
            if (f == 0) continue;
            for (size_t k = 0; k < n; k++) {
                A[r * n + k] = ref_mod_sub(A[r * n + k], ref_mod_mul(f, A[col * n + k], p), p);
            }
            b[r] = ref_mod_sub(b[r], ref_mod_mul(f, b[col], p), p);
        }
    }
    memcpy(x, b, n * sizeof(uint64_t));
    free(A); free(b);
    return 1;
}

/* Dense Gauss-Jordan FP64 with partial pivoting. Returns 1 on success. */
static int ge_solve_f64(size_t n, const double *A_in, const double *b_in, double *x) {
    double *A = malloc(n * n * sizeof(double));
    double *b = malloc(n * sizeof(double));
    if (!A || !b) exit(1);
    memcpy(A, A_in, n * n * sizeof(double));
    memcpy(b, b_in, n * sizeof(double));
    for (size_t col = 0; col < n; col++) {
        size_t piv = col;
        double best = fabs(A[col * n + col]);
        for (size_t r = col + 1; r < n; r++) {
            if (fabs(A[r * n + col]) > best) { best = fabs(A[r * n + col]); piv = r; }
        }
        if (best < 1e-300) { free(A); free(b); return 0; }
        if (piv != col) {
            for (size_t k = 0; k < n; k++) {
                double t = A[col * n + k]; A[col * n + k] = A[piv * n + k]; A[piv * n + k] = t;
            }
            double t = b[col]; b[col] = b[piv]; b[piv] = t;
        }
        double d = A[col * n + col];
        for (size_t k = 0; k < n; k++) A[col * n + k] /= d;
        b[col] /= d;
        for (size_t r = 0; r < n; r++) {
            if (r == col) continue;
            double f = A[r * n + col];
            if (f == 0.0) continue;
            for (size_t k = 0; k < n; k++) A[r * n + k] -= f * A[col * n + k];
            b[r] -= f * b[col];
        }
    }
    memcpy(x, b, n * sizeof(double));
    free(A); free(b);
    return 1;
}

static void dense_apply_fp(size_t n, const uint64_t *A, uint64_t p,
                           const uint64_t *x, uint64_t *y) {
    for (size_t r = 0; r < n; r++) {
        uint64_t acc = 0;
        for (size_t c = 0; c < n; c++) {
            acc = ref_mod_add(acc, ref_mod_mul(A[r * n + c], x[c], p), p);
        }
        y[r] = acc;
    }
}

static void dense_apply_f64(size_t n, const double *A, const double *x, double *y) {
    for (size_t r = 0; r < n; r++) {
        double acc = 0.0;
        for (size_t c = 0; c < n; c++) acc += A[r * n + c] * x[c];
        y[r] = acc;
    }
}

/* The section-C CSR system from black_linalg.c, rebuilt independently. */
static void build_section_c_fp(size_t n, uint64_t p, size_t *row_ptr, size_t *col_idx,
                               uint64_t *vals, uint64_t *b, size_t *nnz_out) {
    size_t nnz = 0;
    for (size_t r = 0; r < n; r++) {
        row_ptr[r] = nnz;
        col_idx[nnz] = r;
        vals[nnz++] = 3ULL + (uint64_t)(r % 5);
        if (r + 1 < n) {
            col_idx[nnz] = r + 1;
            vals[nnz++] = 1ULL;
        }
        b[r] = (uint64_t)((7 * r + 5) % p);
    }
    row_ptr[n] = nnz;
    *nnz_out = nnz;
}

static void csr_to_dense_fp(size_t n, const size_t *row_ptr, const size_t *col_idx,
                            const uint64_t *vals, uint64_t *A) {
    memset(A, 0, n * n * sizeof(uint64_t));
    for (size_t r = 0; r < n; r++) {
        for (size_t k = row_ptr[r]; k < row_ptr[r + 1]; k++) {
            A[r * n + col_idx[k]] = vals[k];
        }
    }
}

static void csr_to_dense_f64(size_t n, const size_t *row_ptr, const size_t *col_idx,
                             const double *vals, double *A) {
    memset(A, 0, n * n * sizeof(double));
    for (size_t r = 0; r < n; r++) {
        for (size_t k = row_ptr[r]; k < row_ptr[r + 1]; k++) {
            A[r * n + col_idx[k]] = vals[k];
        }
    }
}

static int vec_eq_fp(size_t n, const uint64_t *a, const uint64_t *b, uint64_t p) {
    for (size_t i = 0; i < n; i++) {
        if ((a[i] % p) != (b[i] % p)) return 0;
    }
    return 1;
}

static double vec_rel_diff_f64(size_t n, const double *a, const double *b) {
    double num = 0.0, den = 0.0;
    for (size_t i = 0; i < n; i++) {
        double d = a[i] - b[i];
        num += d * d;
        den += b[i] * b[i];
    }
    return sqrt(num) / (sqrt(den) + 1e-300);
}

/* ---------- FSL contract checks ---------- */

static void check_fp_arithmetic(void) {
    const uint64_t small_primes[] = {7, 13, 101};
    int ok = 1;
    for (size_t pi = 0; pi < 3 && ok; pi++) {
        uint64_t p = small_primes[pi];
        for (uint64_t a = 0; a < p && ok; a++) {
            for (uint64_t b = 0; b < p && ok; b++) {
                if (fp_add(a, b, p) != ref_mod_add(a, b, p)) ok = 0;
                if (fp_sub(a, b, p) != ref_mod_sub(a, b, p)) ok = 0;
                if (fp_mul(a, b, p) != ref_mod_mul(a, b, p)) ok = 0;
            }
            if (fp_pow(a, 5, p) != ref_mod_pow(a, 5, p)) ok = 0;
            if (fp_pow(a, 0, p) != 1 % p) ok = 0;
            if (a != 0) {
                uint64_t inv = fp_inv(a, p);
                if (inv != ref_mod_inv(a, p)) ok = 0;
                if (ref_mod_mul(a, inv, p) != 1) ok = 0;
            }
        }
    }
    CHECK("FSL-fp-arith-exhaustive-small-p", ok);

    /* Large-prime edge cases, incl. values near p and near 2^62. */
    const uint64_t big_primes[] = {1000000007ULL, 2305843009213693951ULL};
    ok = 1;
    for (size_t pi = 0; pi < 2 && ok; pi++) {
        uint64_t p = big_primes[pi];
        uint64_t edge[] = {0, 1, 2, p - 1, p - 2, p / 2, p / 3 + 1};
        for (size_t i = 0; i < 7 && ok; i++) {
            for (size_t j = 0; j < 7 && ok; j++) {
                uint64_t a = edge[i], b = edge[j];
                if (fp_add(a, b, p) != ref_mod_add(a, b, p)) ok = 0;
                if (fp_sub(a, b, p) != ref_mod_sub(a, b, p)) ok = 0;
                if (fp_mul(a, b, p) != ref_mod_mul(a, b, p)) ok = 0;
            }
            uint64_t a = edge[i];
            if (a != 0 && fp_inv(a, p) != ref_mod_inv(a, p)) ok = 0;
            if (fp_pow(a, p - 1, p) != ((a == 0) ? 0 : 1)) ok = 0;
        }
        for (int t = 0; t < 200 && ok; t++) {
            uint64_t a = next_rand() % p, b = next_rand() % p;
            if (fp_mul(a, b, p) != ref_mod_mul(a, b, p)) ok = 0;
            if (fp_add(a, b, p) != ref_mod_add(a, b, p)) ok = 0;
            if (a != 0 && fp_inv(a, p) != ref_mod_inv(a, p)) ok = 0;
        }
    }
    CHECK("FSL-fp-arith-large-p-edges", ok);
}

static void check_wiedemann_vs_dense(void) {
    const uint64_t p = 1000000007ULL;
    const size_t dims[] = {1, 2, 17, 64, 100};
    int ok_all = 1;
    for (size_t di = 0; di < 5; di++) {
        size_t n = dims[di];
        size_t *row_ptr = malloc((n + 1) * sizeof(size_t));
        size_t *col_idx = malloc((2 * n) * sizeof(size_t));
        uint64_t *vals = malloc((2 * n) * sizeof(uint64_t));
        uint64_t *b = malloc(n * sizeof(uint64_t));
        uint64_t *x_w = malloc(n * sizeof(uint64_t));
        uint64_t *x_g = malloc(n * sizeof(uint64_t));
        uint64_t *A = malloc(n * n * sizeof(uint64_t));
        uint64_t *Ax = malloc(n * sizeof(uint64_t));
        if (!row_ptr || !col_idx || !vals || !b || !x_w || !x_g || !A || !Ax) exit(1);
        size_t nnz = 0;
        build_section_c_fp(n, p, row_ptr, col_idx, vals, b, &nnz);
        /* FSL-csr-wellformed on the constructed system. */
        int wf = (row_ptr[0] == 0 && row_ptr[n] == nnz);
        for (size_t r = 0; r < n && wf; r++) {
            if (row_ptr[r] > row_ptr[r + 1]) wf = 0;
        }
        for (size_t k = 0; k < nnz && wf; k++) {
            if (col_idx[k] >= n || vals[k] >= p) wf = 0;
        }
        csr_to_dense_fp(n, row_ptr, col_idx, vals, A);
        CsrMatFp csr = { .rows = n, .cols = n, .nnz = nnz,
                         .row_ptr = row_ptr, .col_idx = col_idx, .vals = vals };
        LinOpFp op = { .rows = n, .cols = n, .p = p, .ctx = &csr, .apply = csr_apply_fp };
        size_t deg = 0;
        int exact_ok = wiedemann_solve_fp(&op, b, x_w, &deg);
        int ge_ok = ge_solve_fp(n, A, b, p, x_g);
        dense_apply_fp(n, A, p, x_w, Ax);
        int exact = exact_ok && vec_eq_fp(n, Ax, b, p);
        int agrees = ge_ok && vec_eq_fp(n, x_w, x_g, p);
        int deg_ok = (deg <= n);
        if (!wf || !exact || !agrees || !deg_ok) ok_all = 0;
        free(row_ptr); free(col_idx); free(vals); free(b);
        free(x_w); free(x_g); free(A); free(Ax);
    }
    CHECK("FSL-wiedemann-exact-and-dense-agree", ok_all);
}

static void check_wiedemann_dense_random(void) {
    const uint64_t p = 1000000007ULL;
    size_t n = 12;
    uint64_t *A = malloc(n * n * sizeof(uint64_t));
    uint64_t *b = malloc(n * sizeof(uint64_t));
    uint64_t *x_w = malloc(n * sizeof(uint64_t));
    uint64_t *x_g = malloc(n * sizeof(uint64_t));
    uint64_t *Ax = malloc(n * sizeof(uint64_t));
    if (!A || !b || !x_w || !x_g || !Ax) exit(1);
    /* Upper-triangular with nonzero diagonal: nonsingular by construction. */
    for (size_t r = 0; r < n; r++) {
        for (size_t c = 0; c < n; c++) {
            A[r * n + c] = (c < r) ? 0 : (1 + next_rand() % (p - 1));
        }
        b[r] = 1 + next_rand() % (p - 1);
    }
    /* Convert the dense matrix to CSR for the LinOpFp wrapper. */
    size_t *row_ptr = malloc((n + 1) * sizeof(size_t));
    size_t *col_idx = malloc(n * n * sizeof(size_t));
    uint64_t *vals = malloc(n * n * sizeof(uint64_t));
    if (!row_ptr || !col_idx || !vals) exit(1);
    size_t nnz = 0;
    for (size_t r = 0; r < n; r++) {
        row_ptr[r] = nnz;
        for (size_t c = 0; c < n; c++) {
            if (A[r * n + c] != 0) {
                col_idx[nnz] = c;
                vals[nnz++] = A[r * n + c];
            }
        }
    }
    row_ptr[n] = nnz;
    CsrMatFp csr = { .rows = n, .cols = n, .nnz = nnz,
                     .row_ptr = row_ptr, .col_idx = col_idx, .vals = vals };
    LinOpFp op = { .rows = n, .cols = n, .p = p, .ctx = &csr, .apply = csr_apply_fp };
    size_t deg = 0;
    int exact_ok = wiedemann_solve_fp(&op, b, x_w, &deg);
    int ge_ok = ge_solve_fp(n, A, b, p, x_g);
    dense_apply_fp(n, A, p, x_w, Ax);
    int ok = exact_ok && ge_ok && vec_eq_fp(n, Ax, b, p) &&
             vec_eq_fp(n, x_w, x_g, p) && deg <= n;
    CHECK("FSL-wiedemann-random-triangular", ok);

    /* Singular system: zero matrix must NOT verify. */
    memset(A, 0, n * n * sizeof(uint64_t));
    for (size_t r = 0; r < n; r++) b[r] = 1 + r;
    /* Rebuild CSR for the zero matrix. */
    nnz = 0;
    for (size_t r = 0; r < n; r++) row_ptr[r] = 0;
    row_ptr[n] = 0;
    csr.nnz = 0;
    int singular_ok = wiedemann_solve_fp(&op, b, x_w, &deg);
    int ge_singular = ge_solve_fp(n, A, b, p, x_g);
    CHECK("FSL-wiedemann-singular-rejects", singular_ok == 0 && ge_singular == 0);
    free(A); free(b); free(x_w); free(x_g); free(Ax);
    free(row_ptr); free(col_idx); free(vals);
}

static void check_cg_vs_dense(void) {
    const size_t dims[] = {1, 2, 17, 64, 100};
    int ok_all = 1;
    for (size_t di = 0; di < 5; di++) {
        size_t n = dims[di];
        SymTridiagF64 tctx = { .n = n, .diag = 4.0, .off = -1.0 };
        LinOpF64 op = { .rows = n, .cols = n, .ctx = &tctx, .apply = sym_tridiag_apply_f64 };
        double *A = malloc(n * n * sizeof(double));
        double *b = malloc(n * sizeof(double));
        double *x_cg = malloc(n * sizeof(double));
        double *x_ge = malloc(n * sizeof(double));
        double *Ax = malloc(n * sizeof(double));
        if (!A || !b || !x_cg || !x_ge || !Ax) exit(1);
        memset(A, 0, n * n * sizeof(double));
        for (size_t r = 0; r < n; r++) {
            A[r * n + r] = 4.0;
            if (r > 0) A[r * n + (r - 1)] = -1.0;
            if (r + 1 < n) A[r * n + (r + 1)] = -1.0;
            b[r] = 1.0 + 0.1 * (double)(r % 7);
        }
        size_t iters = 0;
        double res = krylov_cg_solve_f64(&op, b, x_cg, 2 * n, 1e-13, &iters);
        int ge_ok = ge_solve_f64(n, A, b, x_ge);
        dense_apply_f64(n, A, x_cg, Ax);
        double num = 0.0, den = 0.0;
        for (size_t i = 0; i < n; i++) {
            double d = Ax[i] - b[i];
            num += d * d; den += b[i] * b[i];
        }
        double ind_res = sqrt(num) / sqrt(den);
        double rel = vec_rel_diff_f64(n, x_cg, x_ge);
        if (!ge_ok || res > 1e-12 || ind_res > 1e-12 || rel > 1e-9) ok_all = 0;
        free(A); free(b); free(x_cg); free(x_ge); free(Ax);
    }
    CHECK("FSL-cg-residual-and-dense-agree", ok_all);

    /* CSR FP64 n=37 system from black_linalg.c section D, vs dense GE. */
    {
        size_t n = 37;
        size_t *row_ptr = malloc((n + 1) * sizeof(size_t));
        size_t *col_idx = malloc((3 * n) * sizeof(size_t));
        double *vals = malloc((3 * n) * sizeof(double));
        double *b = malloc(n * sizeof(double));
        double *x_cg = malloc(n * sizeof(double));
        double *x_ge = malloc(n * sizeof(double));
        double *A = malloc(n * n * sizeof(double));
        if (!row_ptr || !col_idx || !vals || !b || !x_cg || !x_ge || !A) exit(1);
        size_t nnz = 0;
        for (size_t r = 0; r < n; r++) {
            row_ptr[r] = nnz;
            if (r > 0) { col_idx[nnz] = r - 1; vals[nnz++] = -1.0; }
            col_idx[nnz] = r; vals[nnz++] = 4.0;
            if (r + 1 < n) { col_idx[nnz] = r + 1; vals[nnz++] = -1.0; }
            b[r] = 1.0 + 0.25 * (double)(r % 5);
        }
        row_ptr[n] = nnz;
        csr_to_dense_f64(n, row_ptr, col_idx, vals, A);
        CsrMatF64 csr = { .rows = n, .cols = n, .nnz = nnz,
                          .row_ptr = row_ptr, .col_idx = col_idx, .vals = vals };
        LinOpF64 op = { .rows = n, .cols = n, .ctx = &csr, .apply = csr_apply_f64 };
        size_t iters = 0;
        double res = krylov_cg_solve_f64(&op, b, x_cg, 2 * n, 1e-13, &iters);
        int ge_ok = ge_solve_f64(n, A, b, x_ge);
        double rel = vec_rel_diff_f64(n, x_cg, x_ge);
        CHECK("FSL-cg-csr37-vs-dense", ge_ok && res <= 1e-12 && rel < 1e-9);
        free(row_ptr); free(col_idx); free(vals); free(b);
        free(x_cg); free(x_ge); free(A);
    }
}

static void check_operator_applies(void) {
    /* FSL-csr-apply: CSR vs dense, FP64 and F_p. */
    {
        size_t n = 9;
        size_t row_ptr[10];
        size_t col_idx[25];
        double vals[25];
        double x[9], y_csr[9], y_dense[9], A[81];
        size_t nnz = 0;
        for (size_t r = 0; r < n; r++) {
            row_ptr[r] = nnz;
            col_idx[nnz] = r; vals[nnz++] = 2.0 + (double)(r % 3);
            if (r + 1 < n) { col_idx[nnz] = r + 1; vals[nnz++] = -0.5; }
            if (r > 0) { col_idx[nnz] = r - 1; vals[nnz++] = 0.25; }
            x[r] = 1.0 + 0.3 * (double)(r % 4);
        }
        row_ptr[n] = nnz;
        CsrMatF64 csr = { .rows = n, .cols = n, .nnz = nnz,
                          .row_ptr = row_ptr, .col_idx = col_idx, .vals = vals };
        csr_apply_f64(&csr, x, y_csr);
        csr_to_dense_f64(n, row_ptr, col_idx, vals, A);
        dense_apply_f64(n, A, x, y_dense);
        CHECK("FSL-csr-apply-f64-vs-dense", vec_rel_diff_f64(n, y_csr, y_dense) < 1e-12);
    }
    {
        const uint64_t p = 1000000007ULL;
        size_t n = 9;
        size_t row_ptr[10];
        size_t col_idx[25];
        uint64_t vals[25];
        uint64_t x[9], y_csr[9], y_dense[9], A[81];
        size_t nnz = 0;
        for (size_t r = 0; r < n; r++) {
            row_ptr[r] = nnz;
            col_idx[nnz] = r; vals[nnz++] = 2ULL + (uint64_t)(r % 3);
            if (r + 1 < n) { col_idx[nnz] = r + 1; vals[nnz++] = 1ULL; }
            x[r] = (uint64_t)(3 * r + 1);
        }
        row_ptr[n] = nnz;
        CsrMatFp csr = { .rows = n, .cols = n, .nnz = nnz,
                         .row_ptr = row_ptr, .col_idx = col_idx, .vals = vals };
        csr_apply_fp(&csr, p, x, y_csr);
        csr_to_dense_fp(n, row_ptr, col_idx, vals, A);
        dense_apply_fp(n, A, p, x, y_dense);
        CHECK("FSL-csr-apply-fp-vs-dense", vec_eq_fp(n, y_csr, y_dense, p));
    }

    /* FSL-tridiag-apply + FSL-linop-linear on the matrix-free operator. */
    {
        size_t n = 23;
        SymTridiagF64 tctx = { .n = n, .diag = 4.0, .off = -1.0 };
        double x[23], y_op[23], y_dense[23], A[529];
        double xp[23], yp1[23], yp2[23], yq[23];
        for (size_t i = 0; i < n; i++) x[i] = sin((double)(i + 1));
        sym_tridiag_apply_f64(&tctx, x, y_op);
        memset(A, 0, sizeof(A));
        for (size_t r = 0; r < n; r++) {
            A[r * n + r] = 4.0;
            if (r > 0) A[r * n + (r - 1)] = -1.0;
            if (r + 1 < n) A[r * n + (r + 1)] = -1.0;
        }
        dense_apply_f64(n, A, x, y_dense);
        int apply_ok = vec_rel_diff_f64(n, y_op, y_dense) < 1e-12;
        for (size_t i = 0; i < n; i++) xp[i] = cos((double)(i + 2));
        double xs[23];
        for (size_t i = 0; i < n; i++) xs[i] = x[i] + xp[i];
        sym_tridiag_apply_f64(&tctx, xs, yp1);
        sym_tridiag_apply_f64(&tctx, x, yp2);
        sym_tridiag_apply_f64(&tctx, xp, yq);
        double lin_ok = 1;
        for (size_t i = 0; i < n; i++) {
            if (fabs(yp1[i] - (yp2[i] + yq[i])) > 1e-9) lin_ok = 0;
        }
        double x2[23];
        for (size_t i = 0; i < n; i++) x2[i] = 2.5 * x[i];
        sym_tridiag_apply_f64(&tctx, x2, yp1);
        for (size_t i = 0; i < n; i++) {
            if (fabs(yp1[i] - 2.5 * y_op[i]) > 1e-9) lin_ok = 0;
        }
        CHECK("FSL-tridiag-apply-vs-dense", apply_ok);
        CHECK("FSL-linop-linear", lin_ok);
    }

    /* FSL-hadamard-apply: FWHT vs explicit dense Hadamard, n = 8 and 16. */
    {
        int ok = 1;
        const size_t ns[] = {8, 16};
        for (size_t ni = 0; ni < 2 && ok; ni++) {
            size_t n = ns[ni];
            HadamardOpF64 hctx = { .n = n };
            double *x = malloc(n * sizeof(double));
            double *y_op = malloc(n * sizeof(double));
            double *y_dense = malloc(n * sizeof(double));
            double *A = malloc(n * n * sizeof(double));
            if (!x || !y_op || !y_dense || !A) exit(1);
            double scale = 1.0 / sqrt((double)n);
            for (size_t i = 0; i < n; i++) {
                x[i] = 1.0 + 0.25 * (double)(i % 5);
                for (size_t j = 0; j < n; j++) {
                    int parity = __builtin_popcount((unsigned)(i & j)) & 1;
                    A[i * n + j] = (parity ? -scale : scale);
                }
            }
            hadamard_apply_f64(&hctx, x, y_op);
            dense_apply_f64(n, A, x, y_dense);
            if (vec_rel_diff_f64(n, y_op, y_dense) >= 1e-12) ok = 0;
            free(x); free(y_op); free(y_dense); free(A);
        }
        CHECK("FSL-hadamard-apply-vs-dense", ok);
    }

    /* FSL-block2x2-shape + apply: block operator vs dense 128x128. */
    {
        size_t n0 = 64, n1 = 64, n = n0 + n1;
        HadamardOpF64 hctx = { .n = n0 };
        SymTridiagF64 tctx = { .n = n1, .diag = 3.0, .off = -0.5 };
        SymTridiagF64 cctx = { .n = n0, .diag = 0.25, .off = 0.0 };
        LinOpF64 op_h = { .rows = n0, .cols = n0, .ctx = &hctx, .apply = hadamard_apply_f64 };
        LinOpF64 op_t = { .rows = n1, .cols = n1, .ctx = &tctx, .apply = sym_tridiag_apply_f64 };
        LinOpF64 op_c = { .rows = n0, .cols = n1, .ctx = &cctx, .apply = sym_tridiag_apply_f64 };
        Block2x2F64 bctx = { .a00 = &op_h, .a01 = &op_c, .a10 = &op_c, .a11 = &op_t };
        LinOpF64 bop = { .rows = n, .cols = n, .ctx = &bctx, .apply = block2x2_apply_f64 };
        int shape_ok = (bctx.a00->rows == bctx.a01->rows) &&
                       (bctx.a10->rows == bctx.a11->rows) &&
                       (bctx.a00->cols == bctx.a10->cols) &&
                       (bctx.a01->cols == bctx.a11->cols) &&
                       (bop.rows == n0 + n1) && (bop.cols == n0 + n1);
        double *x = malloc(n * sizeof(double));
        double *y_op = malloc(n * sizeof(double));
        double *y_dense = malloc(n * sizeof(double));
        double *A = malloc(n * n * sizeof(double));
        if (!x || !y_op || !y_dense || !A) exit(1);
        memset(A, 0, n * n * sizeof(double));
        double hscale = 1.0 / sqrt((double)n0);
        for (size_t i = 0; i < n0; i++) {
            for (size_t j = 0; j < n0; j++) {
                int parity = __builtin_popcount((unsigned)(i & j)) & 1;
                A[i * n + j] = (parity ? -hscale : hscale);
            }
            A[i * n + (n0 + i)] = 0.25;
            A[(n0 + i) * n + i] = 0.25;
        }
        for (size_t i = 0; i < n1; i++) {
            A[(n0 + i) * n + (n0 + i)] = 3.0;
            if (i > 0) A[(n0 + i) * n + (n0 + i - 1)] = -0.5;
            if (i + 1 < n1) A[(n0 + i) * n + (n0 + i + 1)] = -0.5;
        }
        for (size_t i = 0; i < n; i++) x[i] = sin((double)(i + 1));
        block2x2_apply_f64(&bctx, x, y_op);
        dense_apply_f64(n, A, x, y_dense);
        CHECK("FSL-block2x2-shape", shape_ok);
        CHECK("FSL-block2x2-apply-vs-dense", vec_rel_diff_f64(n, y_op, y_dense) < 1e-12);
        free(x); free(y_op); free(y_dense); free(A);
    }
}

static void check_lanczos_correspondence(void) {
    size_t n = 64;
    SymTridiagF64 tctx = { .n = n, .diag = 4.0, .off = -1.0 };
    LinOpF64 op = { .rows = n, .cols = n, .ctx = &tctx, .apply = sym_tridiag_apply_f64 };
    double *b = malloc(n * sizeof(double));
    if (!b) exit(1);
    for (size_t i = 0; i < n; i++) b[i] = 1.0 + 0.1 * (double)(i % 7);
    LanczosCert lc = lanczos_f64(&op, b, 24);
    CHECK("FSL-lanczos-ortho-bound", lc.ortho_err <= 1e-11);
    CHECK("FSL-lanczos-rec-bound", lc.rec_err <= 1e-12);

    /* FSL-lanczos-qtAq: Q_m^T A Q_m = T_m, recomputed independently
       of the certificate (the cert checks ortho + recurrence only). */
    double *Aq = malloc(n * sizeof(double));
    if (!Aq) exit(1);
    double maxdiff = 0.0;
    for (size_t j = 0; j < lc.m; j++) {
        op.apply(op.ctx, &lc.Q[j * n], Aq);
        for (size_t k = 0; k < lc.m; k++) {
            double g = dot_f64(n, &lc.Q[k * n], Aq);
            double t = 0.0;
            if (j == k) t = lc.alpha[j];
            else if (k == j + 1) t = lc.beta[j];
            else if (j == k + 1) t = lc.beta[k];
            double d = fabs(g - t);
            if (d > maxdiff) maxdiff = d;
        }
    }
    printf("  lanczos qtAq max|G-T| = %.2e\n", maxdiff);
    CHECK("FSL-lanczos-qtAq", maxdiff < 1e-12);
    free(Aq);
    free(lc.Q); free(lc.alpha); free(lc.beta);
    free(b);
}

int main(void) {
    printf("BLACK-LINALG independent reference: dense direct solvers + __int128 F_p arithmetic\n");
    check_fp_arithmetic();
    check_wiedemann_vs_dense();
    check_wiedemann_dense_random();
    check_cg_vs_dense();
    check_operator_applies();
    check_lanczos_correspondence();
    printf("TESTS: %d/%d passed\n", g_passed, g_checks);
    return (g_passed == g_checks) ? 0 : 1;
}
