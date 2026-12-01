import unittest

from src.lean_parser import LeanDeclaration
from src.semantic_compressor import (
    compare_original_propositions,
    compress_verified_modules,
    generalize_lemma_families,
)


class TestSemanticCompressor(unittest.TestCase):
    def test_family_generalization_preserves_all_propositions(self) -> None:
        decls = [
            LeanDeclaration(
                identifier=f"Nat.add_zero_{k}",
                kind="theorem",
                source_path="nat.lean",
                source_hash="d" * 64,
                namespace="Nat",
                proposition=f"∀ x : ℕ, (x + {k})^2 = x^2 + {2*k}*x + {k*k}",
                assumptions=(),
                variable_domains={"x": "ℕ"},
                quantified_variables=("x",),
                body="by ring",
                dependencies=(),
                line_start=1 + i * 3,
                line_end=3 + i * 3,
            )
            for i, k in enumerate([1, 2, 3, 4, 5])
        ]
        families = generalize_lemma_families(decls)
        self.assertEqual(len(families), 1)
        self.assertEqual(len(families[0].member_identifiers), 5)
        cmp_res = compare_original_propositions(decls, families)
        self.assertEqual(cmp_res["unresolved_proposition_mappings"], 0)
        self.assertEqual(cmp_res["total_mapped"], 5)
        metrics = compress_verified_modules(decls, families, synthesized_lines=4)
        self.assertGreater(metrics["compression_ratio"], 1.0)


if __name__ == "__main__":
    unittest.main()
