import unittest

import sympy as sp

from src.symbolic_engine import (
    construct_symbolic_ir,
    evaluate_symbolically,
    identify_equivalent_forms,
    normalize_expressions,
)


class TestSymbolicEngine(unittest.TestCase):
    def test_identically_zero_polynomial(self) -> None:
        ir = construct_symbolic_ir(
            "(x + y)**2 = x**2 + 2*x*y + y**2",
            variable_domains={"x": "real", "y": "real"},
        )
        verdict = evaluate_symbolically(ir)
        self.assertEqual(verdict.status, "IDENTICALLY_ZERO")
        self.assertEqual(verdict.normalized_residual_str, "0")

    def test_conditionally_zero_with_denominator(self) -> None:
        ir = construct_symbolic_ir(
            "(x**2 - 1)/(x - 1) = x + 1",
            variable_domains={"x": "real"},
        )
        verdict = evaluate_symbolically(ir)
        self.assertEqual(verdict.status, "CONDITIONALLY_ZERO")
        self.assertTrue(len(verdict.denominator_conditions) >= 1)

    def test_nonzero_expression(self) -> None:
        ir = construct_symbolic_ir(
            "(x + 1)**2 = x**2 + 1",
            variable_domains={"x": "real"},
        )
        verdict = evaluate_symbolically(ir)
        self.assertEqual(verdict.status, "NONZERO")

    def test_unevaluated_integral_not_treated_as_proof(self) -> None:
        f = sp.Function("f")
        x = sp.Symbol("x", real=True)
        ir = construct_symbolic_ir("Integral(f(x), x) = 0", variable_domains={"x": "real"})
        verdict = evaluate_symbolically(ir)
        self.assertEqual(verdict.status, "UNRESOLVED")
        self.assertIn("Unevaluated", verdict.notes)

    def test_equivalent_forms_and_cse(self) -> None:
        x = sp.Symbol("x", real=True)
        expr = (x + 1) ** 3 - (x**3 + 3 * x**2 + 3 * x + 1)
        self.assertEqual(normalize_expressions(expr), sp.Integer(0))
        forms = identify_equivalent_forms((x + 1) ** 2 + (x + 1))
        self.assertIn("cse", forms)
        self.assertIn("factored", forms)


if __name__ == "__main__":
    unittest.main()
