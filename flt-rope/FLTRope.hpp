// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 AHMADALIPARR
// FLTRope.hpp
// C++23 header wrapping the inductive rope-memory hash
// and AGC assembly implementation of the ER-bridge core.

#pragma once

#include <cstdint>
#include <cstddef>
#include <optional>
#include <span>
#include <array>

namespace flt::rope {

// Church numeral as iterator (C++23)
template <typename F>
concept ChurchFn = std::invocable<F, int> && std::same_as<std::invoke_result_t<F, int>, int>;

struct Church {
  int (*apply)(int (*)(int), int);
};

inline Church church_zero() {
  return Church{[](int (*f)(int), int x) { return x; }};
}

inline Church church_succ(Church n) {
  return Church{[n](int (*f)(int), int x) { return f(n.apply(f, x)); }};
}

// Inductive rope segment
struct RopeSegment {
  const RopeSegment* prev = nullptr;
  bool bit = false;
  uint16_t core_id = 0;
};

// Content hash (matches Lean inductiveHash)
constexpr uint64_t MOD = (1ull << 61) - 1;

inline uint64_t inductive_hash(const RopeSegment* rope, uint64_t seed = 0x5A17) {
  if (!rope) return seed % MOD;
  uint64_t prev = inductive_hash(rope->prev, seed);
  return (prev * 131 + (rope->bit ? 1 : 0)) % MOD;
}

// ER bridge predicate
inline bool ropes_equivalent(const RopeSegment* a, const RopeSegment* b);

// AGC assembly entry points (implemented in AGC.agc)
extern "C" {
  // Computes inductive hash over a packed bit string
  // r0 = bit count, r1 = pointer to bits, returns hash in A
  uint16_t agc_inductive_hash(uint16_t nbits, const uint16_t* bits);

  // Weave one bit into rope state (AGC fixed-memory style)
  void agc_weave(uint16_t bit, uint16_t core);
}

// C++ wrapper around AGC weave + hash
class AgcRope {
public:
  AgcRope() = default;

  void weave(bool bit, uint16_t core) {
    agc_weave(bit ? 1 : 0, core);
    bits_.push_back(bit);
  }

  uint64_t hash() const {
    if (bits_.empty()) return 0x5A17 % MOD;
    // pack for AGC call
    std::vector<uint16_t> packed(bits_.size());
    for (size_t i = 0; i < bits_.size(); ++i)
      packed[i] = bits_[i] ? 1 : 0;
    return agc_inductive_hash(static_cast<uint16_t>(bits_.size()), packed.data());
  }

  bool equivalent(const AgcRope& other) const {
    return bits_ == other.bits_;
  }

private:
  std::vector<bool> bits_;
};

} // namespace flt::rope
