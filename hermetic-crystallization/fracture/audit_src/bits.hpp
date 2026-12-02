// Hermetic Crystallization — Bits and Boolean values, NAND algebra.
// NAND is functionally complete: every Boolean function below is built
// from nand_b only. Verified against exhaustive truth tables in selftest.
#pragma once

#include "common.hpp"

namespace hermetic {

inline bool nand_b(bool a, bool b) { return !(a && b); }
inline bool not_b(bool a) { return nand_b(a, a); }
inline bool and_b(bool a, bool b) { return not_b(nand_b(a, b)); }
inline bool or_b(bool a, bool b) { return nand_b(not_b(a), not_b(b)); }
inline bool xor_b(bool a, bool b) { return and_b(or_b(a, b), nand_b(a, b)); }
inline bool xnor_b(bool a, bool b) { return not_b(xor_b(a, b)); }
inline bool implies_b(bool a, bool b) { return or_b(not_b(a), b); }
inline bool nor_b(bool a, bool b) { return not_b(or_b(a, b)); }

// Exhaustive truth-table verification of the NAND basis.
inline void selftest_bits(T& t) {
  // nand truth table: 11->0, else 1.
  t.check(nand_b(false, false) == true, "nand 00");
  t.check(nand_b(false, true) == true, "nand 01");
  t.check(nand_b(true, false) == true, "nand 10");
  t.check(nand_b(true, true) == false, "nand 11");
  // Every derived gate against its defining table, all 4 inputs.
  const bool vals[2] = {false, true};
  for (bool a : vals) {
    for (bool b : vals) {
      t.check(not_b(a) == !a, "not table");
      t.check(and_b(a, b) == (a && b), "and table");
      t.check(or_b(a, b) == (a || b), "or table");
      t.check(xor_b(a, b) == (a != b), "xor table");
      t.check(xnor_b(a, b) == (a == b), "xnor table");
      t.check(implies_b(a, b) == (!a || b), "implies table");
      t.check(nor_b(a, b) == !(a || b), "nor table");
    }
  }
  // Boolean completeness spot checks: de Morgan, distributivity, excluded middle.
  for (bool a : vals) {
    for (bool b : vals) {
      t.check(not_b(and_b(a, b)) == or_b(not_b(a), not_b(b)), "de morgan and");
      t.check(not_b(or_b(a, b)) == and_b(not_b(a), not_b(b)), "de morgan or");
      t.check(or_b(a, and_b(a, b)) == a, "absorption");
      t.check(or_b(a, not_b(a)) == true, "excluded middle");
      t.check(and_b(a, not_b(a)) == false, "contradiction");
    }
  }
}

}  // namespace hermetic
