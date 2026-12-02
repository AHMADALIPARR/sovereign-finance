// Hermetic Crystallization — Wolfram-role symbolic mathematical frontend.
// Symbolic expression trees over exact rationals, with exact evaluation,
// simplification and differentiation. This is a native symbolic layer
// implementing the frontend interface. It is NOT Wolfram Language: no
// Wolfram toolchain exists on this machine, and no result here is
// presented as a Wolfram computation. Wolfram interface pending toolchain.
#pragma once

#include <map>
#include <memory>
#include <string>
#include <vector>

#include "common.hpp"
#include "rational.hpp"

namespace hermetic {

struct SExpr {
  enum Kind { Const, Var, Add, Mul, Pow } kind;
  Rational c;
  std::string name;
  std::vector<std::shared_ptr<SExpr>> args;  // Add/Mul: terms; Pow: [base]
  int exp = 0;                                // Pow exponent
};
using SExprPtr = std::shared_ptr<SExpr>;

inline SExprPtr sconst(const Rational& r) {
  auto e = std::make_shared<SExpr>();
  e->kind = SExpr::Const;
  e->c = r;
  return e;
}
inline SExprPtr svar(const std::string& n) {
  auto e = std::make_shared<SExpr>();
  e->kind = SExpr::Var;
  e->name = n;
  return e;
}
inline SExprPtr sadd(std::vector<SExprPtr> terms) {
  auto e = std::make_shared<SExpr>();
  e->kind = SExpr::Add;
  e->args = std::move(terms);
  return e;
}
inline SExprPtr smul(std::vector<SExprPtr> factors) {
  auto e = std::make_shared<SExpr>();
  e->kind = SExpr::Mul;
  e->args = std::move(factors);
  return e;
}
inline SExprPtr spow(SExprPtr base, int exp) {
  auto e = std::make_shared<SExpr>();
  e->kind = SExpr::Pow;
  e->args = {std::move(base)};
  e->exp = exp;
  return e;
}

// Exact evaluation under a variable environment.
inline Rational seval(const SExpr& e, const std::map<std::string, Rational>& env) {
  switch (e.kind) {
    case SExpr::Const:
      return e.c;
    case SExpr::Var: {
      auto it = env.find(e.name);
      if (it == env.end()) throw Error("symbolic: unbound variable '" + e.name + "'");
      return it->second;
    }
    case SExpr::Add: {
      Rational acc(0);
      for (const auto& a : e.args) acc = acc + seval(*a, env);
      return acc;
    }
    case SExpr::Mul: {
      Rational acc(1);
      for (const auto& a : e.args) acc = acc * seval(*a, env);
      return acc;
    }
    case SExpr::Pow: {
      Rational base = seval(*e.args[0], env);
      if (e.exp == 0) return Rational(1);
      if (e.exp < 0) {
        if (base.is_zero()) throw Error("symbolic: zero to a negative power");
        Rational pos(1);
        for (int i = 0; i < -e.exp; ++i) pos = pos * base;
        return Rational(1) / pos;
      }
      Rational acc(1);
      for (int i = 0; i < e.exp; ++i) acc = acc * base;
      return acc;
    }
  }
  throw Error("symbolic: unknown expression kind");
}

// Constant folding and identity elimination. Returns an equivalent tree.
inline SExprPtr simplify(const SExprPtr& e) {
  switch (e->kind) {
    case SExpr::Const:
    case SExpr::Var:
      return e;
    case SExpr::Add: {
      std::vector<SExprPtr> terms;
      Rational c(0);
      for (const auto& a : e->args) {
        SExprPtr s = simplify(a);
        if (s->kind == SExpr::Const) c = c + s->c;
        else terms.push_back(s);
      }
      if (!c.is_zero()) terms.insert(terms.begin(), sconst(c));
      if (terms.empty()) return sconst(Rational(0));
      if (terms.size() == 1) return terms[0];
      return sadd(std::move(terms));
    }
    case SExpr::Mul: {
      std::vector<SExprPtr> factors;
      Rational c(1);
      for (const auto& a : e->args) {
        SExprPtr s = simplify(a);
        if (s->kind == SExpr::Const) c = c * s->c;
        else factors.push_back(s);
      }
      if (c.is_zero()) return sconst(Rational(0));
      if (!c.is_one()) factors.insert(factors.begin(), sconst(c));
      if (factors.empty()) return sconst(Rational(1));
      if (factors.size() == 1) return factors[0];
      return smul(std::move(factors));
    }
    case SExpr::Pow: {
      SExprPtr b = simplify(e->args[0]);
      if (e->exp == 0) return sconst(Rational(1));
      if (e->exp == 1) return b;
      if (b->kind == SExpr::Const) {
        std::map<std::string, Rational> empty;
        return sconst(seval(*spow(b, e->exp), empty));
      }
      return spow(b, e->exp);
    }
  }
  throw Error("symbolic: unknown expression kind");
}

// Exact derivative with respect to a variable (polynomial fragment).
inline SExprPtr sdiff(const SExprPtr& e, const std::string& var) {
  switch (e->kind) {
    case SExpr::Const:
      return sconst(Rational(0));
    case SExpr::Var:
      return sconst(Rational(e->name == var ? 1 : 0));
    case SExpr::Add: {
      std::vector<SExprPtr> terms;
      for (const auto& a : e->args) terms.push_back(sdiff(a, var));
      return simplify(sadd(std::move(terms)));
    }
    case SExpr::Mul: {
      std::vector<SExprPtr> terms;
      for (std::size_t i = 0; i < e->args.size(); ++i) {
        std::vector<SExprPtr> fac;
        for (std::size_t j = 0; j < e->args.size(); ++j)
          fac.push_back(i == j ? sdiff(e->args[j], var) : e->args[j]);
        terms.push_back(smul(std::move(fac)));
      }
      return simplify(sadd(std::move(terms)));
    }
    case SExpr::Pow: {
      // d/dx b^n = n * b^(n-1) * db/dx
      SExprPtr db = sdiff(e->args[0], var);
      SExprPtr coeff = smul({sconst(Rational(e->exp)), spow(e->args[0], e->exp - 1), db});
      return simplify(coeff);
    }
  }
  throw Error("symbolic: unknown expression kind");
}

inline std::string sformat(const SExpr& e) {
  switch (e.kind) {
    case SExpr::Const:
      return e.c.to_string();
    case SExpr::Var:
      return e.name;
    case SExpr::Add: {
      std::string s = "Plus[";
      for (std::size_t i = 0; i < e.args.size(); ++i) {
        if (i) s += ", ";
        s += sformat(*e.args[i]);
      }
      return s + "]";
    }
    case SExpr::Mul: {
      std::string s = "Times[";
      for (std::size_t i = 0; i < e.args.size(); ++i) {
        if (i) s += ", ";
        s += sformat(*e.args[i]);
      }
      return s + "]";
    }
    case SExpr::Pow:
      return "Power[" + sformat(*e.args[0]) + ", " + std::to_string(e.exp) + "]";
  }
  throw Error("symbolic: unknown expression kind");
}

// Minimal parser for the Wolfram-style surface syntax:
//   Plus[a, b, ...]  Times[a, b, ...]  Power[x, n]  Rational[p, q]
//   integer literals, identifiers.
class WolframParser {
 public:
  explicit WolframParser(const std::string& src) : src_(src) {}

