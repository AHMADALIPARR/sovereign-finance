/* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 */
/* test_church_chapel.c -- fixed-vector test driver for ADR-035.
 * Prints every computed value on a labelled line, then a final
 * line "failed_checks=<N>" and exits 0 iff N == 0.
 * SPDX-License-Identifier: AGPL-3.0-only
 */
#include <stdio.h>
#include <stdint.h>
#include "church_chapel.h"

static int failed_checks = 0;

static void check_u32(const char *label, uint32_t got, uint32_t expected)
{
    if (got == expected) {
        printf("check %s: got=%u expected=%u PASS\n", label, got, expected);
    } else {
        printf("check %s: got=%u expected=%u FAIL\n", label, got, expected);
        failed_checks++;
    }
}

static void test_field_ops(uint32_t p, uint32_t inv2, uint32_t inv3,
                           uint32_t inv4, uint32_t pow2_8, uint32_t pow3_4,
                           uint32_t pow5_2, uint32_t mul77)
{
    uint32_t pm1 = p - 1u;
    char label[128];
    uint32_t a;
    uint32_t rt;

    printf("field p=%u\n", p);

    /* add: inputs include 0, 1, p-1, and interior 3, 4, 5, 7. */
    check_u32("add", ff_add(0u, 0u, p), 0u);
    check_u32("add", ff_add(1u, 1u, p), 2u);
    check_u32("add", ff_add(pm1, 1u, p), 0u);
    check_u32("add", ff_add(pm1, pm1, p), p - 2u);
    check_u32("add", ff_add(3u, 5u, p), 8u);
    check_u32("add", ff_add(4u, 7u, p), 11u);

    /* sub */
    check_u32("sub", ff_sub(0u, 0u, p), 0u);
    check_u32("sub", ff_sub(0u, 1u, p), pm1);
    check_u32("sub", ff_sub(1u, 0u, p), 1u);
    check_u32("sub", ff_sub(pm1, 0u, p), pm1);
    check_u32("sub", ff_sub(5u, 3u, p), 2u);
    check_u32("sub", ff_sub(3u, 5u, p), p - 2u);

    /* mul */
    check_u32("mul", ff_mul(0u, 5u, p), 0u);
    check_u32("mul", ff_mul(1u, 5u, p), 5u);
    check_u32("mul", ff_mul(pm1, pm1, p), 1u);
    check_u32("mul", ff_mul(3u, 5u, p), 15u);
    check_u32("mul", ff_mul(7u, 11u, p), mul77);
    check_u32("mul", ff_mul(4u, 4u, p), 16u);

    /* pow: binary square-and-multiply */
    check_u32("pow", ff_pow(2u, 0u, p), 1u);
    check_u32("pow", ff_pow(2u, 1u, p), 2u);
    check_u32("pow", ff_pow(pm1, 2u, p), 1u);
    check_u32("pow", ff_pow(2u, 8u, p), pow2_8);
    check_u32("pow", ff_pow(3u, 4u, p), pow3_4);
    check_u32("pow", ff_pow(5u, 2u, p), pow5_2);

    /* inv: Fermat a^(p-2) */
    check_u32("inv", ff_inv(1u, p), 1u);
    check_u32("inv", ff_inv(pm1, p), pm1);
    check_u32("inv", ff_inv(2u, p), inv2);
    check_u32("inv", ff_inv(3u, p), inv3);
    check_u32("inv", ff_inv(4u, p), inv4);

    /* inv roundtrip: ff_mul(ff_inv(a,p), a, p) == 1, printed as a value. */
    {
        static const uint32_t rts[] = {1u, 2u, 3u, 4u, 5u, 7u, 10u};
        size_t i;
        for (i = 0; i < sizeof(rts) / sizeof(rts[0]); i++) {
            a = rts[i];
            rt = ff_mul(ff_inv(a, p), a, p);
            printf("inv_roundtrip p=%u a=%u product=%u\n", p, a, rt);
            (void)snprintf(label, sizeof(label), "inv_roundtrip_p%u_a%u", p, a);
            check_u32(label, rt, 1u);
        }
        a = pm1;
        rt = ff_mul(ff_inv(a, p), a, p);
        printf("inv_roundtrip p=%u a=%u product=%u\n", p, a, rt);
        check_u32("inv_roundtrip_pm1", rt, 1u);
    }
}

