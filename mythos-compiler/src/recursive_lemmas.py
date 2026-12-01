"""Recursive lemma compiler with memoization, cycle detection, and decreasing measure."""
from __future__ import annotations

import hashlib
import json
import re
from dataclasses import dataclass, field
from typing import Any, Callable

from .numerical_engine import NumericalVerdict, evaluate_numerically, search_counterexamples
from .symbolic_engine import SymbolicIR, SymbolicVerdict, construct_symbolic_ir, evaluate_symbolically


@dataclass
class LemmaNode:
    """Typed recursive lemma node as specified in Section 5."""

    identifier: str
    source_path: str
    source_hash: str
    proposition: str
    assumptions: tuple[str, ...]
    quantified_variables: tuple[str, ...]
    symbolic_expression: SymbolicIR | None
    dependencies: tuple[str, ...]
    recursive_measure: int
    symbolic_verdict: SymbolicVerdict | None = None
    numerical_verdict: NumericalVerdict | None = None
    lean_source: str = ""
    kernel_verdict: str = "UNRESOLVED"
    evidence_class: str = "UNRESOLVED"
    variable_domains: dict[str, str] = field(default_factory=dict)
    dependency_hashes: tuple[str, ...] = ()
    sublemmas: tuple[str, ...] = ()

    def canonical_key(self) -> str:
        payload = json.dumps(
            {
                "proposition": self.proposition.strip(),
                "assumptions": list(sorted(self.assumptions)),
                "dependency_hashes": list(sorted(self.dependency_hashes)),
            },
            sort_keys=True,
        )
        return hashlib.sha256(payload.encode("utf-8")).hexdigest()

    def to_dict(self) -> dict[str, Any]:
        return {
            "identifier": self.identifier,
            "source_path": self.source_path,
            "source_hash": self.source_hash,
            "proposition": self.proposition,
            "assumptions": list(self.assumptions),
            "quantified_variables": list(self.quantified_variables),
            "symbolic_expression": (
                self.symbolic_expression.to_dict() if self.symbolic_expression else None
            ),
            "dependencies": list(self.dependencies),
            "recursive_measure": self.recursive_measure,
            "symbolic_verdict": (
                self.symbolic_verdict.to_dict() if self.symbolic_verdict else None
            ),
            "numerical_verdict": (
                self.numerical_verdict.to_dict() if self.numerical_verdict else None
            ),
            "lean_source": self.lean_source,
            "kernel_verdict": self.kernel_verdict,
            "evidence_class": self.evidence_class,
            "variable_domains": dict(self.variable_domains),
            "dependency_hashes": list(self.dependency_hashes),
            "sublemmas": list(self.sublemmas),
        }


def _strip_quantifiers_to_expr(proposition: str) -> str:
    """Convert a Lean proposition like '∀ x : ℝ, (x + 1)^2 = x^2 + 2*x + 1' to 'Eq(...)' text."""
    text = proposition.strip()
    while text.startswith("∀") or text.startswith("∃"):
        if "," in text:
            text = text.split(",", 1)[1].strip()
        else:
            break
    if "→" in text and "=" in text:
        parts = text.split("→")
        text = parts[-1].strip()
    text = text.replace("^", "**")
    return text


