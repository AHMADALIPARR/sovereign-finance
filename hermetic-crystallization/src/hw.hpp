// Hermetic Crystallization — NaNd Sharp role: hardware description.
// Boolean primitives built from NAND only, combinational circuits,
// clocked registers, memory interfaces, and a P-machine computational
// core simulated in clock cycles. This is SIMULATION of hardware
// behavior against the abstract machine specification. It is not
// synthesized hardware, not FPGA validation, and not silicon.
#pragma once

#include <cstddef>
#include <cstdint>
#include <string>
#include <utility>
#include <vector>

#include "bits.hpp"
#include "common.hpp"
#include "pmachine.hpp"

namespace hermetic {

struct HalfSum {
  bool sum;
  bool carry;
};
inline HalfSum half_adder(bool a, bool b) {
  return HalfSum{xor_b(a, b), and_b(a, b)};
}
struct FullSum {
  bool sum;
  bool carry;
};
inline FullSum full_adder(bool a, bool b, bool cin) {
  bool s1 = xor_b(a, b);
  bool sum = xor_b(s1, cin);
  bool cout = or_b(and_b(a, b), and_b(cin, s1));
  return FullSum{sum, cout};
}

// n-bit ripple-carry adder over LSB-first bit vectors.
inline std::pair<std::vector<bool>, bool> ripple_adder(const std::vector<bool>& a,
                                                       const std::vector<bool>& b,
                                                       bool cin = false) {
  if (a.size() != b.size()) throw Error("ripple adder width mismatch");
  std::vector<bool> sum(a.size());
  bool carry = cin;
  for (std::size_t i = 0; i < a.size(); ++i) {
    FullSum f = full_adder(a[i], b[i], carry);
    sum[i] = f.sum;
    carry = f.carry;
  }
  return {sum, carry};
}

inline std::vector<bool> int_to_bits(std::uint64_t v, std::size_t width) {
  std::vector<bool> bits(width);
  for (std::size_t i = 0; i < width; ++i) bits[i] = ((v >> i) & 1) != 0;
  return bits;
}
inline std::uint64_t bits_to_int(const std::vector<bool>& bits) {
  std::uint64_t v = 0;
  for (std::size_t i = 0; i < bits.size(); ++i)
    if (bits[i]) v |= (std::uint64_t(1) << i);
  return v;
}

// D flip-flop, behavioral clocked model: on tick(d) the output takes d;
// hold() leaves the output unchanged. Explicit clock, no hidden timing.
class DFlipFlop {
 public:
  void tick(bool d) { q_ = d; }
  void hold() {}
  bool q() const { return q_; }

 private:
  bool q_ = false;
};

class Register {
 public:
  explicit Register(std::size_t width) : bits_(width, false) {}
  void load(const std::vector<bool>& data) {
    if (data.size() != bits_.size()) throw Error("register width mismatch on load");
    bits_ = data;
  }
  const std::vector<bool>& read() const { return bits_; }
  std::size_t width() const { return bits_.size(); }

 private:
  std::vector<bool> bits_;
};

class Ram {
 public:
  explicit Ram(std::size_t cells) : cells_(cells, 0) {}
  void write(std::size_t addr, std::int64_t v) {
    if (addr >= cells_.size()) throw Error("RAM write address out of range");
    cells_[addr] = v;
  }
  std::int64_t read(std::size_t addr) const {
    if (addr >= cells_.size()) throw Error("RAM read address out of range");
    return cells_[addr];
  }
  std::size_t size() const { return cells_.size(); }

 private:
  std::vector<std::int64_t> cells_;
};

// PCore: the P-machine computational core simulated in clock cycles.
// Each instruction consumes a documented cycle cost; observable state
// (output, stack, memory, failure) must agree with the reference
// Machine on every program. verify_agreement() checks exactly that.
class PCore {
 public:
  static int cycle_cost(Op op) {
    switch (op) {
      case Op::LIT: case Op::ADD: case Op::SUB: case Op::NEG:
      case Op::EQ: case Op::NE: case Op::LT: case Op::LE: case Op::GT: case Op::GE:
      case Op::JMP: case Op::HALT: case Op::PRINT: case Op::DUP: case Op::DROP:
      case Op::SWAP:
        return 1;
      case Op::LOD: case Op::STO: case Op::JZ: case Op::CALL: case Op::RET:
      case Op::ALEN:
        return 2;
      case Op::MUL: case Op::ALOAD: case Op::ASTORE:
        return 3;
      case Op::DIV: case Op::MOD:
        return 8;
    }
    return 1;
  }

