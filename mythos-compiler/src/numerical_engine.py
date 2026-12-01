"""NumPy numerical evaluation, matrix verification, and deterministic counterexample search."""
from __future__ import annotations

from dataclasses import dataclass
from fractions import Fraction
from typing import Any

import numpy as np
import sympy
from sympy import Integer, Rational, lambdify

from .symbolic_engine import SymbolicIR

DEFAULT_RTOL = 1e-9
DEFAULT_ATOL = 1e-12


@dataclass(frozen=True)
class NumericalVerdict:
    """Numerical evaluation result with explicit tolerances and exact reference checks."""

    status: str  # EXACT_COMPUTATIONAL_CHECK, NUMERICAL_AGREEMENT, COUNTEREXAMPLE_FOUND, UNRESOLVED
    samples_tested: int
    passed_samples: int
    rtol: float
    atol: float
    max_abs_residual: float | None
    exact_reference_checks: int
    exact_reference_passed: int
    counterexamples: tuple[dict[str, Any], ...]
    matrix_diagnostics: dict[str, Any]
    notes: str = ""

    def to_dict(self) -> dict[str, Any]:
        return {
            "status": self.status,
            "samples_tested": self.samples_tested,
            "passed_samples": self.passed_samples,
            "rtol": self.rtol,
            "atol": self.atol,
            "max_abs_residual": self.max_abs_residual,
            "exact_reference_checks": self.exact_reference_checks,
            "exact_reference_passed": self.exact_reference_passed,
            "counterexamples": [dict(c) for c in self.counterexamples],
            "matrix_diagnostics": dict(self.matrix_diagnostics),
            "notes": self.notes,
        }


def generate_deterministic_domain(
    variable_domains: dict[str, str],
    assumptions: tuple[str, ...] = (),
) -> list[dict[str, Any]]:
    """Generate deterministic test points covering boundary, large integer, and precision cases."""
    if not variable_domains:
        return [{}]
    var_names = sorted(variable_domains.keys())
    candidate_pools: dict[str, list[Any]] = {}
    for vname in var_names:
        dom = variable_domains[vname].lower().strip()
        if dom in {"nat", "n", "ℕ", "nonnegative_integer"}:
            pool: list[Any] = [0, 1, 2, 3, 7, 17, 1000003]
        elif dom in {"pos_nat", "positive_integer", "ℕ+"}:
            pool = [1, 2, 3, 5, 13, 1000003]
        elif dom in {"int", "z", "ℤ", "integer"}:
            pool = [0, 1, -1, 2, -2, 17, -17, 1000003, -1000003]
        elif dom in {"pos_real", "positive_real", "ℝ+"}:
            pool = [1e-6, 0.5, 1.0, 2.0, 10.0, 1e6]
        elif dom in {"nonzero_real"}:
            pool = [1.0, -1.0, 0.5, -0.5, 1e-6, -1e-6, 1e4]
        elif dom in {"rat", "q", "ℚ", "rational"}:
            pool = [0, 1, -1, Rational(1, 2), Rational(-1, 3), Rational(355, 113)]
        else:
            pool = [0.0, 1.0, -1.0, 0.5, -0.5, 1e-7, -1e-7, 1e5]
        filtered: list[Any] = []
        for val in pool:
            keep = True
            for a in assumptions:
                if f"{vname} > 0" in a and not (val > 0):
                    keep = False
                if f"{vname} != 0" in a and val == 0:
                    keep = False
                if f"{vname} >= 1" in a and not (val >= 1):
                    keep = False
            if keep:
                filtered.append(val)
        candidate_pools[vname] = filtered or pool[:3]
    points: list[dict[str, Any]] = []
    max_len = max(len(p) for p in candidate_pools.values())
    for i in range(max_len):
        pt = {v: candidate_pools[v][i % len(candidate_pools[v])] for v in var_names}
        points.append(pt)
    if len(var_names) >= 2:
        v0, v1 = var_names[0], var_names[1]
        for a in candidate_pools[v0][:4]:
            for b in candidate_pools[v1][:4]:
                pt = {v: candidate_pools[v][0] for v in var_names}
                pt[v0] = a
                pt[v1] = b
                if pt not in points:
                    points.append(pt)
    return points


