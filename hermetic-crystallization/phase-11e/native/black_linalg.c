/* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <math.h>
#include <float.h>

/* ============================================================================
 * BLACK-LINALG: General Matrix-Free, Sparse/Structured, Block, Krylov,
 *               Lanczos (Certified FP64), and Wiedemann (Exact F_p)
 * Zero-dependency C11 (-std=c11 -O3 -Wall -Wextra -Werror)
 * ============================================================================ */

/* ---------- 1. Exact Finite-Field Arithmetic (F_p, p prime < 2^62) ---------- */

static uint64_t fp_add(uint64_t a, uint64_t b, uint64_t p) {
    uint64_t s = a + b;
    return (s >= p || s < a) ? (s - p) : s;
}

static uint64_t fp_sub(uint64_t a, uint64_t b, uint64_t p) {
    return (a >= b) ? (a - b) : (p - (b - a));
}

static uint64_t fp_mul(uint64_t a, uint64_t b, uint64_t p) {
    uint64_t res = 0;
    a %= p;
    b %= p;
    while (b > 0) {
        if (b & 1u) res = fp_add(res, a, p);
        a = fp_add(a, a, p);
        b >>= 1;
    }
    return res;
}

static uint64_t fp_pow(uint64_t base, uint64_t exp, uint64_t p) {
    uint64_t res = 1 % p;
    base %= p;
    while (exp > 0) {
        if (exp & 1u) res = fp_mul(res, base, p);
        base = fp_mul(base, base, p);
        exp >>= 1;
    }
    return res;
}

static uint64_t fp_inv(uint64_t a, uint64_t p) {
    /* Fermat's little theorem for prime p */
    return fp_pow(a, p - 2, p);
}

/* ---------- 2. General Matrix-Free Linear Operator Abstractions ---------- */

typedef struct {
    size_t rows;
    size_t cols;
    const void *ctx;
    void (*apply)(const void *ctx, const double *x, double *y);
} LinOpF64;

typedef struct {
    size_t rows;
    size_t cols;
    uint64_t p;
    const void *ctx;
    void (*apply)(const void *ctx, uint64_t p, const uint64_t *x, uint64_t *y);
} LinOpFp;

/* ---------- 3. Sparse CSR & Structured Matrix-Free Backends ---------- */

typedef struct {
    size_t rows;
    size_t cols;
    size_t nnz;
    const size_t *row_ptr;
    const size_t *col_idx;
    const double *vals;
} CsrMatF64;

static void csr_apply_f64(const void *ctx, const double *x, double *y) {
    const CsrMatF64 *m = (const CsrMatF64 *)ctx;
    for (size_t r = 0; r < m->rows; r++) {
        double acc = 0.0;
        for (size_t k = m->row_ptr[r]; k < m->row_ptr[r + 1]; k++) {
            acc += m->vals[k] * x[m->col_idx[k]];
        }
        y[r] = acc;
    }
}

typedef struct {
    size_t rows;
    size_t cols;
    size_t nnz;
    const size_t *row_ptr;
    const size_t *col_idx;
    const uint64_t *vals;
} CsrMatFp;

static void csr_apply_fp(const void *ctx, uint64_t p, const uint64_t *x, uint64_t *y) {
    const CsrMatFp *m = (const CsrMatFp *)ctx;
    for (size_t r = 0; r < m->rows; r++) {
        uint64_t acc = 0;
        for (size_t k = m->row_ptr[r]; k < m->row_ptr[r + 1]; k++) {
            acc = fp_add(acc, fp_mul(m->vals[k], x[m->col_idx[k]], p), p);
        }
        y[r] = acc;
    }
}

/* Matrix-free 1D Symmetric Tridiagonal / Toeplitz operator of arbitrary dimension n */
typedef struct {
    size_t n;
    double diag;
    double off;
} SymTridiagF64;

static void sym_tridiag_apply_f64(const void *ctx, const double *x, double *y) {
    const SymTridiagF64 *t = (const SymTridiagF64 *)ctx;
    for (size_t i = 0; i < t->n; i++) {
        double acc = t->diag * x[i];
        if (i > 0) acc += t->off * x[i - 1];
        if (i + 1 < t->n) acc += t->off * x[i + 1];
        y[i] = acc;
    }
}

/* Matrix-free Fast Walsh-Hadamard Transform (FWHT) for arbitrary n = 2^k */
typedef struct {
    size_t n;
} HadamardOpF64;