  struct CoreOutcome {
    bool ok = false;
    Fail fail = Fail::None;
    std::vector<std::int64_t> output;
    std::vector<std::int64_t> stack;
    std::vector<std::int64_t> memory;
    std::int64_t cycles = 0;
    std::int64_t steps = 0;
  };

  CoreOutcome run(const std::vector<Instr>& code, std::int64_t max_cycles = 1000000) const {
    CoreOutcome out;
    std::vector<std::int64_t> mem(Machine::kMemSize, 0);
    std::vector<std::int64_t> stack;
    std::vector<std::int64_t> calls;
    std::size_t pc = 0;
    std::int64_t cycles = 0;
    std::int64_t steps = 0;
    auto finish = [&](bool ok, Fail f) {
      out.ok = ok;
      out.fail = f;
      out.output = output_;
      out.stack = stack;
      out.memory = mem;
      out.cycles = cycles;
      out.steps = steps;
      return out;
    };
    output_.clear();
    while (true) {
      if (pc >= code.size()) return finish(false, Fail::BadJump);
      const Instr& in = code[pc];
      cycles += cycle_cost(in.op);
      if (cycles > max_cycles) return finish(false, Fail::StepLimit);
      ++steps;
      std::size_t cur = pc;
      ++pc;
      auto pop = [&]() -> std::int64_t {
        if (stack.empty()) throw Fail::StackUnderflow;
        std::int64_t v = stack.back();
        stack.pop_back();
        return v;
      };
      auto push = [&](std::int64_t v) {
        if (stack.size() >= Machine::kStackMax) throw Fail::StackOverflow;
        stack.push_back(v);
      };
      try {
        switch (in.op) {
          case Op::LIT: push(in.arg); break;
          case Op::LOD:
            if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= Machine::kMemSize)
              return finish(false, Fail::BadAddress);
            push(mem[static_cast<std::size_t>(in.arg)]);
            break;
          case Op::STO:
            if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= Machine::kMemSize)
              return finish(false, Fail::BadAddress);
            mem[static_cast<std::size_t>(in.arg)] = pop();
            break;
          case Op::ADD: { std::int64_t b = pop(), a = pop(); push(checked_add(a, b)); break; }
          case Op::SUB: { std::int64_t b = pop(), a = pop(); push(checked_sub(a, b)); break; }
          case Op::MUL: { std::int64_t b = pop(), a = pop(); push(checked_mul(a, b)); break; }
          case Op::DIV: {
            std::int64_t b = pop(), a = pop();
            if (b == 0) return finish(false, Fail::DivByZero);
            if (a == INT64_MIN && b == -1) return finish(false, Fail::ArithOverflow);
            push(a / b);
            break;
          }
          case Op::MOD: {
            std::int64_t b = pop(), a = pop();
            if (b == 0) return finish(false, Fail::DivByZero);
            if (a == INT64_MIN && b == -1) return finish(false, Fail::ArithOverflow);
            push(a % b);
            break;
          }
          case Op::NEG: push(checked_neg(pop())); break;
          case Op::EQ: { std::int64_t b = pop(), a = pop(); push(a == b ? 1 : 0); break; }
          case Op::NE: { std::int64_t b = pop(), a = pop(); push(a != b ? 1 : 0); break; }
          case Op::LT: { std::int64_t b = pop(), a = pop(); push(a < b ? 1 : 0); break; }
          case Op::LE: { std::int64_t b = pop(), a = pop(); push(a <= b ? 1 : 0); break; }
          case Op::GT: { std::int64_t b = pop(), a = pop(); push(a > b ? 1 : 0); break; }
          case Op::GE: { std::int64_t b = pop(), a = pop(); push(a >= b ? 1 : 0); break; }
          case Op::JMP:
            if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= code.size())
              return finish(false, Fail::BadJump);
            pc = static_cast<std::size_t>(in.arg);
            break;
          case Op::JZ: {
            std::int64_t v = pop();
            if (v == 0) {
              if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= code.size())
                return finish(false, Fail::BadJump);
              pc = static_cast<std::size_t>(in.arg);
            }
            break;
          }
          case Op::CALL:
            if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= code.size())
              return finish(false, Fail::BadJump);
            if (calls.size() >= Machine::kCallMax) return finish(false, Fail::CallUnderflow);
            calls.push_back(static_cast<std::int64_t>(pc));
            pc = static_cast<std::size_t>(in.arg);
            break;
          case Op::RET:
            if (calls.empty()) return finish(false, Fail::CallUnderflow);
            pc = static_cast<std::size_t>(calls.back());
            calls.pop_back();
            break;
          case Op::HALT: return finish(true, Fail::None);
          case Op::PRINT: output_.push_back(pop()); break;
          case Op::DUP:
            if (stack.empty()) throw Fail::StackUnderflow;
            push(stack.back());
            break;
          case Op::DROP: (void)pop(); break;
          case Op::SWAP: {
            std::int64_t b = pop(), a = pop();
            push(b);
            push(a);
            break;
          }
          case Op::ALOAD: {
            std::int64_t idx = pop(), base = pop();
            if (base < 0 || static_cast<std::size_t>(base) >= Machine::kMemSize)
              return finish(false, Fail::BadAddress);
            std::int64_t len = mem[static_cast<std::size_t>(base)];
            if (idx < 0 || idx >= len) return finish(false, Fail::BadAddress);
            // FRACTURE fix: same forged-length hole as the reference Machine
            // (see src/pmachine.hpp ALOAD): the cell itself must be in memory.
            if (idx >= static_cast<std::int64_t>(Machine::kMemSize -
                                                  static_cast<std::size_t>(base) - 1))
              return finish(false, Fail::BadAddress);
            push(mem[static_cast<std::size_t>(base) + 1 + static_cast<std::size_t>(idx)]);
            break;
          }
          case Op::ASTORE: {
            std::int64_t v = pop(), idx = pop(), base = pop();
            if (base < 0 || static_cast<std::size_t>(base) >= Machine::kMemSize)
              return finish(false, Fail::BadAddress);
            std::int64_t len = mem[static_cast<std::size_t>(base)];
            if (idx < 0 || idx >= len) return finish(false, Fail::BadAddress);
            // FRACTURE fix: same forged-length hole as ALOAD (see above).
            if (idx >= static_cast<std::int64_t>(Machine::kMemSize -
                                                  static_cast<std::size_t>(base) - 1))
              return finish(false, Fail::BadAddress);
            mem[static_cast<std::size_t>(base) + 1 + static_cast<std::size_t>(idx)] = v;
            break;
          }
          case Op::ALEN: {
            std::int64_t base = pop();
            if (base < 0 || static_cast<std::size_t>(base) >= Machine::kMemSize)
              return finish(false, Fail::BadAddress);
            push(mem[static_cast<std::size_t>(base)]);
            break;
          }
        }
      } catch (const Fail& f) {
        return finish(false, f);
      } catch (const Error&) {
        return finish(false, Fail::ArithOverflow);
      }
      (void)cur;
    }
  }

  // Simulation agreement: PCore observable state must equal the reference
  // Machine observable state on the same program, including failures.
  static bool verify_agreement(const std::vector<Instr>& code, std::string* detail) {
    Machine m;
    Outcome ref = m.run(code);
    PCore core;
    CoreOutcome sim = core.run(code);
    if (ref.ok != sim.ok || ref.fail != sim.fail) {
      if (detail) *detail = std::string("ok/fail mismatch: ref=") + fail_name(ref.fail) +
                            " sim=" + fail_name(sim.fail);
      return false;
    }
    if (ref.output != sim.output) {
      if (detail) *detail = "output mismatch";
      return false;
    }
    if (ref.stack != sim.stack) {
      if (detail) *detail = "final stack mismatch";
      return false;
    }
    if (ref.memory != sim.memory) {
      if (detail) *detail = "final memory mismatch";
      return false;
    }
    if (detail) *detail = "agreement: steps=" + std::to_string(ref.steps) +
                          " cycles=" + std::to_string(sim.cycles);
    return true;
  }

 private:
  mutable std::vector<std::int64_t> output_;
};

