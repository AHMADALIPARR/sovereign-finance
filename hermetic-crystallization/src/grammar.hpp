// Hermetic Crystallization — Hermetic Grammar.
// A real lexical analyzer, parser, abstract syntax tree, semantic
// analyzer and deterministic lowering pipeline to P-machine code.
// Source locations are preserved on every instruction (Instr.line).
// Errors are explicit and carry line numbers. No production without
// semantics: every construct lowers to real P-machine instructions.
//
// Language (v1):
//   let x = <expr>;        define a slot
//   x = <expr>;            reassign
//   print <expr>;          output a value
//   <expr> := <expr> (+|-|*|/|%) <expr> | comparisons | -<expr>
//           | <int> | <ident> | [e, ...] | a[i]
//           | sum(a) | len(a)
// Arrays are P-machine memory blocks: mem[base] = length, elements follow.
// Function invocation exists at the P-machine level (CALL/RET) and is
// tested there; grammar-level functions are an open obligation, not
// silently faked.
#pragma once

#include <cctype>
#include <map>
#include <memory>
#include <string>
#include <vector>

#include "common.hpp"
#include "pmachine.hpp"

namespace hermetic {

struct Token {
  enum Kind {
    Int, Ident, Let, Print, Fn, Return, LBracket, RBracket, LParen, RParen, LBrace, RBrace,
    Comma, Semi, Assign, Plus, Minus, Star, Slash, Percent,
    EqEq, NotEq, Lt, Le, Gt, Ge, Eof
  } kind;
  std::string text;
  std::int64_t ival = 0;
  int line = 1;
  int col = 1;
};

inline std::vector<Token> lex(const std::string& src) {
  std::vector<Token> toks;
  std::size_t i = 0;
  int line = 1, col = 1;
  auto adv = [&](char c) {
    if (c == '\n') { ++line; col = 1; } else { ++col; }
    ++i;
  };
  while (i < src.size()) {
    char c = src[i];
    if (c == ' ' || c == '\t' || c == '\r' || c == '\n') { adv(c); continue; }
    if (c == '/' && i + 1 < src.size() && src[i + 1] == '/') {
      while (i < src.size() && src[i] != '\n') adv(src[i]);
      continue;
    }
    Token t;
    t.line = line;
    t.col = col;
    if (std::isdigit(static_cast<unsigned char>(c))) {
      std::string num;
      __int128 v = 0;
      while (i < src.size() && std::isdigit(static_cast<unsigned char>(src[i]))) {
        v = v * 10 + (src[i] - '0');
        if (v > INT64_MAX) throw Error("line " + std::to_string(line) + ": integer literal overflow");
        num += src[i];
        adv(src[i]);
      }
      t.kind = Token::Int;
      t.text = num;
      t.ival = static_cast<std::int64_t>(v);
      toks.push_back(t);
      continue;
    }
    if (std::isalpha(static_cast<unsigned char>(c)) || c == '_') {
      std::string id;
      while (i < src.size() &&
             (std::isalnum(static_cast<unsigned char>(src[i])) || src[i] == '_')) {
        id += src[i];
        adv(src[i]);
      }
      t.text = id;
      if (id == "let") t.kind = Token::Let;
      else if (id == "print") t.kind = Token::Print;
      else if (id == "fn") t.kind = Token::Fn;
      else if (id == "return") t.kind = Token::Return;
      else t.kind = Token::Ident;
      toks.push_back(t);
      continue;
    }
    switch (c) {
      case '{': t.kind = Token::LBrace; break;
      case '}': t.kind = Token::RBrace; break;
      case '[': t.kind = Token::LBracket; break;
      case ']': t.kind = Token::RBracket; break;
      case '(': t.kind = Token::LParen; break;
      case ')': t.kind = Token::RParen; break;
      case ',': t.kind = Token::Comma; break;
      case ';': t.kind = Token::Semi; break;
      case '+': t.kind = Token::Plus; break;
      case '-': t.kind = Token::Minus; break;
      case '*': t.kind = Token::Star; break;
      case '/': t.kind = Token::Slash; break;
      case '%': t.kind = Token::Percent; break;
      case '=':
        if (i + 1 < src.size() && src[i + 1] == '=') { t.kind = Token::EqEq; adv(c); adv(src[i]); }
        else t.kind = Token::Assign;
        break;
      case '!':
        if (i + 1 < src.size() && src[i + 1] == '=') { t.kind = Token::NotEq; adv(c); adv(src[i]); }
        else throw Error("line " + std::to_string(line) + ": unexpected '!'");
        break;
      case '<':
        if (i + 1 < src.size() && src[i + 1] == '=') { t.kind = Token::Le; adv(c); adv(src[i]); }
        else t.kind = Token::Lt;
        break;
      case '>':
        if (i + 1 < src.size() && src[i + 1] == '=') { t.kind = Token::Ge; adv(c); adv(src[i]); }
        else t.kind = Token::Gt;
        break;
      default:
        throw Error("line " + std::to_string(line) + ": unexpected character '" +
                    std::string(1, c) + "'");
    }
    if (t.kind != Token::EqEq && t.kind != Token::NotEq && t.kind != Token::Le &&
        t.kind != Token::Ge)
      adv(c);
    toks.push_back(t);
  }
  Token eof;
  eof.kind = Token::Eof;
  eof.line = line;
  eof.col = col;
  toks.push_back(eof);
  return toks;
}

struct Expr {
  enum Kind { Int, Var, ArrayLit, Index, Call, Neg, Binary } kind;
  std::int64_t ival = 0;
  std::string name;   // Var name, Call callee, or Binary op text
  std::vector<std::shared_ptr<Expr>> args;
  int line = 1;
};
using ExprPtr = std::shared_ptr<Expr>;

struct Stmt {
  enum Kind { Let, Assign, Print, Return } kind;
  std::string name;
  ExprPtr expr;
  int line = 1;
};

// A function definition. Calling convention (v2): the caller pushes
// arguments in order; the callee prologue pops them into parameter
// slots in reverse order; `return expr` leaves the value on the stack
// and RETs. No recursion in v2 (slots are statically allocated per
// function, so a recursive call would clobber its own parameters).
struct FnDef {
  std::string name;
  std::vector<std::string> params;
  std::vector<Stmt> body;
  int line = 1;
};

struct Program {
  std::vector<FnDef> functions;
  std::vector<Stmt> stmts;
};

class Parser {
 public:
  explicit Parser(std::vector<Token> toks) : toks_(std::move(toks)) {}

