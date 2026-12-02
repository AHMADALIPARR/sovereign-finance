// Hermetic Crystallization — I4 evidence memory (native implementation).
// Content-addressed evidence: SHA-256 (FIPS 180-4) implemented here from
// the standard, verified against published test vectors. A receipt records
// seq, sha256, kind, byte count and path. Evidence identity is the hash;
// a receipt authenticates content, not the claim built on it.
#pragma once

#include <array>
#include <cstdint>
#include <fstream>
#include <string>
#include <vector>

#include "common.hpp"

namespace hermetic {

class Sha256 {
 public:
  static std::string hex(const std::vector<std::uint8_t>& data) {
    Sha256 h;
    h.update(data.data(), data.size());
    return h.final_hex();
  }
  static std::string hex_text(const std::string& text) {
    return hex(std::vector<std::uint8_t>(text.begin(), text.end()));
  }
  static std::string hex_file(const std::string& path) {
    std::ifstream in(path, std::ios::binary);
    if (!in) throw Error("evidence: cannot open file '" + path + "'");
    std::vector<std::uint8_t> data((std::istreambuf_iterator<char>(in)),
                                   std::istreambuf_iterator<char>());
    return hex(data);
  }

  Sha256() { reset(); }
  void reset() {
    h_ = {0x6a09e667U, 0xbb67ae85U, 0x3c6ef372U, 0xa54ff53aU,
          0x510e527fU, 0x9b05688cU, 0x1f83d9abU, 0x5be0cd19U};
    len_ = 0;
    buf_len_ = 0;
  }
  void update(const std::uint8_t* data, std::size_t n) {
    len_ += n;
    while (n > 0) {
      std::size_t take = 64 - buf_len_ < n ? 64 - buf_len_ : n;
      for (std::size_t i = 0; i < take; ++i) buf_[buf_len_ + i] = data[i];
      buf_len_ += take;
      data += take;
      n -= take;
      if (buf_len_ == 64) {
        block(buf_.data());
        buf_len_ = 0;
      }
    }
  }
  std::string final_hex() {
    std::uint64_t bits = len_ * 8;
    std::uint8_t pad = 0x80;
    update(&pad, 1);
    std::uint8_t zero = 0;
    while (buf_len_ != 56) update(&zero, 1);
    std::uint8_t len_bytes[8];
    for (int i = 0; i < 8; ++i) len_bytes[i] = static_cast<std::uint8_t>(bits >> (56 - 8 * i));
    update(len_bytes, 8);
    static const char* hexd = "0123456789abcdef";
    std::string out;
    for (std::uint32_t w : h_) {
      for (int i = 7; i >= 0; --i) out += hexd[(w >> (4 * i)) & 0xF];
    }
    return out;
  }

