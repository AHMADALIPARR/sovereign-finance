/* sha256_hex.c -- Compute SHA-256 hex digest of a string (argv[1]).
   Used by the COBOL dual-proof to replace the fixture proof hash with
   a cryptographic commitment to the actual transaction data.
   Usage: ./sha256_hex "TX-POW-000001|SETTLEMENT|5000000000"
   Output: 64-char lowercase hex digest, exit 0.
   SPDX-License-Identifier: AGPL-3.0-only */
#include <stdio.h>
#include <string.h>
#include <openssl/sha.h>

int main(int argc, char **argv) {
    unsigned char digest[SHA256_DIGEST_LENGTH];
    int i;
    if (argc != 2) {
        fprintf(stderr, "usage: sha256_hex <string>\n");
        return 2;
    }
    SHA256((const unsigned char *)argv[1], strlen(argv[1]), digest);
    for (i = 0; i < SHA256_DIGEST_LENGTH; i++)
        printf("%02x", digest[i]);
    printf("\n");
    return 0;
}
