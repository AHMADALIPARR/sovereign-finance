// Hermetic Crystallization — driver.
// Commands:
//   hermetic selftest            run every module selftest + fixtures, write receipt
//   hermetic run <file.hao>      compile and run a Hermetic program
//   hermetic dis <file.hao>      print P-machine disassembly
//   hermetic emit-qsharp         emit the Bell-state Q# backend file
//   hermetic hash <file...>      print SHA-256 of each file
//   hermetic record <kind> <file>  append an evidence receipt
//   hermetic run-qlambda <file.qlambda>  execute a Qλ program, write receipt
//   hermetic run-symbolic <file.sym>     execute a symbolic program, write receipt
//   hermetic verify-qsharp [file.qs]     verify emitted Q# textually, write receipt
#include <cctype>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <map>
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

// ---- Phase 12 Tier A: Wolfram × Qλ frontend execution harnesses ----

static std::string trim(const std::string& s) {
  std::size_t b = 0;
  while (b < s.size() && std::isspace(static_cast<unsigned char>(s[b]))) ++b;
  std::size_t e = s.size();
  while (e > b && std::isspace(static_cast<unsigned char>(s[e - 1]))) --e;
  return s.substr(b, e - b);
}

static std::vector<std::string> split_ws(const std::string& s) {
  std::vector<std::string> out;
  std::istringstream iss(s);
  std::string tok;
  while (iss >> tok) out.push_back(tok);
  return out;
}

static std::int64_t parse_nonneg_int(const std::string& tok, const std::string& what) {
  if (tok.empty()) throw Error(what + ": empty integer");
  std::int64_t v = 0;
  for (char c : tok) {
    if (!std::isdigit(static_cast<unsigned char>(c)))
      throw Error(what + ": not a non-negative integer '" + tok + "'");
    v = checked_add(checked_mul(v, 10), c - '0');
  }
  return v;
}

static double parse_double(const std::string& tok, const std::string& what) {
  try {
    std::size_t used = 0;
    double v = std::stod(tok, &used);
    if (used != tok.size()) throw Error(what + ": trailing characters in '" + tok + "'");
    return v;
  } catch (const std::invalid_argument&) {
    throw Error(what + ": not a number '" + tok + "'");
  } catch (const std::out_of_range&) {
    throw Error(what + ": number out of range '" + tok + "'");
  }
}

static std::string stem_of(const std::string& path) {
  std::size_t slash = path.find_last_of('/');
  std::string base = slash == std::string::npos ? path : path.substr(slash + 1);
  std::size_t dot = base.find_last_of('.');
  return dot == std::string::npos ? base : base.substr(0, dot);
}

