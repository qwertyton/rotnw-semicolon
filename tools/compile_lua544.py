"""Compile a Lua source file with Lupa 1.11 (bundled Lua 5.4.4).

Usage: python310 compile_lua544.py source.lua output.luac

RTNW reports Lua 5.4.4 in tolua.dll; Lupa 1.11 is the last Lupa release that
bundles 5.4.4. Running this helper with that interpreter produces stock 5.4.4
bytecode, which build_patch.py then renumbers for the game's custom VM.
"""

from pathlib import Path
import sys

import lupa
from lupa import LuaRuntime


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__, file=sys.stderr)
        return 2
    if not getattr(lupa, "__version__", "").startswith("1.11"):
        print(
            f"Lupa 1.11 is required (Lua 5.4.4); got {lupa.__version__}",
            file=sys.stderr,
        )
        return 2

    source = Path(sys.argv[1]).read_bytes()
    if source.startswith(b"\xef\xbb\xbf"):
        source = source[3:]
    runtime = LuaRuntime(encoding=None)
    set_source = runtime.eval("function(s) _src = s end")
    set_source(source)
    bytecode = runtime.execute(
        "local f, e = load(_src, '@wrapper'); "
        "if not f then error(e) end; return string.dump(f)"
    )
    Path(sys.argv[2]).write_bytes(bytecode)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
