# Raw Church / AGC rope micro-model

Translation of the supplied `flt_church_agc_rope.py`. The lambda core contains only variable references, abstractions and applications. `flt_church_agc_rope.lambda` is a closed, single lambda term whose entry point takes two Church numerals (maximum exponent and maximum value). `flt_church_agc_rope.lc` is its readable named form. `emit_raw.pl` regenerates the closed term. Multi-argument abstractions are syntax for nested unary abstractions.

Church numerals, booleans and pairs, plus Scott-encoded lists and a fixed-point combinator, implement bounded FLT search, exact binary arithmetic, certificate serialization, inductive rope weaving, modular rolling hash and the ER bridge predicate. Binary naturals avoid unary expansion of large powers and the 61-bit modulus. Powers are cached by exponent. The search preserves the original positive-domain ordering and bounds. The original 0xFE flag format, eight-bit witness fields, 192-core metadata convention, seed 0x5A17, multiplier 131 and modulus 2^61-1 are preserved.

`run.pl` is a Perl-only parser/compiler and host adapter; it translates lambda abstractions to closures and applications to closure calls. Native arithmetic is used for host input/output decoding and independent tests only. The original truncated SHA-256 final seal is provided at the host boundary using Perl Digest::SHA, not implemented in lambda calculus. No Python runtime or source is required.

```
perl run.pl --test
perl run.pl 5 15
perl run.pl --raw 5 15
perl emit_raw.pl > flt_church_agc_rope.lambda
openssl dgst -sha3-512 flt_church_agc_rope.lc flt_church_agc_rope.lambda run.pl
```

The named and closed lambda forms produced byte-identical demo output. Independent Perl big-integer reference agreed on hash and SHA seal. Tests cover a positive Pythagorean-search control (outside FLT domain), arithmetic, certificate encoding, ER bridge positive/negative, and empty exponent range.

Limits retained from the original: bounded search is not a proof of Fermat's Last Theorem; the rolling hash is not cryptographically collision resistant; the certificate does not encode bounds and witness fields truncate to eight bits; the rope is a logical model rather than a physical AGC memory implementation. ER invariance is tested, not formally proved by a proof kernel. No runtime performance guarantee for larger bounds. SHA-256 remains a host adapter. No repository changes were made.

## Demo (verified run, 2026-12-03)

```
$ perl run.pl --test
PASS Church add
PASS Church mul
PASS Church pow
PASS 35 binary operand pairs (add/mul/compare/sub/mod where defined)
PASS positive search control n=2
PASS empty FLT range
PASS witness certificate encoding
PASS ER positive
PASS ER negative

$ perl run.pl 5 15
FLT probe (n<=5, val<=15): no counterexample = True
Rope bits: 111111100
Inductive rope hash: 03e6a61ccf653db9
Ropes content-equivalent: 1
ER Bridge holds: 1
Final sealed certificate: 9bbbe8e59bb82d3b
```

The named form (`run.pl 5 15`, reads `flt_church_agc_rope.lc`) and the
closed form (`run.pl --raw 5 15`, reads `flt_church_agc_rope.lambda`)
produce byte-identical output. `perl emit_raw.pl` regenerates the closed
form byte-identically from the named form. Zero Python files in this
package. The bounded search is not a proof of Fermat's Last Theorem, and
the ER bridge here has computational verification rather than a formal
kernel proof.

SPDX-License-Identifier: AGPL-3.0-only
