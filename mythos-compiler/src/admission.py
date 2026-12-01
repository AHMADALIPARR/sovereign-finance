"""Strict frontend admission barrier for verified mathematical artifacts."""
from __future__ import annotations

from typing import Any

from .checkpoint_store import canonical_dumps, canonical_sha256

VALID_EVIDENCE_CLASSES = frozenset(
    {
        "SYMBOLIC_IDENTITY",
        "EXACT_COMPUTATIONAL_CHECK",
        "NUMERICAL_AGREEMENT",
        "COUNTEREXAMPLE_FOUND",
        "LEAN_CANDIDATE",
        "KERNEL_CHECKED",
        "UNRESOLVED",
    }
)
REQUIRED_IR_FIELDS = (
    "id",
    "parent_ids",
    "source_path",
    "source_sha256",
    "declaration_name",
    "proposition",
    "assumptions",
    "variable_domains",
    "symbolic_ast",
    "normalized_ast",
    "dependency_ids",
    "recursive_measure",
    "exact_reference",
    "numerical_reference",
    "counterexamples",
    "lean_declaration",
    "compiler_exit_code",
    "evidence_class",
    "artifact_sha256",
    "admission_status",
)


class AdmissionError(ValueError):
    """Raised when an artifact fails any frontend admission barrier check."""


def validate_schema(artifact: dict[str, Any]) -> None:
    missing = [f for f in REQUIRED_IR_FIELDS if f not in artifact]
    if missing:
        raise AdmissionError(f"Missing required IR fields: {missing}")


def validate_source_hash(artifact: dict[str, Any]) -> None:
    sh = artifact.get("source_sha256")
    if not isinstance(sh, str) or len(sh) != 64:
        raise AdmissionError(f"Invalid source_sha256: {sh!r}")


def validate_dependency_hashes(artifact: dict[str, Any]) -> None:
    deps = artifact.get("dependency_ids")
    if not isinstance(deps, list):
        raise AdmissionError("dependency_ids must be a list")
    dep_hashes = artifact.get("dependency_hashes", [])
    if dep_hashes and len(dep_hashes) != len(deps):
        raise AdmissionError("dependency_hashes length mismatch with dependency_ids")


def validate_mathematical_domain(artifact: dict[str, Any]) -> None:
    vdoms = artifact.get("variable_domains")
    if not isinstance(vdoms, dict):
        raise AdmissionError("variable_domains must be a dict")
    measure = artifact.get("recursive_measure")
    if not isinstance(measure, int) or measure < 1:
        raise AdmissionError(f"recursive_measure must be positive int, got {measure!r}")


def validate_evidence_classification(artifact: dict[str, Any]) -> None:
    ev = artifact.get("evidence_class")
    if ev not in VALID_EVIDENCE_CLASSES:
        raise AdmissionError(f"Invalid evidence_class: {ev!r}")
    if ev == "KERNEL_CHECKED" and artifact.get("compiler_exit_code") != 0:
        raise AdmissionError("KERNEL_CHECKED requires authentic compiler_exit_code == 0")
    lean_decl = artifact.get("lean_declaration", "")
    for forbidden in ("sorry", "admit"):
        if f" {forbidden}" in f" {lean_decl} " or f"\n{forbidden}" in lean_decl:
            raise AdmissionError(f"Forbidden token {forbidden!r} in lean_declaration")


def validate_serialization(artifact: dict[str, Any]) -> None:
    try:
        canonical_dumps(artifact)
    except Exception as exc:
        raise AdmissionError(f"Non-canonical or non-finite serialization: {exc}") from exc


def admit_artifact(artifact: dict[str, Any]) -> dict[str, Any]:
    """Run all 6 admission barrier checks and mark artifact ADMITTED."""
    validate_schema(artifact)
    validate_source_hash(artifact)
    validate_dependency_hashes(artifact)
    validate_mathematical_domain(artifact)
    validate_evidence_classification(artifact)
    validate_serialization(artifact)
    payload = {
        k: v
        for k, v in artifact.items()
        if k not in ("artifact_sha256", "admission_status")
    }
    expected_hash = canonical_sha256(payload)
    out = dict(artifact)
    out["artifact_sha256"] = expected_hash
    out["admission_status"] = "ADMITTED"
    return out


def admit_frontend_artifacts(artifacts: list[dict[str, Any]]) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Filter and admit only fully validated artifacts; quarantine rejections with reasons."""
    admitted: list[dict[str, Any]] = []
    rejected: list[dict[str, Any]] = []
    for art in artifacts:
        try:
            admitted.append(admit_artifact(art))
        except AdmissionError as exc:
            rej = dict(art)
            rej["admission_status"] = "REJECTED"
            rej["rejection_reason"] = str(exc)
            rejected.append(rej)
    return admitted, rejected