  SExprPtr parse() {
    SExprPtr e = parse_expr();
    skip_ws();
    if (pos_ != src_.size()) throw Error("wolfram parse: trailing characters");
    return e;
  }

 private:
  void skip_ws() {
    while (pos_ < src_.size() && std::isspace(static_cast<unsigned char>(src_[pos_]))) ++pos_;
  }
  char peek() {
    skip_ws();
    return pos_ < src_.size() ? src_[pos_] : '\0';
  }
  void expect(char c) {
    if (peek() != c) throw Error(std::string("wolfram parse: expected '") + c + "'");
    ++pos_;
  }
  std::string parse_ident() {
    skip_ws();
    std::string id;
    while (pos_ < src_.size() &&
           (std::isalnum(static_cast<unsigned char>(src_[pos_])) || src_[pos_] == '_')) {
      id += src_[pos_++];
    }
    if (id.empty()) throw Error("wolfram parse: expected identifier");
    return id;
  }
  std::int64_t parse_int() {
    skip_ws();
    bool neg = false;
    if (peek() == '-') { neg = true; ++pos_; }
    if (!std::isdigit(static_cast<unsigned char>(peek())))
      throw Error("wolfram parse: expected integer");
    __int128 v = 0;
    while (pos_ < src_.size() && std::isdigit(static_cast<unsigned char>(src_[pos_]))) {
      v = v * 10 + (src_[pos_] - '0');
      if (v > INT64_MAX) throw Error("wolfram parse: integer overflow");
      ++pos_;
    }
    std::int64_t r = static_cast<std::int64_t>(v);
    return neg ? checked_neg(r) : r;
  }
  SExprPtr parse_expr() {
    skip_ws();
    if (std::isdigit(static_cast<unsigned char>(peek())) || peek() == '-') {
      // Negative integer literal, or a bare '-' (invalid here).
      if (peek() == '-' && (pos_ + 1 >= src_.size() ||
                             !std::isdigit(static_cast<unsigned char>(src_[pos_ + 1]))))
        throw Error("wolfram parse: unexpected '-'");
      return sconst(Rational(parse_int()));
    }
    std::string id = parse_ident();
    if (peek() != '[') return svar(id);
    ++pos_;  // '['
    if (id == "Plus" || id == "Times") {
      std::vector<SExprPtr> args;
      args.push_back(parse_expr());
      while (peek() == ',') {
        ++pos_;
        args.push_back(parse_expr());
      }
      expect(']');
      return id == "Plus" ? sadd(std::move(args)) : smul(std::move(args));
    }
    if (id == "Power") {
      SExprPtr base = parse_expr();
      expect(',');
      std::int64_t n = parse_int();
      expect(']');
      if (n > INT32_MAX || n < INT32_MIN) throw Error("wolfram parse: exponent out of range");
      return spow(base, static_cast<int>(n));
    }
    if (id == "Rational") {
      std::int64_t p = parse_int();
      expect(',');
      std::int64_t q = parse_int();
      expect(']');
      return sconst(Rational(p, q));
    }
    throw Error("wolfram parse: unknown head '" + id + "'");
  }

