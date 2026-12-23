# CARTO native import (lane C)

- `schema.tsv` — machine-readable record schema (6 TSV fields).
- `importer.rexx` — Regina REXX importer. Reads actual record files
  named as arguments, validates every row, counts accepted rows per
  category, rejects malformed/incomplete/duplicate rows to a rejects
  TSV, and never manufactures records.
- `samples/` — isolated test fixtures only (`SAMPLE_ONLY_NOT_CREDIT`);
  never ledger input.

Reconciliation targets are comparison values only, never counts:
VO=889, LEAN=41, LEAN16=16, EXEC=VO+LEAN+LEAN16=946, RESIDUAL=133.
`RECONCILIATION=COMPLETE` only when actual counts equal every target
with zero rejects.

COBOL-readable output (`--cobol-out`): fixed-width accepted records,
`record_id PIC X(32)`, `category PIC X(8)`, `source_sha256 PIC X(64)`,
`status PIC X(10)`, one record per line, no delimiters.

```
regina importer.rexx --out summary.tsv --rejects rejects.tsv \
  [--cobol-out records-fixed.txt] [--allow-partial] FILE [FILE...]
```
Exit: 0 complete (or partial with `--allow-partial`, no rejects),
2 usage/unreadable input, 3 incomplete vs targets, 6 rejects present.