static void test_ntt4(void)
{
    static const uint32_t v1[4] = {1u, 0u, 0u, 0u};
    static const uint32_t v2[4] = {1u, 2u, 3u, 4u};
    static const uint32_t v3[4] = {16u, 15u, 14u, 13u};
    static const uint32_t e1[4] = {1u, 1u, 1u, 1u};
    static const uint32_t e2[4] = {10u, 7u, 15u, 6u};
    static const uint32_t e3[4] = {7u, 10u, 2u, 11u};
    const uint32_t *vecs[3] = {v1, v2, v3};
    const uint32_t *exps[3] = {e1, e2, e3};
    int vi, k;
    uint32_t fwd[4], back[4];

    for (vi = 0; vi < 3; vi++) {
        ntt4_fwd(vecs[vi], fwd);
        printf("ntt4_fwd vec%d:", vi + 1);
        for (k = 0; k < 4; k++) {
            printf(" %u", fwd[k]);
        }
        printf("\n");
        for (k = 0; k < 4; k++) {
            char label[64];
            (void)snprintf(label, sizeof(label), "ntt4_fwd_vec%d_k%d", vi + 1, k);
            check_u32(label, fwd[k], exps[vi][k]);
        }
        ntt4_inv(fwd, back);
        printf("ntt4_inv_roundtrip vec%d:", vi + 1);
        for (k = 0; k < 4; k++) {
            printf(" %u", back[k]);
        }
        printf("\n");
        for (k = 0; k < 4; k++) {
            char label[64];
            (void)snprintf(label, sizeof(label), "ntt4_roundtrip_vec%d_k%d", vi + 1, k);
            check_u32(label, back[k], vecs[vi][k]);
        }
    }
}

static void test_ntt8(void)
{
    static const uint32_t v1[8] = {1u, 0u, 0u, 0u, 0u, 0u, 0u, 0u};
    static const uint32_t v2[8] = {1u, 2u, 3u, 4u, 5u, 6u, 7u, 8u};
    static const uint32_t v3[8] = {16u, 15u, 14u, 13u, 12u, 11u, 10u, 9u};
    static const uint32_t e1[8] = {1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u};
    const uint32_t *vecs[3] = {v1, v2, v3};
    /* out[0] is the plain sum of the inputs mod 17. */
    static const uint32_t sum0[3] = {1u, 2u, 15u};
    int vi, k;
    uint32_t fwd[8], back[8];

    for (vi = 0; vi < 3; vi++) {
        ntt8_fwd(vecs[vi], fwd);
        printf("ntt8_fwd vec%d:", vi + 1);
        for (k = 0; k < 8; k++) {
            printf(" %u", fwd[k]);
        }
        printf("\n");
        if (vi == 0) {
            for (k = 0; k < 8; k++) {
                char label[64];
                (void)snprintf(label, sizeof(label), "ntt8_fwd_vec1_k%d", k);
                check_u32(label, fwd[k], e1[k]);
            }
        }
        {
            char label[64];
            (void)snprintf(label, sizeof(label), "ntt8_fwd_vec%d_k0_sum", vi + 1);
            check_u32(label, fwd[0], sum0[vi]);
        }
        ntt8_inv(fwd, back);
        printf("ntt8_inv_roundtrip vec%d:", vi + 1);
        for (k = 0; k < 8; k++) {
            printf(" %u", back[k]);
        }
        printf("\n");
        for (k = 0; k < 8; k++) {
            char label[64];
            (void)snprintf(label, sizeof(label), "ntt8_roundtrip_vec%d_k%d", vi + 1, k);
            check_u32(label, back[k], vecs[vi][k]);
        }
    }
}

int main(void)
{
    /* p=17: inv2=9, inv3=6, inv4=13, 2^8=1, 3^4=13, 5^2=8, 7*11=9 */
    test_field_ops(17u, 9u, 6u, 13u, 1u, 13u, 8u, 9u);
    /* p=257: inv2=129, inv3=86, inv4=193, 2^8=256, 3^4=81, 5^2=25, 7*11=77 */
    test_field_ops(257u, 129u, 86u, 193u, 256u, 81u, 25u, 77u);
    /* p=65537: inv2=32769, inv3=21846, inv4=49153, 2^8=256, 3^4=81,
     * 5^2=25, 7*11=77 */
    test_field_ops(65537u, 32769u, 21846u, 49153u, 256u, 81u, 25u, 77u);

    test_ntt4();
    test_ntt8();

    printf("failed_checks=%d\n", failed_checks);
    return (failed_checks == 0) ? 0 : 1;
}
