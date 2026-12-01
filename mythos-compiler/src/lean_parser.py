"""Recursive Lean 4 source acquisition, SHA-256 hashing, declaration parsing, and dependency extraction."""
from __future__ import annotations

import hashlib
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Any

DECL_PATTERN = re.compile(
    r"^(?P<kind>theorem|lemma|def|axiom|structure|inductive|class|instance)\s+"
    r"(?P<name>[A-Za-z_][A-Za-z0-9_']*)\s(?P<rest>.*)$"
)
BINDER_PATTERN = re.compile(r"\(([^()]+)\)")
QUANT_PATTERN = re.compile(r"[∀∃]\s*([A-Za-z_][A-Za-z0-9_\s]*)\s*:\s*([^,:]+)")
IDENT_PATTERN = re.compile(r"\b[A-Za-z_][A-Za-z0-9_']*\b")
LEAN_KEYWORDS = frozenset(
    {
        "theorem",
        "lemma",
        "def",
        "axiom",
        "structure",
        "inductive",
        "class",
        "instance",
        "where",
        "by",
        "fun",
        "let",
        "in",
        "if",
        "then",
        "else",
        "match",
        "with",
        "forall",
        "exists",
        "Prop",
        "Type",
        "Sort",
        "Nat",
        "Int",
        "Rat",
        "Real",
        "Complex",
        "Bool",
        "True",
        "False",
        "sorry",
        "admit",
        "import",
        "namespace",
        "section",
        "end",
        "open",
        "variable",
        "sorry",
    }
)


@dataclass(frozen=True)
class SourceFileRecord:
    path: str
    sha256: str
    line_count: int
    byte_size: int

    def to_dict(self) -> dict[str, Any]:
        return {
            "path": self.path,
            "sha256": self.sha256,
            "line_count": self.line_count,
            "byte_size": self.byte_size,
        }


@dataclass(frozen=True)
class LeanDeclaration:
    identifier: str
    kind: str
    source_path: str
    source_hash: str
    namespace: str
    proposition: str
    assumptions: tuple[str, ...]
    variable_domains: dict[str, str]
    quantified_variables: tuple[str, ...]
    body: str
    dependencies: tuple[str, ...]
    line_start: int
    line_end: int

    def to_dict(self) -> dict[str, Any]:
        return {
            "identifier": self.identifier,
            "kind": self.kind,
            "source_path": self.source_path,
            "source_hash": self.source_hash,
            "namespace": self.namespace,
            "proposition": self.proposition,
            "assumptions": list(self.assumptions),
            "variable_domains": dict(self.variable_domains),
            "quantified_variables": list(self.quantified_variables),
            "body": self.body,
            "dependencies": list(self.dependencies),
            "line_start": self.line_start,
            "line_end": self.line_end,
        }


def acquire_sources(root_dir: str | Path) -> list[Path]:
    """Recursively discover all .lean files under root_dir in deterministic sorted order."""
    root = Path(root_dir)
    if not root.exists():
        return []
    return sorted(p for p in root.rglob("*.lean") if p.is_file())


def hash_sources(paths: list[Path], base_dir: str | Path | None = None) -> list[SourceFileRecord]:
    """Compute SHA-256 hashes and line counts for every Lean source file."""
    base = Path(base_dir) if base_dir is not None else None
    records: list[SourceFileRecord] = []
    for p in paths:
        data = p.read_bytes()
        text = data.decode("utf-8", errors="replace")
        rel = str(p.relative_to(base)) if base and p.is_relative_to(base) else str(p)
        records.append(
            SourceFileRecord(
                path=rel,
                sha256=hashlib.sha256(data).hexdigest(),
                line_count=len(text.splitlines()),
                byte_size=len(data),
            )
        )
    return records


def _split_top_level_colon(sig: str) -> tuple[str, str]:
    """Split a Lean signature at the top-level ':' separating binders from proposition."""
    depth = 0
    for idx, ch in enumerate(sig):
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth = max(0, depth - 1)
        elif ch == ":" and depth == 0:
            return sig[:idx].strip(), sig[idx + 1 :].strip()
    return "", sig.strip()


def _parse_binders(binder_text: str) -> tuple[dict[str, str], list[str]]:
    """Extract typed variable domains and hypothesis assumptions from Lean binders."""
    domains: dict[str, str] = {}
    assumptions: list[str] = []
    for group in BINDER_PATTERN.findall(binder_text):
        if ":" not in group:
            continue
        left, right = group.split(":", 1)
        left_clean = left.strip()
        right_clean = right.strip()
        if any(op in right_clean for op in ("=", "<", ">", "≠", "≤", "≥", "→")):
            assumptions.append(right_clean.replace("≠", "!=").replace("≤", "<=").replace("≥", ">="))
        else:
            for var in left_clean.split():
                if var.isidentifier():
                    domains[var] = right_clean
    return domains, assumptions