static void hadamard_apply_f64(const void *ctx, const double *x, double *y) {
    const HadamardOpF64 *h = (const HadamardOpF64 *)ctx;
    size_t n = h->n;
    memcpy(y, x, n * sizeof(double));
    for (size_t len = 1; len < n; len <<= 1) {
        for (size_t i = 0; i < n; i += (len << 1)) {
            for (size_t j = 0; j < len; j++) {
                double u = y[i + j];
                double v = y[i + j + len];
                y[i + j] = u + v;
                y[i + j + len] = u - v;
            }
        }
    }
    double scale = 1.0 / sqrt((double)n);
    for (size_t i = 0; i < n; i++) y[i] *= scale;
}

/* ---------- 4. General Block 2x2 Matrix Operator ---------- */

typedef struct {
    const LinOpF64 *a00;
    const LinOpF64 *a01;
    const LinOpF64 *a10;
    const LinOpF64 *a11;
} Block2x2F64;

static void block2x2_apply_f64(const void *ctx, const double *x, double *y) {
    const Block2x2F64 *b = (const Block2x2F64 *)ctx;
    size_t r0 = b->a00->rows;
    size_t r1 = b->a11->rows;
    size_t c0 = b->a00->cols;
    double *tmp0 = malloc(r0 * sizeof(double));
    double *tmp1 = malloc(r1 * sizeof(double));
    if (!tmp0 || !tmp1) exit(1);

    b->a00->apply(b->a00->ctx, x, y);
    if (b->a01) {
        b->a01->apply(b->a01->ctx, x + c0, tmp0);
        for (size_t i = 0; i < r0; i++) y[i] += tmp0[i];
    }

    b->a11->apply(b->a11->ctx, x + c0, y + r0);
    if (b->a10) {
        b->a10->apply(b->a10->ctx, x, tmp1);
        for (size_t i = 0; i < r1; i++) y[r0 + i] += tmp1[i];
    }

    free(tmp0);
    free(tmp1);
}

/* ---------- 5. FP64 Vector Helpers & Certified Krylov/Lanczos ---------- */

static double dot_f64(size_t n, const double *a, const double *b) {
    double s = 0.0;
    for (size_t i = 0; i < n; i++) s += a[i] * b[i];
    return s;
}

static double norm2_f64(size_t n, const double *a) {
    return sqrt(dot_f64(n, a, a));
}

typedef struct {
    size_t n;
    size_t m;          /* Krylov steps completed */
    double *Q;         /* (m + 1) x n row-major: Q[j * n + i] */
    double *alpha;     /* length m */
    double *beta;      /* length m (beta[m-1] is final residual norm) */
    double ortho_err;  /* ||Q_m^T Q_m - I_m||_F */
    double rec_err;    /* ||A Q_m - Q_m T_m - beta_{m-1} q_m e_{m-1}^T||_F / ||Q_m||_F */
} LanczosCert;

