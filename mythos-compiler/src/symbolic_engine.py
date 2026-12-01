"""SymPy-based symbolic synthesis, normalization, and residual verification engine."""
from __future__ import annotations

import hashlib
import json
from dataclasses import dataclass, field
from typing import Any

import sympy
from sympy import (
    Derivative,
    Dummy,
    Eq,
    Function,
    ImmutableMatrix,
    Integer,
    Integral,
    Limit,
    Matrix,
    Poly,
    Product,
    Rational,
    Sum,
    Symbol,
    apart,
    cancel,
    collect,
    cse,
    diff,
    discriminant,
    expand,
    factor,
    groebner,
    integrate,
    lambdify,
    refine,
    resultant,
    series,
    simplify,
    together,
)
from sympy.assumptions import Q
from sympy.core.relational import Relational


@dataclass(frozen=True)
class SymbolicIR:
    """Typed intermediate representation of a mathematical expression or proposition."""

    ir_id: str
    raw_expression: str
    sympy_expr: Any
    lhs: Any
    rhs: Any
    variables: tuple[str, ...]
    variable_domains: dict[str, str]
    assumptions: tuple[str, ...]
    denominator_restrictions: tuple[str, ...]
    branch_conditions: tuple[str, ...]
    quantifiers: tuple[dict[str, str], ...]
    canonical_ast: str
    normalized_ast: str
    is_matrix: bool = False
    is_relational: bool = False

    def to_dict(self) -> dict[str, Any]:
        return {
            "ir_id": self.ir_id,
            "raw_expression": self.raw_expression,
            "variables": list(self.variables),
            "variable_domains": dict(self.variable_domains),
            "assumptions": list(self.assumptions),
            "denominator_restrictions": list(self.denominator_restrictions),
            "branch_conditions": list(self.branch_conditions),
            "quantifiers": [dict(q) for q in self.quantifiers],
            "canonical_ast": self.canonical_ast,
            "normalized_ast": self.normalized_ast,
            "is_matrix": self.is_matrix,
            "is_relational": self.is_relational,
        }


@dataclass(frozen=True)
class SymbolicVerdict:
    """Classification of symbolic evaluation without conflating unevaluated forms with proof."""

    status: str  # IDENTICALLY_ZERO, CONDITIONALLY_ZERO, NONZERO, UNRESOLVED
    residual_str: str
    normalized_residual_str: str
    denominator_conditions: tuple[str, ...]
    exact_rational_repr: dict[str, int] | None = None
    groebner_reduced: str | None = None
    notes: str = ""

    def to_dict(self) -> dict[str, Any]:
        return {
            "status": self.status,
            "residual_str": self.residual_str,
            "normalized_residual_str": self.normalized_residual_str,
            "denominator_conditions": list(self.denominator_conditions),
            "exact_rational_repr": self.exact_rational_repr,
            "groebner_reduced": self.groebner_reduced,
            "notes": self.notes,
        }


def _make_symbol(name: str, domain: str) -> Symbol:
    """Create a SymPy Symbol with explicit domain assumptions."""
    d = domain.lower().strip()
    if d in {"nat", "n", "ℕ", "nonnegative_integer"}:
        return Symbol(name, integer=True, nonnegative=True)
    if d in {"pos_nat", "positive_integer", "ℕ+"}:
        return Symbol(name, integer=True, positive=True)
    if d in {"int", "z", "ℤ", "integer"}:
        return Symbol(name, integer=True)
    if d in {"rat", "q", "ℚ", "rational"}:
        return Symbol(name, rational=True)
    if d in {"real", "r", "ℝ"}:
        return Symbol(name, real=True)
    if d in {"pos_real", "positive_real", "ℝ+"}:
        return Symbol(name, real=True, positive=True)
    if d in {"nonzero_real"}:
        return Symbol(name, real=True, nonzero=True)
    if d in {"complex", "c", "ℂ"}:
        return Symbol(name, complex=True)
    return Symbol(name, real=True)


def _extract_denominators(expr: Any) -> tuple[str, ...]:
    """Collect all nontrivial denominator expressions that must be nonzero."""
    denoms: list[str] = []
    if expr is sympy.true or expr is sympy.false:
        return ()
    if isinstance(expr, (Matrix, ImmutableMatrix)):
        for elem in expr:
            denoms.extend(_extract_denominators(elem))
        return tuple(sorted(set(denoms)))
    try:
        _, d = sympy.fraction(together(expr))
        if d != Integer(1) and not d.is_Number:
            denoms.append(f"{sympy.srepr(d)} != 0")
    except Exception:
        pass
    for sub in sympy.preorder_traversal(expr):
        if sub.is_Pow and sub.exp.is_number and sub.exp.is_negative:
            base = sub.base
            if not base.is_Number:
                denoms.append(f"{str(base)} != 0")
    return tuple(sorted(set(denoms)))


