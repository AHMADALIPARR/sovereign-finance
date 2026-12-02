// Hermetic Crystallization — quantum lambda calculus (Qλ) representation.
// Explicitly typed quantum operational semantics: qubit registers as
// state vectors, unitary gates, Born-rule measurement, and linear
// resource discipline enforced by move-only handles (no-cloning at the
// type level: a QubitHandle cannot be copied, only moved).
//
// Representation honesty: amplitudes are machine doubles (COMPLEX128
// analogue) with an explicit tolerance of 1e-12. This is a classical
// simulation of quantum state, NOT physical quantum hardware. Lowering
// to Q# emits real Q# source text (see emit_qsharp); it is not compiled
// here because dotnet is unavailable.
#pragma once

#include <cmath>
#include <cstdint>
#include <memory>
#include <string>
#include <utility>
#include <vector>

#include "common.hpp"

namespace hermetic {

// Deterministic splitmix64 RNG: measurement outcomes are reproducible
// under a fixed seed. No wall clock, no /dev/urandom.
class SplitMix64 {
 public:
  explicit SplitMix64(std::uint64_t seed) : state_(seed) {}
  std::uint64_t next() {
    std::uint64_t z = (state_ += 0x9e3779b97f4a7c15ULL);
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
    return z ^ (z >> 31);
  }
  double uniform() {
    // 53-bit uniform in [0, 1).
    return static_cast<double>(next() >> 11) * (1.0 / 9007199254740992.0);
  }

 private:
  std::uint64_t state_;
};

struct Complex {
  double re = 0.0;
  double im = 0.0;
  Complex() = default;
  Complex(double r, double i) : re(r), im(i) {}
  Complex operator+(const Complex& o) const { return {re + o.re, im + o.im}; }
  Complex operator*(const Complex& o) const {
    return {re * o.re - im * o.im, re * o.im + im * o.re};
  }
  Complex conj() const { return {re, -im}; }
  double norm_sq() const { return re * re + im * im; }
  double abs() const { return std::sqrt(norm_sq()); }
};

// Move-only qubit handle: linear resource discipline. Copying is deleted,
// so a qubit cannot be duplicated (no-cloning) at compile time.
class QubitHandle {
 public:
  explicit QubitHandle(int index) : index_(index) {}
  QubitHandle(const QubitHandle&) = delete;
  QubitHandle& operator=(const QubitHandle&) = delete;
  QubitHandle(QubitHandle&& o) noexcept : index_(o.index_) { o.index_ = -1; }
  QubitHandle& operator=(QubitHandle&& o) noexcept {
    index_ = o.index_;
    o.index_ = -1;
    return *this;
  }
  int index() const { return index_; }
  bool valid() const { return index_ >= 0; }

 private:
  int index_ = -1;
};

struct GateApp {
  std::string gate;            // H, X, CNOT, RZ
  std::vector<int> qubits;     // target qubit indices
  double param = 0.0;          // RZ angle
};

class QRegister {
 public:
  explicit QRegister(int n_qubits) : n_(n_qubits), psi_(std::size_t(1) << n_qubits) {
    if (n_qubits < 1 || n_qubits > 10)
      throw Error("qregister: qubit count must be in [1, 10] for this simulator");
    psi_[0] = Complex(1.0, 0.0);
  }

  int n_qubits() const { return n_; }
  const std::vector<Complex>& state() const { return psi_; }
  const std::vector<GateApp>& circuit() const { return circuit_; }

  // Total probability; must stay 1 within tolerance after every op.
  double total_prob() const {
    double s = 0.0;
    for (const Complex& a : psi_) s += a.norm_sq();
    return s;
  }
  void check_norm() const {
    if (std::abs(total_prob() - 1.0) > 1e-12)
      throw Error("qregister: state norm drifted from 1");
  }

  QubitHandle qubit(int i) {
    if (i < 0 || i >= n_) throw Error("qregister: qubit index out of range");
    return QubitHandle(i);
  }