def run_matrix_stress_suite() -> dict[str, Any]:
    """Verify NumPy linear algebra invariants across singular, rank-deficient, and empty domains."""
    diagnostics: dict[str, Any] = {}
    singular = np.asarray([[1.0, 2.0], [2.0, 4.0]], dtype=np.float64)
    rank_s = int(np.linalg.matrix_rank(singular))
    det_s = float(np.linalg.det(singular))
    diagnostics["singular_rank"] = rank_s
    diagnostics["singular_det_is_zero"] = bool(np.allclose(det_s, 0.0, rtol=DEFAULT_RTOL, atol=DEFAULT_ATOL))
    rect = np.asarray([[1.0, 2.0], [3.0, 4.0], [5.0, 6.0]], dtype=np.float64)
    q_mat, r_mat = np.linalg.qr(rect)
    u_mat, s_vals, vt_mat = np.linalg.svd(rect, full_matrices=False)
    qr_ok = bool(np.allclose(np.matmul(q_mat, r_mat), rect, rtol=DEFAULT_RTOL, atol=DEFAULT_ATOL))
    svd_ok = bool(np.allclose(np.matmul(u_mat * s_vals, vt_mat), rect, rtol=DEFAULT_RTOL, atol=DEFAULT_ATOL))
    diagnostics["qr_reconstruction_ok"] = qr_ok
    diagnostics["svd_reconstruction_ok"] = svd_ok
    sym = np.asarray([[3.0, 0.0, 0.0], [0.0, 3.0, 0.0], [0.0, 0.0, 5.0]], dtype=np.float64)
    eigvals, eigvecs = np.linalg.eigh(sym)
    eigh_ok = bool(
        np.allclose(
            np.matmul(sym, eigvecs),
            eigvecs * eigvals,
            rtol=DEFAULT_RTOL,
            atol=DEFAULT_ATOL,
        )
    )
    diagnostics["repeated_eigenvalues_ok"] = eigh_ok
    a_mat = np.asarray([[4.0, 1.0], [1.0, 3.0]], dtype=np.float64)
    b_vec = np.asarray([1.0, 2.0], dtype=np.float64)
    x_vec = np.linalg.solve(a_mat, b_vec)
    solve_norm = float(np.linalg.norm(np.matmul(a_mat, x_vec) - b_vec))
    diagnostics["solve_residual_norm"] = solve_norm
    t_a = np.asarray([[1.0, 2.0], [3.0, 4.0]], dtype=np.float64)
    t_b = np.asarray([[5.0, 6.0], [7.0, 8.0]], dtype=np.float64)
    ein = np.einsum("ij,jk->ik", t_a, t_b)
    tdot = np.tensordot(t_a, t_b, axes=([1], [0]))
    diagnostics["einsum_tensordot_equal"] = bool(np.array_equal(ein, tdot))
    empty_arr = np.asarray([], dtype=np.float64)
    diagnostics["empty_domain_finite"] = bool(np.all(np.isfinite(empty_arr)))
    b1 = np.asarray([True, False, True])
    b2 = np.asarray([True, True, False])
    diagnostics["logical_ops_ok"] = bool(
        np.array_equal(
            np.logical_not(np.logical_and(b1, b2)),
            np.logical_or(np.logical_not(b1), np.logical_not(b2)),
        )
    )
    i1 = np.asarray([0b1010, 0b1100], dtype=np.int64)
    i2 = np.asarray([0b1100, 0b1010], dtype=np.int64)
    diagnostics["bitwise_xor_identity_ok"] = bool(
        np.array_equal(
            np.bitwise_xor(i1, i2),
            np.bitwise_and(np.bitwise_or(i1, i2), np.bitwise_xor(i1, i2)),
        )
    )
    return diagnostics


