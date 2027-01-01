#!/usr/bin/env python3
"""End-to-end tests for the packaged standalone installer (run from source)."""

from __future__ import annotations

import hashlib
import http.server
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DIST_META = ROOT / "dist" / "patch.json"
DEFAULT_EXE = Path(os.environ.get("ROTNW_OUTPUT_DIR", "D:/rotnw-semicolon")) / "rotnw-semicolon.exe"


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


def run(
    exe: Path,
    env: dict,
    *args: str,
    input_text: str | None = None,
    allow_running: bool = True,
) -> tuple[int, str, str]:
    command = [str(exe), *args]
    if allow_running:
        # Test-only hidden switch: lets the suite run even if the real game is open.
        command.append("--allow-running-game")
    cp = subprocess.run(
        command,
        input=input_text.encode("utf-8") if input_text is not None else None,
        capture_output=True,
        env=env,
        timeout=120,
    )
    return (
        cp.returncode,
        cp.stdout.decode("utf-8", errors="replace"),
        cp.stderr.decode("utf-8", errors="replace"),
    )


def main() -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass
    exe = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_EXE
    assert exe.is_file(), f"missing exe: {exe}"
    meta = json.loads(DIST_META.read_text(encoding="utf-8"))
    stock_meta = meta["stockGameBundleSha256"]
    base_hash = (stock_meta[0] if isinstance(stock_meta, list) else stock_meta).upper()
    patched_hash = meta["patchedBundleSha256"].upper()
    rel = Path(meta["targetRelativePath"])
    source_backup = ROOT / "assets" / "stock-main-d6.bundle"
    assert source_backup.is_file(), f"missing stock bundle fixture: {source_backup}"
    assert sha256_file(source_backup) == base_hash, "stock bundle fixture hash mismatch"

    work = Path(tempfile.mkdtemp(prefix="brtnw-installer-test-"))
    fake_local = work / "localappdata"
    fake_local.mkdir()
    env = os.environ.copy()
    env["LOCALAPPDATA"] = str(fake_local)
    state_dir = fake_local / "BRTNW-Absorb-After-Boss"

    def make_root(name: str, rel_path: Path, source: Path = source_backup) -> tuple[Path, Path]:
        root = work / name
        target = root / rel_path
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
        return root, target

    try:
        # 1. Fresh stock-game install/uninstall cycle (no BetterRTNW installed).
        root6, target6 = make_root("roworldsea", rel)
        rc, out, err = run(exe, env, "--game-root", str(root6), "--verify")
        assert rc == 0 and "Original game loader" in out, (rc, out, err)
        assert not state_dir.exists(), "verify must not write state"

        rc, out, err = run(exe, env, "--game-root", str(root6), "--install")
        assert rc == 0, (rc, out, err)
        assert sha256_file(target6) == patched_hash
        assert sha256_file(state_dir / "base-BRTNW_Main.bundle") == base_hash
        assert "no BetterRTNW required" in out, (rc, out, err)
        assert not (fake_local / "BetterRTNW").exists(), "installer must not create BetterRTNW state"
        state = json.loads((state_dir / "state.json").read_text(encoding="utf-8"))
        assert state["lastInstall"]["installedSha256"] == patched_hash
        assert state["lastInstall"]["previousKind"] == "stock"
        print("PASS fresh stock install")

        rc, out, err = run(exe, env, "--game-root", str(root6), "--install")
        assert rc == 0 and sha256_file(target6) == patched_hash
        assert "v1.0.0" in out, (rc, out, err)
        print("PASS install idempotent")

        rc, out, err = run(exe, env, "--game-root", str(root6), "--verify")
        assert rc == 0 and "Absorb After Boss" in out, (rc, out, err)
        print("PASS verify installed")

        rc, out, err = run(exe, env, "--game-root", str(root6), "--uninstall")
        assert rc == 0 and sha256_file(target6) == base_hash, (rc, out, err)
        assert "Restored the original game loader" in out, (rc, out, err)
        assert (state_dir / "base-BRTNW_Main.bundle").is_file()
        rc, out, err = run(exe, env, "--game-root", str(root6), "--uninstall")
        assert rc == 0 and sha256_file(target6) == base_hash, (rc, out, err)
        assert "already installed" in out, (rc, out, err)
        print("PASS uninstall and idempotence")

        # 2. Unknown loader must never be overwritten or restored over.
        junk = b"unknown loader from another program"
        target6.write_bytes(junk)
        rc, out, err = run(exe, env, "--game-root", str(root6), "--install")
        assert rc == 1 and target6.read_bytes() == junk, (rc, out, err)
        rc, out, err = run(exe, env, "--game-root", str(root6), "--uninstall")
        assert rc == 1 and target6.read_bytes() == junk, (rc, out, err)
        shutil.copy2(source_backup, target6)
        print("PASS unknown loader refusal")

        # 2b. Foreign loader with explicit permission: back up, install, verify, restore exact bytes.
        foreign_payload = b"foreign BetterRTNW loader payload " + bytes(range(256))
        foreign_hash = hashlib.sha256(foreign_payload).hexdigest().upper()
        root_f, target_f = make_root("roworldsea-foreign", rel)
        target_f.write_bytes(foreign_payload)
        rc, out, err = run(exe, env, "--game-root", str(root_f), "--install")
        assert rc == 1 and target_f.read_bytes() == foreign_payload, (rc, out, err)
        assert "--allow-unknown" in (out + err), (out, err)
        rc, out, err = run(exe, env, "--game-root", str(root_f), "--install", "--allow-unknown")
        assert rc == 0, (rc, out, err)
        assert sha256_file(target_f) == patched_hash
        foreign_backup = state_dir / f"foreign-BRTNW_Main-{foreign_hash}.bundle"
        assert foreign_backup.is_file() and foreign_backup.read_bytes() == foreign_payload
        state = json.loads((state_dir / "state.json").read_text(encoding="utf-8"))
        assert state["lastInstall"]["previousKind"] == "foreign"
        assert state["lastInstall"]["previousSha256"] == foreign_hash
        assert state["lastInstall"]["foreignBackup"] == str(foreign_backup)
        rc, out, err = run(exe, env, "--game-root", str(root_f), "--verify")
        assert rc == 0 and "Previous loader backup: OK" in out, (rc, out, err)
        rc, out, err = run(exe, env, "--game-root", str(root_f), "--uninstall")
        assert rc == 0 and target_f.read_bytes() == foreign_payload, (rc, out, err)
        assert "Restored the previous loader from backup" in out, (rc, out, err)
        print("PASS foreign loader backup/install/uninstall")

        root_m, target_m = make_root("roworldsea-foreign-menu", rel)
        menu_payload = foreign_payload + b" menu"
        target_m.write_bytes(menu_payload)
        rc, out, err = run(exe, env, "--game-root", str(root_m), input_text="1\ny\n0\n")
        assert rc == 0 and sha256_file(target_m) == patched_hash, (rc, out, err)
        assert "Back up this loader" in out, (rc, out, err)
        rc, out, err = run(exe, env, "--game-root", str(root_m), "--uninstall")
        assert rc == 0 and target_m.read_bytes() == menu_payload, (rc, out, err)
        print("PASS foreign loader interactive confirmation")

        # 3. v7 path detection.
        rel7 = Path(*[("v7" if part.lower() == "v6" else part) for part in rel.parts])
        root7, target7 = make_root("roworldsea-v7", rel7)
        rc, out, err = run(exe, env, "--game-root", str(root7), "--install")
        assert rc == 0 and sha256_file(target7) == patched_hash, (rc, out, err)
        rc, out, err = run(exe, env, "--game-root", str(root7), "--uninstall")
        assert rc == 0 and sha256_file(target7) == base_hash, (rc, out, err)
        print("PASS v7 detection")

        # 4. Existing v1 backup is adopted when the app state folder is new.
        legacy_dir = fake_local / "BetterRTNW" / "absorb-after-boss-preset"
        legacy_dir.mkdir(parents=True)
        legacy_backup = legacy_dir / "base-BRTNW_Main.bundle"
        shutil.copy2(source_backup, legacy_backup)
        shutil.rmtree(state_dir)
        root_adopt, target_adopt = make_root("roworldsea-adopt", rel)
        rc, out, err = run(exe, env, "--game-root", str(root_adopt), "--install")
        assert rc == 0 and sha256_file(state_dir / "base-BRTNW_Main.bundle") == base_hash, (rc, out, err)
        assert sha256_file(legacy_backup) == base_hash
        rc, out, err = run(exe, env, "--game-root", str(root_adopt), "--uninstall")
        assert rc == 0 and sha256_file(target_adopt) == base_hash, (rc, out, err)
        print("PASS legacy backup adoption")

        # 5. Saved game root and menu actions (install, uninstall, status, exit).
        rc, out, err = run(exe, env, "--set-game-root", str(root6))
        assert rc == 0, (rc, out, err)
        rc, out, err = run(exe, env, "--verify")
        assert rc == 0 and str(root6) in out, (rc, out, err)
        rc, out, err = run(exe, env, input_text="1\n5\n3\ny\n0\n")
        assert rc == 0, (rc, out, err)
        assert sha256_file(target6) == base_hash, "menu uninstall did not restore stock"
        print("PASS saved root and interactive menu")

        # 6. Version and online update check against a local mock GitHub release API.
        rc, out, err = run(exe, env, "--version")
        assert rc == 0 and "1.0.0" in out, (rc, out, err)

        fake_exe = b"MZ" + b"fake-exe-payload" * 20
        fake_sha = hashlib.sha256(fake_exe).hexdigest().upper()
        manifest_bytes = json.dumps({
            "name": "rotnw-semicolon",
            "version": "9.9.9",
            "exe": "rotnw-semicolon.exe",
            "exe_sha256": fake_sha,
            "notes": "mock release for test",
        }).encode("utf-8")
        routes = {}

        class UpdateHandler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):  # noqa: N802
                item = routes.get(self.path)
                if item is None:
                    self.send_error(404, "not found")
                    return
                body, content_type = item
                self.send_response(200)
                self.send_header("Content-Type", content_type)
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, fmt, *args):
                pass

        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), UpdateHandler)
        port = server.server_address[1]
        base_url = f"http://127.0.0.1:{port}"
        routes[f"/assets/version.json"] = (manifest_bytes, "application/json")
        routes[f"/assets/rotnw-semicolon.exe"] = (fake_exe, "application/octet-stream")
        payload = {
            "tag_name": "v9.9.9",
            "body": "mock release notes",
            "assets": [
                {"name": "version.json", "browser_download_url": f"{base_url}/assets/version.json", "size": len(manifest_bytes)},
                {"name": "rotnw-semicolon.exe", "browser_download_url": f"{base_url}/assets/rotnw-semicolon.exe", "size": len(fake_exe)},
            ],
        }
        routes["/releases/latest"] = (json.dumps(payload).encode("utf-8"), "application/json")
        update_env = dict(env)
        update_env["ROTNW_UPDATE_API_URL"] = f"{base_url}/releases/latest"
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            rc, out, err = run(exe, update_env, "--check-update")
            assert rc == 0 and "9.9.9" in out and "mock release" in out, (rc, out, err)
        finally:
            server.shutdown()
            server.server_close()
        print("PASS update check/version")

        # 7. Running game process blocks install/uninstall.
        ping = Path(os.environ.get("SystemRoot", r"C:\Windows")) / "System32" / "ping.exe"
        fake_game = work / "game.exe"
        proc = None
        if ping.is_file():
            shutil.copy2(ping, fake_game)
            proc = subprocess.Popen(
                [str(fake_game), "-n", "30", "127.0.0.1"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
            )
            time.sleep(0.7)
            rc, out, err = run(exe, env, "--game-root", str(root6), "--install", allow_running=False)
            assert rc == 1 and sha256_file(target6) == base_hash, (rc, out, err)
            assert "game.exe" in (out + err).lower(), (out, err)
            print("PASS running-process guard")
        else:
            print("SKIP running-process guard (ping.exe not found)")
        if proc is not None:
            proc.terminate()
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                proc.kill()

        print("ALL STANDALONE INSTALLER TESTS PASSED")
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
