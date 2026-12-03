#include <stdio.h>
#include <stdlib.h>
#include <math.h>

/* Zero-dependency C11 Quantum MATMUL & Hadamard Verifier (Chapter 5, Def 5.1 & Lemma 5.2) */

static int popcount_u32(unsigned int x) {
    int c = 0;
    while (x) {
        c += (int)(x & 1u);
        x >>= 1;
    }
    return c;
}

/* Definition 5.1: Recursive H_N = H_{N/2} (x) H_2 with H_1 = [1] */
static void hadamard_recursive(int n, double *out) {
    if (n == 1) {
        out[0] = 1.0;
        return;
    }
    int half = n / 2;
    double *sub = malloc((size_t)(half * half) * sizeof(double));
    if (!sub) exit(1);
    hadamard_recursive(half, sub);
    double inv_sqrt2 = 1.0 / sqrt(2.0);
    for (int r = 0; r < half; r++) {
        for (int c = 0; c < half; c++) {
            double v = inv_sqrt2 * sub[r * half + c];
            out[r * n + c] = v;
            out[r * n + (c + half)] = v;
            out[(r + half) * n + c] = v;
            out[(r + half) * n + (c + half)] = -v;
        }
    }
    free(sub);
}

/* Lemma 5.2: H_N[r,c] = (1 / sqrt(N)) * (-1)^(r . c) */
static void hadamard_lemma(int n, double *out) {
    double inv_sqrt_n = 1.0 / sqrt((double)n);
    for (int r = 0; r < n; r++) {
        for (int c = 0; c < n; c++) {
            int dot = popcount_u32((unsigned int)r & (unsigned int)c) & 1;
            out[r * n + c] = (dot ? -1.0 : 1.0) * inv_sqrt_n;
        }
    }
}

/* Quantum MATMUL: C = U * V for N x N matrices */
static void qmatmul(int n, const double *u, const double *v, double *out) {
    for (int r = 0; r < n; r++) {
        for (int c = 0; c < n; c++) {
            double acc = 0.0;
            for (int k = 0; k < n; k++) {
                acc += u[r * n + k] * v[k * n + c];
            }
            out[r * n + c] = acc;
        }
    }
}

/* Quantum MATVEC: out = U * psi */
static void qmatvec(int n, const double *u, const double *psi, double *out) {
    for (int r = 0; r < n; r++) {
        double acc = 0.0;
        for (int c = 0; c < n; c++) {
            acc += u[r * n + c] * psi[c];
        }
        out[r] = acc;
    }
}

int main(void) {
    const int sizes[] = {2, 4, 8};
    int all_ok = 1;

    for (int si = 0; si < 3; si++) {
        int n = sizes[si];
        double *h_rec = malloc((size_t)(n * n) * sizeof(double));
        double *h_lem = malloc((size_t)(n * n) * sizeof(double));
        double *prod  = malloc((size_t)(n * n) * sizeof(double));
        if (!h_rec || !h_lem || !prod) return 1;

        hadamard_recursive(n, h_rec);
        hadamard_lemma(n, h_lem);
        qmatmul(n, h_rec, h_rec, prod);

        double max_def_lem_err = 0.0;
        double max_unitary_err = 0.0;
        for (int r = 0; r < n; r++) {
            for (int c = 0; c < n; c++) {
                double e1 = fabs(h_rec[r * n + c] - h_lem[r * n + c]);
                if (e1 > max_def_lem_err) max_def_lem_err = e1;
                double target = (r == c) ? 1.0 : 0.0;
                double e2 = fabs(prod[r * n + c] - target);
                if (e2 > max_unitary_err) max_unitary_err = e2;
            }
        }
        printf("H_%d: max|Def5.1 - Lemma5.2| = %.2e, max|H_%d * H_%d - I_%d| = %.2e\n",
               n, max_def_lem_err, n, n, n, max_unitary_err);
        if (max_def_lem_err > 1e-12 || max_unitary_err > 1e-12) all_ok = 0;

        free(h_rec);
        free(h_lem);
        free(prod);
    }

    /* Quantum circuit via MATMUL: Bell = CNOT * (H_2 (x) I_2) * e_00 */
    double h2[4];
    hadamard_recursive(2, h2);
    double h2_kron_i2[16] = {0};
    for (int r = 0; r < 2; r++) {
        for (int c = 0; c < 2; c++) {
            h2_kron_i2[(2 * r + 0) * 4 + (2 * c + 0)] = h2[r * 2 + c];
            h2_kron_i2[(2 * r + 1) * 4 + (2 * c + 1)] = h2[r * 2 + c];
        }
    }
    double cnot[16] = {
        1, 0, 0, 0,
        0, 1, 0, 0,
        0, 0, 0, 1,
        0, 0, 1, 0
    };
    double bell_op[16];
    qmatmul(4, cnot, h2_kron_i2, bell_op);
    double e00[4] = {1.0, 0.0, 0.0, 0.0};
    double bell[4];
    qmatvec(4, bell_op, e00, bell);

    double inv_s2 = 1.0 / sqrt(2.0);
    double bell_err = fmax(fmax(fabs(bell[0] - inv_s2), fabs(bell[1])),
                           fmax(fabs(bell[2]), fabs(bell[3] - inv_s2)));
    printf("CNOT*(H_2 (x) I_2)*e_00 = (%.6f, %.6f, %.6f, %.6f) (residual=%.2e)\n",
           bell[0], bell[1], bell[2], bell[3], bell_err);
    if (bell_err > 1e-12) all_ok = 0;

    return all_ok ? 0 : 1;
}