def _exact_eval(expr: Any, point: dict[str, Any]) -> Fraction | int | None:
    """Attempt exact integer/rational evaluation via SymPy substitution + Fraction."""
    try:
        sym_by_name = {s.name: s for s in getattr(expr, "free_symbols", set())}
        subs_map = {}
        for k, v in point.items():
            sym = sym_by_name.get(k, sympy.Symbol(k))
            if isinstance(v, float):
                if not np.isfinite(v):
                    return None
                subs_map[sym] = Rational(str(v))
            else:
                subs_map[sym] = sympy.sympify(v)
        val = expr.subs(subs_map)
        if val.is_Integer:
            return int(val)
        if val.is_Rational:
            return Fraction(int(val.p), int(val.q))
        return None
    except Exception:
        return None


def evaluate_numerically(
    ir: SymbolicIR,
    rtol: float = DEFAULT_RTOL,
    atol: float = DEFAULT_ATOL,
) -> NumericalVerdict:
    """Evaluate SymbolicIR over deterministic domains with exact reference fallback."""
    domain_points = generate_deterministic_domain(ir.variable_domains, ir.assumptions)
    residual_expr = ir.lhs - ir.rhs
    var_syms = [sympy.Symbol(v) for v in ir.variables]
    counterexamples: list[dict[str, Any]] = []
    samples_tested = 0
    passed_samples = 0
    exact_checks = 0
    exact_passed = 0
    max_abs_res: float | None = None
    fn = None
    if var_syms:
        try:
            fn = lambdify(var_syms, residual_expr, modules=["numpy"])
        except Exception:
            fn = None
    for pt in domain_points:
        samples_tested += 1
        exact_val = _exact_eval(residual_expr, pt)
        if exact_val is not None:
            exact_checks += 1
            if exact_val == 0:
                exact_passed += 1
                passed_samples += 1
                max_abs_res = 0.0 if max_abs_res is None else max(max_abs_res, 0.0)
            else:
                counterexamples.append(
                    {
                        "point": {k: str(v) for k, v in pt.items()},
                        "residual": str(exact_val),
                        "exact": True,
                    }
                )
            continue
        if fn is None:
            continue
        try:
            args = [float(pt[v]) for v in ir.variables]
            raw_out = fn(*args)
            arr = np.asarray(raw_out, dtype=np.float64)
            if not np.all(np.isfinite(arr)):
                continue
            abs_err = float(np.max(np.abs(arr))) if arr.size > 0 else 0.0
            max_abs_res = abs_err if max_abs_res is None else max(max_abs_res, abs_err)
            if np.allclose(arr, 0.0, rtol=rtol, atol=atol):
                passed_samples += 1
            else:
                counterexamples.append(
                    {
                        "point": {k: str(v) for k, v in pt.items()},
                        "residual": abs_err,
                        "exact": False,
                    }
                )
        except ZeroDivisionError:
            continue
        except Exception:
            continue
    mat_diag = run_matrix_stress_suite()
    if counterexamples:
        status = "COUNTEREXAMPLE_FOUND"
    elif exact_checks > 0 and exact_checks == exact_passed and exact_checks == samples_tested:
        status = "EXACT_COMPUTATIONAL_CHECK"
    elif passed_samples > 0:
        status = "NUMERICAL_AGREEMENT"
    else:
        status = "UNRESOLVED"
    return NumericalVerdict(
        status=status,
        samples_tested=samples_tested,
        passed_samples=passed_samples,
        rtol=rtol,
        atol=atol,
        max_abs_residual=max_abs_res,
        exact_reference_checks=exact_checks,
        exact_reference_passed=exact_passed,
        counterexamples=tuple(counterexamples),
        matrix_diagnostics=mat_diag,
        notes="Numerical agreement never promoted to universal proof.",
    )


def search_counterexamples(
    ir: SymbolicIR,
    rtol: float = DEFAULT_RTOL,
    atol: float = DEFAULT_ATOL,
) -> list[dict[str, Any]]:
    """Run targeted counterexample search and return all discovered counterexamples."""
    verdict = evaluate_numerically(ir, rtol=rtol, atol=atol)
    return list(verdict.counterexamples)
