import unittest

from src.numerical_engine import (
    evaluate_numerically,
    generate_deterministic_domain,
    run_matrix_stress_suite,
    search_counterexamples,
)
from src.symbolic_engine import construct_symbolic_ir


class TestNumericalEngine(unittest.TestCase):
    def test_exact_computational_check_for_integer_identity(self) -> None:
        ir = construct_symbolic_ir(
            "(n + 1)**2 = n**2 + 2*n + 1",
            variable_domains={"n": "nat"},
        )
        verdict = evaluate_numerically(ir)
        self.assertEqual(verdict.status, "EXACT_COMPUTATIONAL_CHECK")
        self.assertEqual(len(verdict.counterexamples), 0)
        self.assertGreater(verdict.exact_reference_checks, 0)

    def test_counterexample_found_for_false_identity(self) -> None:
        ir = construct_symbolic_ir(
            "(x + y)**2 = x**2 + y**2",
            variable_domains={"x": "real", "y": "real"},
        )
        cexs = search_counterexamples(ir)
        self.assertGreater(len(cexs), 0)
        verdict = evaluate_numerically(ir)
        self.assertEqual(verdict.status, "COUNTEREXAMPLE_FOUND")

    def test_deterministic_domain_respects_assumptions(self) -> None:
        pts = generate_deterministic_domain(
            {"x": "real"},
            assumptions=("x > 0",),
        )
        self.assertTrue(all(pt["x"] > 0 for pt in pts))

    def test_matrix_stress_suite_invariants(self) -> None:
        diag = run_matrix_stress_suite()
        self.assertEqual(diag["singular_rank"], 1)
        self.assertTrue(diag["singular_det_is_zero"])
        self.assertTrue(diag["qr_reconstruction_ok"])
        self.assertTrue(diag["svd_reconstruction_ok"])
        self.assertTrue(diag["repeated_eigenvalues_ok"])
        self.assertTrue(diag["einsum_tensordot_equal"])
        self.assertTrue(diag["empty_domain_finite"])
        self.assertTrue(diag["logical_ops_ok"])
        self.assertTrue(diag["bitwise_xor_identity_ok"])


if __name__ == "__main__":
    unittest.main()
