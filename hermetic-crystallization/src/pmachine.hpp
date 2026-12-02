// Hermetic Crystallization — P-machine.
// Canonical classical abstract machine: a typed stack machine with an
// explicit memory model, control flow, function invocation, array
// operations and explicit failure states. Deterministic reference
// interpreter: same program, same outcome, every run. No randomness,
// no wall clock, no hidden state.
//
// This is a first-principles P-machine built from the mandate's
// primitives. The authentic Cory P-machine model was NOT recovered
// (no location found on this machine); this machine is NOT presented
// as that model. Liability registered in the unified debt ledger.
//
// Instruction set (stack effects documented; a = top after pop order):
//   LIT n    : push n
//   LOD s    : push mem[s]              (load local slot)
//   STO s    : pop v; mem[s] = v        (store local slot)
//   ADD/SUB/MUL : pop b, pop a; push a op b (overflow-checked)
//   DIV/MOD  : pop b, pop a; push a/b, a%b (b==0 fails closed)
//   NEG      : pop a; push -a
//   EQ/NE/LT/LE/GT/GE : pop b, pop a; push (a cmp b) ? 1 : 0
//   JMP a    : pc = a
//   JZ a     : pop v; if v == 0 pc = a
//   CALL a   : push return pc; pc = a
//   RET      : pc = pop return address
//   HALT     : stop, outcome Ok
//   PRINT    : pop v; append v to output
//   DUP/DROP/SWAP : stack manipulation
//   ALOAD    : pop i, pop base; push mem[base+1+i] (bounds-checked)
//   ASTORE   : pop v, pop i, pop base; mem[base+1+i] = v
//   ALEN     : pop base; push mem[base] (array length)
// Array memory layout: mem[base] = length, mem[base+1..base+len] = elements.
#pragma once

#include <cstddef>
#include <string>
#include <vector>

#include "common.hpp"

namespace hermetic {

enum class Op {
  LIT, LOD, STO, ADD, SUB, MUL, DIV, MOD, NEG,
  EQ, NE, LT, LE, GT, GE, JMP, JZ, CALL, RET, HALT,
  PRINT, DUP, DROP, SWAP, ALOAD, ASTORE, ALEN
};

inline const char* op_name(Op op) {
  switch (op) {
    case Op::LIT: return "LIT";
    case Op::LOD: return "LOD";
    case Op::STO: return "STO";
    case Op::ADD: return "ADD";
    case Op::SUB: return "SUB";
    case Op::MUL: return "MUL";
    case Op::DIV: return "DIV";
    case Op::MOD: return "MOD";
    case Op::NEG: return "NEG";
    case Op::EQ: return "EQ";
    case Op::NE: return "NE";
    case Op::LT: return "LT";
    case Op::LE: return "LE";
    case Op::GT: return "GT";
    case Op::GE: return "GE";
    case Op::JMP: return "JMP";
    case Op::JZ: return "JZ";
    case Op::CALL: return "CALL";
    case Op::RET: return "RET";
    case Op::HALT: return "HALT";
    case Op::PRINT: return "PRINT";
    case Op::DUP: return "DUP";
    case Op::DROP: return "DROP";
    case Op::SWAP: return "SWAP";
    case Op::ALOAD: return "ALOAD";
    case Op::ASTORE: return "ASTORE";
    case Op::ALEN: return "ALEN";
  }
  return "?";
}

// line: source location (1-based) of the originating construct, 0 = generated.
struct Instr {
  Op op;
  std::int64_t arg = 0;
  int line = 0;
};

enum class Fail {
  None, StackUnderflow, StackOverflow, DivByZero, BadAddress,
  BadJump, CallUnderflow, StepLimit, NotHalted, ArithOverflow
};

inline const char* fail_name(Fail f) {
  switch (f) {
    case Fail::None: return "None";
    case Fail::StackUnderflow: return "StackUnderflow";
    case Fail::StackOverflow: return "StackOverflow";
    case Fail::DivByZero: return "DivByZero";
    case Fail::BadAddress: return "BadAddress";
    case Fail::BadJump: return "BadJump";
    case Fail::CallUnderflow: return "CallUnderflow";
    case Fail::StepLimit: return "StepLimit";
    case Fail::NotHalted: return "NotHalted";
    case Fail::ArithOverflow: return "ArithOverflow";
  }
  return "?";
}

struct Outcome {
  bool ok = false;
  Fail fail = Fail::None;
  std::size_t fail_pc = 0;
  std::string message;
  std::vector<std::int64_t> output;
  std::vector<std::int64_t> stack;   // final stack, for inspection
  std::vector<std::int64_t> memory;  // final memory, for inspection
  std::int64_t steps = 0;
};

class Machine {
 public:
  static constexpr std::size_t kMemSize = 4096;
  static constexpr std::size_t kStackMax = 1024;
  static constexpr std::size_t kCallMax = 256;