  Program parse_program() {
    Program prog;
    while (peek().kind != Token::Eof) {
      if (peek().kind == Token::Fn) prog.functions.push_back(parse_fn());
      else prog.stmts.push_back(parse_stmt());
    }
    return prog;
  }

  FnDef parse_fn() {
    FnDef f;
    f.line = peek().line;
    next();  // fn
    const Token& id = expect(Token::Ident, "function name after fn");
    f.name = id.text;
    expect(Token::LParen, "'('");
    if (peek().kind != Token::RParen) {
      const Token& p = expect(Token::Ident, "parameter name");
      f.params.push_back(p.text);
      while (accept(Token::Comma)) {
        const Token& q = expect(Token::Ident, "parameter name");
        f.params.push_back(q.text);
      }
    }
    expect(Token::RParen, "')'");
    expect(Token::LBrace, "'{'");
    while (peek().kind != Token::RBrace) {
      if (peek().kind == Token::Eof)
        throw Error("line " + std::to_string(peek().line) + ": unterminated function body");
      f.body.push_back(parse_stmt());
    }
    next();  // }
    return f;
  }

 private:
  const Token& peek() const { return toks_[pos_]; }
  const Token& next() { return toks_[pos_++]; }
  bool accept(Token::Kind k) {
    if (peek().kind == k) { ++pos_; return true; }
    return false;
  }
  const Token& expect(Token::Kind k, const char* what) {
    if (peek().kind != k)
      throw Error("line " + std::to_string(peek().line) + ": expected " + what +
                  ", got '" + peek().text + "'");
    return next();
  }

  Stmt parse_stmt() {
    Stmt s;
    s.line = peek().line;
    if (peek().kind == Token::Return) {
      next();
      s.kind = Stmt::Return;
      s.expr = parse_expr();
      expect(Token::Semi, "';'");
      return s;
    }
    if (peek().kind == Token::Let) {
      next();
      const Token& id = expect(Token::Ident, "identifier after let");
      s.kind = Stmt::Let;
      s.name = id.text;
      expect(Token::Assign, "'='");
      s.expr = parse_expr();
      expect(Token::Semi, "';'");
      return s;
    }
    if (peek().kind == Token::Print) {
      next();
      s.kind = Stmt::Print;
      s.expr = parse_expr();
      expect(Token::Semi, "';'");
      return s;
    }
    if (peek().kind == Token::Ident) {
      const Token& id = next();
      s.kind = Stmt::Assign;
      s.name = id.text;
      expect(Token::Assign, "'='");
      s.expr = parse_expr();
      expect(Token::Semi, "';'");
      return s;
    }
    throw Error("line " + std::to_string(peek().line) + ": expected statement");
  }