def _compute_measure(proposition: str, depth_budget: int = 8) -> int:
    """Compute a strictly positive decreasing recursive measure from AST/operator complexity."""
    ops = len(re.findall(r"[+\-*/^=∀∃→]", proposition))
    return max(1, min(depth_budget, 1 + ops // 2))


class RecursiveLemmaCompiler:
    """Memoized recursive lemma compiler with cycle detection and failed-candidate tracking."""

    def __init__(
        self,
        lean_synthesizer: Callable[[LemmaNode], str] | None = None,
        kernel_checker: Callable[[LemmaNode], tuple[str, int | None]] | None = None,
    ) -> None:
        self.memo: dict[str, LemmaNode] = {}
        self.failed_candidates: set[str] = set()
        self.node_registry: dict[str, LemmaNode] = {}
        self._lean_synthesizer = lean_synthesizer
        self._kernel_checker = kernel_checker

    def normalize(self, node: LemmaNode) -> LemmaNode:
        """Normalize proposition into SymbolicIR."""
        expr_text = _strip_quantifiers_to_expr(node.proposition)
        try:
            ir = construct_symbolic_ir(
                expr_text,
                variable_domains=node.variable_domains,
                assumptions=node.assumptions,
                quantifiers=[
                    {"var": v, "domain": node.variable_domains.get(v, "real")}
                    for v in node.quantified_variables
                ],
            )
            node.symbolic_expression = ir
        except Exception:
            node.symbolic_expression = None
        return node

    def resolve_dependencies(
        self, node: LemmaNode, active_stack: set[str]
    ) -> tuple[bool, list[str]]:
        """Resolve and recursively prove dependencies while detecting cycles."""
        dep_hashes: list[str] = []
        for dep_id in node.dependencies:
            if dep_id in active_stack:
                return False, [f"Dependency cycle detected at {dep_id}"]
            dep_node = self.node_registry.get(dep_id)
            if dep_node is not None:
                if dep_node.canonical_key() not in self.memo:
                    self.prove(dep_node, active_stack=active_stack)
                if dep_node.evidence_class == "UNRESOLVED":
                    return False, [f"Unresolved dependency {dep_id}"]
                dep_hashes.append(dep_node.canonical_key())
        node.dependency_hashes = tuple(dep_hashes)
        return True, []

    def derive_sublemmas(
        self, node: LemmaNode, active_stack: set[str]
    ) -> list[LemmaNode]:
        """Derive supporting sublemmas when recursive_measure > 1 and denominator/factor conditions exist."""
        derived: list[LemmaNode] = []
        if node.recursive_measure <= 1 or node.symbolic_expression is None:
            return derived
        ir = node.symbolic_expression
        for idx, denom_cond in enumerate(ir.denominator_restrictions):
            sub_id = f"{node.identifier}_denom{idx}"
            if sub_id in active_stack or sub_id in self.node_registry:
                continue
            sub_node = LemmaNode(
                identifier=sub_id,
                source_path=node.source_path,
                source_hash=node.source_hash,
                proposition=denom_cond,
                assumptions=node.assumptions,
                quantified_variables=node.quantified_variables,
                symbolic_expression=None,
                dependencies=(),
                recursive_measure=node.recursive_measure - 1,
                variable_domains=dict(node.variable_domains),
            )
            self.node_registry[sub_id] = sub_node
            self.prove(sub_node, active_stack=active_stack)
            derived.append(sub_node)
        node.sublemmas = tuple(d.identifier for d in derived)
        return derived

    def verify_symbolic_conditions(self, node: LemmaNode) -> SymbolicVerdict | None:
        if node.symbolic_expression is None:
            return None
        verdict = evaluate_symbolically(node.symbolic_expression)
        node.symbolic_verdict = verdict
        return verdict

    def search_counterexamples_for(self, node: LemmaNode) -> NumericalVerdict | None:
        if node.symbolic_expression is None:
            return None
        verdict = evaluate_numerically(node.symbolic_expression)
        node.numerical_verdict = verdict
        return verdict

    def synthesize_lean(self, node: LemmaNode) -> str:
        if self._lean_synthesizer is not None:
            cand = self.lean_synthesizer(node)
        else:
            cand = (
                f"theorem {node.identifier.replace('.', '')} : {node.proposition} := by\n"
                f"  -- candidate awaiting kernel verification\n"
                f"  decide"
            )
        cand_hash = hashlib.sha256(cand.encode("utf-8")).hexdigest()
        if cand_hash in self.failed_candidates:
            return node.lean_source
        node.lean_source = cand
        return cand

    def check_kernel(self, node: LemmaNode) -> str:
        if self._kernel_checker is not None and node.lean_source:
            verdict, exit_code = self._kernel_checker(node)
            node.kernel_verdict = verdict
            if verdict == "UNRESOLVED" or (exit_code is not None and exit_code != 0):
                cand_hash = hashlib.sha256(node.lean_source.encode("utf-8")).hexdigest()
                self.failed_candidates.add(cand_hash)
            return verdict
        node.kernel_verdict = "LEAN_CANDIDATE"
        return "LEAN_CANDIDATE"

    def evidence(self, node: LemmaNode) -> LemmaNode:
        """Assign strict EvidenceClass without promoting numerical agreement to proof."""
        if node.kernel_verdict == "KERNEL_CHECKED":
            node.evidence_class = "KERNEL_CHECKED"
        elif node.numerical_verdict and node.numerical_verdict.status == "COUNTEREXAMPLE_FOUND":
            node.evidence_class = "COUNTEREXAMPLE_FOUND"
        elif node.symbolic_verdict and node.symbolic_verdict.status in {
            "IDENTICALLY_ZERO",
            "CONDITIONALLY_ZERO",
        }:
            node.evidence_class = "SYMBOLIC_IDENTITY"
        elif node.numerical_verdict and node.numerical_verdict.status == "EXACT_COMPUTATIONAL_CHECK":
            node.evidence_class = "EXACT_COMPUTATIONAL_CHECK"
        elif node.numerical_verdict and node.numerical_verdict.status == "NUMERICAL_AGREEMENT":
            node.evidence_class = "NUMERICAL_AGREEMENT"
        elif node.lean_source:
            node.evidence_class = "LEAN_CANDIDATE"
        else:
            node.evidence_class = "UNRESOLVED"
        return node

    def prove(
        self,
        node: LemmaNode,
        active_stack: set[str] | None = None,
    ) -> LemmaNode:
        """Execute recursive prove(L) pipeline with memoization and cycle guard."""
        stack = set(active_stack) if active_stack is not None else set()
        if node.identifier in stack:
            node.evidence_class = "UNRESOLVED"
            node.kernel_verdict = "UNRESOLVED"
            return node
        self.node_registry[node.identifier] = node
        key = node.canonical_key()
        if key in self.memo:
            cached = self.memo[key]
            node.symbolic_expression = cached.symbolic_expression
            node.symbolic_verdict = cached.symbolic_verdict
            node.numerical_verdict = cached.numerical_verdict
            node.lean_source = cached.lean_source
            node.kernel_verdict = cached.kernel_verdict
            node.evidence_class = cached.evidence_class
            return node
        stack.add(node.identifier)
        self.normalize(node)
        ok, _ = self.resolve_dependencies(node, stack)
        if not ok:
            node.evidence_class = "UNRESOLVED"
            node.kernel_verdict = "UNRESOLVED"
            return node
        self.derive_sublemmas(node, stack)
        self.verify_symbolic_conditions(node)
        self.search_counterexamples_for(node)
        if not (
            node.numerical_verdict
            and node.numerical_verdict.status == "COUNTEREXAMPLE_FOUND"
        ):
            self.synthesize_lean(node)
            self.check_kernel(node)
        else:
            node.kernel_verdict = "COUNTEREXAMPLE_FOUND"
        self.evidence(node)
        self.memo[node.canonical_key()] = node
        return node


def synthesize_recursive_lemmas(
    nodes: list[LemmaNode],
    lean_synthesizer: Callable[[LemmaNode], str] | None = None,
    kernel_checker: Callable[[LemmaNode], tuple[str, int | None]] | None = None,
) -> list[LemmaNode]:
    """Compile and prove a list of LemmaNodes in dependency order."""
    compiler = RecursiveLemmaCompiler(
        lean_synthesizer=lean_synthesizer,
        kernel_checker=kernel_checker,
    )
    for node in nodes:
        compiler.node_registry[node.identifier] = node
    return [compiler.prove(node) for node in nodes]