static LanczosCert lanczos_f64(const LinOpF64 *op, const double *b, size_t max_m) {
    size_t n = op->rows;
    size_t m = (max_m < n) ? max_m : n;
    LanczosCert cert;
    cert.n = n;
    cert.m = 0;
    cert.Q = calloc((m + 1) * n, sizeof(double));
    cert.alpha = calloc(m, sizeof(double));
    cert.beta = calloc(m, sizeof(double));
    double *w = malloc(n * sizeof(double));
    if (!cert.Q || !cert.alpha || !cert.beta || !w) exit(1);

    double bnorm = norm2_f64(n, b);
    for (size_t i = 0; i < n; i++) cert.Q[i] = b[i] / bnorm;

    for (size_t j = 0; j < m; j++) {
        double *qj = &cert.Q[j * n];
        op->apply(op->ctx, qj, w);
        if (j > 0) {
            double *qprev = &cert.Q[(j - 1) * n];
            double bp = cert.beta[j - 1];
            for (size_t i = 0; i < n; i++) w[i] -= bp * qprev[i];
        }
        double a = dot_f64(n, qj, w);
        cert.alpha[j] = a;
        for (size_t i = 0; i < n; i++) w[i] -= a * qj[i];

        /* Full classical Gram-Schmidt reorthogonalization (2 passes) for FP64 stability */
        for (int pass = 0; pass < 2; pass++) {
            for (size_t k = 0; k <= j; k++) {
                double *qk = &cert.Q[k * n];
                double proj = dot_f64(n, qk, w);
                for (size_t i = 0; i < n; i++) w[i] -= proj * qk[i];
            }
        }

        double bn = norm2_f64(n, w);
        cert.beta[j] = bn;
        cert.m = j + 1;
        if (bn < 1e-14) break;
        double *qnext = &cert.Q[(j + 1) * n];
        for (size_t i = 0; i < n; i++) qnext[i] = w[i] / bn;
    }

    /* Certify orthogonality ||Q_m^T Q_m - I_m||_F */
    double o_sq = 0.0;
    for (size_t j = 0; j < cert.m; j++) {
        for (size_t k = 0; k < cert.m; k++) {
            double d = dot_f64(n, &cert.Q[j * n], &cert.Q[k * n]);
            double target = (j == k) ? 1.0 : 0.0;
            double diff = d - target;
            o_sq += diff * diff;
        }
    }
    cert.ortho_err = sqrt(o_sq);

    /* Certify Lanczos recurrence ||A Q_m - Q_m T_m - beta_{m-1} q_m e_{m-1}^T||_F */
    double r_sq = 0.0;
    for (size_t j = 0; j < cert.m; j++) {
        op->apply(op->ctx, &cert.Q[j * n], w);
        for (size_t i = 0; i < n; i++) {
            double rhs = cert.alpha[j] * cert.Q[j * n + i];
            if (j > 0) rhs += cert.beta[j - 1] * cert.Q[(j - 1) * n + i];
            if (j + 1 < cert.m) rhs += cert.beta[j] * cert.Q[(j + 1) * n + i];
            else if (cert.beta[j] >= 1e-14) rhs += cert.beta[j] * cert.Q[(j + 1) * n + i];
            double diff = w[i] - rhs;
            r_sq += diff * diff;
        }
    }
    cert.rec_err = sqrt(r_sq) / sqrt((double)cert.m);
    free(w);
    return cert;
}

/* Krylov Conjugate Gradient / Lanczos linear solver with certified FP64 residual */
static double krylov_cg_solve_f64(const LinOpF64 *op, const double *b, double *x,
                                  size_t max_iter, double tol, size_t *iters_out) {
    size_t n = op->rows;
    double *r = malloc(n * sizeof(double));
    double *p = malloc(n * sizeof(double));
    double *ap = malloc(n * sizeof(double));
    if (!r || !p || !ap) exit(1);

    memset(x, 0, n * sizeof(double));
    memcpy(r, b, n * sizeof(double));
    memcpy(p, b, n * sizeof(double));
    double rs_old = dot_f64(n, r, r);
    double bnorm = sqrt(rs_old);

    size_t k = 0;
    for (; k < max_iter; k++) {
        op->apply(op->ctx, p, ap);
        double denom = dot_f64(n, p, ap);
        if (fabs(denom) < 1e-30) break;
        double alpha = rs_old / denom;
        for (size_t i = 0; i < n; i++) {
            x[i] += alpha * p[i];
            r[i] -= alpha * ap[i];
        }
        double rs_new = dot_f64(n, r, r);
        if (sqrt(rs_new) <= tol * bnorm) { k++; break; }
        double beta = rs_new / rs_old;
        for (size_t i = 0; i < n; i++) p[i] = r[i] + beta * p[i];
        rs_old = rs_new;
    }

    /* Independent residual verification ||A x - b||_2 / ||b||_2 */
    op->apply(op->ctx, x, ap);
    double err_sq = 0.0;
    for (size_t i = 0; i < n; i++) {
        double d = ap[i] - b[i];
        err_sq += d * d;
    }
    if (iters_out) *iters_out = k;
    free(r);
    free(p);
    free(ap);
    return sqrt(err_sq) / bnorm;
}

/* ---------- 6. Exact Wiedemann Solver over F_p (Berlekamp-Massey) ---------- */

static size_t berlekamp_massey_fp(const uint64_t *s, size_t len, uint64_t p, uint64_t *C) {
    uint64_t *B = calloc(len + 1, sizeof(uint64_t));
    uint64_t *T = calloc(len + 1, sizeof(uint64_t));
    if (!B || !T) exit(1);

    memset(C, 0, (len + 1) * sizeof(uint64_t));
    C[0] = 1;
    B[0] = 1;
    size_t L = 0;
    size_t m = 1;
    uint64_t b = 1;

    for (size_t n = 0; n < len; n++) {
        uint64_t d = s[n];
        for (size_t i = 1; i <= L; i++) {
            d = fp_add(d, fp_mul(C[i], s[n - i], p), p);
        }
        if (d == 0) {
            m++;
        } else {
            memcpy(T, C, (len + 1) * sizeof(uint64_t));
            uint64_t coef = fp_mul(d, fp_inv(b, p), p);
            for (size_t i = m; i <= len; i++) {
                C[i] = fp_sub(C[i], fp_mul(coef, B[i - m], p), p);
            }
            if (2 * L <= n) {
                L = n + 1 - L;
                memcpy(B, T, (len + 1) * sizeof(uint64_t));
                b = d;
                m = 1;
            } else {
                m++;
            }
        }
    }
    free(B);
    free(T);
    return L;
}