  ExprPtr parse_expr() { return parse_cmp(); }
  ExprPtr parse_cmp() {
    ExprPtr l = parse_add();
    while (true) {
      std::string op;
      switch (peek().kind) {
        case Token::EqEq: op = "=="; break;
        case Token::NotEq: op = "!="; break;
        case Token::Lt: op = "<"; break;
        case Token::Le: op = "<="; break;
        case Token::Gt: op = ">"; break;
        case Token::Ge: op = ">="; break;
        default: return l;
      }
      int line = next().line;
      ExprPtr r = parse_add();
      auto e = std::make_shared<Expr>();
      e->kind = Expr::Binary; e->name = op; e->line = line;
      e->args = {l, r};
      l = e;
    }
  }
  ExprPtr parse_add() {
    ExprPtr l = parse_mul();
    while (peek().kind == Token::Plus || peek().kind == Token::Minus) {
      std::string op = peek().kind == Token::Plus ? "+" : "-";
      int line = next().line;
      ExprPtr r = parse_mul();
      auto e = std::make_shared<Expr>();
      e->kind = Expr::Binary; e->name = op; e->line = line;
      e->args = {l, r};
      l = e;
    }
    return l;
  }
  ExprPtr parse_mul() {
    ExprPtr l = parse_unary();
    while (peek().kind == Token::Star || peek().kind == Token::Slash ||
           peek().kind == Token::Percent) {
      std::string op = peek().kind == Token::Star ? "*" : peek().kind == Token::Slash ? "/" : "%";
      int line = next().line;
      ExprPtr r = parse_unary();
      auto e = std::make_shared<Expr>();
      e->kind = Expr::Binary; e->name = op; e->line = line;
      e->args = {l, r};
      l = e;
    }
    return l;
  }
  ExprPtr parse_unary() {
    if (peek().kind == Token::Minus) {
      int line = next().line;
      auto e = std::make_shared<Expr>();
      e->kind = Expr::Neg; e->line = line;
      e->args = {parse_unary()};
      return e;
    }
    return parse_postfix();
  }
  ExprPtr parse_postfix() {
    ExprPtr e = parse_primary();
    while (peek().kind == Token::LBracket) {
      int line = next().line;
      ExprPtr idx = parse_expr();
      expect(Token::RBracket, "']'");
      auto ix = std::make_shared<Expr>();
      ix->kind = Expr::Index; ix->line = line;
      ix->args = {e, idx};
      e = ix;
    }
    return e;
  }
  ExprPtr parse_primary() {
    const Token& t = peek();
    if (t.kind == Token::Int) {
      next();
      auto e = std::make_shared<Expr>();
      e->kind = Expr::Int; e->ival = t.ival; e->line = t.line;
      return e;
    }
    if (t.kind == Token::Ident) {
      next();
      if (peek().kind == Token::LParen) {
        next();
        auto e = std::make_shared<Expr>();
        e->kind = Expr::Call; e->name = t.text; e->line = t.line;
        if (peek().kind != Token::RParen) {
          e->args.push_back(parse_expr());
          while (accept(Token::Comma)) e->args.push_back(parse_expr());
        }
        expect(Token::RParen, "')'");
        return e;
      }
      auto e = std::make_shared<Expr>();
      e->kind = Expr::Var; e->name = t.text; e->line = t.line;
      return e;
    }
    if (t.kind == Token::LBracket) {
      next();
      auto e = std::make_shared<Expr>();
      e->kind = Expr::ArrayLit; e->line = t.line;
      if (peek().kind != Token::RBracket) {
        e->args.push_back(parse_expr());
        while (accept(Token::Comma)) e->args.push_back(parse_expr());
      }
      expect(Token::RBracket, "']'");
      return e;
    }
    if (t.kind == Token::LParen) {
      next();
      ExprPtr e = parse_expr();
      expect(Token::RParen, "')'");
      return e;
    }
    throw Error("line " + std::to_string(t.line) + ": expected expression, got '" + t.text + "'");
  }

