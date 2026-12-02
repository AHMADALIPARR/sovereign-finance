# Kernel-gate receipts — F* — 2026-12-01 ~22:13 PST

Toolchain installed under explicit user authorization (2026-12-01 22:10 PST,
overriding the BLACK BOX / HERMETIC-RAW-001 no-new-toolchain rules for this
install only).

## Tool

- F* 2026.11.29, platform Linux_x86_64, compiler OCaml 5.3.0, date 2026-11-29 20:30:42 +0000
- Release tarball: fstar-v2026.11.29-Linux-x86_64.tar.gz
  sha256: 890953c55b1bea2e2c9a5c9ba6bf7896db21a2a59fe41a16feab8c820133018a
  source: https://github.com/FStarLang/FStar/releases/download/v2026.11.29/fstar-v2026.11.29-Linux-x86_64.tar.gz
- Install path: ~/workspace/.tools/fstar/fstar/bin/fstar.exe (native OCaml ELF, runs directly, no dotnet/mono)
- Invocation: `fstar.exe --cache_dir fstar-cache <file>` from hermetic-crystallization/
- Raw logs: fstar-cache/{HermeticArray,GarnakQEC,ImaginaryCodeGAN_QBase}.fst.log
- No .checked files were produced (all three files failed before checking completed).
- No source file was modified by the gate runs.

## Results — 0/3 pass

### fst/HermeticArray.fst — FAIL, exit 1
- sha256: 04d837c6ee76a39c74c3f4b11ba65061219a0a6eff24cfde38f2a4c5ad7dc564
- Error 66 at HermeticArray.fst(26,23-26,26):
  "Failed to resolve implicit argument ?3 of type Prims.nat introduced for
  Instantiating implicit argument 'n'"
- Failing line (26): `  else Seq.index v 0 + sum (Seq.slice v 1 (Seq.length v))`
  The recursive `sum` call cannot resolve the implicit length `#n` of the
  sliced vector. The transpose (line 39) was never reached; fstar stops at
  the first error.

### fst/GarnakQEC.fst — FAIL, exit 1
- sha256: 8ad1c458609111bc80bb9cfacc373eeb22d560fc4e358b352471cf7c9a9443b0
- Error 168 at GarnakQEC.fst(149,35-149,35): Syntax error
- Failing line (149): `  List.filter (fun st -> not (List.exists (fun c -> st.proposition = c) contradicted)) admitted`
  Column 35 is the `.` in `List.exists`. The `List` module is not in scope
  as written; the file does not parse under F* 2026.11.29 at this point.
- No `admit()` / `assume` calls in the file (grep: only the comment
  "never assume max conf correct" and the `prune_admitted` identifier).

### fst/ImaginaryCodeGAN_QBase.fst — FAIL, exit 1
- sha256: 85c1c90d341334c111df7b83779010776f13259c1817701dda38ca7b823a1d7e
- Error 168 at ImaginaryCodeGAN_QBase.fst(94,25-94,25): Syntax error
- Failing line (94): `    debt_class = if List.exists (fun b -> b) sy then "QED-001-imag" else "QED-000-clean";`
  Column 25 is the `.` in `List.exists`. Same pattern as GarnakQEC.fst:
  the `List` module is not in scope as written.

## Pattern

Both dropped .fst files fail at `List.exists` (module not in scope); the
HermeticArray spec fails on an unresolved implicit in `sum`. Whether older
F* versions accepted these forms was not tested — no other F* version is
installed and installing another is not authorized. The files stand as
UNCHECKED. No corrections were made to any source file.
