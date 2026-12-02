// Hermetic Crystallization — common foundation.
// Exact mathematical semantics are distinguished from machine-level
// numerical representations throughout. Failures are explicit, never silent.
#pragma once

#include <cstdint>
#include <cstdio>
#include <functional>
#include <stdexcept>
#include <string>

namespace hermetic {

// Every failure in the admitted core carries a location and a reason.
// No silent clamping, no default values, no hidden recovery.
struct Error : std::runtime_error {
  explicit Error(const std::string& msg) : std::runtime_error(msg) {}
};

// Overflow-checked int64 arithmetic. Uses __int128 intermediates (GCC).
// Throws Error on overflow: the machine representation cannot hold the
// exact mathematical result, so the operation fails closed.
inline std::int64_t checked_add(std::int64_t a, std::int64_t b) {
  __int128 r = static_cast<__int128>(a) + static_cast<__int128>(b);
  if (r > INT64_MAX || r < INT64_MIN) throw Error("int64 overflow in addition");
  return static_cast<std::int64_t>(r);
}
inline std::int64_t checked_sub(std::int64_t a, std::int64_t b) {
  __int128 r = static_cast<__int128>(a) - static_cast<__int128>(b);
  if (r > INT64_MAX || r < INT64_MIN) throw Error("int64 overflow in subtraction");
  return static_cast<std::int64_t>(r);
}
inline std::int64_t checked_mul(std::int64_t a, std::int64_t b) {
  __int128 r = static_cast<__int128>(a) * static_cast<__int128>(b);
  if (r > INT64_MAX || r < INT64_MIN) throw Error("int64 overflow in multiplication");
  return static_cast<std::int64_t>(r);
}
inline std::int64_t checked_neg(std::int64_t a) {
  if (a == INT64_MIN) throw Error("int64 overflow in negation");
  return -a;
}

// Tiny test harness: counts checks, records the first failure text.
struct T {
  int pass = 0;
  int fail = 0;
  std::string first_failure;
  void check(bool ok, const char* name) {
    { std::FILE* lf = std::fopen("fracture/check-log.txt", "a"); if (lf) { std::fprintf(lf, "%s %s\n", ok ? "PASS" : "FAIL", name); std::fclose(lf); } }
    if (ok) {
      ++pass;
    } else {
      ++fail;
      if (first_failure.empty()) first_failure = name;
    }
  }
  void expect_error(const std::string& name, const std::function<void()>& fn) {
    try {
      fn();
      check(false, (name + " (expected Error, got none)").c_str());
    } catch (const Error&) {
      check(true, name.c_str());
    }
  }
};

}  // namespace hermetic