  std::vector<Token> toks_;
  std::size_t pos_ = 0;
};

// Deterministic lowering to P-machine code. Slots 0..99 hold scalars and
// temporaries; array blocks are statically allocated from cell 100 up.
class CodeGen {
 public:
  struct Patch {
    std::size_t idx;
    std::string name;
    int line;
  };

  std::vector<Instr> compile(const Program& prog) {
    for (const FnDef& f : prog.functions) {
      if (fn_arity_.count(f.name))
        throw Error("line " + std::to_string(f.line) + ": duplicate function '" + f.name + "'");
      fn_arity_[f.name] = static_cast<int>(f.params.size());
    }
    std::size_t jmp_main = emit(Op::JMP, 0, 0);
    for (const FnDef& f : prog.functions) gen_function(f);
    patch(jmp_main, static_cast<std::int64_t>(code_.size()));
    begin_region();
    in_function_ = false;
    for (const Stmt& s : prog.stmts) gen_stmt(s);
    emit(Op::HALT, 0, 0);
    for (const Patch& p : patches_) {
      auto it = fn_addr_.find(p.name);
      if (it == fn_addr_.end())
        throw Error("line " + std::to_string(p.line) + ": call to undefined function '" +
                    p.name + "'");
      patch(p.idx, static_cast<std::int64_t>(it->second));
    }
    return code_;
  }

  void gen_function(const FnDef& f) {
    begin_region();
    fn_addr_[f.name] = code_.size();
    std::vector<int> param_slots;
    for (const std::string& p : f.params) param_slots.push_back(slot_of(p, f.line, true));
    // Prologue: pop arguments into parameter slots, last parameter first.
    for (std::size_t i = param_slots.size(); i-- > 0;)
      emit(Op::STO, param_slots[i], f.line);
    in_function_ = true;
    current_fn_ = f.name;
    saw_return_ = false;
    for (const Stmt& s : f.body) gen_stmt(s);
    if (!saw_return_)
      throw Error("line " + std::to_string(f.line) + ": function '" + f.name +
                  "' must end with return");
    in_function_ = false;
    current_fn_.clear();
  }

  void begin_region() { slots_.clear(); }

 private:
  std::size_t emit(Op op, std::int64_t arg, int line) {
    code_.push_back(Instr{op, arg, line});
    return code_.size() - 1;
  }
  void patch(std::size_t idx, std::int64_t target) { code_[idx].arg = target; }

  int slot_of(const std::string& name, int line, bool create) {
    auto it = slots_.find(name);
    if (it != slots_.end()) return it->second;
    if (!create)
      throw Error("line " + std::to_string(line) + ": undefined variable '" + name + "'");
    if (next_slot_ >= 100) throw Error("line " + std::to_string(line) + ": out of scalar slots");
    int s = next_slot_++;
    slots_[name] = s;
    return s;
  }
  int temp_slot() {
    if (next_slot_ >= 100) throw Error("out of scalar slots for temporaries");
    return next_slot_++;
  }
  int alloc_array(std::size_t n) {
    int base = next_free_;
    next_free_ += 1 + static_cast<int>(n);
    if (next_free_ >= static_cast<int>(Machine::kMemSize))
      throw Error("out of P-machine memory for array literal");
    return base;
  }

  void gen_stmt(const Stmt& s) {
    switch (s.kind) {
      case Stmt::Return: {
        if (!in_function_)
          throw Error("line " + std::to_string(s.line) + ": return outside function");
        gen_expr(*s.expr);
        emit(Op::RET, 0, s.line);
        saw_return_ = true;
        break;
      }
      case Stmt::Let: {
        int slot = slot_of(s.name, s.line, true);
        gen_expr(*s.expr);
        emit(Op::STO, slot, s.line);
        break;
      }
      case Stmt::Assign: {
        int slot = slot_of(s.name, s.line, false);
        gen_expr(*s.expr);
        emit(Op::STO, slot, s.line);
        break;
      }
      case Stmt::Print: {
        gen_expr(*s.expr);
        emit(Op::PRINT, 0, s.line);
        break;
      }
    }
  }