  Outcome run(const std::vector<Instr>& code, std::int64_t max_steps = 100000) const {
    Outcome out;
    std::vector<std::int64_t> mem(kMemSize, 0);
    std::vector<std::int64_t> stack;
    std::vector<std::int64_t> calls;
    std::size_t pc = 0;
    auto fail = [&](Fail f, std::size_t at, const std::string& msg) {
      out.ok = false;
      out.fail = f;
      out.fail_pc = at;
      out.message = msg;
      out.stack = stack;
      out.memory = mem;
      out.steps = steps_;
      return out;
    };
    steps_ = 0;
    while (true) {
      if (steps_ >= max_steps) return fail(Fail::StepLimit, pc, "step limit reached");
      if (pc >= code.size()) return fail(Fail::BadJump, pc, "pc ran off the end of code");
      const Instr& in = code[pc];
      ++steps_;
      auto pop = [&]() -> std::int64_t {
        if (stack.empty()) throw Fail::StackUnderflow;
        std::int64_t v = stack.back();
        stack.pop_back();
        return v;
      };
      auto push = [&](std::int64_t v) {
        if (stack.size() >= kStackMax) throw Fail::StackOverflow;
        stack.push_back(v);
      };
      std::size_t cur = pc;
      ++pc;  // default: fall through
      try {
        switch (in.op) {
          case Op::LIT: push(in.arg); break;
          case Op::LOD: {
            if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= kMemSize)
              return fail(Fail::BadAddress, cur, "LOD address out of memory");
            push(mem[static_cast<std::size_t>(in.arg)]);
            break;
          }
          case Op::STO: {
            if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= kMemSize)
              return fail(Fail::BadAddress, cur, "STO address out of memory");
            mem[static_cast<std::size_t>(in.arg)] = pop();
            break;
          }
          case Op::ADD: { std::int64_t b = pop(), a = pop(); push(checked_add(a, b)); break; }
          case Op::SUB: { std::int64_t b = pop(), a = pop(); push(checked_sub(a, b)); break; }
          case Op::MUL: { std::int64_t b = pop(), a = pop(); push(checked_mul(a, b)); break; }
          case Op::DIV: {
            std::int64_t b = pop(), a = pop();
            if (b == 0) return fail(Fail::DivByZero, cur, "division by zero");
            if (a == INT64_MIN && b == -1) return fail(Fail::ArithOverflow, cur, "INT64_MIN / -1");
            push(a / b);
            break;
          }
          case Op::MOD: {
            std::int64_t b = pop(), a = pop();
            if (b == 0) return fail(Fail::DivByZero, cur, "modulo by zero");
            if (a == INT64_MIN && b == -1) return fail(Fail::ArithOverflow, cur, "INT64_MIN % -1");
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
          case Op::JMP: {
            if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= code.size())
              return fail(Fail::BadJump, cur, "JMP target outside code");
            pc = static_cast<std::size_t>(in.arg);
            break;
          }
          case Op::JZ: {
            std::int64_t v = pop();
            if (v == 0) {
              if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= code.size())
                return fail(Fail::BadJump, cur, "JZ target outside code");
              pc = static_cast<std::size_t>(in.arg);
            }
            break;
          }
          case Op::CALL: {
            if (in.arg < 0 || static_cast<std::size_t>(in.arg) >= code.size())
              return fail(Fail::BadJump, cur, "CALL target outside code");
            if (calls.size() >= kCallMax) return fail(Fail::CallUnderflow, cur, "call stack overflow");
            calls.push_back(static_cast<std::int64_t>(pc));
            pc = static_cast<std::size_t>(in.arg);
            break;
          }
          case Op::RET: {
            if (calls.empty()) return fail(Fail::CallUnderflow, cur, "RET with empty call stack");
            std::int64_t ret = calls.back();
            calls.pop_back();
            pc = static_cast<std::size_t>(ret);
            break;
          }
          case Op::HALT:
            out.ok = true;
            out.fail = Fail::None;
            out.stack = stack;
            out.memory = mem;
            out.steps = steps_;
            return out;
          case Op::PRINT: out.output.push_back(pop()); break;
          case Op::DUP: {
            if (stack.empty()) throw Fail::StackUnderflow;
            push(stack.back());
            break;
          }
          case Op::DROP: (void)pop(); break;
          case Op::SWAP: {
            std::int64_t b = pop(), a = pop();
            push(b);
            push(a);
            break;
          }
          case Op::ALOAD: {
            std::int64_t idx = pop(), base = pop();
            if (base < 0 || static_cast<std::size_t>(base) >= kMemSize)
              return fail(Fail::BadAddress, cur, "ALOAD base out of memory");
            std::int64_t len = mem[static_cast<std::size_t>(base)];
            if (idx < 0 || idx >= len)
              return fail(Fail::BadAddress, cur, "ALOAD index out of bounds");
            // FRACTURE fix: the cell base+1+idx must itself lie inside memory.
            // A forged length cell (len up to INT64_MAX) previously let an
            // in-range idx address past the 4096-cell memory unchecked.
            if (idx >= static_cast<std::int64_t>(kMemSize - static_cast<std::size_t>(base) - 1))
              return fail(Fail::BadAddress, cur, "ALOAD cell outside memory");
            push(mem[static_cast<std::size_t>(base) + 1 + static_cast<std::size_t>(idx)]);
            break;
          }
          case Op::ASTORE: {
            std::int64_t v = pop(), idx = pop(), base = pop();
            if (base < 0 || static_cast<std::size_t>(base) >= kMemSize)
              return fail(Fail::BadAddress, cur, "ASTORE base out of memory");
            std::int64_t len = mem[static_cast<std::size_t>(base)];
            if (idx < 0 || idx >= len)
              return fail(Fail::BadAddress, cur, "ASTORE index out of bounds");
            // FRACTURE fix: same forged-length hole as ALOAD (see above).
            if (idx >= static_cast<std::int64_t>(kMemSize - static_cast<std::size_t>(base) - 1))
              return fail(Fail::BadAddress, cur, "ASTORE cell outside memory");
            mem[static_cast<std::size_t>(base) + 1 + static_cast<std::size_t>(idx)] = v;
            break;
          }
          case Op::ALEN: {
            std::int64_t base = pop();
            if (base < 0 || static_cast<std::size_t>(base) >= kMemSize)
              return fail(Fail::BadAddress, cur, "ALEN base out of memory");
            push(mem[static_cast<std::size_t>(base)]);
            break;
          }
        }
      } catch (const Fail& f) {
        return fail(f, cur, std::string("stack fault: ") + fail_name(f));
      } catch (const Error& e) {
        return fail(Fail::ArithOverflow, cur, e.what());
      }
    }
  }

  static std::string disassemble(const std::vector<Instr>& code) {
    std::string s;
    for (std::size_t i = 0; i < code.size(); ++i) {
      s += std::to_string(i) + ": " + op_name(code[i].op);
      if (code[i].op == Op::LIT || code[i].op == Op::LOD || code[i].op == Op::STO ||
          code[i].op == Op::JMP || code[i].op == Op::JZ || code[i].op == Op::CALL)
        s += " " + std::to_string(code[i].arg);
      if (code[i].line > 0) s += "   ; line " + std::to_string(code[i].line);
      s += "\n";
    }
    return s;
  }

 private:
  mutable std::int64_t steps_ = 0;
};