  std::string src_;
  std::size_t pos_ = 0;
};

inline SExprPtr parse_wolfram(const std::string& src) {
  return WolframParser(src).parse();
}

inline void selftest_symbolic(T& t) {
  std::map<std::string, Rational> empty;
  t.check(seval(*parse_wolfram("Plus[1, 2]"), empty) == Rational(3), "wolfram Plus[1,2]=3");
  t.check(seval(*parse_wolfram("Times[2, 3]"), empty) == Rational(6), "wolfram Times[2,3]=6");
  t.check(seval(*parse_wolfram("Power[2, 10]"), empty) == Rational(1024), "wolfram 2^10=1024");
  t.check(seval(*parse_wolfram("Plus[Rational[1, 2], Rational[1, 3]]"), empty) == Rational(5, 6),
          "wolfram 1/2+1/3=5/6 exact");
  t.check(seval(*parse_wolfram("Power[2, -1]"), empty) == Rational(1, 2), "wolfram 2^-1=1/2");
  {
    auto e = parse_wolfram("Power[x, 3]");
    auto d = sdiff(e, "x");
    std::map<std::string, Rational> env{{"x", Rational(2)}};
    t.check(seval(*d, env) == Rational(12), "d/dx x^3 at x=2 is 12");
    t.check(sformat(*d) == "Times[3, Power[x, 2]]", "derivative formats as Times[3, Power[x, 2]]");
  }
  t.check(sformat(*simplify(parse_wolfram("Times[1, x]"))) == "x", "simplify Times[1,x]=x");
  t.check(sformat(*simplify(parse_wolfram("Plus[0, x]"))) == "x", "simplify Plus[0,x]=x");
  t.check(sformat(*simplify(parse_wolfram("Times[0, x]"))) == "0", "simplify Times[0,x]=0");
  t.check(sformat(*simplify(parse_wolfram("Power[x, 0]"))) == "1", "simplify x^0=1");
  t.expect_error("unbound variable rejected",
                 [] { std::map<std::string, Rational> e; (void)seval(*parse_wolfram("x"), e); });
  t.expect_error("unknown head rejected", [] { (void)parse_wolfram("Sin[x]"); });
  t.expect_error("zero to negative power rejected",
                 [] { std::map<std::string, Rational> e; (void)seval(*parse_wolfram("Power[0, -1]"), e); });
}

}  // namespace hermetic