  void gen_expr(const Expr& e) {
    switch (e.kind) {
      case Expr::Int:
        emit(Op::LIT, e.ival, e.line);
        break;
      case Expr::Var: {
        int slot = slot_of(e.name, e.line, false);
        emit(Op::LOD, slot, e.line);
        break;
      }
      case Expr::Neg:
        gen_expr(*e.args[0]);
        emit(Op::NEG, 0, e.line);
        break;
      case Expr::Binary: {
        gen_expr(*e.args[0]);
        gen_expr(*e.args[1]);
        Op op;
        if (e.name == "+") op = Op::ADD;
        else if (e.name == "-") op = Op::SUB;
        else if (e.name == "*") op = Op::MUL;
        else if (e.name == "/") op = Op::DIV;
        else if (e.name == "%") op = Op::MOD;
        else if (e.name == "==") op = Op::EQ;
        else if (e.name == "!=") op = Op::NE;
        else if (e.name == "<") op = Op::LT;
        else if (e.name == "<=") op = Op::LE;
        else if (e.name == ">") op = Op::GT;
        else if (e.name == ">=") op = Op::GE;
        else throw Error("line " + std::to_string(e.line) + ": unknown operator '" + e.name + "'");
        emit(op, 0, e.line);
        break;
      }
      case Expr::ArrayLit: {
        int base = alloc_array(e.args.size());
        emit(Op::LIT, base, e.line);
        emit(Op::LIT, static_cast<std::int64_t>(e.args.size()), e.line);
        emit(Op::STO, base, e.line);
        for (std::size_t i = 0; i < e.args.size(); ++i) {
          emit(Op::LIT, base, e.line);
          emit(Op::LIT, static_cast<std::int64_t>(i), e.line);
          gen_expr(*e.args[i]);
          emit(Op::ASTORE, 0, e.line);
        }
        emit(Op::LIT, base, e.line);
        break;
      }
      case Expr::Index:
        gen_expr(*e.args[0]);
        gen_expr(*e.args[1]);
        emit(Op::ALOAD, 0, e.line);
        break;
      case Expr::Call: {
        if (e.name == "len") {
          if (e.args.size() != 1)
            throw Error("line " + std::to_string(e.line) + ": len() takes exactly 1 argument");
          gen_expr(*e.args[0]);
          emit(Op::ALEN, 0, e.line);
          break;
        }
        if (e.name == "sum") {
          if (e.args.size() != 1)
            throw Error("line " + std::to_string(e.line) + ": sum() takes exactly 1 argument");
          gen_sum(*e.args[0], e.line);
          break;
        }
        {
          auto it = fn_arity_.find(e.name);
          if (it == fn_arity_.end())
            throw Error("line " + std::to_string(e.line) + ": unknown function '" + e.name +
                        "'");
          if (static_cast<int>(e.args.size()) != it->second)
            throw Error("line " + std::to_string(e.line) + ": function '" + e.name +
                        "' takes " + std::to_string(it->second) + " argument(s), got " +
                        std::to_string(e.args.size()));
          if (in_function_ && e.name == current_fn_)
            throw Error("line " + std::to_string(e.line) +
                        ": recursion not supported in v2 (function '" + e.name + "')");
          for (const auto& a : e.args) gen_expr(*a);
          std::size_t idx = emit(Op::CALL, 0, e.line);
          patches_.push_back(Patch{idx, e.name, e.line});
          break;
        }
      }
    }
  }

  // sum(a): acc=0; i=0; loop: if i>=len(a) goto end; acc+=a[i]; i++; goto loop; end: acc
  void gen_sum(const Expr& arr, int line) {
    int t_base = temp_slot();
    int t_acc = temp_slot();
    int t_i = temp_slot();
    gen_expr(arr);
    emit(Op::STO, t_base, line);
    emit(Op::LIT, 0, line);
    emit(Op::STO, t_acc, line);
    emit(Op::LIT, 0, line);
    emit(Op::STO, t_i, line);
    std::size_t loop = code_.size();
    emit(Op::LOD, t_i, line);
    emit(Op::LOD, t_base, line);
    emit(Op::ALEN, 0, line);
    emit(Op::LT, 0, line);
    std::size_t jz = emit(Op::JZ, 0, line);
    emit(Op::LOD, t_base, line);
    emit(Op::LOD, t_i, line);
    emit(Op::ALOAD, 0, line);
    emit(Op::LOD, t_acc, line);
    emit(Op::ADD, 0, line);
    emit(Op::STO, t_acc, line);
    emit(Op::LOD, t_i, line);
    emit(Op::LIT, 1, line);
    emit(Op::ADD, 0, line);
    emit(Op::STO, t_i, line);
    emit(Op::JMP, static_cast<std::int64_t>(loop), line);
    patch(jz, static_cast<std::int64_t>(code_.size()));
    emit(Op::LOD, t_acc, line);
  }