def _canonical_ast(expr: Any) -> str:
    """Produce a deterministic structural AST string using Dummy canonicalization."""
    if isinstance(expr, (Matrix, ImmutableMatrix)):
        rows = [[_canonical_ast(expr[i, j]) for j in range(expr.cols)] for i in range(expr.rows)]
        return f"Matrix({json.dumps(rows)})"
    free = sorted(expr.free_symbols, key=lambda s: s.name) if hasattr(expr, "free_symbols") else []
    mapping = {s: Dummy(f"v{idx}") for idx, s in enumerate(free)}
    try:
        canon = expr.subs(mapping)
        return sympy.srepr(canon)
    except Exception:
        return sympy.srepr(expr)


def _parse_expr_with_domains(
    text: str, variable_domains: dict[str, str]
) -> Any:
    """Parse a mathematical string into a SymPy object with typed symbols."""
    local_dict: dict[str, Any] = {
        "Symbol": Symbol,
        "Dummy": Dummy,
        "Integer": Integer,
        "Rational": Rational,
        "Function": Function,
        "Eq": Eq,
        "Poly": Poly,
        "Matrix": Matrix,
        "ImmutableMatrix": ImmutableMatrix,
        "Sum": Sum,
        "Product": Product,
        "Limit": Limit,
        "Integral": Integral,
        "Derivative": Derivative,
        "diff": diff,
        "integrate": integrate,
        "series": series,
        "resultant": resultant,
        "discriminant": discriminant,
        "sin": sympy.sin,
        "cos": sympy.cos,
        "tan": sympy.tan,
        "exp": sympy.exp,
        "log": sympy.log,
        "sqrt": sympy.sqrt,
        "Abs": sympy.Abs,
        "pi": sympy.pi,
        "E": sympy.E,
        "I": sympy.I,
    }
    for vname, dom in variable_domains.items():
        local_dict[vname] = _make_symbol(vname, dom)
    cleaned = text.strip()
    if "=" in cleaned and not any(op in cleaned for op in ("==", "!=", "<=", ">=")):
        parts = cleaned.split("=", 1)
        lhs = sympy.sympify(parts[0].strip(), locals=local_dict)
        rhs = sympy.sympify(parts[1].strip(), locals=local_dict)
        return Eq(lhs, rhs)
    if "==" in cleaned:
        parts = cleaned.split("==", 1)
        lhs = sympy.sympify(parts[0].strip(), locals=local_dict)
        rhs = sympy.sympify(parts[1].strip(), locals=local_dict)
        return Eq(lhs, rhs)
    return sympy.sympify(cleaned, locals=local_dict)


def construct_symbolic_ir(
    expression_text: str,
    variable_domains: dict[str, str] | None = None,
    assumptions: list[str] | tuple[str, ...] | None = None,
    quantifiers: list[dict[str, str]] | tuple[dict[str, str], ...] | None = None,
    branch_conditions: list[str] | tuple[str, ...] | None = None,
) -> SymbolicIR:
    """Convert a mathematical expression into a typed SymbolicIR."""
    vdoms = dict(variable_domains or {})
    assump = tuple(sorted(set(assumptions or ())))
    quants = tuple(dict(q) for q in (quantifiers or ()))
    branches = tuple(sorted(set(branch_conditions or ())))
    expr = _parse_expr_with_domains(expression_text, vdoms)
    is_rel = isinstance(expr, Relational) or isinstance(expr, Eq)
    is_mat = isinstance(expr, (Matrix, ImmutableMatrix))
    if expr is sympy.true:
        lhs, rhs = Integer(0), Integer(0)
    elif expr is sympy.false:
        lhs, rhs = Integer(1), Integer(0)
    elif isinstance(expr, Eq):
        lhs, rhs = expr.lhs, expr.rhs
    elif is_rel:
        lhs, rhs = expr.lhs, expr.rhs
    else:
        lhs, rhs = expr, Integer(0)
    free_names: set[str] = set()
    for part in (lhs, rhs):
        if hasattr(part, "free_symbols"):
            free_names.update(s.name for s in part.free_symbols)
    for vname in sorted(free_names):
        vdoms.setdefault(vname, "real")
    denoms = tuple(sorted(set(_extract_denominators(lhs) + _extract_denominators(rhs))))
    norm_expr = normalize_expressions(lhs - rhs)
    c_ast = _canonical_ast(expr)
    n_ast = _canonical_ast(norm_expr)
    ir_payload = json.dumps(
        {
            "c_ast": c_ast,
            "n_ast": n_ast,
            "vdoms": vdoms,
            "assump": assump,
            "quants": quants,
        },
        sort_keys=True,
    )
    ir_id = hashlib.sha256(ir_payload.encode("utf-8")).hexdigest()[:16]
    return SymbolicIR(
        ir_id=ir_id,
        raw_expression=expression_text,
        sympy_expr=expr,
        lhs=lhs,
        rhs=rhs,
        variables=tuple(sorted(free_names)),
        variable_domains=vdoms,
        assumptions=assump,
        denominator_restrictions=denoms,
        branch_conditions=branches,
        quantifiers=quants,
        canonical_ast=c_ast,
        normalized_ast=n_ast,
        is_matrix=is_mat,
        is_relational=is_rel,
    )


