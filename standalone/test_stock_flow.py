#!/usr/bin/env python3
"""In-process installer state tests for stock-game and legacy flows."""

from __future__ import annotations

import contextlib
import hashlib
import io
import os
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "standalone"))

import app  # noqa: E402


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()


STOCK1 = b"original game bundle one"
STOCK2 = b"original game bundle two"
BASE1 = b"legacy BetterRTNW loader bundle"
OLD_PATCHED = b"older rotnw-semicolon patch"
NEW_PATCHED = b"new standalone rotnw-semicolon patch"
REL = Path(
    r"Ragnarok The New World\v6\roworld\game_Data\PersistentData\Remote\d6\test.bundle"
)


def make_meta() -> dict:
    return {
        "name": "rotnw-semicolon",
        "featureVersion": "1.2.0",
        "targetRelativePath": str(REL),
        "stockGameBundleSha256": [digest(STOCK1), digest(STOCK2)],
        "baseBundleSha256": digest(STOCK1),
        "legacyBaseBundleSha256": [digest(BASE1)],
        "legacyPatchedBundleSha256": [digest(OLD_PATCHED)],
        "patchedBundleSha256": digest(NEW_PATCHED),
    }


def quiet(fn, *args, **kwargs):
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        result = fn(*args, **kwargs)
    return result, out.getvalue()