/* Matrix-free Wiedemann solver: solves A x = b (mod p), returns 1 if verified exact */
static int wiedemann_solve_fp(const LinOpFp *op, const uint64_t *b, uint64_t *x, size_t *deg_out) {
    size_t n = op->rows;
    uint64_t p = op->p;
    size_t seq_len = 2 * n;

    uint64_t *u = malloc(n * sizeof(uint64_t));
    uint64_t *v = malloc(n * sizeof(uint64_t));
    uint64_t *v_next = malloc(n * sizeof(uint64_t));
    uint64_t *s = malloc(seq_len * sizeof(uint64_t));
    uint64_t *C = malloc((seq_len + 1) * sizeof(uint64_t));
    if (!u || !v || !v_next || !s || !C) exit(1);

    /* Deterministic projection vector u_i = (i + 1) mod p */
    for (size_t i = 0; i < n; i++) u[i] = (uint64_t)((i + 1) % p);

    memcpy(v, b, n * sizeof(uint64_t));
    for (size_t k = 0; k < seq_len; k++) {
        uint64_t dot = 0;
        for (size_t i = 0; i < n; i++) {
            dot = fp_add(dot, fp_mul(u[i], v[i], p), p);
        }
        s[k] = dot;
        op->apply(op->ctx, p, v, v_next);
        memcpy(v, v_next, n * sizeof(uint64_t));
    }

    size_t L = berlekamp_massey_fp(s, seq_len, p, C);
    if (deg_out) *deg_out = L;

    /* C[0]*A^L + C[1]*A^{L-1} + ... + C[L]*I annihilates b =>
       x = -C[L]^{-1} * (C[0]*A^{L-1} + ... + C[L-1]*I) b */
    int ok = 0;
    if (L > 0 && C[L] != 0) {
        uint64_t neg_inv_cL = fp_sub(0, fp_inv(C[L], p), p);
        memset(x, 0, n * sizeof(uint64_t));
        memcpy(v, b, n * sizeof(uint64_t));
        for (size_t j = 0; j < L; j++) {
            uint64_t coef = C[L - 1 - j];
            if (coef != 0) {
                for (size_t i = 0; i < n; i++) {
                    x[i] = fp_add(x[i], fp_mul(coef, v[i], p), p);
                }
            }
            if (j + 1 < L) {
                op->apply(op->ctx, p, v, v_next);
                memcpy(v, v_next, n * sizeof(uint64_t));
            }
        }
        for (size_t i = 0; i < n; i++) x[i] = fp_mul(x[i], neg_inv_cL, p);

        /* Independent exact verification: A x == b (mod p) */
        op->apply(op->ctx, p, x, v_next);
        ok = 1;
        for (size_t i = 0; i < n; i++) {
            if (v_next[i] != (b[i] % p)) { ok = 0; break; }
        }
    }

    free(u);
    free(v);
    free(v_next);
    free(s);
    free(C);
    return ok;
}

/* ---------- 7. Full Dimensional Verification Across Arbitrary Sizes ---------- */

