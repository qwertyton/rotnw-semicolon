#!/usr/bin/env python3
"""Package the embedded bundle and installer app into a standalone folder."""

from __future__ import annotations

import hashlib
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STANDALONE = Path(__file__).resolve().parent
DIST = ROOT / "dist"
DATA = STANDALONE / "data"
BUILD = STANDALONE / "build"
APP_NAME = "rotnw-semicolon"


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def run(command: list[str], cwd: Path | None = None) -> None:
    print("+", " ".join(f'"{part}"' if " " in part else part for part in command))
    subprocess.run(command, cwd=str(cwd) if cwd else None, check=True)


def main() -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass
    meta = json.loads((DIST / "patch.json").read_text(encoding="utf-8"))
    version = str(meta["featureVersion"])
    bundle = DIST / "BRTNW_Main.bundle"
    if not bundle.is_file():
        raise RuntimeError(f"missing {bundle}; run tools/build_patch.py first")
    bundle_hash = sha256_file(bundle).upper()
    if bundle_hash != str(meta["patchedBundleSha256"]).upper():
        raise RuntimeError("dist/BRTNW_Main.bundle does not match dist/patch.json")

    DATA.mkdir(parents=True, exist_ok=True)
    shutil.copy2(bundle, DATA / "BRTNW_Main.bundle")
    shutil.copy2(DIST / "patch.json", DATA / "patch.json")

    pyinstaller_dir = BUILD / "pyinstaller"
    exe_dist = BUILD / "exe-dist"
    spec_dir = BUILD / "spec"
    for directory in (pyinstaller_dir, exe_dist, spec_dir):
        if directory.exists():
            shutil.rmtree(directory)
        directory.mkdir(parents=True, exist_ok=True)

    run(
        [
            sys.executable,
            "-m",
            "PyInstaller",
            "--noconfirm",
            "--clean",
            "--onefile",
            "--console",
            "--name",
            APP_NAME,
            "--distpath",
            str(exe_dist),
            "--workpath",
            str(pyinstaller_dir),
            "--specpath",
            str(spec_dir),
            "--add-data",
            f"{DATA};data",
            str(STANDALONE / "app.py"),
        ],
        cwd=STANDALONE,
    )

    exe_path = exe_dist / f"{APP_NAME}.exe"
    if not exe_path.is_file():
        raise RuntimeError(f"PyInstaller did not create {exe_path}")

    output = Path(os.environ.get("ROTNW_OUTPUT_DIR", "D:/rotnw-semicolon"))
    if output.exists():
        if output.name == "rotnw-semicolon":
            # The folder may be the caller's working directory on Windows, so
            # empty it instead of removing the directory itself.
            for child in output.iterdir():
                if child.is_dir():
                    shutil.rmtree(child)
                else:
                    child.unlink()
        else:
            raise RuntimeError(f"refusing to remove unexpected output path: {output}")
    else:
        output.mkdir(parents=True, exist_ok=True)

    shutil.copy2(exe_path, output / exe_path.name)

    cmd_main = (
        "@echo off\r\n"
        "chcp 65001 >nul\r\n"
        f"\"%~dp0{APP_NAME}.exe\"\r\n"
        "set \"BRTNW_EXIT=%ERRORLEVEL%\"\r\n"
        "if not \"%BRTNW_EXIT%\"==\"0\" pause\r\n"
        "exit /b %BRTNW_EXIT%\r\n"
    )
    cmd_update = (
        "@echo off\r\n"
        "chcp 65001 >nul\r\n"
        f"\"%~dp0{APP_NAME}.exe\" --update --yes\r\n"
        "set \"ROTNW_EXIT=%ERRORLEVEL%\"\r\n"
        "if not \"%ROTNW_EXIT%\"==\"0\" pause\r\n"
        "exit /b %ROTNW_EXIT%\r\n"
    )
    (output / "rotnw-semicolon.cmd").write_text(cmd_main, encoding="ascii", newline="")
    (output / "Update.cmd").write_text(cmd_update, encoding="ascii", newline="")

    readme = (STANDALONE / "readme_th.txt").read_text(encoding="utf-8").replace("{{VERSION}}", version)
    (output / "อ่านก่อนใช้.txt").write_text(readme, encoding="utf-8-sig", newline="\r\n")

    packaged_exe = output / exe_path.name
    release_manifest = {
        "name": APP_NAME,
        "version": version,
        "exe": packaged_exe.name,
        "exe_sha256": sha256_file(packaged_exe).upper(),
        "bundle_sha256": bundle_hash.upper(),
        "repo": "https://github.com/qwertyton/rotnw-semicolon",
    }
    (output / "version.json").write_text(
        json.dumps(release_manifest, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    sums_lines = []
    for path in sorted(output.iterdir(), key=lambda p: p.name.lower()):
        if path.is_file() and path.name != "SHA256SUMS.txt":
            sums_lines.append(f"{sha256_file(path)}  {path.name}")
    (output / "SHA256SUMS.txt").write_text("\n".join(sums_lines) + "\n", encoding="utf-8")

    # Smoke-test the packaged executable.
    completed = subprocess.run([str(output / f"{APP_NAME}.exe"), "--version"], capture_output=True, text=True, timeout=60)
    if completed.returncode != 0:
        raise RuntimeError(f"packaged exe failed --version: {completed.stderr}")
    print("Packaged version:", completed.stdout.strip())
    print(f"Output folder: {output}")
    print("\nFiles:")
    for path in sorted(output.iterdir(), key=lambda p: p.name.lower()):
        print(f"  {path.name:40} {path.stat().st_size:>10} bytes  {sha256_file(path).upper()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
