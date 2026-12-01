import unittest

from src.recursive_lemmas import LemmaNode, RecursiveLemmaCompiler, synthesize_recursive_lemmas


class TestRecursiveLemmas(unittest.TestCase):
    def test_memoization_and_dependency_resolution(self) -> None:
        base = LemmaNode(
            identifier="Algebra.sq_expand",
            source_path="test.lean",
            source_hash="a" * 64,
            proposition="∀ x : ℝ, (x + 1)^2 = x^2 + 2*x + 1",
            assumptions=(),
            quantified_variables=("x",),
            symbolic_expression=None,
            dependencies=(),
            recursive_measure=3,
            variable_domains={"x": "real"},
        )
        child = LemmaNode(
            identifier="Algebra.sq_plus_one",
            source_path="test.lean",
            source_hash="a" * 64,
            proposition="∀ x : ℝ, (x + 1)^2 - 1 = x^2 + 2*x",
            assumptions=(),
            quantified_variables=("x",),
            symbolic_expression=None,
            dependencies=("Algebra.sq_expand",),
            recursive_measure=4,
            variable_domains={"x": "real"},
        )
        results = synthesize_recursive_lemmas([base, child])
        self.assertEqual(results[0].evidence_class, "SYMBOLIC_IDENTITY")
        self.assertEqual(results[1].evidence_class, "SYMBOLIC_IDENTITY")
        self.assertEqual(len(results[1].dependency_hashes), 1)

    def test_cycle_detection_returns_unresolved(self) -> None:
        comp = RecursiveLemmaCompiler()
        n1 = LemmaNode(
            identifier="Cycle.A",
            source_path="c.lean",
            source_hash="b" * 64,
            proposition="x = x",
            assumptions=(),
            quantified_variables=("x",),
            symbolic_expression=None,
            dependencies=("Cycle.B",),
            recursive_measure=2,
            variable_domains={"x": "real"},
        )
        n2 = LemmaNode(
            identifier="Cycle.B",
            source_path="c.lean",
            source_hash="b" * 64,
            proposition="y = y",
            assumptions=(),
            quantified_variables=("y",),
            symbolic_expression=None,
            dependencies=("Cycle.A",),
            recursive_measure=2,
            variable_domains={"y": "real"},
        )
        comp.node_registry["Cycle.A"] = n1
        comp.node_registry["Cycle.B"] = n2
        out = comp.prove(n1)
        self.assertEqual(out.evidence_class, "UNRESOLVED")

    def test_counterexample_blocks_symbolic_identity(self) -> None:
        false_node = LemmaNode(
            identifier="False.add_sq",
            source_path="f.lean",
            source_hash="c" * 64,
            proposition="∀ x y : ℝ, (x + y)^2 = x^2 + y^2",
            assumptions=(),
            quantified_variables=("x", "y"),
            symbolic_expression=None,
            dependencies=(),
            recursive_measure=3,
            variable_domains={"x": "real", "y": "real"},
        )
        res = synthesize_recursive_lemmas([false_node])[0]
        self.assertEqual(res.evidence_class, "COUNTEREXAMPLE_FOUND")


if __name__ == "__main__":
    unittest.main()
