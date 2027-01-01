#!/usr/bin/env python3
"""Tests for the BetterRTNW-style interactive menu (no real console needed)."""

from __future__ import annotations

import contextlib
import hashlib
import io
import os
import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "standalone"))

import app  # noqa: E402

ANSI_RE = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")
STOCK = b"original game bundle"
NEW_PATCHED = b"new standalone rotnw-semicolon patch"
REL = Path(
    r"Ragnarok The New World\v6\roworld\game_Data\PersistentData\Remote\d6\test.bundle"
)


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()


def strip_ansi(text: str) -> str:
    return ANSI_RE.sub("", text)


def make_meta() -> dict:
    return {
        "name": "rotnw-semicolon",
        "featureVersion": "1.2.0",
        "targetRelativePath": str(REL),
        "stockGameBundleSha256": [digest(STOCK)],
        "baseBundleSha256": digest(STOCK),
        "legacyBaseBundleSha256": [],
        "legacyPatchedBundleSha256": [],
        "patchedBundleSha256": digest(NEW_PATCHED),
    }


def quiet(fn, *args, **kwargs):
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        result = fn(*args, **kwargs)
    return result, out.getvalue()


def main() -> int:
    meta = make_meta()
    work = Path(tempfile.mkdtemp(prefix="rotnw-menu-test-"))
    original_local = os.environ.get("LOCALAPPDATA")
    original_data_dir = app.data_dir
    original_running = app.running_game_processes
    data = work / "data"
    data.mkdir()
    (data / "BRTNW_Main.bundle").write_bytes(NEW_PATCHED)
    (data / "patch.json").write_text("{}", encoding="utf-8")
    app.data_dir = lambda: data  # type: ignore[assignment]
    os.environ["LOCALAPPDATA"] = str(work / "local")

    try:
        app.running_game_processes = lambda: []  # type: ignore[assignment]
        root = work / "roworldsea"
        target = root / REL
        target.parent.mkdir(parents=True)
        target.write_bytes(STOCK)

        # 1. Status entries for stock, installed, missing root and running game.
        entries = app.build_menu_status(meta, str(root))
        assert entries[0]["text"].startswith("Loader status: Original game loader"), entries
        assert entries[0]["tone"] == "info", entries
        assert any(str(root) in e["text"] for e in entries), entries
        assert any("none yet" in e["text"] for e in entries), entries

        quiet(app.cmd_install, meta, str(root), allow_running=True)
        installed_entries = app.build_menu_status(meta, str(root))
        assert installed_entries[0]["tone"] == "good", installed_entries
        assert "Absorb After Boss installed" in installed_entries[0]["text"], installed_entries
        assert any(
            "loader backup: available" in e["text"] for e in installed_entries
        ), installed_entries

        missing_entries = app.build_menu_status(meta, str(work / "missing"))
        assert missing_entries[0]["tone"] == "warn", missing_entries
        assert missing_entries[0]["text"].startswith("Not ready:"), missing_entries
        assert any(e["text"].startswith("Game folder:") for e in missing_entries), missing_entries

        app.running_game_processes = lambda: ["game.exe"]  # type: ignore[assignment]
        running_entries = app.build_menu_status(meta, str(root))
        warning = [e for e in running_entries if e["tone"] == "warn"]
        assert warning and "Game is running: game.exe" in warning[0]["text"], running_entries
        app.running_game_processes = lambda: []  # type: ignore[assignment]
        print("PASS menu status entries")

        # 2. Rendered frame layout, selection and color equivalence.
        entries_for_render = [
            {"tone": "good", "text": "Loader status: Absorb After Boss installed (v1.2.0)"},
            {"tone": "dim", "text": "Game folder: C:/Users/Test/AppData/Roaming/gnjoy/roworldsea"},
            {"tone": "info", "text": "Original loader backup: available"},
        ]
        plain = app.render_menu(
            meta, None, 0, color=False, unicode=True, width=100, entries=entries_for_render
        )
        lines = plain.splitlines()
        assert lines[0].startswith("─ rotnw-semicolon v1.2.0 "), lines[0]
        assert len(lines[0]) == 98, len(lines[0])
        assert lines[1].startswith("╭─ Status "), lines[1]
        assert len(lines[1]) == 88, len(lines[1])
        for line in lines[2:5]:
            assert line.startswith("│") and line.endswith("│"), line
            assert len(line) == 88, len(line)
        assert lines[5].startswith("╰") and lines[5].endswith("╯"), lines[5]
        assert len(lines[5]) == 88, len(lines[5])
        assert "↑↓ move   ENTER select   ESC exit" in plain, plain
        assert "Choose an action" in plain, plain
        assert "> Install / update to this version" in plain, plain
        assert "\n  Check / install online update from GitHub\n" in plain, plain
        assert lines[-1] == "  Exit", lines[-1]

        colored = app.render_menu(
            meta, None, 0, color=True, unicode=True, width=100, entries=entries_for_render
        )
        assert "\x1b[" in colored
        assert strip_ansi(colored) == plain, (strip_ansi(colored), plain)

        selected_exit = app.render_menu(
            meta, None, 5, color=False, unicode=True, width=100, entries=entries_for_render
        )
        assert "> Exit" in selected_exit, selected_exit
        assert "> Install / update" not in selected_exit, selected_exit

        ascii_frame = app.render_menu(
            meta, None, 0, color=False, unicode=False, width=100, entries=entries_for_render
        )
        assert ascii_frame.startswith("- rotnw-semicolon v1.2.0 "), ascii_frame
        assert "+- Status " in ascii_frame, ascii_frame
        assert " Up/Down move   ENTER select   ESC exit" in ascii_frame, ascii_frame
        assert "> Install / update to this version" in ascii_frame, ascii_frame
        print("PASS menu rendering")

        # 3. Narrow terminals truncate the header and status box without wrapping.
        long_entries = [
            {"tone": "info", "text": "Loader status: " + "x" * 200},
            {"tone": "dim", "text": "Game folder: C:/" + "very-long-folder/" * 10},
        ]
        narrow = app.render_menu(
            meta, None, 0, color=False, unicode=True, width=60, entries=long_entries
        )
        narrow_lines = narrow.splitlines()
        assert len(narrow_lines[0]) == 58, len(narrow_lines[0])
        box_lines = [line for line in narrow_lines if line[:1] in ("╭", "│", "╰")]
        assert box_lines and all(len(line) == 58 for line in box_lines), [len(l) for l in box_lines]
        assert any("…" in line for line in box_lines), box_lines

        tiny = app.render_menu(
            meta, None, 0, color=False, unicode=True, width=20, entries=long_entries
        )
        tiny_lines = tiny.splitlines()
        assert len(tiny_lines[0]) == 18, len(tiny_lines[0])
        tiny_box = [line for line in tiny_lines if line[:1] in ("╭", "│", "╰")]
        assert tiny_box and all(len(line) == 18 for line in tiny_box), [len(l) for l in tiny_box]
        for line in tiny_lines[tiny_lines.index("Choose an action") + 2 :]:
            assert len(line) <= 18, line
        print("PASS narrow terminal truncation")

        # 4. Key decoding and selection movement.
        assert app.decode_menu_key("\xe0", "H") == "up"
        assert app.decode_menu_key("\xe0", "P") == "down"
        assert app.decode_menu_key("\x00", "H") == "up"
        assert app.decode_menu_key("\r") == "enter"
        assert app.decode_menu_key("\n") == "enter"
        assert app.decode_menu_key("\x1b") == "esc"
        assert app.decode_menu_key("\x03") == "interrupt"
        assert app.decode_menu_key("k") == "up"
        assert app.decode_menu_key("J") == "down"
        assert app.decode_menu_key("q") == "exit"
        for digit in "012345":
            assert app.decode_menu_key(digit) == "digit:" + digit
        assert app.decode_menu_key("z") == ""

        count = len(app.MENU_ACTIONS)
        assert app.next_menu_selection(0, "up", count) == count - 1
        assert app.next_menu_selection(count - 1, "down", count) == 0
        assert app.next_menu_selection(0, "down", count) == 1
        assert app.next_menu_selection(2, "digit:4", count) == 3
        assert app.next_menu_selection(2, "digit:0", count) == count - 1
        assert app.next_menu_selection(2, "digit:9", count) == 2
        assert app.next_menu_selection(2, "enter", count) == 2
        print("PASS key decoding and selection")

        # 5. TUI loop runs the selected action, waits for Enter, then exits on Esc.
        saved = (
            app.MENU_ACTIONS,
            app.build_menu_status,
            app.render_menu,
            app.read_menu_key,
            app.cmd_update,
        )
        try:
            keys = ["enter", "enter", "esc"]
            calls: list[str] = []
            app.MENU_ACTIONS = (("update", "Update"), ("exit", "Exit"))  # type: ignore[assignment]
            app.build_menu_status = lambda _meta, _root: []  # type: ignore[assignment]
            app.render_menu = lambda *_args, **_kwargs: "MENU"  # type: ignore[assignment]
            app.read_menu_key = lambda: keys.pop(0)  # type: ignore[assignment]
            app.cmd_update = lambda _meta: calls.append("update")  # type: ignore[assignment]
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                rc = app.interactive_menu_tui(meta, None, True)
            assert rc == 0, rc
            assert calls == ["update"], calls
            assert "MENU" in out.getvalue(), out.getvalue()
            assert "Press Enter to return to the menu" in out.getvalue(), out.getvalue()
        finally:
            (
                app.MENU_ACTIONS,
                app.build_menu_status,
                app.render_menu,
                app.read_menu_key,
                app.cmd_update,
            ) = saved

        # 6. Dispatch uses plain numbered menu when TUI is unavailable.
        saved_dispatch = (
            app.tui_available,
            app.interactive_menu_plain,
            app.interactive_menu_tui,
        )
        try:
            app.tui_available = lambda: False  # type: ignore[assignment]
            app.interactive_menu_plain = lambda *_args: 11  # type: ignore[assignment]
            app.interactive_menu_tui = lambda *_args: 22  # type: ignore[assignment]
            assert app.interactive_menu(meta, None) == 11
            app.tui_available = lambda: True  # type: ignore[assignment]
            assert app.interactive_menu(meta, None) == 22
        finally:
            app.tui_available, app.interactive_menu_plain, app.interactive_menu_tui = saved_dispatch
        print("PASS TUI loop and plain fallback dispatch")

        print("ALL MENU TESTS PASSED")
        return 0
    finally:
        app.data_dir = original_data_dir  # type: ignore[assignment]
        app.running_game_processes = original_running  # type: ignore[assignment]
        if original_local is None:
            os.environ.pop("LOCALAPPDATA", None)
        else:
            os.environ["LOCALAPPDATA"] = original_local
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
