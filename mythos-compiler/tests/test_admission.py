import unittest

from src.admission import AdmissionError, admit_artifact, admit_frontend_artifacts
from src.checkpoint_store import canonical_dumps, canonical_sha256


def _valid_artifact() -> dict:
    base = {
        "id": "0123456789abcdef",
        "parent_ids": [],
        "source_path": "corpus/algebra.lean",
        "source_sha256": "a" * 64,
        "declaration_name": "Algebra.sq_id",
        "proposition": "∀ x : ℝ, (x + 1)^2 = x^2 + 2*x + 1",
        "assumptions": [],
        "variable_domains": {"x": "real"},
        "symbolic_ast": "Eq(Pow(Add(Dummy('v0'), 1), 2), ...)",
        "normalized_ast": "0",
        "dependency_ids": [],
        "dependency_hashes": [],
        "recursive_measure": 3,
        "exact_reference": {"num": 0, "den": 1},
        "numerical_reference": {"status": "EXACT_COMPUTATIONAL_CHECK"},
        "counterexamples": [],
        "lean_declaration": "theorem Algebra_sq_id (x : Real) : (x + 1)^2 = x^2 + 2*x + 1 := by\n  ring_nf",
        "compiler_exit_code": None,
        "evidence_class": "SYMBOLIC_IDENTITY",
        "artifact_sha256": "",
        "admission_status": "PENDING",
    }
    payload = {k: v for k, v in base.items() if k not in ("artifact_sha256", "admission_status")}
    base["artifact_sha256"] = canonical_sha256(payload)
    return base


class TestAdmission(unittest.TestCase):
    def test_valid_artifact_admitted(self) -> None:
        art = _valid_artifact()
        admitted = admit_artifact(art)
        self.assertEqual(admitted["admission_status"], "ADMITTED")

    def test_rejects_sorry(self) -> None:
        art = _valid_artifact()
        art["lean_declaration"] = "theorem bad : True := by sorry"
        with self.assertRaises(AdmissionError):
            admit_artifact(art)

    def test_rejects_fabricated_kernel_checked(self) -> None:
        art = _valid_artifact()
        art["evidence_class"] = "KERNEL_CHECKED"
        art["compiler_exit_code"] = None
        with self.assertRaises(AdmissionError):
            admit_artifact(art)

    def test_rejects_nonfinite_float(self) -> None:
        art = _valid_artifact()
        art["numerical_reference"] = {"max_err": float("nan")}
        admitted, rejected = admit_frontend_artifacts([art])
        self.assertEqual(len(admitted), 0)
        self.assertEqual(len(rejected), 1)

    def test_canonical_dumps_preserves_rationals(self) -> None:
        from fractions import Fraction

        s = canonical_dumps({"val": Fraction(3, 7)})
        self.assertIn('"num":3', s)
        self.assertIn('"den":7', s)


if __name__ == "__main__":
    unittest.main()
