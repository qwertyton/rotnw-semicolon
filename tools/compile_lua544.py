"""Compile a Lua source file to stock Lua 5.4.4 bytecode.

Uses the vendored Lua 5.4.4 interpreter (tools/vendor/lua54/lua54.exe).
RTNW reports Lua 5.4.4 in tolua.dll, so stock bytecode must be produced by
that exact Lua version before build tools renumber opcodes for the game VM.

Usage: python compile_lua544.py source.lua output.luac
"""

from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def lua54_exe() -> Path:
    configured = os.environ.get("RTNW_LUA54_EXE")
    candidates = [
        Path(configured) if configured else None,
        ROOT / "tools" / "vendor" / "lua54" / "lua54.exe",
    ]
    for candidate in candidates:
        if candidate is not None and candidate.is_file():
            return candidate
    raise RuntimeError(
        "Lua 5.4.4 executable was not found. Expected tools/vendor/lua54/lua54.exe "
        "or set RTNW_LUA54_EXE."
    )


def compile_lua(source_path: Path, output_path: Path) -> None:
    script = Path(__file__).resolve().with_name("lua544_compile.lua")
    result = subprocess.run(
        [str(lua54_exe()), str(script), str(source_path), str(output_path)],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise RuntimeError(
            "Lua 5.4.4 compile failed:\n" + result.stdout + "\n" + result.stderr
        )


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__, file=sys.stderr)
        return 2
    compile_lua(Path(sys.argv[1]), Path(sys.argv[2]))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
