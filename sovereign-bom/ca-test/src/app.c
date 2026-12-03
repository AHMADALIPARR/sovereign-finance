/* app.c -- test fixture for sovereign-bom / continuous-assurance.
 * SPDX-License-Identifier: AGPL-3.0-only
 * Copyright (C) 2026 SnapKitty Collective
 *
 * Note: this fixture deliberately includes crypto.c directly so the SBOM
 * dependency edge app.c -> crypto.c exists for the assurance test.
 */

#include "crypto.c"

int main(void) {
    unsigned char in[16] = {0};
    unsigned char out[16] = {0};
    return aes_encrypt(in, out);
}
