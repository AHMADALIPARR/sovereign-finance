/* sha256_cob.c -- SHA-256 as a COBOL-callable function.
   COBOL CALL "sha256_hex_cob" USING input-string, max-len, output-hex.
   ABI CONTRACT (COBOL-C boundary, no undefined behavior):
   - input-string: COBOL PIC X field, max-len bytes, space-padded.
   - max-len: COBOL PIC 9(09) COMP-5 (4 bytes, native C int, passed
     BY REFERENCE as all COBOL CALL arguments are). The C parameter
     is int*, matching the 4-byte COMP-5 width exactly. A PIC 9(04)
     COMP-5 is only 2 bytes and MUST NOT be passed here (it would
     read 2 bytes past the field).
   - output-hex: COBOL PIC X(64) field receiving the lowercase hex
     digest (64 chars, no NUL terminator; COBOL does not use NULs).
   - Returns 0 on success, 1 on a bad length, 2 if SHA-256 fails.
     The caller MUST check the return value.
   Trailing spaces (COBOL PIC X padding) are trimmed before hashing.
   Used by post_worm.cob to hash WORM record payloads (canonical SF
   WORM-RECORD.CPY format) without a fixture hash.
   SPDX-License-Identifier: AGPL-3.0-only */
#include <string.h>
#include <openssl/sha.h>

#define SHA256_HEX_LEN 64
#define SHA256_MAX_INPUT 4096

int sha256_hex_cob(const char *input, const int *max_len_p, char *output) {
    unsigned char digest[SHA256_DIGEST_LENGTH];
    unsigned char *ok;
    int max_len;
    int len;
    int i;

    if (input == NULL || max_len_p == NULL || output == NULL)
        return 1;
    max_len = *max_len_p;
    if (max_len < 0 || max_len > SHA256_MAX_INPUT)
        return 1;
    len = max_len;
    /* trim trailing spaces (COBOL PIC X padding); never read past len */
    while (len > 0 && input[len - 1] == ' ')
        len--;
    ok = SHA256((const unsigned char *)input, (size_t)len, digest);
    if (ok == NULL)
        return 2;
    /* write exactly 64 hex chars; output is a PIC X(64), no NUL */
    for (i = 0; i < SHA256_DIGEST_LENGTH; i++) {
        static const char hexd[] = "0123456789abcdef";
        output[2 * i] = hexd[(digest[i] >> 4) & 0xF];
        output[2 * i + 1] = hexd[digest[i] & 0xF];
    }
    return 0;
}
