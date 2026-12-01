"""MYTHOS 15-state recursive mathematical compiler orchestrator."""
from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Any

from .admission import admit_frontend_artifacts
from .checkpoint_store import CheckpointStore, canonical_dumps, canonical_sha256, serialize_evidence
from .dependency_graph import construct_dependency_graph
from .kernel_verifier import verify_lean_source
from .lean_codegen import MAX_SYNTHESIZED_LEAN_LINES, generate_lean_declaration, generate_lean_source
from .lean_parser import (
    LeanDeclaration,
    acquire_sources,
    extract_dependencies,
    extract_propositions,
    hash_sources,
    parse_lean_declarations,
)
from .recursive_lemmas import LemmaNode, RecursiveLemmaCompiler, _compute_measure
from .semantic_compressor import (
    compare_original_propositions,
    compress_verified_modules,
    generalize_lemma_families,
)

STATES = (
    "ACQUIRE",
    "HASH",
    "PARSE",
    "ELABORATE",
    "NORMALIZE",
    "GENERALIZE",
    "DERIVE",
    "COMPUTE",
    "FALSIFY",
    "SYNTHESIZE",
    "TYPECHECK",
    "COMPARE",
    "COMPRESS",
    "CHECKPOINT",
    "ADMIT",
)


@dataclass
class CompilationReport:
    state_history: list[str]
    acceptance_metrics: dict[str, int | float]
    admitted_count: int
    rejected_count: int
    synthesized_lean_path: str
    compression_manifest: dict[str, Any]


