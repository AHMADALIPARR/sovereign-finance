"""Resource-aware checkpointing, canonical JSONL serialization, and resumption state."""
from __future__ import annotations

import hashlib
import json
import math
from fractions import Fraction
from pathlib import Path
from typing import Any

import sympy


def sanitize_json_value(val: Any) -> Any:
    """Canonicalize values for JSON: reject NaN/Inf, preserve rationals as {num, den}."""
    if isinstance(val, float):
        if not math.isfinite(val):
            raise ValueError(f"Non-finite float rejected by canonical serializer: {val}")
        return val
    if isinstance(val, Fraction):
        return {"num": int(val.numerator), "den": int(val.denominator)}
    if isinstance(val, sympy.Rational) and not isinstance(val, sympy.Integer):
        return {"num": int(val.p), "den": int(val.q)}
    if isinstance(val, sympy.Integer):
        return int(val)
    if isinstance(val, dict):
        return {str(k): sanitize_json_value(v) for k, v in sorted(val.items(), key=lambda x: str(x[0]))}
    if isinstance(val, (list, tuple)):
        return [sanitize_json_value(v) for v in val]
    return val


def canonical_dumps(obj: Any) -> str:
    """Serialize deterministically with allow_nan=False and sorted keys."""
    clean = sanitize_json_value(obj)
    return json.dumps(clean, sort_keys=True, separators=(",", ":"), allow_nan=False)


def canonical_sha256(obj: Any) -> str:
    return hashlib.sha256(canonical_dumps(obj).encode("utf-8")).hexdigest()


def serialize_evidence(records: list[dict[str, Any]], output_path: str | Path) -> Path:
    """Write deterministic JSONL records to disk."""
    p = Path(output_path)
    p.parent.mkdir(parents=True, exist_ok=True)
    lines = [canonical_dumps(rec) for rec in records]
    p.write_text("\n".join(lines) + ("\n" if lines else ""), encoding="utf-8")
    return p


class CheckpointStore:
    """Maintains manifests, caches, queues, registries, and supports bounded resumption."""

    def __init__(self, artifacts_dir: str | Path) -> None:
        self.artifacts_dir = Path(artifacts_dir)
        self.checkpoints_dir = self.artifacts_dir / "checkpoints"
        self.artifacts_dir.mkdir(parents=True, exist_ok=True)
        self.checkpoints_dir.mkdir(parents=True, exist_ok=True)
        self.source_manifest: list[dict[str, Any]] = []
        self.declaration_manifest: list[dict[str, Any]] = []
        self.symbolic_cache: dict[str, dict[str, Any]] = {}
        self.numerical_cache: dict[str, dict[str, Any]] = {}
        self.dependency_graph: dict[str, Any] = {}
        self.lemma_queue: list[str] = []
        self.completed_lemmas: dict[str, dict[str, Any]] = {}
        self.unresolved_lemmas: dict[str, dict[str, Any]] = {}
        self.counterexample_registry: dict[str, list[dict[str, Any]]] = {}
        self.compilation_receipts: list[dict[str, Any]] = []
        self.compression_manifest: dict[str, Any] = {}

    def persist_completed_artifacts(self, admitted_records: list[dict[str, Any]]) -> Path:
        return serialize_evidence(admitted_records, self.checkpoints_dir / "admitted_ir.jsonl")

    def persist_dependency_state(self) -> Path:
        state = {
            "dependency_graph": self.dependency_graph,
            "lemma_queue": self.lemma_queue,
            "completed_ids": sorted(self.completed_lemmas.keys()),
            "unresolved_ids": sorted(self.unresolved_lemmas.keys()),
        }
        p = self.checkpoints_dir / "dependency_state.json"
        p.write_text(canonical_dumps(state) + "\n", encoding="utf-8")
        return p

    def compact_verified_intermediate_representation(self) -> dict[str, Any]:
        """Compact verified IR into hash-indexed summary records without discarding proofs."""
        compact = {
            "completed_count": len(self.completed_lemmas),
            "completed_hashes": {
                k: canonical_sha256(v) for k, v in sorted(self.completed_lemmas.items())
            },
            "unresolved_count": len(self.unresolved_lemmas),
            "counterexample_count": sum(len(v) for v in self.counterexample_registry.values()),
        }
        p = self.checkpoints_dir / "compact_ir.json"
        p.write_text(canonical_dumps(compact) + "\n", encoding="utf-8")
        return compact

    def partition_remaining_work(self, batch_size: int = 50) -> list[list[str]]:
        """Partition remaining queued lemmas into deterministic bounded work units."""
        remaining = [
            lid
            for lid in self.lemma_queue
            if lid not in self.completed_lemmas
        ]
        return [remaining[i : i + batch_size] for i in range(0, len(remaining), batch_size)]

    def resume_from_checkpoint(self) -> dict[str, Any]:
        """Load persisted dependency and lemma state for deterministic continuation."""
        dep_path = self.checkpoints_dir / "dependency_state.json"
        if not dep_path.exists():
            return {"resumed": False, "completed_ids": [], "remaining_queue": []}
        data = json.loads(dep_path.read_text(encoding="utf-8"))
        self.dependency_graph = data.get("dependency_graph", {})
        completed = set(data.get("completed_ids", []))
        self.lemma_queue = [
            lid for lid in data.get("lemma_queue", []) if lid not in completed
        ]
        return {
            "resumed": True,
            "completed_ids": sorted(completed),
            "remaining_queue": list(self.lemma_queue),
        }
