# mythos-c — Mythos, stripped to binary semantics

C11. No Python. The Mythos compiler reduced to its core: a binary
representation of exact-rational expressions, a parser for the
workman's calculator grammar, and an evaluator that consumes only bytes.

## What it is

- **Binary semantics** (`mythos.h`, `mythos.c`): an expression is a byte
  buffer — a post-order (RPN) stream of tagged nodes. The parser produces
  bytes; the evaluator consumes bytes. All integers are big-endian,
  matching the KSB+ layer-0 canonical big-endian binary contract in
  `k/binary.k`. Rationals are exact (`int64` numerator/denominator,
  reduced by GCD, sign on the numerator). No floats anywhere.
- **Workman's calculator** (`workman.c`): reads expressions, one per line,
  on stdin; prints one exact rational result per line.
- **Grammar** (`grammar.ebnf`): the input language. Numbers are exact
  rationals (`3/4`); `+ - * / ^`, parentheses, unary minus. `^` is
  right-associative.

## Binary layout

| Tag | Meaning | Payload |
|---|---|---|
| `0x01` | CONST | `int64` num, `int64` den (big-endian) |
| `0x02` | ADD | — |
| `0x03` | SUB | — |
| `0x04` | MUL | — |
| `0x05` | DIV | — |
| `0x06` | NEG | — |
| `0x07` | POW | — (exponent is the top of stack, must be an integer) |

## Build

```sh
make
```

Produces `workman` (and `mythos.o`). Requires `gcc`, C11. Built with
`-O2 -Wall -Wextra -Werror`.

## Run

```sh
echo "3/4 + 1/2" | ./workman
# 5/4

echo "2^3^2" | ./workman
# 512

printf "1/3 + 1/6\n(2/3) * 9/4\n" | ./workman
# 1/2
# 3/2
```

Flags:

- `--lean`: also print Lean `def`s for each result, as numerator and
  denominator (`def workman_result_N_num : Int := ...`,
  `def workman_result_N_den : Nat := ...`). `Rat` is not in core Lean
  v4.19.0, so the value is stated as its num/den — exactly how the
  binary CONST payload stores it.
- `--dump`: print the binary bytes (hex) instead of the result.

Exit 0 when every line evaluates; exit 1 on any parse or evaluation
error (the offending line is reported on stderr, processing continues).

## Tests

```sh
./test_workman.sh
```

Runs fixed inputs against expected outputs, including the Lean emit
(`--lean`) and the binary dump (`--dump`). Exit 0 on pass.

## Why this replaces `mythos-compiler/`

`mythos-compiler/` is 17 Python files. Python is banned in this tree;
the files fail the `verify.sh` zero-python gate and are recorded as open
proof debt (`PY-001`..`PY-017` in `audit/proof-debt.jsonl`). This
directory is the non-Python replacement: the compiler core, stripped to
binary semantics, with the workman's calculator and its grammar. The
Python files remain in the tree as open debt until they are removed.
