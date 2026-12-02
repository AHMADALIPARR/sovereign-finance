// Hermetic Crystallization — driver.
// Commands:
//   hermetic selftest            run every module selftest + fixtures, write receipt
//   hermetic run <file.hao>      compile and run a Hermetic program
//   hermetic dis <file.hao>      print P-machine disassembly
//   hermetic emit-qsharp         emit the Bell-state Q# backend file
//   hermetic hash <file...>      print SHA-256 of each file
//   hermetic record <kind> <file>  append an evidence receipt
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

#include "array.hpp"
#include "bits.hpp"
#include "debt.hpp"
#include "evidence.hpp"
#include "grammar.hpp"
#include "hw.hpp"
#include "pmachine.hpp"
#include "qlambda.hpp"
#include "rational.hpp"
#include "symbolic.hpp"

using namespace hermetic;

static std::string read_file(const std::string& path) {
  std::ifstream in(path);
  if (!in) throw Error("cannot open file '" + path + "'");
  std::stringstream ss;
  ss << in.rdbuf();
  return ss.str();
}

static int cmd_selftest() {
  T t;
  selftest_bits(t);
  selftest_rational(t);
  selftest_array(t);
  selftest_pmachine(t);
  selftest_grammar(t);
  selftest_symbolic(t);
  selftest_qlambda(t);
  selftest_hw(t);
  selftest_evidence(t);
  int fixture_pass = 0, fixture_fail = 0;
  std::string fixture_detail;
  struct Fixture {
    const char* path;
    std::vector<std::int64_t> expected;
    bool negative;
    Fail expected_fail;
  };
  const Fixture fixtures[] = {
      {"tests/fixtures/arith.hao", {14, 3, 1, 1}, false, Fail::None},
      {"tests/fixtures/arrays.hao", {10, 4, 3, 30, 30}, false, Fail::None},
      {"tests/fixtures/functions.hao", {42, 7, 6}, false, Fail::None},
      {"tests/fixtures/div0.hao", {}, true, Fail::DivByZero},
      {"tests/fixtures/oob.hao", {}, true, Fail::BadAddress},
  };
  for (const Fixture& f : fixtures) {
    try {
      Outcome o = run_source(read_file(f.path));
      if (f.negative) {
        if (!o.ok && o.fail == f.expected_fail) {
          ++fixture_pass;
        } else {
          ++fixture_fail;
          fixture_detail += std::string(f.path) + ": expected failure " +
                            fail_name(f.expected_fail) + ", got " +
                            (o.ok ? "ok" : fail_name(o.fail)) + "\n";
        }
      } else {
        if (o.ok && o.output == f.expected) {
          ++fixture_pass;
        } else {
          ++fixture_fail;
          fixture_detail += std::string(f.path) + ": expected output mismatch or failure " +
                            (o.ok ? std::string("ok") : fail_name(o.fail)) + "\n";
        }
      }
    } catch (const Error& e) {
      ++fixture_fail;
      fixture_detail += std::string(f.path) + ": compile error: " + e.what() + "\n";
    }
  }
  std::string receipt = "HERMETIC SELFTEST RECEIPT\n";
  receipt += "module checks passed: " + std::to_string(t.pass) + "\n";
  receipt += "module checks failed: " + std::to_string(t.fail) + "\n";
  if (!t.first_failure.empty()) receipt += "first module failure: " + t.first_failure + "\n";
  receipt += "fixture checks passed: " + std::to_string(fixture_pass) + "\n";
  receipt += "fixture checks failed: " + std::to_string(fixture_fail) + "\n";
  receipt += fixture_detail;
  receipt += "verdict: " + std::string((t.fail == 0 && fixture_fail == 0) ? "PASS" : "FAIL") + "\n";
  std::ofstream out("receipts/selftest-receipt.txt");
  if (!out) {
    std::cerr << "cannot write receipts/selftest-receipt.txt\n";
    return 2;
  }
  out << receipt;
  out.close();
  std::cout << receipt;
  return (t.fail == 0 && fixture_fail == 0) ? 0 : 1;
}

static int cmd_run(const std::string& path) {
  try {
    Outcome o = run_source(read_file(path));
    if (!o.ok) {
      std::cerr << "FAIL " << fail_name(o.fail) << " at pc " << o.fail_pc << ": " << o.message
                << "\n";
      return 1;
    }
    for (std::int64_t v : o.output) std::cout << v << "\n";
    return 0;
  } catch (const Error& e) {
    std::cerr << "ERROR: " << e.what() << "\n";
    return 1;
  }
}

static int cmd_dis(const std::string& path) {
  try {
    std::cout << Machine::disassemble(compile_source(read_file(path)));
    return 0;
  } catch (const Error& e) {
    std::cerr << "ERROR: " << e.what() << "\n";
    return 1;
  }
}

static int cmd_emit_qsharp() {
  QRegister r(2);
  auto q0 = r.qubit(0);
  auto q1 = r.qubit(1);
  r.apply_h(q0);
  r.apply_cnot(q0, q1);
  std::string qs = r.emit_qsharp("BellState");
  std::ofstream out("qs/BellState.qs");
  if (!out) {
    std::cerr << "cannot write qs/BellState.qs\n";
    return 2;
  }
  out << qs;
  out.close();
  std::cout << "qs/BellState.qs sha256=" << Sha256::hex_text(qs) << "\n";
  return 0;
}

static int cmd_hash(const std::vector<std::string>& files) {
  for (const std::string& f : files) {
    try {
      std::cout << Sha256::hex_file(f) << "  " << f << "\n";
    } catch (const Error& e) {
      std::cerr << "ERROR: " << e.what() << "\n";
      return 1;
    }
  }
  return 0;
}

static int cmd_record(const std::string& kind, const std::string& file) {
  try {
    EvidenceStore store("receipts/EVIDENCE.log");
    store.record_file(file, kind);
    std::cout << "recorded " << file << " as " << kind << "\n";
    return 0;
  } catch (const Error& e) {
    std::cerr << "ERROR: " << e.what() << "\n";
    return 1;
  }
}

int main(int argc, char** argv) {
  if (argc < 2) {
    std::cerr << "usage: hermetic <selftest|run|dis|emit-qsharp|hash|record> [args]\n";
    return 2;
  }
  std::string cmd = argv[1];
  try {
    if (cmd == "selftest") return cmd_selftest();
    if (cmd == "run" && argc == 3) return cmd_run(argv[2]);
    if (cmd == "dis" && argc == 3) return cmd_dis(argv[2]);
    if (cmd == "emit-qsharp" && argc == 2) return cmd_emit_qsharp();
    if (cmd == "hash" && argc >= 3) {
      std::vector<std::string> files(argv + 2, argv + argc);
      return cmd_hash(files);
    }
    if (cmd == "record" && argc == 4) return cmd_record(argv[2], argv[3]);
    std::cerr << "usage: hermetic <selftest|run|dis|emit-qsharp|hash|record> [args]\n";
    return 2;
  } catch (const Error& e) {
    std::cerr << "ERROR: " << e.what() << "\n";
    return 1;
  }
}