// Qλ program format (.qlambda), one instruction per line, '#' comments:
//   qubits N        (required, 1..10)
//   seed S          (optional, default 0; SplitMix64 seed)
//   H q | X q | RZ q theta | CNOT c t
//   measure q
static int cmd_run_qlambda(const std::string& path) {
  std::string src = read_file(path);
  std::istringstream in(src);
  std::string line;
  int qubits = 0;
  std::uint64_t seed = 0;
  bool have_qubits = false;
  struct Op {
    std::string kind;
    int a;
    int b;
    double theta;
    std::string raw;
  };
  std::vector<Op> ops;
  int lineno = 0;
  while (std::getline(in, line)) {
    ++lineno;
    std::string t = trim(line);
    if (t.empty() || t[0] == '#') continue;
    std::vector<std::string> tok = split_ws(t);
    std::string at = " (line " + std::to_string(lineno) + ")";
    if (tok[0] == "qubits") {
      if (tok.size() != 2) throw Error("qlambda: 'qubits N' expects one argument" + at);
      std::int64_t n = parse_nonneg_int(tok[1], "qlambda qubits");
      if (n < 1 || n > 10) throw Error("qlambda: qubit count must be in [1, 10]" + at);
      qubits = static_cast<int>(n);
      have_qubits = true;
    } else if (tok[0] == "seed") {
      if (tok.size() != 2) throw Error("qlambda: 'seed S' expects one argument" + at);
      seed = static_cast<std::uint64_t>(parse_nonneg_int(tok[1], "qlambda seed"));
    } else if (tok[0] == "H" || tok[0] == "X") {
      if (tok.size() != 2)
        throw Error("qlambda: '" + tok[0] + " q' expects one qubit" + at);
      ops.push_back(Op{tok[0], static_cast<int>(parse_nonneg_int(tok[1], "qlambda qubit")), -1,
                       0.0, t});
    } else if (tok[0] == "RZ") {
      if (tok.size() != 3)
        throw Error("qlambda: 'RZ q theta' expects a qubit and an angle" + at);
      ops.push_back(Op{"RZ", static_cast<int>(parse_nonneg_int(tok[1], "qlambda qubit")), -1,
                       parse_double(tok[2], "qlambda RZ angle"), t});
    } else if (tok[0] == "CNOT") {
      if (tok.size() != 3)
        throw Error("qlambda: 'CNOT c t' expects two qubits" + at);
      ops.push_back(Op{"CNOT", static_cast<int>(parse_nonneg_int(tok[1], "qlambda control")),
                       static_cast<int>(parse_nonneg_int(tok[2], "qlambda target")), 0.0, t});
    } else if (tok[0] == "measure") {
      if (tok.size() != 2)
        throw Error("qlambda: 'measure q' expects one qubit" + at);
      ops.push_back(Op{"measure", static_cast<int>(parse_nonneg_int(tok[1], "qlambda qubit")),
                       -1, 0.0, t});
    } else {
      throw Error("qlambda: unknown instruction '" + tok[0] + "'" + at);
    }
  }
  if (!have_qubits) throw Error("qlambda: missing 'qubits N'");
  QRegister r(qubits);
  SplitMix64 rng(seed);
  std::string receipt = "QLAMBDA EXECUTION RECEIPT\n";
  receipt += "program: " + path + "\n";
  receipt += "qubits: " + std::to_string(qubits) + "\n";
  receipt += "seed: " + std::to_string(seed) + "\n";
  receipt += "gates:\n";
  std::vector<std::string> measure_lines;
  for (const Op& op : ops) {
    if (op.kind == "H" || op.kind == "X" || op.kind == "RZ" || op.kind == "CNOT") {
      if (op.kind == "H") {
        auto q = r.qubit(op.a);
        r.apply_h(q);
      } else if (op.kind == "X") {
        auto q = r.qubit(op.a);
        r.apply_x(q);
      } else if (op.kind == "RZ") {
        auto q = r.qubit(op.a);
        r.apply_rz(q, op.theta);
      } else {
        auto c = r.qubit(op.a);
        auto t = r.qubit(op.b);
        r.apply_cnot(c, t);
      }
      receipt += "  " + op.raw + "\n";
    } else if (op.kind == "measure") {
      auto q = r.qubit(op.a);
      int outcome = r.measure(q, rng);
      measure_lines.push_back("  measure " + std::to_string(op.a) + " = " +
                              std::to_string(outcome));
    }
  }
  receipt += "final state:\n";
  const auto& psi = r.state();
  for (std::size_t i = 0; i < psi.size(); ++i) {
    std::ostringstream oss;
    oss << "  |" << i << "> re=" << psi[i].re << " im=" << psi[i].im
        << " prob=" << psi[i].norm_sq() << "\n";
    receipt += oss.str();
  }
  {
    std::ostringstream oss;
    oss << "total probability: " << r.total_prob() << "\n";
    receipt += oss.str();
  }
  receipt += "measurements:\n";
  if (measure_lines.empty()) {
    receipt += "  (none)\n";
  } else {
    for (const std::string& m : measure_lines) receipt += m + "\n";
  }
  std::string qs = r.emit_qsharp("QlambdaProgram");
  receipt += "qsharp sha256: " + Sha256::hex_text(qs) + "\n";
  receipt += "verdict: PASS\n";
  std::string out_path = "receipts/qlambda-" + stem_of(path) + "-receipt.txt";
  std::ofstream out(out_path);
  if (!out) {
    std::cerr << "cannot write " << out_path << "\n";
    return 2;
  }
  out << receipt;
  out.close();
  std::cout << receipt;
  return 0;
}