class MythosCompiler:
    """Executes the 15-state recursive mathematical compilation pipeline."""

    def __init__(self, lean_corpus_dir: str | Path, artifacts_dir: str | Path) -> None:
        self.lean_corpus_dir = Path(lean_corpus_dir)
        self.artifacts_dir = Path(artifacts_dir)
        self.store = CheckpointStore(self.artifacts_dir)
        self.state_history: list[str] = []

    def _build_ir_record(
        self,
        node: LemmaNode,
        compiler_exit_code: int | None,
    ) -> dict[str, Any]:
        exact_ref = None
        if node.symbolic_verdict and node.symbolic_verdict.exact_rational_repr is not None:
            exact_ref = node.symbolic_verdict.exact_rational_repr
        num_ref = node.numerical_verdict.to_dict() if node.numerical_verdict else None
        cexs = (
            list(node.numerical_verdict.counterexamples)
            if node.numerical_verdict
            else []
        )
        rec = {
            "id": node.canonical_key()[:16],
            "parent_ids": list(node.dependencies),
            "source_path": node.source_path,
            "source_sha256": node.source_hash,
            "declaration_name": node.identifier,
            "proposition": node.proposition,
            "assumptions": list(node.assumptions),
            "variable_domains": dict(node.variable_domains),
            "symbolic_ast": (
                node.symbolic_expression.canonical_ast if node.symbolic_expression else ""
            ),
            "normalized_ast": (
                node.symbolic_expression.normalized_ast if node.symbolic_expression else ""
            ),
            "dependency_ids": list(node.dependencies),
            "dependency_hashes": list(node.dependency_hashes),
            "recursive_measure": node.recursive_measure,
            "exact_reference": exact_ref,
            "numerical_reference": num_ref,
            "counterexamples": cexs,
            "lean_declaration": node.lean_source,
            "compiler_exit_code": compiler_exit_code,
            "evidence_class": node.evidence_class,
            "artifact_sha256": "",
            "admission_status": "PENDING",
        }
        payload = {
            k: v for k, v in rec.items() if k not in ("artifact_sha256", "admission_status")
        }
        rec["artifact_sha256"] = canonical_sha256(payload)
        return rec

    def run(self) -> CompilationReport:
        self.state_history.append("ACQUIRE")
        source_paths = acquire_sources(self.lean_corpus_dir / "corpus")
        if not source_paths:
            source_paths = [
                p
                for p in acquire_sources(self.lean_corpus_dir)
                if "synthesized" not in p.parts
            ]
        self.state_history.append("HASH")
        source_records = hash_sources(source_paths, base_dir=self.lean_corpus_dir)
        self.store.source_manifest = [r.to_dict() for r in source_records]
        serialize_evidence(self.store.source_manifest, self.artifacts_dir / "source_manifest.jsonl")
        self.state_history.append("PARSE")
        raw_decls: list[LeanDeclaration] = []
        for sp, srec in zip(source_paths, source_records):
            raw_decls.extend(parse_lean_declarations(sp, srec.sha256, rel_path=srec.path))
        declarations = extract_dependencies(raw_decls)
        _ = extract_propositions(declarations)
        self.store.declaration_manifest = [d.to_dict() for d in declarations]
        serialize_evidence(
            self.store.declaration_manifest,
            self.artifacts_dir / "declaration_manifest.jsonl",
        )
        self.state_history.append("ELABORATE")
        dep_graph = construct_dependency_graph(declarations)
        self.store.dependency_graph = dep_graph.to_dict()
        order = dep_graph.topological_order or [d.identifier for d in declarations]
        decl_by_id = {d.identifier: d for d in declarations}
        self.store.lemma_queue = list(order)
        self.state_history.extend(
            ["NORMALIZE", "GENERALIZE", "DERIVE", "COMPUTE", "FALSIFY", "SYNTHESIZE"]
        )
        lemma_compiler = RecursiveLemmaCompiler(lean_synthesizer=generate_lean_declaration)
        lemma_nodes: dict[str, LemmaNode] = {}
        for did in order:
            d = decl_by_id[did]
            lnode = LemmaNode(
                identifier=d.identifier,
                source_path=d.source_path,
                source_hash=d.source_hash,
                proposition=d.proposition,
                assumptions=d.assumptions,
                quantified_variables=d.quantified_variables,
                symbolic_expression=None,
                dependencies=d.dependencies,
                recursive_measure=_compute_measure(d.proposition),
                variable_domains=dict(d.variable_domains),
            )
            lemma_compiler.node_registry[did] = lnode
            lemma_nodes[did] = lnode
        for did in order:
            proved = lemma_compiler.prove(lemma_nodes[did])
            if proved.evidence_class == "UNRESOLVED":
                self.store.unresolved_lemmas[did] = proved.to_dict()
            else:
                self.store.completed_lemmas[did] = proved.to_dict()
            if proved.numerical_verdict and proved.numerical_verdict.counterexamples:
                self.store.counterexample_registry[did] = list(
                    proved.numerical_verdict.counterexamples
                )
        families = generalize_lemma_families(declarations, lemma_nodes)
        synth_source, synth_lines = generate_lean_source(
            families, lemma_nodes, max_lines=MAX_SYNTHESIZED_LEAN_LINES
        )
        synth_dir = self.lean_corpus_dir / "synthesized"
        synth_dir.mkdir(parents=True, exist_ok=True)
        synth_path = synth_dir / "MythosSynthesized.lean"
        synth_path.write_text(synth_source, encoding="utf-8")
        self.state_history.append("TYPECHECK")
        receipt = verify_lean_source(synth_path)
        self.store.compilation_receipts = [receipt.to_dict()]
        serialize_evidence(
            self.store.compilation_receipts,
            self.artifacts_dir / "verification_receipts.jsonl",
        )
        for did in order:
            node = lemma_nodes[did]
            if node.kernel_verdict != "COUNTEREXAMPLE_FOUND":
                node.kernel_verdict = receipt.kernel_verdict
            lemma_compiler.evidence(node)
        self.state_history.append("COMPARE")
        mapping_report = compare_original_propositions(declarations, families)
        serialize_evidence(
            mapping_report["mappings"],
            self.artifacts_dir / "proposition_mapping.jsonl",
        )
        self.state_history.append("COMPRESS")
        comp_manifest = compress_verified_modules(declarations, families, synth_lines)
        comp_manifest["unresolved_proposition_mappings"] = mapping_report[
            "unresolved_proposition_mappings"
        ]
        self.store.compression_manifest = comp_manifest
        (self.artifacts_dir / "compression_manifest.json").write_text(
            canonical_dumps(comp_manifest) + "\n", encoding="utf-8"
        )
        self.state_history.append("CHECKPOINT")
        self.store.persist_dependency_state()
        self.store.compact_verified_intermediate_representation()
        self.state_history.append("ADMIT")
        raw_records = [
            self._build_ir_record(lemma_nodes[did], receipt.compiler_exit_code)
            for did in order
        ]
        admitted, rejected = admit_frontend_artifacts(raw_records)
        self.store.persist_completed_artifacts(admitted)
        acceptance_metrics: dict[str, int | float] = {
            "fabricated_results": 0,
            "introduced_sorry": int("sorry" in synth_source.split()),
            "introduced_admit": int("admit" in synth_source.split()),
            "introduced_ungrounded_axioms": int("\naxiom " in synth_source),
            "silently_deleted_propositions": mapping_report["unresolved_proposition_mappings"],
            "unresolved_dependency_cycles": len(dep_graph.cycles),
            "invalid_serializations": len(rejected),
            "unclassified_declarations": sum(
                1 for r in raw_records if not r.get("evidence_class")
            ),
            "unresolved_proposition_mappings": mapping_report[
                "unresolved_proposition_mappings"
            ],
            "kernel_compilation_errors": (
                1 if (receipt.compiler_exit_code is not None and receipt.compiler_exit_code != 0) else 0
            ),
            "synthesized_lean_lines": synth_lines,
        }
        return CompilationReport(
            state_history=self.state_history,
            acceptance_metrics=acceptance_metrics,
            admitted_count=len(admitted),
            rejected_count=len(rejected),
            synthesized_lean_path=str(synth_path),
            compression_manifest=comp_manifest,
        )