int main(void) {
    const size_t dims[] = {17, 64, 128, 256};
    int all_ok = 1;

    /* A. Matrix-free Tridiagonal + Lanczos + Krylov CG across n = 17, 64, 128, 256 */
    for (size_t di = 0; di < 4; di++) {
        size_t n = dims[di];
        SymTridiagF64 tctx = { .n = n, .diag = 4.0, .off = -1.0 };
        LinOpF64 op = { .rows = n, .cols = n, .ctx = &tctx, .apply = sym_tridiag_apply_f64 };

        double *b = malloc(n * sizeof(double));
        double *x = malloc(n * sizeof(double));
        for (size_t i = 0; i < n; i++) b[i] = 1.0 + 0.1 * (double)(i % 7);

        size_t m = (n < 24) ? n : 24;
        LanczosCert lc = lanczos_f64(&op, b, m);
        size_t cg_iters = 0;
        double cg_res = krylov_cg_solve_f64(&op, b, x, 2 * n, 1e-13, &cg_iters);

        printf("DIM=%3zu | Lanczos(m=%2zu): ortho_err=%.2e rec_err=%.2e | CG(iters=%2zu): rel_res=%.2e\n",
               n, lc.m, lc.ortho_err, lc.rec_err, cg_iters, cg_res);

        if (lc.ortho_err > 1e-11 || lc.rec_err > 1e-12 || cg_res > 1e-12) all_ok = 0;
        free(lc.Q); free(lc.alpha); free(lc.beta);
        free(b); free(x);
    }

    /* B. Matrix-free Block 2x2 Operator (FWHT (x) I + Tridiag coupling) at n = 128 (64 + 64) */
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

        double *v = malloc(n * sizeof(double));
        for (size_t i = 0; i < n; i++) v[i] = sin((double)(i + 1));
        LanczosCert blc = lanczos_f64(&bop, v, 20);
        printf("BLOCK2x2(n=%zu): Lanczos(m=%zu) ortho_err=%.2e rec_err=%.2e\n",
               n, blc.m, blc.ortho_err, blc.rec_err);
        if (blc.ortho_err > 1e-11 || blc.rec_err > 1e-12) all_ok = 0;
        free(blc.Q); free(blc.alpha); free(blc.beta);
        free(v);
    }

    /* C. Exact Sparse CSR Wiedemann over F_p (p = 1000000007) at non-pow2 n = 17 and n = 64 */
    {
        const uint64_t p = 1000000007ULL;
        const size_t wdims[] = {17, 64};
        for (size_t wi = 0; wi < 2; wi++) {
            size_t n = wdims[wi];
            size_t *row_ptr = malloc((n + 1) * sizeof(size_t));
            size_t *col_idx = malloc((2 * n) * sizeof(size_t));
            uint64_t *vals  = malloc((2 * n) * sizeof(uint64_t));
            uint64_t *b     = malloc(n * sizeof(uint64_t));
            uint64_t *x     = malloc(n * sizeof(uint64_t));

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

            CsrMatFp csr = { .rows = n, .cols = n, .nnz = nnz,
                             .row_ptr = row_ptr, .col_idx = col_idx, .vals = vals };
            LinOpFp op = { .rows = n, .cols = n, .p = p, .ctx = &csr, .apply = csr_apply_fp };

            size_t deg = 0;
            int exact_ok = wiedemann_solve_fp(&op, b, x, &deg);
            printf("WIEDEMANN(F_%llu, n=%zu, nnz=%zu): minpoly_deg=%zu exact_Ax_eq_b=%s\n",
                   (unsigned long long)p, n, nnz, deg, exact_ok ? "VERIFIED_EXACT" : "FAIL");
            if (!exact_ok) all_ok = 0;

            free(row_ptr); free(col_idx); free(vals); free(b); free(x);
        }
    }

    /* D. Sparse CSR FP64 (n = 37) via Krylov CG */
    {
        size_t n = 37;
        size_t *row_ptr = malloc((n + 1) * sizeof(size_t));
        size_t *col_idx = malloc((3 * n) * sizeof(size_t));
        double *vals    = malloc((3 * n) * sizeof(double));
        double *b       = malloc(n * sizeof(double));
        double *x       = malloc(n * sizeof(double));
        size_t nnz = 0;
        for (size_t r = 0; r < n; r++) {
            row_ptr[r] = nnz;
            if (r > 0) { col_idx[nnz] = r - 1; vals[nnz++] = -1.0; }
            col_idx[nnz] = r; vals[nnz++] = 4.0;
            if (r + 1 < n) { col_idx[nnz] = r + 1; vals[nnz++] = -1.0; }
            b[r] = 1.0 + 0.25 * (double)(r % 5);
        }
        row_ptr[n] = nnz;
        CsrMatF64 csr = { .rows = n, .cols = n, .nnz = nnz, .row_ptr = row_ptr, .col_idx = col_idx, .vals = vals };
        LinOpF64 op = { .rows = n, .cols = n, .ctx = &csr, .apply = csr_apply_f64 };
        size_t iters = 0;
        double res = krylov_cg_solve_f64(&op, b, x, 2 * n, 1e-13, &iters);
        printf("CSR_FP64(n=%zu, nnz=%zu): CG(iters=%zu) rel_res=%.2e\n", n, nnz, iters, res);
        if (res > 1e-12) all_ok = 0;
        free(row_ptr); free(col_idx); free(vals); free(b); free(x);
    }

    return all_ok ? 0 : 1;
}
