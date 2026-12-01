/*
 * HERMETIC-Ω (hermetic-array) · src/hao_lang.h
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

/* HAΩ source language (.hao): lexer, parser and runner (additions only).
   The grammar is grammar/hao.ebnf; every production there has one parse_*
   function in src/hao_lang.c. Programs are lowered to the HNode tree of the
   existing evaluator (src/interp.c, src/interp_prim.c), which runs them on the
   C11 array engine (src/array.c, src/geom.c, src/array_ext.c, src/geom_ext.c). */

#ifndef HAO_LANG_H
#define HAO_LANG_H

#include <stdbool.h>
#include <stddef.h>
#include "interp.h"

/* Result codes of hao_lang_run. */
enum { HAO_OK = 0, HAO_RUNTIME_ERROR = 1, HAO_SYNTAX_ERROR = 2 };

typedef struct {
    bool print_values;   /* print the value of each top-level statement that is not an assignment */
    bool ast_only;       /* print the lowered tree instead of running */
} HaoLangOptions;

/* Parse and run one source text. Errors are printed to stderr as
   "file:line:col: syntax error: ..." or "file:line:col: runtime error: ...". */
int hao_lang_run(HEnv *g, const char *src, size_t len, const char *file, const HaoLangOptions *opt);
int hao_lang_run_file(HEnv *g, const char *path, const HaoLangOptions *opt);

/* A fresh global environment for .hao programs (strict right-to-left evaluation). */
HEnv *hao_lang_init(void);

/* Print the primitive glyph table, one glyph per line: grammar production, glyph, meaning. */
void hao_lang_print_glyphs(void);

#endif
