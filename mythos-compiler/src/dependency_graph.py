"""Dependency graph construction, Tarjan cycle detection, and topological ordering."""
from __future__ import annotations

from dataclasses import dataclass
from typing import Any

from .lean_parser import LeanDeclaration


@dataclass
class DependencyGraph:
    """Directed dependency graph where an edge u -> v means u depends on v."""

    nodes: dict[str, dict[str, Any]]
    edges: dict[str, list[str]]
    reverse_edges: dict[str, list[str]]
    cycles: list[list[str]]
    topological_order: list[str]

    def has_cycles(self) -> bool:
        return len(self.cycles) > 0

    def dependencies_of(self, node_id: str) -> list[str]:
        return list(self.edges.get(node_id, []))

    def dependents_of(self, node_id: str) -> list[str]:
        return list(self.reverse_edges.get(node_id, []))

    def to_dict(self) -> dict[str, Any]:
        return {
            "nodes": self.nodes,
            "edges": self.edges,
            "cycles": self.cycles,
            "topological_order": self.topological_order,
        }


def _find_cycles_tarjan(nodes: list[str], edges: dict[str, list[str]]) -> list[list[str]]:
    """Find all strongly connected components of size > 1 or self-loops."""
    index_counter = 0
    indices: dict[str, int] = {}
    lowlink: dict[str, int] = {}
    stack: list[str] = []
    on_stack: set[str] = set()
    sccs: list[list[str]] = []

    def strongconnect(v: str) -> None:
        nonlocal index_counter
        indices[v] = index_counter
        lowlink[v] = index_counter
        index_counter += 1
        stack.append(v)
        on_stack.add(v)
        for w in edges.get(v, []):
            if w not in indices:
                strongconnect(w)
                lowlink[v] = min(lowlink[v], lowlink[w])
            elif w in on_stack:
                lowlink[v] = min(lowlink[v], indices[w])
        if lowlink[v] == indices[v]:
            scc: list[str] = []
            while True:
                w = stack.pop()
                on_stack.remove(w)
                scc.append(w)
                if w == v:
                    break
            if len(scc) > 1 or (len(scc) == 1 and scc[0] in edges.get(scc[0], [])):
                sccs.append(sorted(scc))

    for node in sorted(nodes):
        if node not in indices:
            strongconnect(node)
    return sccs


def _topological_sort(nodes: list[str], edges: dict[str, list[str]]) -> list[str]:
    """Kahn's algorithm producing dependency-first order (dependencies before dependents)."""
    in_degree: dict[str, int] = {n: 0 for n in nodes}
    dependents: dict[str, list[str]] = {n: [] for n in nodes}
    for u in nodes:
        for dep in edges.get(u, []):
            if dep in in_degree:
                in_degree[u] += 1
                dependents[dep].append(u)
    queue = sorted(n for n, deg in in_degree.items() if deg == 0)
    order: list[str] = []
    while queue:
        curr = queue.pop(0)
        order.append(curr)
        for nxt in sorted(dependents[curr]):
            in_degree[nxt] -= 1
            if in_degree[nxt] == 0:
                queue.append(nxt)
        queue.sort()
    return order


def construct_dependency_graph(declarations: list[LeanDeclaration]) -> DependencyGraph:
    """Build a DependencyGraph from parsed LeanDeclaration objects."""
    nodes: dict[str, dict[str, Any]] = {}
    edges: dict[str, list[str]] = {}
    reverse_edges: dict[str, list[str]] = {}
    known = {d.identifier for d in declarations}
    for d in declarations:
        nodes[d.identifier] = {
            "kind": d.kind,
            "source_path": d.source_path,
            "source_hash": d.source_hash,
        }
        deps = sorted(dep for dep in d.dependencies if dep in known)
        edges[d.identifier] = deps
        reverse_edges.setdefault(d.identifier, [])
        for dep in deps:
            reverse_edges.setdefault(dep, []).append(d.identifier)
    for k in reverse_edges:
        reverse_edges[k] = sorted(set(reverse_edges[k]))
    node_list = sorted(nodes.keys())
    cycles = _find_cycles_tarjan(node_list, edges)
    topo = _topological_sort(node_list, edges) if not cycles else []
    return DependencyGraph(
        nodes=nodes,
        edges=edges,
        reverse_edges=reverse_edges,
        cycles=cycles,
        topological_order=topo,
    )
