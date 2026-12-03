// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 AHMADALIPARR
// FLTRope.cpp
// Host-side implementation of the AGC entry points declared in FLTRope.hpp.
// The real AGC machine code lives in AGC.agc.

#include "FLTRope.hpp"
#include <vector>

namespace {

uint16_t rope_buffer[200]{};
uint16_t rope_ptr = 0;

} // namespace

extern "C" {

uint16_t agc_inductive_hash(uint16_t nbits, const uint16_t* bits) {
  uint64_t h = 0x5A17;
  constexpr uint64_t MOD = (1ull << 61) - 1;
  for (uint16_t i = 0; i < nbits; ++i) {
    h = (h * 131 + (bits[i] & 1)) % MOD;
  }
  return static_cast<uint16_t>(h & 0x3FFF); // AGC 14-bit return
}

void agc_weave(uint16_t bit, uint16_t /*core*/) {
  if (rope_ptr < 200) {
    rope_buffer[rope_ptr++] = bit & 1;
  }
}

} // extern "C"
