"""Lean 4 backend capability discovery and authentic kernel verification."""
from __future__ import annotations

import shutil
import subprocess
from dataclasses import dataclass
from pathlib import Path
from typing import Any


@dataclass(frozen=True)
class LeanToolchainStatus:
    available: bool
    lean_path: str | None
    lake_path: str | None
    version: str | None

    def to_dict(self) -> dict[str, Any]:
        return {
            "available": self.available,
            "lean_path": self.lean_path,
            "lake_path": self.lake_path,
            "version": self.version,
        }


@dataclass(frozen=True)
class KernelReceipt:
    target_path: str
    toolchain_available: bool
    compiler_exit_code: int | None
    kernel_verdict: str  # KERNEL_CHECKED, LEAN_CANDIDATE, UNRESOLVED
    stdout: str
    stderr: str

    def to_dict(self) -> dict[str, Any]:
        return {
            "target_path": self.target_path,
            "toolchain_available": self.toolchain_available,
            "compiler_exit_code": self.compiler_exit_code,
            "kernel_verdict": self.kernel_verdict,
            "stdout": self.stdout,
            "stderr": self.stderr,
        }


def discover_lean_toolchain() -> LeanToolchainStatus:
    """Probe the environment for lean and lake executables without fabricating availability."""
    lean_exe = shutil.which("lean")
    lake_exe = shutil.which("lake")
    version: str | None = None
    if lean_exe:
        try:
            proc = subprocess.run(
                [lean_exe, "--version"],
                capture_output=True,
                text=True,
                timeout=10,
                check=False,
            )
            if proc.returncode == 0:
                version = proc.stdout.strip()
        except Exception:
            version = None
    return LeanToolchainStatus(
        available=bool(lean_exe and version),
        lean_path=lean_exe,
        lake_path=lake_exe,
        version=version,
    )


def verify_lean_source(lean_file: str | Path) -> KernelReceipt:
    """Run Lean 4 kernel if available; otherwise return LEAN_CANDIDATE without fabricating receipt."""
    p = Path(lean_file)
    status = discover_lean_toolchain()
    if not status.available or status.lean_path is None:
        return KernelReceipt(
            target_path=str(p),
            toolchain_available=False,
            compiler_exit_code=None,
            kernel_verdict="LEAN_CANDIDATE",
            stdout="",
            stderr="Lean 4 toolchain unavailable; persisted as LEAN_CANDIDATE for deferred verification.",
        )
    try:
        proc = subprocess.run(
            [status.lean_path, str(p)],
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )
        verdict = "KERNEL_CHECKED" if proc.returncode == 0 else "UNRESOLVED"
        return KernelReceipt(
            target_path=str(p),
            toolchain_available=True,
            compiler_exit_code=proc.returncode,
            kernel_verdict=verdict,
            stdout=proc.stdout,
            stderr=proc.stderr,
        )
    except Exception as exc:
        return KernelReceipt(
            target_path=str(p),
            toolchain_available=True,
            compiler_exit_code=-1,
            kernel_verdict="UNRESOLVED",
            stdout="",
            stderr=str(exc),
        )
