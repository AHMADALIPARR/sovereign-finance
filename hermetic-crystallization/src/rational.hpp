// Hermetic Crystallization — exact rational arithmetic.
// A Rational is the exact mathematical value n/d in lowest terms, d > 0.
// This is NOT a floating-point approximation: arithmetic is exact until
// the int64 representation overflows, at which point it fails closed.
#pragma once

#include <cstdint>
#include <numeric>
#include <string>

#include "common.hpp"

namespace hermetic {

class Rational {
 public:
  Rational() : n_(0), d_(1) {}
  Rational(std::int64_t n, std::int64_t d) {
    if (d == 0) throw Error("rational with zero denominator");
    if (d < 0) {
      n = checked_neg(n);
      d = checked_neg(d);
    }
    std::int64_t g = std::gcd(n < 0 ? checked_neg(n) : n, d);
    if (g == 0) throw Error("rational gcd failure");
    n_ = n / g;
    d_ = d / g;
  }
  explicit Rational(std::int64_t n) : n_(n), d_(1) {}

  std::int64_t num() const { return n_; }
  std::int64_t den() const { return d_; }
  bool is_zero() const { return n_ == 0; }
  bool is_one() const { return n_ == 1 && d_ == 1; }

  Rational operator+(const Rational& o) const {
    // a/b + c/d = (ad + cb) / bd, exact, overflow-checked.
    std::int64_t ad = checked_mul(n_, o.d_);
    std::int64_t cb = checked_mul(o.n_, d_);
    std::int64_t bd = checked_mul(d_, o.d_);
    return Rational(checked_add(ad, cb), bd);
  }
  Rational operator-(const Rational& o) const {
    std::int64_t ad = checked_mul(n_, o.d_);
    std::int64_t cb = checked_mul(o.n_, d_);
    std::int64_t bd = checked_mul(d_, o.d_);
    return Rational(checked_sub(ad, cb), bd);
  }
  Rational operator*(const Rational& o) const {
    return Rational(checked_mul(n_, o.n_), checked_mul(d_, o.d_));
  }
  Rational operator/(const Rational& o) const {
    if (o.n_ == 0) throw Error("rational division by zero");
    return Rational(checked_mul(n_, o.d_), checked_mul(d_, o.n_));
  }
  Rational operator-() const { return Rational(checked_neg(n_), d_); }
  bool operator==(const Rational& o) const { return n_ == o.n_ && d_ == o.d_; }
  bool operator<(const Rational& o) const {
    __int128 l = static_cast<__int128>(n_) * o.d_;
    __int128 r = static_cast<__int128>(o.n_) * d_;
    return l < r;
  }

  double to_double() const {
    return static_cast<double>(n_) / static_cast<double>(d_);
  }
  std::string to_string() const {
    if (d_ == 1) return std::to_string(n_);
    return std::to_string(n_) + "/" + std::to_string(d_);
  }

 private:
  std::int64_t n_;
  std::int64_t d_;
};

inline void selftest_rational(T& t) {
  t.check(Rational(1, 2) + Rational(1, 3) == Rational(5, 6), "1/2+1/3=5/6");
  t.check(Rational(3, 4) - Rational(1, 4) == Rational(1, 2), "3/4-1/4=1/2");
  t.check(Rational(2, 3) * Rational(3, 4) == Rational(1, 2), "2/3*3/4=1/2");
  t.check(Rational(1, 2) / Rational(1, 4) == Rational(2, 1), "1/2 / 1/4 = 2");
  t.check(Rational(2, 4) == Rational(1, 2), "reduction 2/4=1/2");
  t.check(Rational(-1, -2) == Rational(1, 2), "sign normalization");
  t.check(Rational(0, 5).is_zero(), "zero rational");
  t.check((Rational(1, 3) < Rational(1, 2)), "ordering 1/3<1/2");
  t.check(Rational(7, 1).to_string() == "7", "integer to_string");
  t.check(Rational(5, 6).to_string() == "5/6", "fraction to_string");
  t.expect_error("zero denominator rejected", [] { Rational r(1, 0); (void)r; });
  t.expect_error("division by zero rejected",
                 [] { Rational r = Rational(1, 2) / Rational(0, 1); (void)r; });
  t.expect_error("int64 overflow fails closed",
                 [] { Rational r = Rational(INT64_MAX, 1) + Rational(1, 1); (void)r; });
}

}  // namespace hermetic
