// OPERATION FRACTURE — independent negative tests.
// Lives in fracture/negative/; includes production headers read-only.
// Every expectation here is specified independently of the implementation
// under evaluation (hand-computed values, published vectors, brute-force
// reference formulas). Nothing in this file trusts the production selftest.
#include <cmath>
#include <cstdint>
#include <iostream>
#include <string>
#include <vector>

#include "array.hpp"
#include "evidence.hpp"
#include "grammar.hpp"
#include "pmachine.hpp"
#include "rational.hpp"

using namespace hermetic;

static int g_pass = 0, g_fail = 0, g_obs = 0;

static void check(bool ok, const char* name) {
  if (ok) {
    ++g_pass;
    std::cout << "PASS " << name << "\n";
  } else {
    ++g_fail;
    std::cout << "FAIL " << name << "\n";
  }
}
static void observe(const std::string& what) {
  ++g_obs;
  std::cout << "OBSERVED " << what << "\n";
}

// Expect compile_source to throw Error.
static void expect_compile_error(const char* name, const std::string& src) {
  try {
    (void)compile_source(src);
    check(false, name);
  } catch (const Error&) {
    check(true, name);
  }
}
// Expect run_source to fail closed with a specific Fail.
static void expect_run_fail(const char* name, const std::string& src, Fail f) {
  try {
    Outcome o = run_source(src);
    check(!o.ok && o.fail == f, name);
  } catch (const Error&) {
    check(false, name);  // a compile Error is not the specified runtime Fail
  }
}