inline void selftest_hw(T& t) {
  for (bool a : {false, true})
    for (bool b : {false, true}) {
      HalfSum h = half_adder(a, b);
      t.check(h.sum == (a != b) && h.carry == (a && b), "half adder table");
    }
  for (bool a : {false, true})
    for (bool b : {false, true})
      for (bool c : {false, true}) {
        FullSum f = full_adder(a, b, c);
        int n = (a ? 1 : 0) + (b ? 1 : 0) + (c ? 1 : 0);
        t.check(f.sum == ((n % 2) == 1) && f.carry == (n >= 2), "full adder table");
      }
  {
    auto [sum, cout] = ripple_adder(int_to_bits(0xA5, 8), int_to_bits(0x3C, 8));
    t.check(bits_to_int(sum) == 0xE1 && cout == false, "ripple 0xA5+0x3C=0xE1");
  }
  {
    auto [sum, cout] = ripple_adder(int_to_bits(0xFF, 8), int_to_bits(0x01, 8));
    t.check(bits_to_int(sum) == 0x00 && cout == true, "ripple 0xFF+0x01 carry out");
  }
  {
    DFlipFlop d;
    d.tick(true);
    t.check(d.q() == true, "dff tick loads 1");
    d.hold();
    t.check(d.q() == true, "dff hold keeps 1");
    d.tick(false);
    t.check(d.q() == false, "dff tick loads 0");
  }
  {
    Register r(8);
    r.load(int_to_bits(0x5A, 8));
    t.check(bits_to_int(r.read()) == 0x5A, "register load/read 0x5A");
    t.expect_error("register width mismatch rejected",
                   [&] { r.load(int_to_bits(1, 4)); });
  }
  {
    Ram ram(16);
    ram.write(3, 42);
    t.check(ram.read(3) == 42, "ram write/read");
    t.expect_error("ram OOB read rejected", [&] { (void)ram.read(16); });
    t.expect_error("ram OOB write rejected", [&] { ram.write(16, 1); });
  }
  {
    std::vector<Instr> loop = {
        {Op::LIT, 1}, {Op::STO, 0}, {Op::LIT, 0}, {Op::STO, 1},
        {Op::LOD, 0}, {Op::LIT, 11}, {Op::LT}, {Op::JZ, 18},
        {Op::LOD, 1}, {Op::LOD, 0}, {Op::ADD}, {Op::STO, 1},
        {Op::LOD, 0}, {Op::LIT, 1}, {Op::ADD}, {Op::STO, 0},
        {Op::JMP, 4}, {Op::LIT, 0},
        {Op::LOD, 1}, {Op::PRINT}, {Op::HALT}};
    std::string detail;
    t.check(PCore::verify_agreement(loop, &detail), ("pcore agreement loop: " + detail).c_str());
    std::vector<Instr> div0 = {{Op::LIT, 1}, {Op::LIT, 0}, {Op::DIV}, {Op::HALT}};
    t.check(PCore::verify_agreement(div0, &detail), ("pcore agreement div0: " + detail).c_str());
    std::vector<Instr> call = {{Op::LIT, 21}, {Op::CALL, 4}, {Op::PRINT}, {Op::HALT},
                               {Op::LIT, 2}, {Op::MUL}, {Op::RET}};
    t.check(PCore::verify_agreement(call, &detail), ("pcore agreement call: " + detail).c_str());
  }
}

}  // namespace hermetic