def normalize_expressions(expr: Any, assumptions_predicate: Any = True) -> Any:
    """Normalize a SymPy expression using expansion, cancellation, factoring, and refinement."""
    if expr is sympy.true or expr is sympy.false:
        return Integer(0) if expr is sympy.true else Integer(1)
    if isinstance(expr, (Matrix, ImmutableMatrix)):
        return expr.applyfunc(lambda e: normalize_expressions(e, assumptions_predicate))
    if isinstance(expr, Eq):
        return Eq(
            normalize_expressions(expr.lhs - expr.rhs, assumptions_predicate),
            Integer(0),
        )
    if isinstance(expr, (Sum, Product, Limit, Integral, Derivative)):
        try:
            evaluated = expr.doit(deep=False)
            if evaluated != expr and not isinstance(
                evaluated, (Sum, Product, Limit, Integral, Derivative)
            ):
                return normalize_expressions(evaluated, assumptions_predicate)
        except Exception:
            pass
        return expr
    try:
        step = together(expr)
        step = cancel(step)
        step = expand(step)
        step = simplify(step)
        if assumptions_predicate is not True:
            step = refine(step, assumptions_predicate)
        return step
    except Exception:
        return expr


def identify_equivalent_forms(expr: Any) -> dict[str, str]:
    """Produce canonical algebraic representations across multiple SymPy normal forms."""
    if isinstance(expr, (Matrix, ImmutableMatrix)):
        return {
            "matrix": str(expr),
            "expanded": str(expr.applyfunc(expand)),
            "simplified": str(expr.applyfunc(simplify)),
        }
    forms: dict[str, str] = {"raw": str(expr)}
    for name, fn in (
        ("expanded", expand),
        ("factored", factor),
        ("cancelled", cancel),
        ("together", together),
        ("simplified", simplify),
    ):
        try:
            forms[name] = str(fn(expr))
        except Exception:
            forms[name] = str(expr)
    try:
        free = sorted(expr.free_symbols, key=lambda s: s.name)
        if free:
            forms["collected"] = str(collect(expand(expr), free[0]))
            if expr.is_rational_function(*free):
                forms["apart"] = str(apart(expr, free[0]))
    except Exception:
        pass
    try:
        replacements, reduced = cse([expr])
        forms["cse"] = json.dumps(
            {
                "defs": [[str(k), str(v)] for k, v in replacements],
                "exprs": [str(r) for r in reduced],
            }
        )
    except Exception:
        pass
    return forms


def _build_assumptions_predicate(
    variable_domains: dict[str, str], assumptions: tuple[str, ...]
) -> Any:
    """Construct a SymPy Q predicate from variable domains and assumptions."""
    preds: list[Any] = []
    for vname, dom in variable_domains.items():
        sym = _make_symbol(vname, dom)
        d = dom.lower().strip()
        if d in {"nat", "n", "ℕ", "nonnegative_integer"}:
            preds.extend([Q.integer(sym), Q.nonnegative(sym)])
        elif d in {"pos_nat", "positive_integer", "ℕ+"}:
            preds.extend([Q.integer(sym), Q.positive(sym)])
        elif d in {"int", "z", "ℤ", "integer"}:
            preds.append(Q.integer(sym))
        elif d in {"real", "r", "ℝ"}:
            preds.append(Q.real(sym))
        elif d in {"pos_real", "positive_real", "ℝ+"}:
            preds.append(Q.positive(sym))
    for a in assumptions:
        if ">" in a and ">=" not in a:
            left = a.split(">", 1)[0].strip()
            right = a.split(">", 1)[1].strip()
            if right == "0" and left in variable_domains:
                preds.append(Q.positive(_make_symbol(left, variable_domains[left])))
        elif "!=" in a:
            left = a.split("!=", 1)[0].strip()
            right = a.split("!=", 1)[1].strip()
            if right == "0" and left in variable_domains:
                preds.append(Q.nonzero(_make_symbol(left, variable_domains[left])))
    if not preds:
        return True
    result = preds[0]
    for p in preds[1:]:
        result = result & p
    return result


