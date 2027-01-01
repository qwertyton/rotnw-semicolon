"""Smoke-test the combined loader chunk inside the real game tolua.dll VM.

The original Main.lua is replaced with a stub that returns "main-ok" so this
runs without the game UI or Unity runtime. It exercises the real loader
framework, every feature Define body, bridge install and opcode remapping.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))

import luac54dump  # noqa: E402
from compile_lua544 import compile_lua  # noqa: E402
from build_loader import FEATURE_MARKERS, build_combined_source  # noqa: E402

OUT = ROOT / "build" / "runtime-test"


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    stub_src = OUT / "stub_main_full.lua"
    stub_stock = OUT / "stub_main_full.stock.luac"
    stub_src.write_text('return "main-ok"\n', encoding="utf-8")
    compile_lua(stub_src, stub_stock)
    stub_main = luac54dump.stock_to_game_bytecode(stub_stock.read_bytes())

    log_dir = OUT / "log"
    log_dir.mkdir(exist_ok=True)
    log_path = log_dir / "rotnw-semicolon.log"
    log_path.unlink(missing_ok=True)

    prelude = (
        "local __prefs = {}\n"
        "UnityEngine = {\n"
        "  Application = { persistentDataPath = "
        + repr(str(log_dir).replace("\\", "/"))
        + ", isMobilePlatform = false },\n"
        "  PlayerPrefs = {\n"
        "    HasKey = function(k) return __prefs[k] ~= nil end,\n"
        "    GetInt = function(k) return __prefs[k] or 0 end,\n"
        "    SetInt = function(k, v) __prefs[k] = v end,\n"
        "    Save = function() end,\n"
        "  },\n"
        "}\n"
    )
    source = prelude + build_combined_source(stub_main)
    src_path = OUT / "loader_full_stub.lua"
    stock_path = OUT / "loader_full_stub.stock.luac"
    game_path = OUT / "loader_full_stub.game.luac"
    src_path.write_text(source, encoding="utf-8", newline="\n")
    compile_lua(src_path, stock_path)
    game_path.write_bytes(luac54dump.stock_to_game_bytecode(stock_path.read_bytes()))

    all_features = sorted(
        {
            *FEATURE_MARKERS.keys(),
            "auto_target_select",
            "own_guild_watch",
            "options_menu",
        }
    )
    check_src = OUT / "loader_check.lua"
    check_stock = OUT / "loader_check.stock.luac"
    check_path = OUT / "loader_check.game.luac"
    check_lines = [
        "local ids = {" + ", ".join(f'"{x}"' for x in all_features) + "}",
        "local bad = {}",
        "for _, id in ipairs(ids) do",
        "  local f = BRTNW.Feature(id)",
        "  if not f or f.active ~= true then",
        "    bad[#bad + 1] = id .. ':' .. tostring(f and f.active)",
        "  end",
        "end",
        "return 'CHECK bad=' .. table.concat(bad, ',') .. ' catalog=' .. #BRTNW.Catalog.entries",
    ]
    check_src.write_text("\n".join(check_lines) + "\n", encoding="utf-8")
    compile_lua(check_src, check_stock)
    check_path.write_bytes(luac54dump.stock_to_game_bytecode(check_stock.read_bytes()))

    host = Path(__file__).resolve().with_name("tolua_phase_host.py")
    result = subprocess.run(
        [sys.executable, str(host), str(game_path), str(check_path)],
        capture_output=True,
        text=True,
        timeout=30,
    )
    print(result.stdout)
    if result.stderr:
        print(result.stderr, file=sys.stderr)
    if result.returncode != 0:
        return result.returncode
    if "main-ok" not in result.stdout:
        print("loader did not preserve original Main return value", file=sys.stderr)
        return 1
    check_lines_out = [line for line in result.stdout.splitlines() if "CHECK bad=" in line]
    if not check_lines_out:
        print("missing feature check output", file=sys.stderr)
        return 1
    bad_part = check_lines_out[0].split("CHECK bad=", 1)[1].split(" catalog=", 1)[0]
    if bad_part:
        print(f"inactive features: {bad_part}", file=sys.stderr)
        return 1
    log_text = log_path.read_text(encoding="utf-8", errors="replace") if log_path.is_file() else ""
    if "FEATURE_FAILED" in log_text or "define error" in log_text or "BRIDGE_FAILED" in log_text:
        print(log_text[-4000:], file=sys.stderr)
        print("loader log contains failures", file=sys.stderr)
        return 1
    print("LOADER RUNTIME SMOKE TEST PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