inline void selftest_pmachine(T& t) {
  Machine m;
  // 2 + 3 * 4 = 14.
  {
    std::vector<Instr> c = {{Op::LIT, 2}, {Op::LIT, 3}, {Op::LIT, 4},
                            {Op::MUL}, {Op::ADD}, {Op::PRINT}, {Op::HALT}};
    Outcome o = m.run(c);
    t.check(o.ok && o.output == std::vector<std::int64_t>({14}), "pmachine 2+3*4=14");
  }
  // Division by zero fails closed with the exact failure.
  {
    std::vector<Instr> c = {{Op::LIT, 1}, {Op::LIT, 0}, {Op::DIV}, {Op::HALT}};
    Outcome o = m.run(c);
    t.check(!o.ok && o.fail == Fail::DivByZero, "pmachine div by zero fails closed");
  }
  // PRINT on an empty stack fails closed.
  {
    std::vector<Instr> c = {{Op::PRINT}, {Op::HALT}};
    Outcome o = m.run(c);
    t.check(!o.ok && o.fail == Fail::StackUnderflow, "pmachine print underflow fails closed");
  }
  // CALL/RET: subroutine doubles its argument. Stack: push 21, call, print -> 42.
  {
    // 0: LIT 21, 1: CALL 4, 2: PRINT, 3: HALT, 4: LIT 2, 5: MUL, 6: RET
    std::vector<Instr> c = {{Op::LIT, 21}, {Op::CALL, 4}, {Op::PRINT}, {Op::HALT},
                            {Op::LIT, 2}, {Op::MUL}, {Op::RET}};
    Outcome o = m.run(c);
    t.check(o.ok && o.output == std::vector<std::int64_t>({42}), "pmachine call/ret 21*2=42");
  }
  // RET with an empty call stack fails closed.
  {
    std::vector<Instr> c = {{Op::RET}, {Op::HALT}};
    Outcome o = m.run(c);
    t.check(!o.ok && o.fail == Fail::CallUnderflow, "pmachine bare RET fails closed");
  }
  // JMP outside code fails closed.
  {
    std::vector<Instr> c = {{Op::JMP, 99}, {Op::HALT}};
    Outcome o = m.run(c);
    t.check(!o.ok && o.fail == Fail::BadJump, "pmachine bad jump fails closed");
  }
  // Array: store length 3 + elements at base 100, load a[1] -> 20.
  {
    std::vector<Instr> c = {
        {Op::LIT, 100}, {Op::LIT, 3}, {Op::STO, 100},
        {Op::LIT, 100}, {Op::LIT, 0}, {Op::LIT, 10}, {Op::ASTORE},
        {Op::LIT, 100}, {Op::LIT, 1}, {Op::LIT, 20}, {Op::ASTORE},
        {Op::LIT, 100}, {Op::LIT, 2}, {Op::LIT, 30}, {Op::ASTORE},
        {Op::LIT, 100}, {Op::LIT, 1}, {Op::ALOAD}, {Op::PRINT},
        {Op::LIT, 100}, {Op::ALEN}, {Op::PRINT}, {Op::HALT}};
    Outcome o = m.run(c);
    t.check(o.ok && o.output == std::vector<std::int64_t>({20, 3}), "pmachine array load/len");
  }
  // ALOAD out of bounds fails closed.
  {
    std::vector<Instr> c = {{Op::LIT, 100}, {Op::LIT, 1}, {Op::STO, 100},
                            {Op::LIT, 100}, {Op::LIT, 5}, {Op::ALOAD}, {Op::HALT}};
    Outcome o = m.run(c);
    t.check(!o.ok && o.fail == Fail::BadAddress, "pmachine aload OOB fails closed");
  }
  // int64 overflow fails closed, never wraps.
  {
    std::vector<Instr> c = {{Op::LIT, INT64_MAX}, {Op::LIT, 1}, {Op::ADD}, {Op::HALT}};
    Outcome o = m.run(c);
    t.check(!o.ok && o.fail == Fail::ArithOverflow, "pmachine add overflow fails closed");
  }
  // Loop: sum 1..10 with JZ/JMP -> 55. Deterministic across runs.
  {
    // slots: 0 = i, 1 = acc. 0:LIT 1,1:STO 0, 2:LIT 0,3:STO 1,
    // 4:LOD 0, 5:LIT 11, 6:LT, 7:JZ 18, 8:LOD 1, 9:LOD 0, 10:ADD, 11:STO 1,
    // 12:LOD 0, 13:LIT 1, 14:ADD, 15:STO 0, 16:JMP 4, 17:(pad), 18:LOD 1, 19:PRINT, 20:HALT
    std::vector<Instr> c = {
        {Op::LIT, 1}, {Op::STO, 0}, {Op::LIT, 0}, {Op::STO, 1},
        {Op::LOD, 0}, {Op::LIT, 11}, {Op::LT}, {Op::JZ, 18},
        {Op::LOD, 1}, {Op::LOD, 0}, {Op::ADD}, {Op::STO, 1},
        {Op::LOD, 0}, {Op::LIT, 1}, {Op::ADD}, {Op::STO, 0},
        {Op::JMP, 4}, {Op::LIT, 0},
        {Op::LOD, 1}, {Op::PRINT}, {Op::HALT}};
    Outcome o1 = m.run(c);
    Outcome o2 = m.run(c);
    t.check(o1.ok && o1.output == std::vector<std::int64_t>({55}), "pmachine loop sum 1..10=55");
    t.check(o2.output == o1.output && o2.steps == o1.steps, "pmachine deterministic rerun");
  }
  // Running off the end without HALT fails closed.
  {
    std::vector<Instr> c = {{Op::LIT, 1}};
    Outcome o = m.run(c);
    t.check(!o.ok && o.fail == Fail::BadJump, "pmachine missing HALT fails closed");
  }
}

}  // namespace hermetic