// Symbolic program format (.sym), one directive per line, '#' comments:
//   expr <wolfram-style expression>   (required)
//   env <var> = <integer | Rational[p, q]>
//   diff <var>
static int cmd_run_symbolic(const std::string& path) {
  std::string src = read_file(path);
  std::istringstream in(src);
  std::string line;
  std::string expr_src;
  std::map<std::string, Rational> env;
  std::string diff_var;
  bool have_expr = false;
  int lineno = 0;
  while (std::getline(in, line)) {
    ++lineno;
    std::string t = trim(line);
    if (t.empty() || t[0] == '#') continue;
    std::string at = " (line " + std::to_string(lineno) + ")";
    if (t.rfind("expr ", 0) == 0) {
      expr_src = trim(t.substr(5));
      if (expr_src.empty()) throw Error("symbolic: 'expr' expects an expression" + at);
      have_expr = true;
    } else if (t.rfind("env ", 0) == 0) {
      std::string rest = trim(t.substr(4));
      std::size_t eq = rest.find('=');
      if (eq == std::string::npos)
        throw Error("symbolic: 'env VAR = value' expects '='" + at);
      std::string var = trim(rest.substr(0, eq));
      std::string val = trim(rest.substr(eq + 1));
      if (var.empty()) throw Error("symbolic: empty variable in env" + at);
      Rational r;
      if (val.rfind("Rational[", 0) == 0) {
        SExprPtr e = parse_wolfram(val);
        if (e->kind != SExpr::Const)
          throw Error("symbolic: Rational[...] did not parse to a constant" + at);
        r = e->c;
      } else {
        std::int64_t v = 0;
        bool neg = false;
        std::size_t i = 0;
        if (i < val.size() && val[i] == '-') {
          neg = true;
          ++i;
        }
        if (i >= val.size()) throw Error("symbolic: empty env value" + at);
        for (; i < val.size(); ++i) {
          if (!std::isdigit(static_cast<unsigned char>(val[i])))
            throw Error("symbolic: env value must be an integer or Rational[p, q]" + at);
          v = checked_add(checked_mul(v, 10), val[i] - '0');
        }
        r = Rational(neg ? checked_neg(v) : v);
      }
      env[var] = r;
    } else if (t.rfind("diff ", 0) == 0) {
      diff_var = trim(t.substr(5));
      if (diff_var.empty()) throw Error("symbolic: 'diff VAR' expects a variable" + at);
    } else {
      throw Error("symbolic: unknown directive" + at + ": " + t);
    }
  }
  if (!have_expr) throw Error("symbolic: missing 'expr <expression>'");
  SExprPtr e = parse_wolfram(expr_src);
  SExprPtr simp = simplify(e);
  Rational value = seval(*e, env);
  Rational simp_value = seval(*simp, env);
  if (!(value == simp_value)) throw Error("symbolic: simplify changed the value");
  std::string receipt = "SYMBOLIC EXECUTION RECEIPT\n";
  receipt += "program: " + path + "\n";
  receipt += "input: " + sformat(*e) + "\n";
  receipt += "simplified: " + sformat(*simp) + "\n";
  if (!diff_var.empty()) {
    SExprPtr d = sdiff(e, diff_var);
    receipt += "derivative w.r.t. " + diff_var + ": " + sformat(*d) + "\n";
    Rational dv = seval(*d, env);
    receipt += "derivative at env: " + dv.to_string() + "\n";
  }
  receipt += "value at env: " + value.to_string() + "\n";
  receipt += "simplified value at env: " + simp_value.to_string() + "\n";
  receipt += "verdict: PASS\n";
  std::string out_path = "receipts/symbolic-" + stem_of(path) + "-receipt.txt";
  std::ofstream out(out_path);
  if (!out) {
    std::cerr << "cannot write " << out_path << "\n";
    return 2;
  }
  out << receipt;
  out.close();
  std::cout << receipt;
  return 0;
}

