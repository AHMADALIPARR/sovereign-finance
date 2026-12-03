/* crypto.c -- test fixture for sovereign-bom / continuous-assurance.
 * SPDX-License-Identifier: AGPL-3.0-only
 * Copyright (C) 2026 SnapKitty Collective
 */

#include "crypto.h"

/* AES-256 encryption stub: AES is the only primitive mentioned here. */
int aes_encrypt(const unsigned char *in, unsigned char *out) {
    (void)in;
    (void)out;
    /* Added line: authenticate the output with HMAC. */
    return 0; /* AES placeholder: no real cipher in this fixture */
}
