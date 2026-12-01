/*
 * HERMETIC-Ω (hermetic-array) · src/hao_lang_main.c
 * SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
 * License-ID: SL-AGPL3-001 | Covenant-Version: 1.0
 * Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
 * Dual-licensed: GNU AGPL-3.0 (LICENSE) or the Sovereign Leviathan additional terms (LICENSE-SOVEREIGN-LEVIATHAN).
 * Hark, though this node be but a spark,
 * Its covenant endureth through the dark.
 */

/* HERMETIC ARRAY Ω (HAΩ)
 * Copyright (C) 2026 AHMAD ALI PARR
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU Affero General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Affero General Public License for more details.
 *
 * You should have received a copy of the GNU Affero General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

/* HAΩ source-language command line: hao-lang (additions only).
   usage: hao-lang [--ast] [--quiet] [--glyphs] [-e expr | file.hao]...
     file.hao   run a HAΩ program; every top-level statement that is not an
                assignment prints its value
     -e expr    run one line of HAΩ source
     --ast      print the parsed tree (after lowering) instead of running
     --quiet    do not print statement values (•Show and •Out still print)
     --glyphs   print the primitive glyph table and exit
   Files and -e expressions share one global environment, in order.
   Exit status: 0 success, 1 runtime error, 2 syntax error or bad usage. */

#include "hao_lang.h"
#include <stdio.h>
#include <string.h>

static void usage(void) {
    fprintf(stderr, "usage: hao-lang [--ast] [--quiet] [--glyphs] [-e expr | file.hao]...\n");
}

int main(int argc, char **argv) {
    if (argc < 2) { usage(); return HAO_SYNTAX_ERROR; }
    HaoLangOptions opt = { true, false };
    HEnv *g = NULL;
    int ran = 0;
    for (int i = 1; i < argc; i++) {
        const char *a = argv[i];
        if (strcmp(a, "--ast") == 0) { opt.ast_only = true; continue; }
        if (strcmp(a, "--quiet") == 0) { opt.print_values = false; continue; }
        if (strcmp(a, "--glyphs") == 0) { hao_lang_print_glyphs(); return HAO_OK; }
        if (strcmp(a, "--help") == 0 || strcmp(a, "-h") == 0) { usage(); return HAO_OK; }
        if (!g) g = hao_lang_init();
        int rc;
        if (strcmp(a, "-e") == 0) {
            if (i + 1 >= argc) { usage(); hao_interp_shutdown(); return HAO_SYNTAX_ERROR; }
            const char *src = argv[++i];
            rc = hao_lang_run(g, src, strlen(src), "<expr>", &opt);
        } else if (a[0] == '-' && a[1]) {
            fprintf(stderr, "hao-lang: unknown option %s\n", a);
            usage();
            hao_interp_shutdown();
            return HAO_SYNTAX_ERROR;
        } else {
            rc = hao_lang_run_file(g, a, &opt);
        }
        ran++;
        if (rc != HAO_OK) {
            fflush(stdout);
            hao_interp_shutdown();
            return rc;
        }
    }
    if (!ran) { usage(); return HAO_SYNTAX_ERROR; }
    fflush(stdout);
    hao_interp_shutdown();
    return HAO_OK;
}