// Verify an emitted Q# file textually (dotnet unavailable, so no compilation).
// Checks: namespace, opens, operation header, gate lines (H/X/Rz/CNOT with
// correct arity), balanced braces, no unknown statements.
static int cmd_verify_qsharp(const std::string& path) {
  std::string src = read_file(path);
  std::string receipt = "QSHARP VERIFICATION RECEIPT\n";
  receipt += "file: " + path + "\n";
  receipt += "sha256: " + Sha256::hex_file(path) + "\n";
  std::vector<std::string> problems;
  std::istringstream in(src);
  std::string line;
  int brace_depth = 0;
  bool seen_namespace = false, seen_open_canon = false, seen_open_intrinsic = false;
  bool seen_operation = false;
  int gate_count = 0;
  int lineno = 0;
  while (std::getline(in, line)) {
    ++lineno;
    std::string t = trim(line);
    if (t.empty()) continue;
    for (char c : t) {
      if (c == '{') ++brace_depth;
      if (c == '}') --brace_depth;
    }
    if (brace_depth < 0) {
      problems.push_back("line " + std::to_string(lineno) + ": unbalanced '}'");
      brace_depth = 0;
    }
    if (t.rfind("namespace ", 0) == 0) {
      seen_namespace = true;
      continue;
    }
    if (t.rfind("open ", 0) == 0 && t.size() >= 2 && t.substr(t.size() - 1) == ";") {
      if (t == "open Microsoft.Quantum.Canon;") seen_open_canon = true;
      if (t == "open Microsoft.Quantum.Intrinsic;") seen_open_intrinsic = true;
      continue;
    }
    if (t.rfind("//", 0) == 0) continue;  // line and doc comments
    if (t.rfind("operation ", 0) == 0) {
      seen_operation = true;
      continue;
    }
    if (t == "}" || t == "{") continue;
    if (t.rfind("H(register[", 0) == 0 || t.rfind("X(register[", 0) == 0 ||
        t.rfind("Rz(", 0) == 0 || t.rfind("CNOT(register[", 0) == 0) {
      if (t.size() < 3 || t.substr(t.size() - 2) != ");")
        problems.push_back("line " + std::to_string(lineno) +
                           ": gate line does not end with ');'");
      ++gate_count;
      continue;
    }
    // General Q# statements (hand-written backends): for loops, mutable/set/let,
    // return, use, entry point, operation calls. Must end with ';' or '{'.
    if (t.rfind("@EntryPoint()", 0) == 0) continue;  // attribute, no terminator
    if (t.rfind("for ", 0) == 0 || t.rfind("mutable ", 0) == 0 ||
        t.rfind("set ", 0) == 0 || t.rfind("let ", 0) == 0 ||
        t.rfind("return ", 0) == 0 || t.rfind("use ", 0) == 0) {
      if (t.back() != ';' && t.back() != '{')
        problems.push_back("line " + std::to_string(lineno) +
                           ": statement does not end with ';' or '{'");
      continue;
    }
    // Operation call: Identifier(...); — e.g. BellState(register); ResetAll(register);
    if (!t.empty() && (std::isalpha(static_cast<unsigned char>(t[0])) || t[0] == '_')) {
      std::size_t paren = t.find('(');
      if (paren != std::string::npos && t.back() == ';') continue;
    }
    problems.push_back("line " + std::to_string(lineno) + ": unknown statement '" + t + "'");
  }
  if (!seen_namespace) problems.push_back("missing namespace");
  if (!seen_open_canon) problems.push_back("missing 'open Microsoft.Quantum.Canon;'");
  if (!seen_open_intrinsic) problems.push_back("missing 'open Microsoft.Quantum.Intrinsic;'");
  if (!seen_operation) problems.push_back("missing operation");
  if (gate_count == 0) problems.push_back("no gate statements found");
  if (brace_depth != 0) problems.push_back("unbalanced braces at end of file");
  receipt += "gates: " + std::to_string(gate_count) + "\n";
  if (problems.empty()) {
    receipt += "verdict: PASS\n";
    receipt += "note: textual verification only; compilation blocked (dotnet unavailable)\n";
  } else {
    receipt += "problems:\n";
    for (const std::string& p : problems) receipt += "  " + p + "\n";
    receipt += "verdict: FAIL\n";
  }
  std::string out_path = "receipts/qsharp-verify-" + stem_of(path) + "-receipt.txt";
  std::ofstream out(out_path);
  if (!out) {
    std::cerr << "cannot write " << out_path << "\n";
    return 2;
  }
  out << receipt;
  out.close();
  std::cout << receipt;
  return problems.empty() ? 0 : 1;
}

int main(int argc, char** argv) {
  if (argc < 2) {
    std::cerr << "usage: hermetic <selftest|run|dis|emit-qsharp|hash|record|run-qlambda|"
                 "run-symbolic|verify-qsharp> [args]\n";
    return 2;
  }
  std::string cmd = argv[1];
  try {
    if (cmd == "selftest") return cmd_selftest();
    if (cmd == "run" && argc == 3) return cmd_run(argv[2]);
    if (cmd == "dis" && argc == 3) return cmd_dis(argv[2]);
    if (cmd == "emit-qsharp" && argc == 2) return cmd_emit_qsharp();
    if (cmd == "run-qlambda" && argc == 3) return cmd_run_qlambda(argv[2]);
    if (cmd == "run-symbolic" && argc == 3) return cmd_run_symbolic(argv[2]);
    if (cmd == "verify-qsharp" && argc == 3) return cmd_verify_qsharp(argv[2]);
    if (cmd == "hash" && argc >= 3) {
      std::vector<std::string> files(argv + 2, argv + argc);
      return cmd_hash(files);
    }
    if (cmd == "record" && argc == 4) return cmd_record(argv[2], argv[3]);
    std::cerr << "usage: hermetic <selftest|run|dis|emit-qsharp|hash|record|run-qlambda|"
                 "run-symbolic|verify-qsharp> [args]\n";
    return 2;
  } catch (const Error& e) {
    std::cerr << "ERROR: " << e.what() << "\n";
    return 1;
  }
}