def parse_lean_declarations(
    source_path: str | Path,
    source_hash: str,
    rel_path: str | None = None,
) -> list[LeanDeclaration]:
    """Parse Lean 4 declarations from a .lean file."""
    p = Path(source_path)
    lines = p.read_text(encoding="utf-8", errors="replace").splitlines()
    path_label = rel_path or str(p)
    declarations: list[LeanDeclaration] = []
    namespace_stack: list[str] = []
    i = 0
    n = len(lines)
    while i < n:
        line = lines[i].strip()
        if not line or line.startswith("--"):
            i += 1
            continue
        if line.startswith("namespace "):
            ns = line.split(None, 1)[1].strip()
            namespace_stack.append(ns)
            i += 1
            continue
        if line.startswith("end "):
            if namespace_stack:
                namespace_stack.pop()
            i += 1
            continue
        m = DECL_PATTERN.match(line)
        if not m:
            i += 1
            continue
        kind = m.group("kind")
        name = m.group("name")
        start_line = i + 1
        block_lines = [lines[i]]
        i += 1
        while i < n:
            nxt = lines[i]
            nxt_stripped = nxt.strip()
            if (
                DECL_PATTERN.match(nxt_stripped)
                or nxt_stripped.startswith("namespace ")
                or nxt_stripped.startswith("end ")
            ):
                break
            block_lines.append(nxt)
            i += 1
        end_line = i
        full_block = "\n".join(block_lines).strip()
        if ":=" in full_block:
            header_part, body_part = full_block.split(":=", 1)
        else:
            header_part, body_part = full_block, ""
        header_after_name = header_part.split(name, 1)[1].strip()
        binder_str, prop_str = _split_top_level_colon(header_after_name)
        var_domains, assumptions = _parse_binders(binder_str)
        quant_vars: list[str] = []
        for q_vars, q_dom in QUANT_PATTERN.findall(prop_str):
            for v in q_vars.split():
                if v.isidentifier():
                    quant_vars.append(v)
                    var_domains.setdefault(v, q_dom.strip())
        ns_prefix = ".".join(namespace_stack)
        fq_name = f"{ns_prefix}.{name}" if ns_prefix else name
        declarations.append(
            LeanDeclaration(
                identifier=fq_name,
                kind=kind,
                source_path=path_label,
                source_hash=source_hash,
                namespace=ns_prefix,
                proposition=prop_str,
                assumptions=tuple(assumptions),
                variable_domains=var_domains,
                quantified_variables=tuple(quant_vars),
                body=body_part.strip(),
                dependencies=(),
                line_start=start_line,
                line_end=end_line,
            )
        )
    return declarations


def extract_propositions(declarations: list[LeanDeclaration]) -> dict[str, str]:
    """Return mapping from declaration identifier to normalized proposition string."""
    return {d.identifier: d.proposition for d in declarations}


def extract_dependencies(declarations: list[LeanDeclaration]) -> list[LeanDeclaration]:
    """Populate intra-corpus dependencies for each parsed LeanDeclaration."""
    known_ids = {d.identifier for d in declarations}
    short_to_full: dict[str, list[str]] = {}
    for d in declarations:
        short = d.identifier.split(".")[-1]
        short_to_full.setdefault(short, []).append(d.identifier)
    updated: list[LeanDeclaration] = []
    for d in declarations:
        tokens = set(IDENT_PATTERN.findall(f"{d.proposition} {d.body}")) - LEAN_KEYWORDS
        deps: set[str] = set()
        for tok in tokens:
            if tok in known_ids and tok != d.identifier:
                deps.add(tok)
            elif tok in short_to_full:
                for cand in short_to_full[tok]:
                    if cand != d.identifier:
                        deps.add(cand)
        updated.append(
            LeanDeclaration(
                identifier=d.identifier,
                kind=d.kind,
                source_path=d.source_path,
                source_hash=d.source_hash,
                namespace=d.namespace,
                proposition=d.proposition,
                assumptions=d.assumptions,
                variable_domains=d.variable_domains,
                quantified_variables=d.quantified_variables,
                body=d.body,
                dependencies=tuple(sorted(deps)),
                line_start=d.line_start,
                line_end=d.line_end,
            )
        )
    return updated
