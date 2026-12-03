/* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 */
/* church_chapel.h -- C11 reference backend for ADR-035
 * Church-Chapel Arithmetic Correspondence.
 * Field operations over uint32_t with modulus p passed as a parameter,
 * and naive DFT NTTs over F_17 (n=4, omega=4; n=8, omega=2).
 * All results are in [0,p) assuming inputs are in [0,p).
 * SPDX-License-Identifier: AGPL-3.0-only
 */
#ifndef CHURCH_CHAPEL_H
#define CHURCH_CHAPEL_H

#include <stdint.h>

uint32_t ff_add(uint32_t a, uint32_t b, uint32_t p);
uint32_t ff_sub(uint32_t a, uint32_t b, uint32_t p);
uint32_t ff_mul(uint32_t a, uint32_t b, uint32_t p);
uint32_t ff_pow(uint32_t base, uint32_t exp, uint32_t p);
uint32_t ff_inv(uint32_t a, uint32_t p);

void ntt4_fwd(const uint32_t in[4], uint32_t out[4]);
void ntt4_inv(const uint32_t in[4], uint32_t out[4]);
void ntt8_fwd(const uint32_t in[8], uint32_t out[8]);
void ntt8_inv(const uint32_t in[8], uint32_t out[8]);

#endif /* CHURCH_CHAPEL_H */