 private:
  static std::uint32_t rotr(std::uint32_t x, int n) { return (x >> n) | (x << (32 - n)); }
  void block(const std::uint8_t* p) {
    static const std::uint32_t K[64] = {
        0x428a2f98U, 0x71374491U, 0xb5c0fbcfU, 0xe9b5dba5U, 0x3956c25bU, 0x59f111f1U,
        0x923f82a4U, 0xab1c5ed5U, 0xd807aa98U, 0x12835b01U, 0x243185beU, 0x550c7dc3U,
        0x72be5d74U, 0x80deb1feU, 0x9bdc06a7U, 0xc19bf174U, 0xe49b69c1U, 0xefbe4786U,
        0x0fc19dc6U, 0x240ca1ccU, 0x2de92c6fU, 0x4a7484aaU, 0x5cb0a9dcU, 0x76f988daU,
        0x983e5152U, 0xa831c66dU, 0xb00327c8U, 0xbf597fc7U, 0xc6e00bf3U, 0xd5a79147U,
        0x06ca6351U, 0x14292967U, 0x27b70a85U, 0x2e1b2138U, 0x4d2c6dfcU, 0x53380d13U,
        0x650a7354U, 0x766a0abbU, 0x81c2c92eU, 0x92722c85U, 0xa2bfe8a1U, 0xa81a664bU,
        0xc24b8b70U, 0xc76c51a3U, 0xd192e819U, 0xd6990624U, 0xf40e3585U, 0x106aa070U,
        0x19a4c116U, 0x1e376c08U, 0x2748774cU, 0x34b0bcb5U, 0x391c0cb3U, 0x4ed8aa4aU,
        0x5b9cca4fU, 0x682e6ff3U, 0x748f82eeU, 0x78a5636fU, 0x84c87814U, 0x8cc70208U,
        0x90befffaU, 0xa4506cebU, 0xbef9a3f7U, 0xc67178f2U};
    std::uint32_t w[64];
    for (int i = 0; i < 16; ++i)
      w[i] = (static_cast<std::uint32_t>(p[4 * i]) << 24) |
             (static_cast<std::uint32_t>(p[4 * i + 1]) << 16) |
             (static_cast<std::uint32_t>(p[4 * i + 2]) << 8) |
             static_cast<std::uint32_t>(p[4 * i + 3]);
    for (int i = 16; i < 64; ++i) {
      std::uint32_t s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
      std::uint32_t s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
      w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    std::uint32_t a = h_[0], b = h_[1], c = h_[2], d = h_[3];
    std::uint32_t e = h_[4], f = h_[5], g = h_[6], h = h_[7];
    for (int i = 0; i < 64; ++i) {
      std::uint32_t S1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      std::uint32_t ch = (e & f) ^ ((~e) & g);
      std::uint32_t t1 = h + S1 + ch + K[i] + w[i];
      std::uint32_t S0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      std::uint32_t mj = (a & b) ^ (a & c) ^ (b & c);
      std::uint32_t t2 = S0 + mj;
      h = g; g = f; f = e; e = d + t1; d = c; c = b; b = a; a = t1 + t2;
    }
    h_[0] += a; h_[1] += b; h_[2] += c; h_[3] += d;
    h_[4] += e; h_[5] += f; h_[6] += g; h_[7] += h;
  }

  std::array<std::uint32_t, 8> h_{};
  std::array<std::uint8_t, 64> buf_{};
  std::size_t buf_len_ = 0;
  std::uint64_t len_ = 0;
};

// Append-only evidence receipt log. One line per artifact:
//   <seq> <sha256> <kind> <bytes> <path>
class EvidenceStore {
 public:
  explicit EvidenceStore(const std::string& path) : path_(path) {
    std::ifstream in(path_);
    std::string line;
    while (std::getline(in, line)) {
      if (!line.empty()) ++seq_;
    }
  }
  void record_file(const std::string& file_path, const std::string& kind) {
    std::ifstream in(file_path, std::ios::binary | std::ios::ate);
    if (!in) throw Error("evidence: cannot open file '" + file_path + "'");
    std::uint64_t bytes = static_cast<std::uint64_t>(in.tellg());
    std::string digest = Sha256::hex_file(file_path);
    record(digest, kind, bytes, file_path);
  }
  void record(const std::string& digest, const std::string& kind, std::uint64_t bytes,
              const std::string& path) {
    std::ofstream out(path_, std::ios::app);
    if (!out) throw Error("evidence: cannot append to '" + path_ + "'");
    out << seq_ << " " << digest << " " << kind << " " << bytes << " " << path << "\n";
    ++seq_;
  }
  std::uint64_t count() const { return seq_; }

 private:
  std::string path_;
  std::uint64_t seq_ = 0;
};

inline void selftest_evidence(T& t) {
  t.check(Sha256::hex_text("") ==
              "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
          "sha256 empty vector");
  t.check(Sha256::hex_text("abc") ==
              "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
          "sha256 abc vector");
  t.check(Sha256::hex_text("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq") ==
              "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1",
          "sha256 56-byte vector");
  std::string million_a(1000000, 'a');
  t.check(Sha256::hex_text(million_a) ==
              "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0",
          "sha256 million-a vector");
  t.check(Sha256::hex_text("abc") != Sha256::hex_text("abd"),
          "sha256 distinguishes inputs");
}

}  // namespace hermetic
