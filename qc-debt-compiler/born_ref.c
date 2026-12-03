/* SPDX-License-Identifier: AGPL-3.0-only
 * Copyright (C) 2026 AHMADALIPARR */
#define _POSIX_C_SOURCE 200809L
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    double re;
    double im;
} c64_t;

static inline c64_t c_make(double re, double im) {
    c64_t z = {re, im};
    return z;
}

static inline c64_t c_add(c64_t a, c64_t b) {
    return c_make(a.re + b.re, a.im + b.im);
}

static inline c64_t c_mul(c64_t a, c64_t b) {
    return c_make(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re);
}

static inline c64_t c_conj(c64_t a) {
    return c_make(a.re, -a.im);
}

static inline double c_norm2(c64_t a) {
    return a.re * a.re + a.im * a.im;
}

/* Inner product via adjoint: <b|psi> = sum_i conj(b_i) * psi_i */
static c64_t inner_prod(size_t dim, const c64_t *b, const c64_t *psi) {
    c64_t acc = c_make(0.0, 0.0);
    for (size_t i = 0; i < dim; ++i) {
        acc = c_add(acc, c_mul(c_conj(b[i]), psi[i]));
    }
    return acc;
}

static double vec_norm2(size_t dim, const c64_t *v) {
    return inner_prod(dim, v, v).re;
}

/* Born probability: P(b | psi) = |<b|psi>|^2 / (<b|b> * <psi|psi>) */
static double born_prob(size_t dim, const c64_t *b, const c64_t *psi) {
    double nb = vec_norm2(dim, b);
    double np = vec_norm2(dim, psi);
    if (nb <= 0.0 || np <= 0.0) return 0.0;
    c64_t ip = inner_prod(dim, b, psi);
    return c_norm2(ip) / (nb * np);
}

/* Matrix-vector apply: out = M * v (dim x dim row-major) */
static void mat_vec(size_t dim, const c64_t *M, const c64_t *v, c64_t *out) {
    for (size_t r = 0; r < dim; ++r) {
        c64_t acc = c_make(0.0, 0.0);
        for (size_t c = 0; c < dim; ++c) {
            acc = c_add(acc, c_mul(M[r * dim + c], v[c]));
        }
        out[r] = acc;
    }
}

/* Matrix-matrix product: C = A * B (dim x dim row-major) */
static void mat_mul(size_t dim, const c64_t *A, const c64_t *B, c64_t *C) {
    for (size_t r = 0; r < dim; ++r) {
        for (size_t c = 0; c < dim; ++c) {
            c64_t acc = c_make(0.0, 0.0);
            for (size_t k = 0; k < dim; ++k) {
                acc = c_add(acc, c_mul(A[r * dim + k], B[k * dim + c]));
            }
            C[r * dim + c] = acc;
        }
    }
}

/* Lemma 1: Unitarity check max_{i,j} |(U^* U)_{ij} - delta_{ij}| */
static double check_unitary_residual(size_t dim, const c64_t *U) {
    double max_err = 0.0;
    for (size_t i = 0; i < dim; ++i) {
        for (size_t j = 0; j < dim; ++j) {
            c64_t acc = c_make(0.0, 0.0);
            for (size_t k = 0; k < dim; ++k) {
                acc = c_add(acc, c_mul(c_conj(U[k * dim + i]), U[k * dim + j]));
            }
            double target = (i == j) ? 1.0 : 0.0;
            double err = hypot(acc.re - target, acc.im);
            if (err > max_err) max_err = err;
        }
    }
    return max_err;
}