  std::vector<Instr> code_;
  std::map<std::string, int> slots_;
  std::map<std::string, int> fn_arity_;
  std::map<std::string, std::size_t> fn_addr_;
  std::vector<Patch> patches_;
  bool in_function_ = false;
  bool saw_return_ = false;
  std::string current_fn_;
  int next_slot_ = 0;
  int next_free_ = 100;
};

inline std::vector<Instr> compile_source(const std::string& src) {
  Parser p(lex(src));
  CodeGen g;
  return g.compile(p.parse_program());
}

inline Outcome run_source(const std::string& src) {
  Machine m;
  return m.run(compile_source(src));
}

inline void selftest_grammar(T& t) {
  {
    Outcome o = run_source("let a = 2 + 3 * 4; print a; let b = (10 - 4) / 2; print b;");
    t.check(o.ok && o.output == std::vector<std::int64_t>({14, 3}), "grammar precedence 14, 3");
  }
  {
    Outcome o = run_source("let a = [1, 2, 3, 4]; print sum(a); print len(a); print a[2];");
    t.check(o.ok && o.output == std::vector<std::int64_t>({10, 4, 3}), "grammar arrays 10, 4, 3");
  }
  {
    Outcome o = run_source("print 3 < 4; print 5 == 5; print 2 >= 3; print 7 % 3;");
    t.check(o.ok && o.output == std::vector<std::int64_t>({1, 1, 0, 1}), "grammar comparisons");
  }
  t.expect_error("index assignment rejected (not in v1 grammar)",
                 [] { (void)compile_source("let a = [5]; a[0] = 9; print a[0];"); });
  {
    Outcome o = run_source("fn double(x) { return x * 2; } print double(21);");
    t.check(o.ok && o.output == std::vector<std::int64_t>({42}), "grammar fn double(21)=42");
  }
  {
    Outcome o = run_source(
        "fn add(a, b) { return a + b; } fn double(x) { return x * 2; } "
        "print add(3, 4); print double(add(1, 2));");
    t.check(o.ok && o.output == std::vector<std::int64_t>({7, 6}),
            "grammar fn two params + nested call");
  }
  {
    Outcome o = run_source("fn f(x) { let y = x + 1; return y * 2; } print f(3);");
    t.check(o.ok && o.output == std::vector<std::int64_t>({8}), "grammar fn local let");
  }
  t.expect_error("call to undefined function rejected",
                 [] { (void)compile_source("print nosuch(1);"); });
  t.expect_error("wrong function arity rejected",
                 [] { (void)compile_source("fn f(x) { return x; } print f(1, 2);"); });
  t.expect_error("return outside function rejected",
                 [] { (void)compile_source("return 1;"); });
  t.expect_error("function without return rejected",
                 [] { (void)compile_source("fn f(x) { let y = x; } print f(1);"); });
  t.expect_error("recursion rejected in v2",
                 [] { (void)compile_source("fn f(x) { return f(x); } print f(1);"); });
  t.expect_error("duplicate function rejected",
                 [] { (void)compile_source("fn f(x) { return x; } fn f(y) { return y; }"); });
  t.expect_error("missing semicolon rejected",
                 [] { (void)compile_source("let a = 1 print a;"); });
  t.expect_error("unknown function rejected",
                 [] { (void)compile_source("print frobnicate(1);"); });
  t.expect_error("sum arity rejected",
                 [] { (void)compile_source("let a = [1]; print sum(a, a);"); });
  t.expect_error("integer literal overflow rejected",
                 [] { (void)compile_source("print 9999999999999999999999;"); });
  {
    Outcome o = run_source("print 1 / 0;");
    t.check(!o.ok && o.fail == Fail::DivByZero, "grammar div by zero fails closed at runtime");
  }
  {
    Outcome o = run_source("let a = [1]; print a[5];");
    t.check(!o.ok && o.fail == Fail::BadAddress, "grammar OOB index fails closed at runtime");
  }
  // Source locations survive lowering: the DIV sits on line 2.
  {
    std::vector<Instr> code = compile_source("print 1;\nprint 1 / 0;\n");
    bool found = false;
    for (const Instr& in : code)
      if (in.op == Op::DIV && in.line == 2) found = true;
    t.check(found, "source locations preserved in lowering");
  }
}

}  // namespace hermetic
