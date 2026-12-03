/* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 */
/* church_chapel.c -- C11 reference backend for ADR-035
 * Church-Chapel Arithmetic Correspondence.
 * Field ops use uint64_t intermediates for products, then mod p.
 * NTT sums are implemented with the ff_* helpers (p = 17).
 * SPDX-License-Identifier: AGPL-3.0-only
 */
#include "church_chapel.h"

uint32_t ff_add(uint32_t a, uint32_t b, uint32_t p)
{
    /* a, b in [0,p): a+b in [0,2p-2], fits in uint64_t trivially. */
    uint64_t s = (uint64_t)a + (uint64_t)b;
    return (uint32_t)(s % (uint64_t)p);
}

uint32_t ff_sub(uint32_t a, uint32_t b, uint32_t p)
{
    /* a, b in [0,p). */
    if (a >= b) {
        return a - b;
    }
    return (uint32_t)((uint64_t)a + (uint64_t)p - (uint64_t)b);
}

uint32_t ff_mul(uint32_t a, uint32_t b, uint32_t p)
{
    /* a, b in [0,p): product fits in uint64_t (p <= 2^32-1 in general,
     * here p is 17, 257 or 65537, so the product is far below 2^64). */
    uint64_t prod = (uint64_t)a * (uint64_t)b;
    return (uint32_t)(prod % (uint64_t)p);
}

uint32_t ff_pow(uint32_t base, uint32_t exp, uint32_t p)
{
    /* Binary square-and-multiply. Result in [0,p). */
    uint32_t result = (uint32_t)(1u % p);
    uint32_t b = (uint32_t)((uint64_t)base % (uint64_t)p);
    while (exp > 0u) {
        if ((exp & 1u) != 0u) {
            result = ff_mul(result, b, p);
        }
        exp >>= 1;
        if (exp > 0u) {
            b = ff_mul(b, b, p);
        }
    }
    return result;
}

uint32_t ff_inv(uint32_t a, uint32_t p)
{
    /* Fermat: a^(p-2) mod p. Defined for 1 <= a < p with p prime. */
    return ff_pow(a, p - 2u, p);
}

/* Naive DFT NTT over F_17, using the ff_* helpers with p = 17.
 * Forward:  out[k] = sum_{j<n} in[j] * omega^(j*k) mod 17.
 * Inverse:  out[k] = n^{-1} * sum_{j<n} in[j] * (omega^{-1})^(j*k) mod 17.
 */

static void ntt_fwd_generic(const uint32_t *in, uint32_t *out,
                            uint32_t n, uint32_t omega)
{
    uint32_t k, j;
    for (k = 0; k < n; k++) {
        uint32_t acc = 0;
        for (j = 0; j < n; j++) {
            uint32_t w = ff_pow(omega, j * k, 17u);
            acc = ff_add(acc, ff_mul(in[j], w, 17u), 17u);
        }
        out[k] = acc;
    }
}

static void ntt_inv_generic(const uint32_t *in, uint32_t *out,
                            uint32_t n, uint32_t omega_inv, uint32_t n_inv)
{
    uint32_t k, j;
    for (k = 0; k < n; k++) {
        uint32_t acc = 0;
        for (j = 0; j < n; j++) {
            uint32_t w = ff_pow(omega_inv, j * k, 17u);
            acc = ff_add(acc, ff_mul(in[j], w, 17u), 17u);
        }
        out[k] = ff_mul(acc, n_inv, 17u);
    }
}

void ntt4_fwd(const uint32_t in[4], uint32_t out[4])
{
    /* omega = 4, order 4 mod 17 (4^2=16, 4^4=1). */
    ntt_fwd_generic(in, out, 4u, 4u);
}

void ntt4_inv(const uint32_t in[4], uint32_t out[4])
{
    /* omega^{-1} = 13 (4*13=52=1 mod 17), 4^{-1} = 13 mod 17. */
    ntt_inv_generic(in, out, 4u, 13u, 13u);
}

void ntt8_fwd(const uint32_t in[8], uint32_t out[8])
{
    /* omega = 2, order 8 mod 17 (2^4=16, 2^8=1). */
    ntt_fwd_generic(in, out, 8u, 2u);
}

void ntt8_inv(const uint32_t in[8], uint32_t out[8])
{
    /* omega^{-1} = 9 (2*9=18=1 mod 17), 8^{-1} = 15 mod 17. */
    ntt_inv_generic(in, out, 8u, 9u, 15u);
}