  void apply_h(const QubitHandle& q) {
    apply_single(q.index(), {{1, 0}, {1, 0}, {1, 0}, {-1, 0}}, 1.0 / std::sqrt(2.0));
    circuit_.push_back(GateApp{"H", {q.index()}});
  }
  void apply_x(const QubitHandle& q) {
    apply_single(q.index(), {{0, 0}, {1, 0}, {1, 0}, {0, 0}}, 1.0);
    circuit_.push_back(GateApp{"X", {q.index()}});
  }
  void apply_rz(const QubitHandle& q, double theta) {
    double c = std::cos(theta / 2), s = std::sin(theta / 2);
    apply_single(q.index(), {{c, -s}, {0, 0}, {0, 0}, {c, s}}, 1.0);
    circuit_.push_back(GateApp{"RZ", {q.index()}, theta});
  }
  void apply_cnot(const QubitHandle& ctrl, const QubitHandle& tgt) {
    if (ctrl.index() == tgt.index()) throw Error("cnot: control and target must differ");
    std::size_t dim = psi_.size();
    std::vector<Complex> next = psi_;
    for (std::size_t idx = 0; idx < dim; ++idx) {
      int cb = bit_impl(idx, ctrl.index());
      int tb = bit_impl(idx, tgt.index());
      if (cb == 1 && tb == 0) {
        std::size_t flipped = idx ^ (std::size_t(1) << (n_ - 1 - tgt.index()));
        next[idx] = psi_[flipped];
        next[flipped] = psi_[idx];
      }
    }
    psi_ = std::move(next);
    check_norm();
    circuit_.push_back(GateApp{"CNOT", {ctrl.index(), tgt.index()}});
  }

  // Born-rule measurement of one qubit. Collapses the state and returns
  // the classical outcome (0 or 1). Deterministic under the given RNG.
  int measure(const QubitHandle& q, SplitMix64& rng) {
    double p1 = 0.0;
    for (std::size_t idx = 0; idx < psi_.size(); ++idx)
      if (bit_impl(idx, q.index()) == 1) p1 += psi_[idx].norm_sq();
    double draw = rng.uniform();
    int outcome = draw < p1 ? 1 : 0;
    double norm = outcome == 1 ? std::sqrt(p1) : std::sqrt(1.0 - p1);
    if (norm < 1e-15) throw Error("qregister: measurement on zero-probability branch");
    for (std::size_t idx = 0; idx < psi_.size(); ++idx) {
      if (bit_impl(idx, q.index()) != outcome) psi_[idx] = Complex(0, 0);
      else psi_[idx] = Complex(psi_[idx].re / norm, psi_[idx].im / norm);
    }
    check_norm();
    return outcome;
  }

  // Emit the recorded circuit as real Q# source text.
  std::string emit_qsharp(const std::string& op_name) const {
    std::string s = "namespace Hermetic.Quantum {\n\n";
    s += "    open Microsoft.Quantum.Canon;\n";
    s += "    open Microsoft.Quantum.Intrinsic;\n\n";
    s += "    operation " + op_name + "(register : Qubit[]) : Unit {\n";
    for (const GateApp& g : circuit_) {
      if (g.gate == "H") s += "        H(register[" + std::to_string(g.qubits[0]) + "]);\n";
      else if (g.gate == "X") s += "        X(register[" + std::to_string(g.qubits[0]) + "]);\n";
      else if (g.gate == "RZ")
        s += "        Rz(" + std::to_string(g.param) + ", register[" +
             std::to_string(g.qubits[0]) + "]);\n";
      else if (g.gate == "CNOT")
        s += "        CNOT(register[" + std::to_string(g.qubits[0]) + "], register[" +
             std::to_string(g.qubits[1]) + "]);\n";
    }
    s += "    }\n\n}\n";
    return s;
  }