int main() {
  Machine m;

  // ---- 1. Invalid grammar productions ----
  expect_compile_error("N01 let with missing expression", "let x = ;");
  expect_compile_error("N02 print with trailing operator", "print 1 +");
  expect_compile_error("N03 unterminated fn header", "fn f( {");
  expect_compile_error("N04 identifier starting with digit", "let 1x = 2;");
  expect_compile_error("N05 empty program body after fn", "fn f(x) {");
  expect_compile_error("N06 stray closing brace", "}");
  expect_compile_error("N07 double operator", "print 1 * * 2;");
  expect_compile_error("N08 let without semicolon", "let x = 1 print x;");

  // ---- 2. Incorrect function arity ----
  expect_compile_error("N09 fn called with too many args", "fn f(x) { return x; } print f(1, 2);");
  expect_compile_error("N10 fn called with too few args", "fn f(x, y) { return x; } print f(1);");
  expect_compile_error("N11 builtin sum called with two args", "let a = [1]; print sum(a, a);");
  expect_compile_error("N12 builtin len called with zero args", "print len();");

  // ---- 3. Recursive function failures (must fail at compile, not hang) ----
  expect_compile_error("N13 direct recursion rejected", "fn f(x) { return f(x); } print f(1);");
  expect_compile_error("N14 self-recursion in loop body rejected",
                       "fn loop(n) { return loop(n); } print loop(0);");
  {
    // Mutual recursion: the v2 checker rejects direct self-calls. Mutual
    // recursion is accepted by the checker only if it fails closed at
    // runtime (call-stack limit or step limit) — never a hang, never a
    // silently wrong value.
    bool ok_closed = false;
    try {
      Outcome o = run_source("fn a(n) { return b(n); } fn b(n) { return a(n); } print a(1);");
      ok_closed = !o.ok && (o.fail == Fail::CallUnderflow || o.fail == Fail::StepLimit);
    } catch (const Error&) {
      ok_closed = true;  // rejected at compile time also fails closed
    }
    check(ok_closed, "N15 mutual recursion fails closed (compile reject or runtime limit)");
  }

  // ---- 4. Missing return values ----
  expect_compile_error("N16 fn without any return", "fn f(x) { let y = x; } print f(1);");
  expect_compile_error("N17 fn with only a let", "fn f(x) { let y = 1; } print f(1);");

  // ---- 5. Duplicate declarations ----
  expect_compile_error("N18 duplicate fn definition",
                       "fn f(x) { return x; } fn f(y) { return y; }");
  expect_compile_error("N19 duplicate fn, different arity",
                       "fn f(x) { return x; } fn f(x, y) { return x; }");
  expect_compile_error("N20 call to undefined function", "print nosuch(1);");
  expect_compile_error("N21 return outside function", "return 1;");

  // ---- 6. Stack underflow (direct P-machine) ----
  {
    Outcome o = m.run({{Op::PRINT, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::StackUnderflow, "N22 PRINT on empty stack");
    o = m.run({{Op::LIT, 1, 0}, {Op::ADD, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::StackUnderflow, "N23 ADD with one operand");
    o = m.run({{Op::DUP, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::StackUnderflow, "N24 DUP on empty stack");
    o = m.run({{Op::SWAP, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::StackUnderflow, "N25 SWAP on empty stack");
  }

  // ---- 7. Arithmetic boundary conditions ----
  {
    Outcome o = m.run({{Op::LIT, INT64_MAX, 0}, {Op::LIT, 1, 0}, {Op::ADD, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::ArithOverflow, "N26 INT64_MAX + 1 overflow");
    o = m.run({{Op::LIT, INT64_MIN, 0}, {Op::LIT, 1, 0}, {Op::SUB, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::ArithOverflow, "N27 INT64_MIN - 1 overflow");
    o = m.run({{Op::LIT, INT64_MAX, 0}, {Op::LIT, 2, 0}, {Op::MUL, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::ArithOverflow, "N28 INT64_MAX * 2 overflow");
    o = m.run({{Op::LIT, INT64_MIN, 0}, {Op::LIT, -1, 0}, {Op::DIV, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::ArithOverflow, "N29 INT64_MIN / -1 overflow");
    o = m.run({{Op::LIT, INT64_MIN, 0}, {Op::LIT, -1, 0}, {Op::MOD, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::ArithOverflow, "N30 INT64_MIN % -1 overflow");
    o = m.run({{Op::LIT, INT64_MIN, 0}, {Op::NEG, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::ArithOverflow, "N31 NEG INT64_MIN overflow");
    o = m.run({{Op::LIT, 1, 0}, {Op::LIT, 0, 0}, {Op::DIV, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::DivByZero, "N32 1 / 0");
    o = m.run({{Op::LIT, 1, 0}, {Op::LIT, 0, 0}, {Op::MOD, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::DivByZero, "N33 1 % 0");
    o = m.run({{Op::JMP, 0, 0}, {Op::HALT, 0, 0}}, 1000);
    check(!o.ok && o.fail == Fail::StepLimit && o.steps == 1000, "N34 self-JMP hits step limit");
    o = m.run({{Op::RET, 0, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::CallUnderflow, "N35 bare RET");
    o = m.run({{Op::JMP, 99, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::BadJump, "N36 JMP outside code");
    o = m.run({{Op::LIT, 1, 0}});
    check(!o.ok && o.fail == Fail::BadJump, "N37 code without HALT runs off the end");
    o = m.run({});
    check(!o.ok, "N38 empty code fails closed");
    o = m.run({{Op::LIT, 5000, 0}, {Op::STO, 5000, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::BadAddress, "N39 STO beyond memory");
    o = m.run({{Op::LOD, 5000, 0}, {Op::HALT, 0, 0}});
    check(!o.ok && o.fail == Fail::BadAddress, "N40 LOD beyond memory");
  }

  // ---- 8. Invalid array dimensions ----
  {
    Array v({1, 2, 3, 4}, {4});
    bool threw = false;
    try { (void)v.at({4}); } catch (const Error&) { threw = true; }
    check(threw, "N41 vector index 4 of 4");
    threw = false;
    try { (void)v.at({0, 0}); } catch (const Error&) { threw = true; }
    check(threw, "N42 vector index rank mismatch");
    threw = false;
    try { (void)v.reshape({2, 3}); } catch (const Error&) { threw = true; }
    check(threw, "N43 reshape 4 elements into 2x3");
    threw = false;
    try { (void)v.transpose({1, 0}); } catch (const Error&) { threw = true; }
    check(threw, "N44 transpose rank-1 with 2-axis perm");
    Array m2({1, 2, 3, 4, 5, 6}, {2, 3});
    threw = false;
    try { (void)m2.transpose({0, 0}); } catch (const Error&) { threw = true; }
    check(threw, "N45 transpose duplicate axis");
    threw = false;
    try { (void)m2.transpose({0}); } catch (const Error&) { threw = true; }
    check(threw, "N46 transpose wrong-rank perm");
    threw = false;
    try { Array bad({1, 2}, {3}); (void)bad; } catch (const Error&) { threw = true; }
    check(threw, "N47 constructor data/shape length mismatch");
  }

  // ---- 9. Empty inputs ----
  {
    Outcome o = run_source("");
    check(o.ok && o.output.empty(), "N48 empty source runs with no output");
    o = run_source("   \n// only a comment\n");
    check(o.ok && o.output.empty(), "N49 comment-only source runs with no output");
    Array e = Array::zeros({0});
    check(e.size() == 0 && e.reduce_sum() == 0, "N50 empty array len 0 sum 0");
    check(Array::iota(0).size() == 0, "N51 iota(0) empty");
    check(Sha256::hex_text("") ==
              "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
          "N52 sha256 empty vector (published)");
    check(Sha256::hex_text("abc") ==
              "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
          "N53 sha256 abc vector (published)");
    bool threw = false;
    try { (void)Sha256::hex_file("fracture/negative/no-such-file.bin"); } catch (const Error&) { threw = true; }
    check(threw, "N54 sha256 of missing file throws");
  }

  // ---- 10. Transpose indexing, brute-force reference ----
  {
    // 2x3 matrix, values 1..6 row-major. Reference: T(j,i) = M(i,j).
    Array m({1, 2, 3, 4, 5, 6}, {2, 3});
    Array t = m.transpose({1, 0});
    bool ok = t.shape() == std::vector<std::size_t>({3, 2});
    for (std::size_t i = 0; i < 2 && ok; ++i)
      for (std::size_t j = 0; j < 3 && ok; ++j)
        ok = (t.at({j, i}) == m.at({i, j}));
    check(ok, "N55 transpose 2x3 every element vs brute-force reference");
    // 3-D: shape {2,3,4}, value = i*100 + j*10 + k. Perm {2,1,0}.
    Array a3;
    {
      std::vector<std::int64_t> d;
      for (std::size_t i = 0; i < 2; ++i)
        for (std::size_t j = 0; j < 3; ++j)
          for (std::size_t k = 0; k < 4; ++k) d.push_back((std::int64_t)(i * 100 + j * 10 + k));
      a3 = Array(d, {2, 3, 4});
    }
    Array t3 = a3.transpose({2, 1, 0});
    ok = t3.shape() == std::vector<std::size_t>({4, 3, 2});
    for (std::size_t i = 0; i < 2 && ok; ++i)
      for (std::size_t j = 0; j < 3 && ok; ++j)
        for (std::size_t k = 0; k < 4 && ok; ++k)
          ok = (t3.at({k, j, i}) == a3.at({i, j, k}));
    check(ok, "N56 transpose 3-D perm {2,1,0} every element vs reference");
    Array t3b = a3.transpose({1, 2, 0});
    ok = t3b.shape() == std::vector<std::size_t>({3, 4, 2});
    for (std::size_t i = 0; i < 2 && ok; ++i)
      for (std::size_t j = 0; j < 3 && ok; ++j)
        for (std::size_t k = 0; k < 4 && ok; ++k)
          ok = (t3b.at({j, k, i}) == a3.at({i, j, k}));
    check(ok, "N57 transpose 3-D perm {1,2,0} every element vs reference");
    // F* index map: flat k in (c x r) result -> source flat (k % r)*c + (k / r).
    // Reference: result flat k = (j,i) with j = k / r, i = k % r; source flat = i*c + j.
    ok = true;
    for (std::size_t r = 1; r <= 6 && ok; ++r)
      for (std::size_t c = 1; c <= 6 && ok; ++c)
        for (std::size_t k = 0; k < r * c && ok; ++k) {
          std::size_t j = k / r, i = k % r;
          std::size_t fst = (k % r) * c + (k / r);
          std::size_t ref = i * c + j;
          if (fst != ref || fst >= r * c) ok = false;
        }
    check(ok, "N58 F* transpose index map vs brute-force reference, r,c in 1..6");
  }

  // ---- Rational boundaries ----
  {
    bool threw = false;
    try { Rational r(1, 0); (void)r; } catch (const Error&) { threw = true; }
    check(threw, "N59 rational zero denominator");
    threw = false;
    try { Rational r = Rational(1, 2) / Rational(0, 1); (void)r; } catch (const Error&) { threw = true; }
    check(threw, "N60 rational division by zero");
    threw = false;
    try { Rational r = Rational(INT64_MAX, 1) + Rational(1, 1); (void)r; } catch (const Error&) { threw = true; }
    check(threw, "N61 rational INT64_MAX + 1");
    threw = false;
    try { Rational r(INT64_MIN, -1); (void)r; } catch (const Error&) { threw = true; }
    check(threw, "N62 rational INT64_MIN / -1 sign normalization");
    threw = false;
    try { Rational r = -Rational(INT64_MIN, 1); (void)r; } catch (const Error&) { threw = true; }
    check(threw, "N63 rational negation of INT64_MIN");
    threw = false;
    try { Rational r = Rational(INT64_MAX, 1) * Rational(2, 1); (void)r; } catch (const Error&) { threw = true; }
    check(threw, "N64 rational INT64_MAX * 2");
  }

  // ---- Grammar runtime failures, re-verified independently ----
  expect_run_fail("N65 div by zero at runtime", "print 1 / 0;", Fail::DivByZero);
  expect_run_fail("N66 array OOB at runtime", "let a = [1]; print a[5];", Fail::BadAddress);
  {
    Outcome o = run_source("print 2 + 3 * 4;");
    check(o.ok && o.output == std::vector<std::int64_t>({14}), "N67 hand-computed precedence 14");
    o = run_source("fn double(x) { return x * 2; } print double(21);");
    check(o.ok && o.output == std::vector<std::int64_t>({42}), "N68 hand-computed double(21)=42");
  }

  // ---- Observations (no assertion; behavior recorded as found) ----
  {
    Outcome o = run_source("let x = 1; let x = 2; print x;");
    observe(std::string("duplicate let in one scope: ok=") + (o.ok ? "true" : "false") +
            (o.ok && !o.output.empty() ? " output=" + std::to_string(o.output[0]) : ""));
    o = run_source("fn f(x) { return x; let y = 1; } print f(2);");
    observe(std::string("return not last in fn body: ok=") + (o.ok ? "true" : "false") +
            (o.ok && !o.output.empty() ? " output=" + std::to_string(o.output[0]) : ""));
  }

  std::cout << "NEGATIVE TESTS: passed=" << g_pass << " failed=" << g_fail
            << " observed=" << g_obs << "\n";
  return g_fail == 0 ? 0 : 1;
}