/* Lemma 2 & 3: Born bounds [0,1] and completeness sum_b P(b|psi) == 1 */
static int verify_born_lemmas(size_t dim, const c64_t *psi, const char *label, double tol) {
    double sum_p = 0.0;
    double max_cs_violation = 0.0;
    double np = vec_norm2(dim, psi);

    for (size_t b_idx = 0; b_idx < dim; ++b_idx) {
        c64_t b[8] = {0};
        b[b_idx] = c_make(1.0, 0.0);
        double p = born_prob(dim, b, psi);
        if (p < -tol || p > 1.0 + tol) {
            fprintf(stderr, "FAIL [%s]: P(%zu) = %.17g out of [0,1]\n", label, b_idx, p);
            return 1;
        }
        double ip2 = c_norm2(inner_prod(dim, b, psi));
        double cs = ip2 - np; /* since <b|b> == 1 */
        if (cs > max_cs_violation) max_cs_violation = cs;
        sum_p += p;
    }

    double sum_res = fabs(sum_p - 1.0);
    printf("%-28s | norm2=%.15f | sum_P=%.15f | |sum-1|=%.3e | CS_res=%.3e\n",
           label, np, sum_p, sum_res, max_cs_violation);
    return (sum_res <= tol && max_cs_violation <= tol) ? 0 : 1;
}

int main(void) {
    const double tol = 1e-13;
    const double inv_s2 = 1.0 / sqrt(2.0);
    int rc = 0;

    /* Hadamard H */
    const c64_t H[4] = {
        { inv_s2, 0.0 }, {  inv_s2, 0.0 },
        { inv_s2, 0.0 }, { -inv_s2, 0.0 }
    };

    /* Double Mach-Zehnder (dMZ): U_dMZ = H * P(phi2) * H * P(phi1) * H */
    const double phi1 = 0.78539816339744830962; /* pi/4 */
    const double phi2 = 1.04719755119659774615; /* pi/3 */
    const c64_t P1[4] = {
        {1.0, 0.0}, {0.0, 0.0},
        {0.0, 0.0}, {cos(phi1), sin(phi1)}
    };
    const c64_t P2[4] = {
        {1.0, 0.0}, {0.0, 0.0},
        {0.0, 0.0}, {cos(phi2), sin(phi2)}
    };

    c64_t T1[4], T2[4], T3[4], U_dmz[4];
    mat_mul(2, P1, H, T1);
    mat_mul(2, H, T1, T2);
    mat_mul(2, P2, T2, T3);
    mat_mul(2, H, T3, U_dmz);

    double u_res = check_unitary_residual(2, U_dmz);
    printf("dMZ unitary residual         | ||U^*U - I||_max = %.3e\n", u_res);
    if (u_res > tol) rc = 1;

    const c64_t ket0[2] = {{1.0, 0.0}, {0.0, 0.0}};
    c64_t psi_dmz[2];
    mat_vec(2, U_dmz, ket0, psi_dmz);
    rc |= verify_born_lemmas(2, psi_dmz, "dMZ(|0>)", tol);

    /* Ramanujan nested-radical / Rogers-Ramanujan algebraic amplitude state:
     * a = sqrt((5 + sqrt(5))/2) - (1 + sqrt(5))/2  (R(1) continued fraction value)
     * b = sqrt(1 - a^2)
     */
    const double s5 = sqrt(5.0);
    const double rr1 = sqrt((5.0 + s5) * 0.5) - (1.0 + s5) * 0.5;
    const double rr_comp = sqrt(1.0 - rr1 * rr1);
    const c64_t psi_ram[2] = {
        {rr1, 0.0},
        {0.0, rr_comp}
    };
    rc |= verify_born_lemmas(2, psi_ram, "Ramanujan_RR(1)", tol);

    /* Combined dMZ * Ramanujan state */
    c64_t psi_dmz_ram[2];
    mat_vec(2, U_dmz, psi_ram, psi_dmz_ram);
    rc |= verify_born_lemmas(2, psi_dmz_ram, "dMZ(Ramanujan_RR(1))", tol);

    /* 2-qubit Bell state (|00> + |11>)/sqrt(2) */
    const c64_t bell[4] = {
        {inv_s2, 0.0}, {0.0, 0.0}, {0.0, 0.0}, {inv_s2, 0.0}
    };
    rc |= verify_born_lemmas(4, bell, "Bell(|Phi+>)", tol);

    return rc;
}
