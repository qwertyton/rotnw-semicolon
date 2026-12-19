#!/usr/bin/env python3
"""Tests for the online GitHub updater (runs without contacting the internet)."""

from __future__ import annotations

import hashlib
import http.server
import importlib.util
import json
import os
import shutil
import tempfile
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("rotnw_semicolon_app", ROOT / "standalone" / "app.py")
assert SPEC and SPEC.loader
app = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(app)


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()


class Handler(http.server.BaseHTTPRequestHandler):
    routes: dict[str, tuple[bytes, str]] = {}

    def do_GET(self) -> None:  # noqa: N802
        route = self.routes.get(self.path)
        if route is None:
            self.send_error(404, "not found")
            return
        body, content_type = route
        self.send_response(200)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt: str, *args) -> None:
        pass


def main() -> int:
    app.configure_console()
    temp = Path(tempfile.mkdtemp(prefix="rotnw-updater-test-"))
    saved_env = {key: os.environ.get(key) for key in ("ROTNW_UPDATE_API_URL", "ROTNW_UPDATE_TARGET_EXE", "ROTNW_UPDATE_NO_EXIT", "ROTNW_UPDATE_NO_RELAUNCH")}
    saved_version = app.APP_VERSION
    saved_launch = app.launch_updater
    server = None
    try:
        # 1. Version and checksum helpers.
        assert app.parse_version("v0.4.6") == (0, 4, 6)
        assert app.parse_version("1.2") == (1, 2)
        assert app.version_is_newer("v0.4.7", "0.4.6")
        assert not app.version_is_newer("0.4.6", "0.4.6")
        assert not app.version_is_newer("0.4.5", "0.4.6")
        assert app.normalize_sha256("sha256:" + "a" * 64) == "A" * 64
        assert app.normalize_sha256("bad") == ""
        print("PASS version/checksum helpers")

        # 2. Local mock GitHub release server.
        fake_exe = b"MZ" + b"fake-updater-payload-" * 100 + b"\n"
        fake_sha = sha(fake_exe)
        manifest = {
            "name": "rotnw-semicolon",
            "version": "9.9.9",
            "exe": "rotnw-semicolon.exe",
            "exe_sha256": fake_sha,
            "notes": "test release",
        }
        manifest_bytes = json.dumps(manifest).encode("utf-8")
        sums_bytes = f"{fake_sha}  rotnw-semicolon.exe\n".encode("utf-8")
        base_payload = {
            "tag_name": "v9.9.9",
            "name": "v9.9.9",
            "body": "Test online update release",
            "assets": [
                {"name": "version.json", "browser_download_url": "", "size": len(manifest_bytes)},
                {"name": "rotnw-semicolon.exe", "browser_download_url": "", "size": len(fake_exe)},
                {"name": "SHA256SUMS.txt", "browser_download_url": "", "size": len(sums_bytes)},
            ],
        }
        Handler.routes = {}
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        port = server.server_address[1]
        base_url = f"http://127.0.0.1:{port}"

        def payload_with_urls(payload: dict, prefix: str) -> dict:
            clone = json.loads(json.dumps(payload))
            for asset in clone["assets"]:
                name = asset["name"]
                asset["browser_download_url"] = f"{base_url}{prefix}/{name}"
            return clone

        Handler.routes[f"/assets/version.json"] = (manifest_bytes, "application/json")
        Handler.routes[f"/assets/rotnw-semicolon.exe"] = (fake_exe, "application/octet-stream")
        Handler.routes[f"/assets/SHA256SUMS.txt"] = (sums_bytes, "text/plain")
        latest_payload = payload_with_urls(base_payload, "/assets")
        # GitHub API style digest too.
        for asset in latest_payload["assets"]:
            if asset["name"] == "rotnw-semicolon.exe":
                asset["digest"] = f"sha256:{fake_sha.lower()}"
        Handler.routes["/releases/latest"] = (json.dumps(latest_payload).encode("utf-8"), "application/json")
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        os.environ["ROTNW_UPDATE_API_URL"] = f"{base_url}/releases/latest"

        release = app.fetch_latest_release()
        assert release["version"] == "9.9.9", release
        assert release["sha256"] == fake_sha, release
        assert release["url"] == f"{base_url}/assets/rotnw-semicolon.exe"
        assert release["size"] == len(fake_exe)
        print("PASS release metadata + version.json")

        # 3. Download and SHA-256 verification.
        download_path = temp / "downloaded.exe"
        actual = app.download_release_exe(release, download_path)
        assert actual == fake_sha and download_path.read_bytes() == fake_exe
        bad_release = dict(release)
        bad_release["sha256"] = "0" * 64
        bad_path = temp / "bad.exe"
        try:
            app.download_release_exe(bad_release, bad_path)
            raise AssertionError("bad checksum should fail")
        except app.AppError:
            pass
        assert not bad_path.exists(), "failed download must be removed"
        print("PASS download + SHA-256 verification")

        # 4. Manifest API digest mismatch must be rejected.
        mismatch = json.loads(json.dumps(latest_payload))
        for asset in mismatch["assets"]:
            if asset["name"] == "rotnw-semicolon.exe":
                asset["digest"] = "sha256:" + "f" * 64
        try:
            app.release_info_from_payload(mismatch)
            raise AssertionError("digest mismatch should fail")
        except app.AppError:
            pass
        print("PASS digest mismatch rejection")

        # 5. Fallback without version.json using SHA256SUMS.txt.
        fallback_payload = {
            "tag_name": "v9.9.9",
            "body": "",
            "assets": [
                {"name": "rotnw-semicolon.exe", "browser_download_url": f"{base_url}/assets/rotnw-semicolon.exe", "size": len(fake_exe)},
                {"name": "SHA256SUMS.txt", "browser_download_url": f"{base_url}/assets/SHA256SUMS.txt", "size": len(sums_bytes)},
            ],
        }
        fallback = app.release_info_from_payload(fallback_payload)
        assert fallback["version"] == "9.9.9" and fallback["sha256"] == fake_sha
        print("PASS SHA256SUMS fallback")

        # 6. Replacing a target file with SHA-256 verification.
        old_target = temp / "target.exe"
        old_target.write_bytes(b"old-program")
        source = temp / "new-source.exe"
        source.write_bytes(fake_exe)
        assert app.replace_program_from_file(source, old_target, fake_sha) == fake_sha
        assert old_target.read_bytes() == fake_exe
        try:
            app.replace_program_from_file(source, old_target, "0" * 64)
            raise AssertionError("wrong replacement checksum should fail")
        except app.AppError:
            pass
        assert old_target.read_bytes() == fake_exe
        print("PASS target replace verification")

        # 7. Hidden apply-update mode (no relaunch) copies sys.executable -> target.
        applied_source = temp / "applied-source.exe"
        applied_source.write_bytes(fake_exe)
        applied_target = temp / "applied-target.exe"
        applied_target.write_bytes(b"old-installed")
        saved_executable = app.sys.executable
        app.sys.executable = str(applied_source)
        os.environ["ROTNW_UPDATE_NO_RELAUNCH"] = "1"
        try:
            assert app.cmd_apply_update(0, str(applied_target), fake_sha) == 0
        finally:
            app.sys.executable = saved_executable
        assert applied_target.read_bytes() == fake_exe
        print("PASS apply-update mode")

        # 8. Full cmd_update flow with mocked relaunch.
        target_dir = temp / "app-dir"
        target_dir.mkdir()
        target_exe = target_dir / "rotnw-semicolon.exe"
        target_exe.write_bytes(b"old-exe")
        os.environ["ROTNW_UPDATE_TARGET_EXE"] = str(target_exe)
        os.environ["ROTNW_UPDATE_NO_EXIT"] = "1"
        app.APP_VERSION = "0.0.1"
        launched = {}

        def fake_launch(staging: Path, target: Path, expected_sha: str):
            launched.update({"staging": staging, "target": target, "sha": expected_sha})
            return object()

        app.launch_updater = fake_launch
        assert app.cmd_update({}, assume_yes=True) == 0
        assert launched["target"] == target_exe.resolve(), launched
        assert launched["sha"] == fake_sha
        assert launched["staging"].is_file() and launched["staging"].read_bytes() == fake_exe
        launched["staging"].unlink()
        print("PASS cmd_update staging + launch")

        # 9. Check-only mode must not launch.
        launched.clear()
        assert app.cmd_update({}, check_only=True) == 0
        assert not launched
        print("PASS check-only mode")

        # 10. No update when version is already current/newer.
        app.APP_VERSION = "9.9.9"
        assert app.cmd_update({}, check_only=True) == 0
        assert not launched
        print("PASS already-latest path")

        print("ALL ONLINE UPDATER TESTS PASSED")
        return 0
    finally:
        app.APP_VERSION = saved_version
        app.launch_updater = saved_launch
        for key, value in saved_env.items():
            if value is None:
                os.environ.pop(key, None)
            else:
                os.environ[key] = value
        if server is not None:
            server.shutdown()
            server.server_close()
        shutil.rmtree(temp, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
