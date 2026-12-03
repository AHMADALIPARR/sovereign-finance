// Phase 11.B differential-harness C++ leg (test-only).
// Usage: differential <program.pm>
// Reads one "OP arg" per line (op names as in hermetic::op_name),
// runs it on the real hermetic::Machine from
// hermetic-crystallization/src/pmachine.hpp, and prints:
//   OUTCOME ok            (or OUTCOME FAIL:<FailName>)
//   OUTPUT <v1> <v2> ...  (PRINT values, in order)
//   STEPS <n>
//   FAIL_PC <pc>          (only on failure)
// Exit 0 when the machine halts cleanly (ok), 1 on machine failure,
// 2 on usage/parse error. A machine failure is a *result*, not a
// harness error: the harness script compares OUTCOME against the
// fixture's expected outcome.
#include <cstdint>
#include <fstream>
#include <iostream>
#include <map>
#include <sstream>
#include <string>
#include <vector>

#include "pmachine.hpp"

using namespace hermetic;

static const std::map<std::string, Op> kOps = {
    {"LIT", Op::LIT},   {"LOD", Op::LOD},     {"STO", Op::STO},
    {"ADD", Op::ADD},   {"SUB", Op::SUB},     {"MUL", Op::MUL},
    {"DIV", Op::DIV},   {"MOD", Op::MOD},     {"NEG", Op::NEG},
    {"EQ", Op::EQ},     {"NE", Op::NE},       {"LT", Op::LT},
    {"LE", Op::LE},     {"GT", Op::GT},       {"GE", Op::GE},
    {"JMP", Op::JMP},   {"JZ", Op::JZ},       {"CALL", Op::CALL},
    {"RET", Op::RET},   {"HALT", Op::HALT},   {"PRINT", Op::PRINT},
    {"DUP", Op::DUP},   {"DROP", Op::DROP},   {"SWAP", Op::SWAP},
    {"ALOAD", Op::ALOAD}, {"ASTORE", Op::ASTORE}, {"ALEN", Op::ALEN},
};

int main(int argc, char** argv) {
  if (argc != 2) {
    std::cerr << "usage: differential <program.pm>\n";
    return 2;
  }
  std::ifstream in(argv[1]);
  if (!in) {
    std::cerr << "cannot open " << argv[1] << "\n";
    return 2;
  }
  std::vector<Instr> code;
  std::string line;
  while (std::getline(in, line)) {
    if (line.empty()) continue;
    std::istringstream ss(line);
    std::string name;
    std::int64_t arg = 0;
    if (!(ss >> name)) {
      std::cerr << "parse error: empty line\n";
      return 2;
    }
    auto it = kOps.find(name);
    if (it == kOps.end()) {
      std::cerr << "parse error: unknown op " << name << "\n";
      return 2;
    }
    ss >> arg;  // arg defaults to 0 when absent
    code.push_back(Instr{it->second, arg, 0});
  }
  Machine m;
  Outcome o = m.run(code);
  if (o.ok) {
    std::cout << "OUTCOME ok\nOUTPUT";
    for (std::int64_t v : o.output) std::cout << " " << v;
    std::cout << "\nSTEPS " << o.steps << "\n";
    return 0;
  }
  std::cout << "OUTCOME FAIL:" << fail_name(o.fail) << "\n";
  std::cout << "FAIL_PC " << o.fail_pc << "\n";
  std::cout << "MESSAGE " << o.message << "\n";
  std::cout << "STEPS " << o.steps << "\n";
  return 1;
}