def evaluate_symbolically(ir: SymbolicIR) -> SymbolicVerdict:
    """Evaluate residual = normalize(lhs - rhs) and classify rigorously."""
    raw_residual = ir.lhs - ir.rhs
    pred = _build_assumptions_predicate(ir.variable_domains, ir.assumptions)
    norm_res = normalize_expressions(raw_residual, pred)
    if isinstance(norm_res, (Sum, Product, Limit, Integral, Derivative)):
        return SymbolicVerdict(
            status="UNRESOLVED",
            residual_str=str(raw_residual),
            normalized_residual_str=str(norm_res),
            denominator_conditions=ir.denominator_restrictions,
            notes="Unevaluated symbolic operator cannot be treated as proof.",
        )
    has_unevaluated = any(
        isinstance(node, (Sum, Product, Limit, Integral, Derivative))
        for node in sympy.preorder_traversal(norm_res)
    )
    if has_unevaluated:
        return SymbolicVerdict(
            status="UNRESOLVED",
            residual_str=str(raw_residual),
            normalized_residual_str=str(norm_res),
            denominator_conditions=ir.denominator_restrictions,
            notes="Contains unevaluated symbolic subexpressions.",
        )
    if isinstance(norm_res, (Matrix, ImmutableMatrix)):
        is_zero_mat = all(elem == Integer(0) for elem in norm_res)
        if is_zero_mat:
            status = "CONDITIONALLY_ZERO" if ir.denominator_restrictions else "IDENTICALLY_ZERO"
        elif any(elem.is_number and elem != Integer(0) for elem in norm_res):
            status = "NONZERO"
        else:
            status = "UNRESOLVED"
        return SymbolicVerdict(
            status=status,
            residual_str=str(raw_residual),
            normalized_residual_str=str(norm_res),
            denominator_conditions=ir.denominator_restrictions,
        )
    exact_rat: dict[str, int] | None = None
    if isinstance(norm_res, Rational) and not isinstance(norm_res, Integer):
        exact_rat = {"num": int(norm_res.p), "den": int(norm_res.q)}
    elif isinstance(norm_res, Integer):
        exact_rat = {"num": int(norm_res), "den": 1}
    groebner_str: str | None = None
    if norm_res == Integer(0):
        status = (
            "CONDITIONALLY_ZERO"
            if (ir.denominator_restrictions or ir.branch_conditions)
            else "IDENTICALLY_ZERO"
        )
        return SymbolicVerdict(
            status=status,
            residual_str=str(raw_residual),
            normalized_residual_str="0",
            denominator_conditions=ir.denominator_restrictions,
            exact_rational_repr={"num": 0, "den": 1},
        )
    free = sorted(norm_res.free_symbols, key=lambda s: s.name) if hasattr(norm_res, "free_symbols") else []
    if free:
        try:
            poly = Poly(norm_res, *free)
            gb = groebner([poly], *free, order="lex")
            groebner_str = str(list(gb))
            if gb.is_zero:
                status = (
                    "CONDITIONALLY_ZERO"
                    if (ir.denominator_restrictions or ir.branch_conditions)
                    else "IDENTICALLY_ZERO"
                )
                return SymbolicVerdict(
                    status=status,
                    residual_str=str(raw_residual),
                    normalized_residual_str="0",
                    denominator_conditions=ir.denominator_restrictions,
                    groebner_reduced=groebner_str,
                )
        except Exception:
            pass
    if norm_res.is_number:
        if norm_res.equals(Integer(0)):
            status = (
                "CONDITIONALLY_ZERO"
                if (ir.denominator_restrictions or ir.branch_conditions)
                else "IDENTICALLY_ZERO"
            )
            return SymbolicVerdict(
                status=status,
                residual_str=str(raw_residual),
                normalized_residual_str="0",
                denominator_conditions=ir.denominator_restrictions,
                exact_rational_repr=exact_rat,
            )
        return SymbolicVerdict(
            status="NONZERO",
            residual_str=str(raw_residual),
            normalized_residual_str=str(norm_res),
            denominator_conditions=ir.denominator_restrictions,
            exact_rational_repr=exact_rat,
            groebner_reduced=groebner_str,
        )
    if free:
        try:
            fn = lambdify(free, norm_res, modules=["math"])
            probe = fn(*[1 for _ in free])
            if isinstance(probe, (int, float)) and abs(probe) > 1e-12:
                return SymbolicVerdict(
                    status="NONZERO",
                    residual_str=str(raw_residual),
                    normalized_residual_str=str(norm_res),
                    denominator_conditions=ir.denominator_restrictions,
                    groebner_reduced=groebner_str,
                )
        except Exception:
            pass
    return SymbolicVerdict(
        status="UNRESOLVED",
        residual_str=str(raw_residual),
        normalized_residual_str=str(norm_res),
        denominator_conditions=ir.denominator_restrictions,
        exact_rational_repr=exact_rat,
        groebner_reduced=groebner_str,
    )