def main() -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass
    work = Path(tempfile.mkdtemp(prefix="rotnw-stock-test-"))
    original_local = os.environ.get("LOCALAPPDATA")
    data = work / "data"
    data.mkdir()
    (data / "BRTNW_Main.bundle").write_bytes(NEW_PATCHED)
    (data / "patch.json").write_text("{}", encoding="utf-8")
    was_data_dir = app.data_dir
    app.data_dir = lambda: data  # type: ignore[assignment]
    meta = make_meta()
    counter = 0

    def case(name: str):
        nonlocal counter
        counter += 1
        local = work / f"local{counter}"
        local.mkdir()
        os.environ["LOCALAPPDATA"] = str(local)
        root = work / f"root{counter}-{name}"
        target = root / REL
        target.parent.mkdir(parents=True)
        return local, root, target

    try:
        # 1. Fresh stock install / uninstall
        local, root, target = case("stock")
        target.write_bytes(STOCK1)
        _, out = quiet(app.cmd_install, meta, str(root), allow_running=True)
        assert target.read_bytes() == NEW_PATCHED
        assert "no BetterRTNW required" in out, out
        state = app.load_state()
        assert state["lastInstall"]["previousKind"] == "stock"
        backup = app.base_backup_file()
        assert backup.read_bytes() == STOCK1
        assert not (local / "BetterRTNW").exists()
        _, out = quiet(app.cmd_uninstall, meta, str(root), allow_running=True)
        assert target.read_bytes() == STOCK1
        assert "Restored the original game loader" in out, out
        _, out = quiet(app.cmd_uninstall, meta, str(root), allow_running=True)
        assert "already installed" in out, out
        print("PASS stock install/uninstall")

        # 2. Second recognized stock hash and v7 path detection
        local, root, target = case("stock2")
        root7 = work / f"root{counter}-v7"
        rel7 = Path(*[("v7" if p.lower() == "v6" else p) for p in REL.parts])
        target7 = root7 / rel7
        target7.parent.mkdir(parents=True)
        target7.write_bytes(STOCK2)
        quiet(app.cmd_install, meta, str(root7), allow_running=True)
        assert target7.read_bytes() == NEW_PATCHED
        quiet(app.cmd_uninstall, meta, str(root7), allow_running=True)
        assert target7.read_bytes() == STOCK2
        print("PASS second stock hash + v7 path")

        # 3. Legacy BetterRTNW base install/uninstall restores that base
        local, root, target = case("base")
        target.write_bytes(BASE1)
        quiet(app.cmd_install, meta, str(root), allow_running=True)
        assert app.load_state()["lastInstall"]["previousKind"] == "base"
        assert app.base_backup_file().read_bytes() == BASE1
        _, out = quiet(app.cmd_uninstall, meta, str(root), allow_running=True)
        assert target.read_bytes() == BASE1
        assert "Restored the original BetterRTNW loader" in out, out
        print("PASS BetterRTNW base install/uninstall")

        # 4. Legacy patched upgrade requires and uses existing original backup
        local, root, target = case("legacy-upgrade")
        target.write_bytes(OLD_PATCHED)
        try:
            quiet(app.cmd_install, meta, str(root), allow_running=True)
        except app.AppError as exc:
            assert "Original loader" not in str(exc) or "backup" in str(exc).lower()
        else:
            raise AssertionError("legacy install without backup should fail")
        assert target.read_bytes() == OLD_PATCHED
        app.base_backup_file().parent.mkdir(parents=True, exist_ok=True)
        app.base_backup_file().write_bytes(STOCK1)
        quiet(app.cmd_install, meta, str(root), allow_running=True)
        assert target.read_bytes() == NEW_PATCHED
        assert app.load_state()["lastInstall"]["previousKind"] == "legacy"
        _, out = quiet(app.cmd_uninstall, meta, str(root), allow_running=True)
        assert target.read_bytes() == STOCK1
        assert "original game loader" in out.lower(), out
        print("PASS legacy patched upgrade")

        # 5. Old v0.10.1 state (previousKind=base) with stock backup restores stock
        local, root, target = case("migrate")
        target.write_bytes(NEW_PATCHED)
        app.base_backup_file().parent.mkdir(parents=True, exist_ok=True)
        app.base_backup_file().write_bytes(STOCK1)
        state = {
            "gameRoot": str(root),
            "lastInstall": {
                "installedSha256": digest(NEW_PATCHED),
                "previousKind": "base",
                "baseSha256": digest(STOCK1),
            },
        }
        app.save_state(state)
        restore = app.restore_backup_for(meta, digest(NEW_PATCHED))
        assert restore["kind"] == "stock", restore
        _, out = quiet(app.cmd_uninstall, meta, str(root), allow_running=True)
        assert target.read_bytes() == STOCK1
        assert "Restored the original game loader" in out, out
        print("PASS old state migration")

        # 6. Unknown loader refusal and allow-unknown flow
        local, root, target = case("unknown")
        junk = b"foreign loader"
        target.write_bytes(junk)
        try:
            quiet(app.cmd_install, meta, str(root), allow_running=True)
        except app.ForeignLoaderError:
            pass
        else:
            raise AssertionError("unknown loader should be refused")
        assert target.read_bytes() == junk
        quiet(app.cmd_install, meta, str(root), allow_running=True, allow_unknown=True)
        assert target.read_bytes() == NEW_PATCHED
        assert app.foreign_backup_file(digest(junk)).read_bytes() == junk
        _, out = quiet(app.cmd_uninstall, meta, str(root), allow_running=True)
        assert target.read_bytes() == junk
        assert "previous loader" in out, out
        print("PASS unknown loader handling")

        # 7. Missing target message must not require BetterRTNW
        local, root, target = case("missing")
        try:
            quiet(app.cmd_install, meta, str(root), allow_running=True)
        except app.AppError as exc:
            text = str(exc)
            assert "Update the game" in text, text
            assert "Make sure BetterRTNW is installed" not in text, text
        else:
            raise AssertionError("missing target should fail")
        print("PASS missing target message")

        # 8. Legacy backup folder is adopted
        local, root, target = case("adopt")
        legacy = local / "BetterRTNW" / "absorb-after-boss-preset"
        legacy.mkdir(parents=True)
        (legacy / "base-BRTNW_Main.bundle").write_bytes(STOCK1)
        target.write_bytes(STOCK1)
        quiet(app.cmd_install, meta, str(root), allow_running=True)
        assert app.base_backup_file().read_bytes() == STOCK1
        quiet(app.cmd_uninstall, meta, str(root), allow_running=True)
        assert target.read_bytes() == STOCK1
        print("PASS legacy backup adoption")

        # 9. Classification labels
        assert app.classify_digest(digest(STOCK1), meta) == "stock"
        assert app.classify_digest(digest(BASE1), meta) == "base"
        assert app.classify_digest(digest(OLD_PATCHED), meta) == "legacy"
        assert app.classify_digest(digest(NEW_PATCHED), meta) == "patched"
        assert app.classify_digest(digest(b"x"), meta) == "unknown"
        print("PASS classification")

        print("ALL STOCK FLOW TESTS PASSED")
        return 0
    finally:
        app.data_dir = was_data_dir  # type: ignore[assignment]
        if original_local is None:
            os.environ.pop("LOCALAPPDATA", None)
        else:
            os.environ["LOCALAPPDATA"] = original_local
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