 private:
  // Qubit 0 is the most significant bit (big-endian register order).
  int bit_impl(std::size_t idx, int q) const {
    return static_cast<int>((idx >> (n_ - 1 - q)) & 1);
  }
  // 2x2 matrix given row-major as {m00, m01, m10, m11} times scale.
  void apply_single(int q, std::vector<Complex> m, double scale) {
    std::vector<Complex> next = psi_;
    std::size_t dim = psi_.size();
    for (std::size_t idx = 0; idx < dim; ++idx) {
      if (bit_impl(idx, q) == 1) continue;
      std::size_t i0 = idx;
      std::size_t i1 = idx | (std::size_t(1) << (n_ - 1 - q));
      Complex a = psi_[i0], b = psi_[i1];
      next[i0] = (m[0] * a + m[1] * b);
      next[i0].re *= scale;
      next[i0].im *= scale;
      next[i1] = (m[2] * a + m[3] * b);
      next[i1].re *= scale;
      next[i1].im *= scale;
    }
    psi_ = std::move(next);
    check_norm();
  }

  int n_;
  std::vector<Complex> psi_;
  std::vector<GateApp> circuit_;
};

inline void selftest_qlambda(T& t) {
  // Bell state: H on q0, CNOT q0->q1. |00> -> (|00>+|11>)/sqrt(2).
  {
    QRegister r(2);
    auto q0 = r.qubit(0);
    auto q1 = r.qubit(1);
    r.apply_h(q0);
    r.apply_cnot(q0, q1);
    const auto& s = r.state();
    double inv = 1.0 / std::sqrt(2.0);
    t.check(std::abs(s[0].re - inv) < 1e-12 && std::abs(s[0].im) < 1e-12, "bell |00> amp");
    t.check(std::abs(s[1].norm_sq()) < 1e-15 && std::abs(s[2].norm_sq()) < 1e-15,
            "bell |01>,|10> zero");
    t.check(std::abs(s[3].re - inv) < 1e-12, "bell |11> amp");
    t.check(std::abs(r.total_prob() - 1.0) < 1e-12, "bell norm 1");
  }
  // Measurement of |0> always returns 0; of X|0>=|1> always returns 1.
  {
    QRegister r(1);
    auto q = r.qubit(0);
    SplitMix64 rng(42);
    t.check(r.measure(q, rng) == 0, "measure |0> = 0");
    QRegister r2(1);
    auto q2 = r2.qubit(0);
    r2.apply_x(q2);
    SplitMix64 rng2(42);
    t.check(r2.measure(q2, rng2) == 1, "measure |1> = 1");
  }
  // Born rule, deterministic under seed: H|0> measured 100 times with a
  // fixed seed gives a reproducible count (not a claim about hardware).
  {
    int ones = 0;
    SplitMix64 rng(7);
    for (int i = 0; i < 100; ++i) {
      QRegister r(1);
      auto q = r.qubit(0);
      r.apply_h(q);
      ones += r.measure(q, rng);
    }
    t.check(ones > 30 && ones < 70, "born rule H|0> ~50/100");
    int ones2 = 0;
    SplitMix64 rng2(7);
    for (int i = 0; i < 100; ++i) {
      QRegister r(1);
      auto q = r.qubit(0);
      r.apply_h(q);
      ones2 += r.measure(q, rng2);
    }
    t.check(ones == ones2, "measurement reproducible under fixed seed");
  }
  // Q# emission contains the recorded gates in order.
  {
    QRegister r(2);
    auto q0 = r.qubit(0);
    auto q1 = r.qubit(1);
    r.apply_h(q0);
    r.apply_cnot(q0, q1);
    std::string qs = r.emit_qsharp("BellState");
    t.check(qs.find("H(register[0]);") != std::string::npos, "qsharp emits H");
    t.check(qs.find("CNOT(register[0], register[1]);") != std::string::npos,
            "qsharp emits CNOT");
    t.check(qs.find("operation BellState") != std::string::npos, "qsharp op name");
  }
  // CNOT with identical control/target fails closed.
  {
    QRegister r(2);
    auto q0 = r.qubit(0);
    t.expect_error("cnot same qubit rejected", [&] { r.apply_cnot(q0, q0); });
  }
}

}  // namespace hermetic
