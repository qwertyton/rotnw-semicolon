#!/usr/bin/env python3
"""Standalone installer for the rotnw-semicolon mod loader.

This program embeds a ready-to-install BRTNW_Main.bundle and replaces the
game's Main loader bundle in the game folder. It works on a clean game
install without BetterRTNW, needs no Python installation when built with
PyInstaller, and keeps a verified backup of the original loader so it can
always restore it.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import os
import re
import secrets
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path, PureWindowsPath

APP_VERSION = "1.1.0"
APP_TITLE = "rotnw-semicolon"
BUNDLE_FILENAME = "BRTNW_Main.bundle"
BASE_BACKUP_FILENAME = "base-BRTNW_Main.bundle"
FOREIGN_BACKUP_PREFIX = "foreign-BRTNW_Main-"
STATE_DIR_NAME = "BRTNW-Absorb-After-Boss"
LEGACY_STATE_DIR = ("BetterRTNW", "absorb-after-boss-preset")
GAME_PROCESS_NAMES = {"game.exe", "downloader.exe", "ragnarok the new world.exe"}
UPDATE_REPO_SLUG = "qwertyton/rotnw-semicolon"
UPDATE_REPO_URL = f"https://github.com/{UPDATE_REPO_SLUG}"
UPDATE_API_URL = f"https://api.github.com/repos/{UPDATE_REPO_SLUG}/releases/latest"
UPDATE_USER_AGENT = "rotnw-semicolon-updater"
UPDATE_TIMEOUT = 20
UPDATE_MAX_EXE_BYTES = 256 * 1024 * 1024
PROGRAM_FILENAME = "rotnw-semicolon.exe"


class AppError(Exception):
    """An expected error that should be shown to the user."""


class ForeignLoaderError(AppError):
    """Installed loader hash is unknown and needs explicit permission to replace."""


# ---------------------------------------------------------------------------
# Output and resources
# ---------------------------------------------------------------------------


def configure_console() -> None:
    for stream in (sys.stdout, sys.stderr):
        if stream is None:
            continue
        try:
            stream.reconfigure(encoding="utf-8", errors="replace")
        except Exception:
            pass


def resource_dir() -> Path:
    frozen_dir = getattr(sys, "_MEIPASS", None)
    if frozen_dir:
        return Path(frozen_dir)
    return Path(__file__).resolve().parent


def data_dir() -> Path:
    return resource_dir() / "data"


def load_meta() -> dict:
    path = data_dir() / "patch.json"
    if not path.is_file():
        raise AppError(f"Missing embedded patch.json data file: {path}")
    try:
        meta = json.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:
        raise AppError(f"Failed to read patch.json: {exc}") from exc
    if not isinstance(meta, dict):
        raise AppError("patch.json has an invalid format")
    required = ("targetRelativePath", "baseBundleSha256", "patchedBundleSha256")
    for key in required:
        if not meta.get(key):
            raise AppError(f"patch.json is missing field {key}")
    meta["baseBundleSha256"] = str(meta["baseBundleSha256"]).upper()
    meta["patchedBundleSha256"] = str(meta["patchedBundleSha256"]).upper()
    meta["legacyPatchedBundleSha256"] = [str(x).upper() for x in meta.get("legacyPatchedBundleSha256", [])]
    meta["legacyBaseBundleSha256"] = [str(x).upper() for x in meta.get("legacyBaseBundleSha256", [])]
    stock_hashes = meta.get("stockGameBundleSha256", [])
    if isinstance(stock_hashes, str):
        stock_hashes = [stock_hashes]
    meta["stockGameBundleSha256"] = [str(x).upper() for x in stock_hashes]
    return meta


def embedded_bundle(meta: dict) -> bytes:
    path = data_dir() / BUNDLE_FILENAME
    if not path.is_file():
        raise AppError(f"Missing embedded {BUNDLE_FILENAME} file: {path}")
    data = path.read_bytes()
    digest = sha256_bytes(data).upper()
    expected = meta["patchedBundleSha256"]
    if digest != expected:
        raise AppError(
            "Embedded BRTNW_Main.bundle does not match patch.json\n"
            f"Expected: {expected}\nFound:    {digest}"
        )
    return data


# ---------------------------------------------------------------------------
# Hashing, atomic files and state
# ---------------------------------------------------------------------------


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


def write_atomic(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = path.with_name(f".{path.name}.tmp-{os.getpid()}-{secrets.token_hex(4)}")
    try:
        with open(temp, "wb") as handle:
            handle.write(data)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temp, path)
    except OSError as exc:
        raise AppError(
            f"Failed to write file: {path}\n{exc}\n"
            "If the game is running, close it completely and try again."
        ) from exc
    finally:
        try:
            temp.unlink(missing_ok=True)
        except OSError:
            pass


def local_appdata() -> Path:
    value = os.environ.get("LOCALAPPDATA")
    if value:
        return Path(value)
    return Path.home() / "AppData" / "Local"


def state_dir() -> Path:
    return local_appdata() / STATE_DIR_NAME


def state_file() -> Path:
    return state_dir() / "state.json"


def base_backup_file() -> Path:
    return state_dir() / BASE_BACKUP_FILENAME


def foreign_backup_file(digest: str) -> Path:
    return state_dir() / f"{FOREIGN_BACKUP_PREFIX}{digest.upper()}.bundle"


def legacy_state_dir() -> Path:
    return local_appdata().joinpath(*LEGACY_STATE_DIR)


def legacy_base_backup_file() -> Path:
    return legacy_state_dir() / BASE_BACKUP_FILENAME


def load_state() -> dict:
    path = state_file()
    if not path.is_file():
        return {}
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except Exception:
        return {}
    return value if isinstance(value, dict) else {}


def save_state(state: dict) -> None:
    write_atomic(state_file(), json.dumps(state, ensure_ascii=False, indent=2).encode("utf-8"))


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def default_game_root() -> Path:
    appdata = os.environ.get("APPDATA")
    if appdata:
        base = Path(appdata)
    else:
        base = Path.home() / "AppData" / "Roaming"
    return base / "gnjoy" / "roworldsea"


# ---------------------------------------------------------------------------
# Game path detection
# ---------------------------------------------------------------------------


def path_variants(meta: dict, root_name: str) -> list[list[str]]:
    parts = list(PureWindowsPath(meta["targetRelativePath"]).parts)
    variants: list[list[str]] = []

    def add(parts_list: list[str]) -> None:
        if not parts_list:
            return
        lowered = [p.lower() for p in parts_list]
        if all([p.lower() for p in existing] != lowered for existing in variants):
            variants.append(parts_list)

    def add_with_version(parts_list: list[str]) -> None:
        add(parts_list)
        for index, part in enumerate(parts_list):
            if part.lower() in ("v6", "v7"):
                swapped = list(parts_list)
                swapped[index] = "v7" if part.lower() == "v6" else "v6"
                add(swapped)
                break

    add_with_version(parts)
    name = root_name.lower()
    if name == parts[0].lower():
        add_with_version(parts[1:])
    for index, part in enumerate(parts):
        if index > 0 and name == part.lower():
            add_with_version(parts[index + 1 :])
    return variants


def normalize_root(raw: str, meta: dict) -> Path:
    text = raw.strip().strip('"').strip("'")
    if not text:
        raise AppError("Please specify the game folder.")
    path = Path(os.path.expandvars(os.path.expanduser(text)))
    if path.is_file():
        parts = list(PureWindowsPath(meta["targetRelativePath"]).parts)
        if path.name.lower() == parts[-1].lower() and len(path.parents) >= len(parts):
            path = path.parents[len(parts) - 1]
        else:
            path = path.parent
    return path.resolve()


def target_candidates(root: Path, meta: dict) -> list[Path]:
    return [root.joinpath(*variant) for variant in path_variants(meta, root.name)]


def locate_target(root: Path, meta: dict) -> Path:
    if not root.exists():
        raise AppError(f"Game folder not found: {root}")
    candidates = target_candidates(root, meta)
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    searched = "\n".join(f"  - {candidate}" for candidate in candidates)
    raise AppError(
        "Could not find the game's Main loader bundle in this game folder.\n"
        f"Checked folder: {root}\nFiles searched:\n{searched}\n"
        "Update the game to the supported version (2026-12-31) and run it once "
        "so the file exists, then try again.\n"
        "If the game is already updated, check that the game folder is correct "
        "(v6/v7 is detected automatically)."
    )


def game_root_for(meta: dict, override: str | None) -> Path:
    state = load_state()
    if override:
        return normalize_root(override, meta)
    saved = state.get("gameRoot")
    if saved:
        return normalize_root(str(saved), meta)
    return default_game_root().resolve()


# ---------------------------------------------------------------------------
# Loader state and backup
# ---------------------------------------------------------------------------


def stock_bundle_hashes(meta: dict) -> set[str]:
    return {str(x).upper() for x in meta.get("stockGameBundleSha256", [])}


def base_bundle_hashes(meta: dict) -> set[str]:
    hashes = {str(meta["baseBundleSha256"]).upper()}
    hashes.update(str(x).upper() for x in meta.get("legacyBaseBundleSha256", []))
    hashes.difference_update(stock_bundle_hashes(meta))
    return hashes


def original_bundle_hashes(meta: dict) -> set[str]:
    return stock_bundle_hashes(meta) | base_bundle_hashes(meta)


def classify_digest(digest: str, meta: dict) -> str:
    digest = digest.upper()
    if digest == meta["patchedBundleSha256"]:
        return "patched"
    if digest in stock_bundle_hashes(meta):
        return "stock"
    if digest in base_bundle_hashes(meta):
        return "base"
    if digest in meta["legacyPatchedBundleSha256"]:
        return "legacy"
    return "unknown"


def kind_label(kind: str, meta: dict) -> str:
    if kind == "stock":
        return "Original game loader (standalone install, BetterRTNW not required)"
    if kind == "base":
        return "Original BetterRTNW loader (Absorb After Boss not installed)"
    if kind == "patched":
        return f"Absorb After Boss installed (v{meta.get('featureVersion', APP_VERSION)})"
    if kind == "legacy":
        return "Older Absorb After Boss version installed (upgrade recommended)"
    return "Unknown loader (may have been modified by another program)"


def backup_kind(path: Path, meta: dict) -> str:
    try:
        digest = sha256_file(path)
    except OSError:
        return "unknown"
    if digest in stock_bundle_hashes(meta):
        return "stock"
    if digest in base_bundle_hashes(meta):
        return "base"
    return "unknown"


def verify_backup_file(path: Path, meta: dict) -> bool:
    if not path.is_file():
        return False
    try:
        return sha256_file(path) in original_bundle_hashes(meta)
    except OSError:
        return False


def find_valid_base_backup(meta: dict) -> Path | None:
    for path in (base_backup_file(), legacy_base_backup_file()):
        if verify_backup_file(path, meta):
            return path
    return None


def ensure_base_backup(meta: dict, target: Path, target_digest: str) -> Path:
    allowed = original_bundle_hashes(meta)
    destination = base_backup_file()
    existing = find_valid_base_backup(meta)
    if existing is not None:
        if existing.resolve() != destination.resolve():
            data = existing.read_bytes()
            if sha256_bytes(data).upper() not in allowed:
                raise AppError("Original loader backup is corrupted and cannot be copied.")
            write_atomic(destination, data)
            if not verify_backup_file(destination, meta):
                raise AppError("Original loader backup verification failed after copying.")
            print(f"Using existing backup from: {existing}")
            print(f"Copied backup to: {destination}")
        return destination
    if target_digest.upper() in allowed:
        data = target.read_bytes()
        if sha256_bytes(data).upper() not in allowed:
            raise AppError("Original loader data does not match a known base SHA-256.")
        write_atomic(destination, data)
        if not verify_backup_file(destination, meta):
            raise AppError("Original loader backup verification failed after creation.")
        return destination
    raise AppError(
        "No valid original loader backup was found, so it is not safe to upgrade or restore.\n"
        f"Locations searched:\n  - {base_backup_file()}\n  - {legacy_base_backup_file()}\n"
        "If an older version was installed, use its uninstaller to restore the original loader first, "
        "then install this version again."
    )


def restore_backup_for(meta: dict, installed_digest: str) -> dict:
    """Describe the backup that uninstalling installed_digest would restore."""
    normalized = installed_digest.upper()
    state = load_state()
    last = state.get("lastInstall")
    if (
        isinstance(last, dict)
        and str(last.get("installedSha256") or "").upper() == normalized
        and last.get("previousKind") == "foreign"
    ):
        expected = normalize_sha256(last.get("previousSha256") or "")
        path = foreign_backup_file(expected) if expected else None
        return {"kind": "foreign", "path": path, "sha256": expected,
                "label": "previous loader backup"}
    backup = find_valid_base_backup(meta)
    kind = backup_kind(backup, meta) if backup is not None else "unknown"
    if kind == "stock":
        label = "original game loader backup"
    else:
        label = "original BetterRTNW loader backup"
    return {"kind": kind, "path": backup,
            "sha256": sha256_file(backup).upper() if backup is not None else None,
            "label": label}


def backup_ready(info: dict) -> bool:
    path = info.get("path")
    expected = info.get("sha256")
    if path is None or expected is None or not path.is_file():
        return False
    try:
        return sha256_file(path) == expected
    except OSError:
        return False


# ---------------------------------------------------------------------------
# Running game check
# ---------------------------------------------------------------------------


def running_game_processes() -> list[str]:
    try:
        completed = subprocess.run(
            ["tasklist", "/FO", "CSV", "/NH"],
            capture_output=True,
            timeout=10,
            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
        )
    except Exception:
        return []
    if completed.returncode != 0:
        return []
    raw = completed.stdout
    try:
        if os.name == "nt":
            text = raw.decode("mbcs", errors="replace")
        else:
            text = raw.decode("utf-8", errors="replace")
    except Exception:
        text = raw.decode("ascii", errors="replace")
    found = []
    for row in csv.reader(io.StringIO(text)):
        if not row:
            continue
        image = row[0].strip()
        lowered = image.lower()
        if lowered in GAME_PROCESS_NAMES or lowered.startswith("ragnarok the new world"):
            found.append(image)
    return sorted(set(found))


def ensure_game_closed(allow_running: bool = False) -> None:
    processes = running_game_processes()
    if processes and not allow_running:
        raise AppError(
            "Game process is running: " + ", ".join(processes) + "\n"
            "Save your game and close it completely before installing or uninstalling, then try again."
        )


# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------


def cmd_install(
    meta: dict,
    root_override: str | None,
    allow_running: bool = False,
    allow_unknown: bool = False,
) -> int:
    bundle = embedded_bundle(meta)
    root = game_root_for(meta, root_override)
    target = locate_target(root, meta)
    target_digest = sha256_file(target)
    kind = classify_digest(target_digest, meta)
    patched_hash = meta["patchedBundleSha256"]

    print(f"Game folder: {root}")
    print(f"Loader file: {target}")
    print(f"Current SHA-256: {target_digest}")
    print(f"Status: {kind_label(kind, meta)}")

    if kind == "patched":
        backup = find_valid_base_backup(meta)
        state = load_state()
        state["gameRoot"] = str(root)
        state.setdefault("lastInstall", {})
        save_state(state)
        print("\nThis version is already installed; no files changed.")
        if backup is None:
            print("[Warning] Original loader backup not found for uninstalling.")
        else:
            print(f"Original loader backup: {backup}")
        return 0

    if kind == "unknown" and not allow_unknown:
        raise ForeignLoaderError(
            "Installed loader does not match any known version; refusing to overwrite.\n"
            f"SHA-256 found:   {target_digest}\n"
            f"Known game bundle SHA-256: {meta['baseBundleSha256']}\n"
            "It may come from another mod or another program.\n"
            "Run again with --allow-unknown (or confirm in the menu) to back it up and replace it.\n"
            "No files were changed."
        )

    if kind == "unknown":
        ensure_game_closed(allow_running)
        backup = foreign_backup_file(target_digest)
        original = target.read_bytes()
        if sha256_bytes(original) != target_digest:
            raise AppError("Installed loader changed while reading it; install cancelled.")
        write_atomic(backup, original)
        if not backup.is_file() or sha256_file(backup) != target_digest:
            raise AppError("Failed to back up the existing loader; install cancelled.")
    else:
        ensure_game_closed(allow_running)
        backup = ensure_base_backup(meta, target, target_digest)
    previous_kind = "foreign" if kind == "unknown" else kind
    write_atomic(target, bundle)
    new_digest = sha256_file(target)
    if new_digest != patched_hash:
        try:
            restore_data = backup.read_bytes()
            write_atomic(target, restore_data)
        except Exception:
            pass
        raise AppError(
            "SHA-256 verification after install failed; attempted to restore the original loader.\n"
            f"Expected: {patched_hash}\nFound:    {new_digest}"
        )

    last_install = {
        "at": utc_now(),
        "appVersion": APP_VERSION,
        "target": str(target),
        "previousKind": previous_kind,
        "baseSha256": meta["baseBundleSha256"],
        "installedSha256": patched_hash,
    }
    if previous_kind == "foreign":
        last_install["previousSha256"] = target_digest
        last_install["foreignBackup"] = str(backup)
    state = load_state()
    state["gameRoot"] = str(root)
    state["lastInstall"] = last_install
    save_state(state)

    print("\nInstalled successfully: " + APP_TITLE + f" v{APP_VERSION}")
    if previous_kind == "stock":
        print("Installed over the original game loader (no BetterRTNW required).")
    elif previous_kind == "legacy":
        print("Upgraded from an older version using the existing original loader backup.")
    elif previous_kind == "foreign":
        print("The previous unknown loader was backed up and will be restored by uninstall.")
    print(f"Installed to: {target}")
    print(f"New SHA-256: {new_digest}")
    if previous_kind == "foreign":
        print(f"Previous loader backup: {backup}")
    else:
        print(f"Original loader backup: {backup}")
    print("\nNext steps:")
    print("  1. If the game is open, close it completely and reopen it.")
    print("  2. Press Apply in Boss Presets as usual; Apocalypse Auto traits will be transferred")
    print("     silently in the background without opening the Apocalypse Absorb page.")
    print("     If that Boss Preset has an Absorb Plan, its transfer plan is used")
    print("     on the current Sky scheme (no scheme switching). Otherwise the current scheme's plan is used")
    print("     and attack mode 6/6a is not changed.")
    print("  3. Check rotnw-semicolon.log and search for BOSS_PRESETS_ABSORB.")
    return 0


def cmd_uninstall(meta: dict, root_override: str | None, allow_running: bool = False) -> int:
    root = game_root_for(meta, root_override)
    target = locate_target(root, meta)
    target_digest = sha256_file(target)
    kind = classify_digest(target_digest, meta)

    print(f"Game folder: {root}")
    print(f"Loader file: {target}")
    print(f"Status: {kind_label(kind, meta)}")

    if kind == "stock":
        print("\nThe original game loader is already installed; nothing to restore.")
        return 0
    if kind == "base":
        print("\nLoader is already the original BetterRTNW loader; nothing to restore.")
        return 0
    if kind == "unknown":
        raise AppError(
            "Installed loader does not match any known version; refusing to restore over it.\n"
            f"SHA-256 found: {target_digest}"
        )

    restore = restore_backup_for(meta, target_digest)
    backup = restore.get("path")
    expected_digest = restore.get("sha256")
    if backup is None or expected_digest is None:
        if restore["kind"] == "foreign":
            raise AppError(
                "State is missing the recorded backup for the previous loader; refusing to restore."
            )
        raise AppError(
            "No valid original loader backup was found, so it is not safe to restore.\n"
            f"Locations searched:\n  - {base_backup_file()}\n  - {legacy_base_backup_file()}"
        )
    if not backup.is_file():
        if restore["kind"] == "foreign":
            raise AppError(
                "The backup of the previous loader is missing, so it is not safe to restore.\n"
                f"Expected backup: {backup}\n"
                f"Expected SHA-256: {expected_digest}"
            )
        raise AppError(
            "No valid original loader backup was found, so it is not safe to restore.\n"
            f"Locations searched:\n  - {base_backup_file()}\n  - {legacy_base_backup_file()}"
        )
    backup_data = backup.read_bytes()
    actual_backup_digest = sha256_bytes(backup_data)
    if actual_backup_digest != expected_digest:
        raise AppError(
            f"{restore['label']} is corrupted; refusing to restore.\n"
            f"Expected: {expected_digest}\nFound:    {actual_backup_digest}"
        )

    ensure_game_closed(allow_running)
    write_atomic(target, backup_data)
    restored_digest = sha256_file(target)
    if restored_digest != expected_digest:
        raise AppError(
            "SHA-256 verification after restore failed.\n"
            f"Expected: {expected_digest}\nFound:    {restored_digest}"
        )

    state = load_state()
    state["gameRoot"] = str(root)
    state.pop("lastInstall", None)
    save_state(state)

    if restore["kind"] == "foreign":
        print("\nRestored the previous loader from backup successfully.")
    elif restore["kind"] == "stock":
        print("\nRestored the original game loader successfully.")
    else:
        print("\nRestored the original BetterRTNW loader successfully.")
    print(f"Loader file: {target}")
    print(f"SHA-256: {restored_digest}")
    print("Close and reopen the game so it loads the restored loader.")
    return 0


def update_api_url() -> str:
    return os.environ.get("ROTNW_UPDATE_API_URL", UPDATE_API_URL).strip()


def update_log(message: str) -> None:
    try:
        path = state_dir() / "update.log"
        path.parent.mkdir(parents=True, exist_ok=True)
        with open(path, "a", encoding="utf-8") as handle:
            handle.write(f"[{utc_now()}] {message}\n")
    except Exception:
        pass


def notify_update_error(message: str) -> None:
    update_log("ERROR " + message)
    try:
        if os.name == "nt":
            import ctypes

            ctypes.windll.user32.MessageBoxW(None, message, f"{APP_TITLE} update", 0x10)
    except Exception:
        pass


def request_headers() -> dict[str, str]:
    return {
        "User-Agent": UPDATE_USER_AGENT,
        "Accept": "application/vnd.github+json, application/octet-stream",
    }


def http_get_bytes(url: str, max_bytes: int, label: str) -> bytes:
    try:
        request = urllib.request.Request(url, headers=request_headers())
        with urllib.request.urlopen(request, timeout=UPDATE_TIMEOUT) as response:
            status = getattr(response, "status", 200)
            if status != 200:
                raise AppError(f"Failed to download {label} (HTTP {status})")
            chunks: list[bytes] = []
            total = 0
            while True:
                chunk = response.read(65536)
                if not chunk:
                    break
                total += len(chunk)
                if total > max_bytes:
                    raise AppError(f"{label} exceeds the maximum allowed size.")
                chunks.append(chunk)
            return b"".join(chunks)
    except AppError:
        raise
    except urllib.error.HTTPError as exc:
        if exc.code == 404:
            raise AppError(
                f"No update data found at {UPDATE_REPO_URL}\n"
                "Make sure the repository is public and has a latest Release."
            ) from exc
        raise AppError(f"Update check failed (HTTP {exc.code}): {exc}") from exc
    except urllib.error.URLError as exc:
        raise AppError(f"Could not connect to GitHub: {exc.reason}") from exc
    except (TimeoutError, OSError) as exc:
        raise AppError(f"Could not connect to GitHub: {exc}") from exc


def parse_version(text: str) -> tuple[int, ...]:
    value = str(text or "").strip()
    if value[:1] in ("v", "V"):
        value = value[1:]
    match = re.match(r"^(\d+(?:\.\d+)*)", value)
    if not match:
        raise AppError(f"Invalid version format: {text!r}")
    return tuple(int(part) for part in match.group(1).split("."))


def version_is_newer(remote: str, local: str) -> bool:
    left = parse_version(remote)
    right = parse_version(local)
    size = max(len(left), len(right))
    left = left + (0,) * (size - len(left))
    right = right + (0,) * (size - len(right))
    return left > right


def normalize_sha256(value: object) -> str:
    if not isinstance(value, str):
        return ""
    text = value.strip()
    if text.upper().startswith("SHA256:"):
        text = text[7:]
    text = text.upper()
    if re.fullmatch(r"[0-9A-F]{64}", text):
        return text
    return ""


def release_asset_map(payload: dict) -> dict[str, dict]:
    assets: dict[str, dict] = {}
    raw_assets = payload.get("assets")
    if not isinstance(raw_assets, list):
        return assets
    for asset in raw_assets:
        if not isinstance(asset, dict):
            continue
        name = str(asset.get("name") or "").strip()
        url = str(asset.get("browser_download_url") or "").strip()
        if name and url:
            assets[name.lower()] = asset
    return assets


def parse_sha256sums(data: bytes, filename: str) -> str:
    target = filename.lower()
    for line in data.decode("utf-8-sig", errors="replace").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split(None, 1)
        if len(parts) != 2:
            continue
        digest = normalize_sha256(parts[0])
        name = parts[1].strip().lstrip("*").strip()
        if digest and name.lower() == target:
            return digest
    return ""


def release_info_from_payload(payload: dict) -> dict:
    if not isinstance(payload, dict):
        raise AppError("Invalid release data from GitHub.")
    assets = release_asset_map(payload)
    tag = str(payload.get("tag_name") or payload.get("name") or "").strip()
    version = tag
    exe_name = PROGRAM_FILENAME
    checksum = ""
    notes = str(payload.get("body") or "").strip()

    manifest_asset = assets.get("version.json")
    if manifest_asset is not None:
        raw_manifest = http_get_bytes(manifest_asset["browser_download_url"], 256 * 1024, "version.json")
        try:
            manifest = json.loads(raw_manifest.decode("utf-8-sig"))
        except Exception as exc:
            raise AppError(f"Failed to read release version.json: {exc}") from exc
        if not isinstance(manifest, dict):
            raise AppError("Release version.json has an invalid format.")
        if manifest.get("version"):
            version = str(manifest["version"]).strip()
        if manifest.get("exe"):
            exe_name = str(manifest["exe"]).strip()
        if not notes and manifest.get("notes"):
            notes = str(manifest["notes"]).strip()
        checksum = normalize_sha256(manifest.get("exe_sha256")) or normalize_sha256(manifest.get("sha256"))

    if not tag and not version:
        raise AppError("Release does not contain version information.")
    if version[:1] in ("v", "V"):
        version = version[1:]
    if Path(exe_name).name != exe_name or not exe_name.lower().endswith(".exe"):
        raise AppError(f"Invalid program filename in release: {exe_name!r}")
    parse_version(version)

    exe_asset = assets.get(exe_name.lower())
    if exe_asset is None:
        # In the common case the asset uses the default program name.
        alternative = assets.get(PROGRAM_FILENAME.lower()) if exe_name != PROGRAM_FILENAME else None
        if alternative is not None:
            exe_name = PROGRAM_FILENAME
            exe_asset = alternative
    if exe_asset is None:
        raise AppError(f"This release does not contain {exe_name} for download.")

    api_checksum = normalize_sha256(exe_asset.get("digest"))
    if not checksum and api_checksum:
        checksum = api_checksum
    if not checksum:
        sums_asset = assets.get("sha256sums.txt")
        if sums_asset is not None:
            sums_data = http_get_bytes(sums_asset["browser_download_url"], 512 * 1024, "SHA256SUMS.txt")
            checksum = parse_sha256sums(sums_data, exe_name)
    if not checksum:
        raise AppError("Release does not contain an executable SHA-256 checksum; refusing to update.")
    if api_checksum and api_checksum != checksum:
        raise AppError("GitHub checksum does not match the release manifest.")

    download_url = str(exe_asset.get("browser_download_url") or "").strip()
    if not download_url:
        raise AppError("Release does not contain an executable download URL.")
    size = 0
    try:
        size = int(exe_asset.get("size") or 0)
    except (TypeError, ValueError):
        size = 0
    return {
        "version": version,
        "tag": tag,
        "sha256": checksum,
        "url": download_url,
        "exe_name": exe_name,
        "size": size,
        "notes": notes,
    }


def fetch_latest_release() -> dict:
    print(f"Checking for updates at {UPDATE_REPO_URL} ...")
    try:
        data = http_get_bytes(update_api_url(), 2 * 1024 * 1024, "release data")
    except AppError:
        raise
    try:
        payload = json.loads(data.decode("utf-8-sig"))
    except Exception as exc:
        raise AppError(f"Failed to read release data from GitHub: {exc}") from exc
    return release_info_from_payload(payload)


def download_release_exe(release: dict, destination: Path) -> str:
    url = release["url"]
    expected_sha = normalize_sha256(release.get("sha256"))
    if not expected_sha:
        raise AppError("Missing SHA-256 for update verification.")
    expected_size = int(release.get("size") or 0)
    print(f"Downloading {release.get('exe_name') or PROGRAM_FILENAME} ...")
    digest = hashlib.sha256()
    written = 0
    total = expected_size
    last_percent = -1
    try:
        request = urllib.request.Request(url, headers=request_headers())
        with urllib.request.urlopen(request, timeout=60) as response:
            status = getattr(response, "status", 200)
            if status != 200:
                raise AppError(f"Failed to download update file (HTTP {status})")
            try:
                length = int(response.headers.get("Content-Length") or 0)
                if length > 0:
                    total = length
            except (TypeError, ValueError, AttributeError):
                pass
            with open(destination, "wb") as handle:
                while True:
                    chunk = response.read(1024 * 1024)
                    if not chunk:
                        break
                    written += len(chunk)
                    if written > UPDATE_MAX_EXE_BYTES:
                        raise AppError("Update file exceeds the maximum allowed size.")
                    handle.write(chunk)
                    digest.update(chunk)
                    if total > 0:
                        percent = min(100, int(written * 100 / total))
                        if percent == 100 or percent >= last_percent + 20:
                            print(f"  Downloaded {percent}%")
                            last_percent = percent
                handle.flush()
                os.fsync(handle.fileno())
    except AppError:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise
    except urllib.error.HTTPError as exc:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise AppError(f"Failed to download update file (HTTP {exc.code})") from exc
    except urllib.error.URLError as exc:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise AppError(f"Could not connect to the update server: {exc.reason}") from exc
    except OSError as exc:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise AppError(f"Failed to save update file: {exc}") from exc

    if expected_size > 0 and written != expected_size:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise AppError(f"Update file size mismatch: expected {expected_size}, got {written}")
    actual_sha = digest.hexdigest().upper()
    if actual_sha != expected_sha:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise AppError(
            "Update SHA-256 does not match the manifest; update cancelled.\n"
            f"Expected: {expected_sha}\nFound:    {actual_sha}"
        )
    return actual_sha


def stage_update(release: dict, target: Path) -> Path:
    target.parent.mkdir(parents=True, exist_ok=True)
    staging = target.with_name(f".{target.stem}.update-{secrets.token_hex(4)}.exe")
    download_release_exe(release, staging)
    return staging


def current_program_path() -> Path:
    override = os.environ.get("ROTNW_UPDATE_TARGET_EXE")
    if override:
        return Path(override).resolve()
    return Path(sys.executable).resolve()


def launch_updater(staging: Path, target: Path, expected_sha: str) -> subprocess.Popen:
    args = [
        str(staging),
        "--apply-update",
        "--updater-pid",
        str(os.getpid()),
        "--updater-target",
        str(target),
        "--updater-sha256",
        expected_sha,
    ]
    creationflags = 0
    if os.name == "nt":
        creationflags = (
            getattr(subprocess, "DETACHED_PROCESS", 0)
            | getattr(subprocess, "CREATE_NEW_PROCESS_GROUP", 0)
        )
    try:
        return subprocess.Popen(
            args,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            close_fds=True,
            creationflags=creationflags,
        )
    except OSError as exc:
        raise AppError(f"Failed to start updater: {exc}") from exc


def wait_for_process_exit(pid: int, timeout: float = 60.0) -> bool:
    if pid <= 0:
        return True
    if os.name == "nt":
        try:
            import ctypes

            SYNCHRONIZE = 0x00100000
            WAIT_TIMEOUT = 0x00000102
            kernel32 = ctypes.windll.kernel32
            handle = kernel32.OpenProcess(SYNCHRONIZE, False, int(pid))
            if not handle:
                return True
            try:
                result = kernel32.WaitForSingleObject(handle, int(timeout * 1000))
                return result != WAIT_TIMEOUT
            finally:
                kernel32.CloseHandle(handle)
        except Exception:
            pass
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            return True
        except OSError:
            return True
        time.sleep(0.2)
    return False


def replace_program_from_file(source_exe: Path, target: Path, expected_sha: str) -> str:
    source = Path(source_exe).resolve()
    target = Path(target).resolve()
    if not source.is_file():
        raise AppError(f"Update file not found: {source}")
    if not target.name.lower().endswith(".exe"):
        raise AppError(f"Target file is not an .exe: {target}")
    expected = normalize_sha256(expected_sha)
    if not expected:
        raise AppError("Invalid update SHA-256.")
    try:
        data = source.read_bytes()
    except OSError as exc:
        raise AppError(f"Failed to read update file: {exc}") from exc
    if len(data) > UPDATE_MAX_EXE_BYTES:
        raise AppError("Update file exceeds the maximum allowed size.")
    actual = sha256_bytes(data)
    if actual != expected:
        raise AppError(
            "Update SHA-256 mismatch before install.\n"
            f"Expected: {expected}\nFound:    {actual}"
        )
    temp = target.with_name(f".{target.name}.replace-{secrets.token_hex(4)}")
    try:
        with open(temp, "wb") as handle:
            handle.write(data)
            handle.flush()
            os.fsync(handle.fileno())
        last_error: Exception | None = None
        for _ in range(120):
            try:
                os.replace(temp, target)
                last_error = None
                break
            except OSError as exc:
                last_error = exc
                time.sleep(0.5)
        if last_error is not None:
            raise AppError(f"Failed to replace program: {last_error}")
    finally:
        try:
            temp.unlink(missing_ok=True)
        except OSError:
            pass
    if sha256_file(target) != expected:
        raise AppError("SHA-256 verification after update failed.")
    return expected


def launch_relaunched_program(target: Path, cleanup_path: Path | None = None) -> None:
    args = [str(target)]
    if cleanup_path is not None:
        args.extend(["--cleanup-update", str(cleanup_path)])
    creationflags = 0
    if os.name == "nt":
        creationflags = getattr(subprocess, "CREATE_NEW_CONSOLE", 0)
    subprocess.Popen(
        args,
        cwd=str(target.parent),
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        close_fds=True,
        creationflags=creationflags,
    )


def cleanup_stale_updates(paths: list[str]) -> None:
    for raw in paths or []:
        if not raw:
            continue
        path = Path(raw)
        for _ in range(40):
            try:
                if path.exists():
                    path.unlink()
                break
            except OSError:
                time.sleep(0.25)


def cmd_apply_update(pid: int | None, target: str | None, expected_sha: str | None) -> int:
    cleanup_path: Path | None = None
    try:
        if not target or not expected_sha:
            raise AppError("Incomplete update information.")
        expected = normalize_sha256(expected_sha)
        if not expected:
            raise AppError("Invalid update SHA-256.")
        target_path = Path(target).resolve()
        source_path = Path(sys.executable).resolve()
        cleanup_path = source_path
        update_log(f"apply-update start source={source_path} target={target_path} pid={pid}")
        if not wait_for_process_exit(int(pid or 0), 60):
            raise AppError("Timed out waiting for the previous program to close.")
        time.sleep(0.2)
        replace_program_from_file(source_path, target_path, expected)
        update_log(f"apply-update replaced target={target_path} sha256={expected}")
        if os.environ.get("ROTNW_UPDATE_NO_RELAUNCH") == "1":
            return 0
        launch_relaunched_program(target_path, cleanup_path)
        update_log(f"apply-update relaunched target={target_path}")
        return 0
    except Exception as exc:
        message = f"Automatic update failed: {exc}"
        update_log(message)
        if os.environ.get("ROTNW_UPDATE_NO_RELAUNCH") != "1":
            notify_update_error(message)
        return 1


def cmd_update(meta: dict, assume_yes: bool = False, check_only: bool = False) -> int:
    print(APP_TITLE + f" v{APP_VERSION}")
    print(f"Online update source: {UPDATE_REPO_URL}")
    release = fetch_latest_release()
    remote_version = release["version"]
    print(f"Installed version: v{APP_VERSION}")
    print(f"Latest version on GitHub: v{remote_version}")
    local_tuple = parse_version(APP_VERSION)
    remote_tuple = parse_version(remote_version)
    if remote_tuple == local_tuple:
        print("This program is already up to date.")
        return 0
    if not version_is_newer(remote_version, APP_VERSION):
        print("Local version is newer than the latest GitHub release.")
        return 0

    notes = str(release.get("notes") or "").strip()
    if notes:
        print("\nRelease notes:")
        for line in notes.splitlines()[:30]:
            print("  " + line)
    size = int(release.get("size") or 0)
    if size > 0:
        print(f"Update file size: {size / (1024 * 1024):.2f} MB")
    if check_only:
        print(f"\nUpdate v{remote_version} is available (use --update to install).")
        return 0
    if not assume_yes:
        if not ask_yes_no(f"\nUpdate to v{remote_version}? (y/N): "):
            print("Update cancelled.")
            return 0

    if not getattr(sys, "frozen", False) and os.environ.get("ROTNW_UPDATE_TARGET_EXE") is None:
        raise AppError("Automatic update is only supported for built .exe files.")
    target = current_program_path()
    staging = stage_update(release, target)
    print(f"Download complete and SHA-256 verified: {release['sha256']}")
    try:
        launch_updater(staging, target, release["sha256"])
    except Exception:
        try:
            staging.unlink(missing_ok=True)
        except OSError:
            pass
        raise
    update_log(f"spawned updater version={remote_version} target={target} staging={staging}")
    print(f"Updating to v{remote_version} ... the current program will close and reopen the new version automatically.")
    print("After it reopens, choose menu 1 to update the game loader to this version if needed.")
    sys.stdout.flush()
    sys.stderr.flush()
    if os.environ.get("ROTNW_UPDATE_NO_EXIT") != "1":
        os._exit(0)
    return 0


def cmd_set_game_root(meta: dict, raw: str) -> int:
    root = normalize_root(raw, meta)
    target = locate_target(root, meta)
    state = load_state()
    state["gameRoot"] = str(root)
    save_state(state)
    digest = sha256_file(target)
    kind = classify_digest(digest, meta)
    print(f"Game folder saved: {root}")
    print(f"Loader file: {target}")
    print(f"Status: {kind_label(kind, meta)}")
    return 0


def collect_status(meta: dict, root_override: str | None) -> tuple[list[str], bool]:
    lines: list[str] = []
    ok = True
    lines.append(f"{APP_TITLE} v{APP_VERSION}")
    lines.append(f"Patch data: v{meta.get('featureVersion', '?')}")

    try:
        bundle_digest = sha256_bytes(embedded_bundle(meta)).upper()
        lines.append(f"Embedded bundle: OK ({bundle_digest})")
    except AppError as exc:
        ok = False
        lines.append(f"Embedded bundle: ERROR ({exc})")

    try:
        root = game_root_for(meta, root_override)
        target = locate_target(root, meta)
        digest = sha256_file(target)
        kind = classify_digest(digest, meta)
        lines.append(f"Game folder: {root}")
        lines.append(f"Loader file: {target}")
        lines.append(f"SHA-256: {digest}")
        lines.append(f"Status: {kind_label(kind, meta)}")
        if kind == "unknown":
            ok = False
        restore = restore_backup_for(meta, digest)
        if restore["kind"] == "foreign" and kind in ("patched", "legacy"):
            if backup_ready(restore):
                lines.append(f"Previous loader backup: OK ({restore['path']})")
            else:
                ok = False
                lines.append(
                    "Previous loader backup: ERROR "
                    f"({restore.get('path') or 'missing'} - cannot uninstall safely)"
                )
        else:
            backup = find_valid_base_backup(meta)
            if backup is not None:
                lines.append(f"Original loader backup: OK ({backup})")
            else:
                lines.append("Original loader backup: missing")
                if kind in ("patched", "legacy"):
                    ok = False
    except AppError as exc:
        ok = False
        lines.append(f"Game check: {exc}")

    processes = running_game_processes()
    if processes:
        lines.append("Game is running: " + ", ".join(processes) + " (close the game before installing/uninstalling)")
    else:
        lines.append("Game is running: no")
    return lines, ok


def cmd_verify(meta: dict, root_override: str | None) -> int:
    lines, ok = collect_status(meta, root_override)
    print("\n".join(lines))
    print("\nVerification result: " + ("PASSED" if ok else "FAILED"))
    return 0 if ok else 1


def build_menu_status(meta: dict, root_override: str | None) -> list[dict[str, str]]:
    entries: list[dict[str, str]] = []
    root: Path | None = None
    try:
        root = game_root_for(meta, root_override)
        target = locate_target(root, meta)
        digest = sha256_file(target)
        kind = classify_digest(digest, meta)
        tone = {
            "patched": "good",
            "stock": "info",
            "base": "info",
            "legacy": "warn",
        }.get(kind, "error")
        entries.append({"tone": tone, "text": f"Loader status: {kind_label(kind, meta)}"})
        entries.append({"tone": "dim", "text": f"Game folder: {root}"})
        backup = find_valid_base_backup(meta)
        if kind in ("patched", "legacy"):
            restore = restore_backup_for(meta, digest)
            if backup_ready(restore):
                entries.append({"tone": "info", "text": f"{restore['label'].capitalize()}: available"})
            elif restore["kind"] == "foreign":
                entries.append({"tone": "error", "text": "Previous loader backup: missing (cannot uninstall)"})
            else:
                entries.append({"tone": "error", "text": "Original loader backup: missing (cannot uninstall)"})
        elif backup is not None:
            entries.append({"tone": "info", "text": "Original loader backup: available"})
        else:
            entries.append({"tone": "dim", "text": "Original loader backup: none yet (created on install)"})
    except AppError as exc:
        first_line = str(exc).splitlines()[0]
        entries.append({"tone": "warn", "text": f"Not ready: {first_line}"})
        if root is not None:
            entries.append({"tone": "dim", "text": f"Game folder: {root}"})
    processes = running_game_processes()
    if processes:
        entries.append({"tone": "warn", "text": "Game is running: " + ", ".join(processes) + " (close it before installing)"})
    return entries


def print_short_status(meta: dict, root_override: str | None) -> None:
    for entry in build_menu_status(meta, root_override):
        print(f"  {entry['text']}")


# ---------------------------------------------------------------------------
# Interactive menu
# ---------------------------------------------------------------------------

MENU_ACTIONS = (
    ("install", "Install / update to this version"),
    ("update", "Check / install online update from GitHub"),
    ("uninstall", "Uninstall (restore original loader)"),
    ("change_root", "Change game folder"),
    ("verify", "Detailed status and verification"),
    ("exit", "Exit"),
)


def enable_virtual_terminal() -> bool:
    if os.name != "nt":
        return True
    try:
        import ctypes

        kernel32 = ctypes.windll.kernel32
        kernel32.GetStdHandle.restype = ctypes.c_void_p
        kernel32.GetStdHandle.argtypes = [ctypes.c_int]
        kernel32.GetConsoleMode.argtypes = [ctypes.c_void_p, ctypes.POINTER(ctypes.c_uint32)]
        kernel32.SetConsoleMode.argtypes = [ctypes.c_void_p, ctypes.c_uint32]
        handle = kernel32.GetStdHandle(-11)
        if not handle:
            return False
        mode = ctypes.c_uint32()
        if not kernel32.GetConsoleMode(handle, ctypes.byref(mode)):
            return False
        if mode.value & 0x0004:
            return True
        return bool(kernel32.SetConsoleMode(handle, mode.value | 0x0004))
    except Exception:
        return False


def tui_available() -> bool:
    if os.environ.get("ROTNW_PLAIN_MENU", "").strip() == "1":
        return False
    try:
        if not (sys.stdin and sys.stdout and sys.stdin.isatty() and sys.stdout.isatty()):
            return False
    except Exception:
        return False
    if os.name == "nt":
        try:
            import msvcrt  # noqa: F401
        except Exception:
            return False
        return enable_virtual_terminal()
    try:
        import termios  # noqa: F401
        import tty  # noqa: F401
    except Exception:
        return False
    return True


def _style(text: str, code: str, color: bool) -> str:
    if not color or not code:
        return text
    return f"\x1b[{code}m{text}\x1b[0m"


def _truncate_display(text: str, width: int, unicode: bool) -> str:
    if width <= 0:
        return ""
    if len(text) <= width:
        return text
    if width == 1:
        return text[:1]
    ellipsis = "…" if unicode else "..."
    if len(ellipsis) >= width:
        return ellipsis[:width]
    return text[: width - len(ellipsis)] + ellipsis


def render_menu(
    meta: dict,
    root_override: str | None,
    selected: int,
    *,
    color: bool = True,
    unicode: bool = True,
    width: int | None = None,
    entries: list[dict[str, str]] | None = None,
) -> str:
    if entries is None:
        entries = build_menu_status(meta, root_override)
    columns = width if width is not None else shutil.get_terminal_size(fallback=(100, 30)).columns
    available = max(12, columns - 2)
    box_width = min(88, available)
    inner_width = max(4, box_width - 4)
    h = "─" if unicode else "-"
    tl, tr, bl, br, v = ("╭", "╮", "╰", "╯", "│") if unicode else ("+", "+", "+", "+", "|")
    border_code = "90"

    def border(text: str) -> str:
        return _style(text, border_code, color)

    title_width = len(APP_TITLE) + 1 + len(f"v{APP_VERSION}")
    rule_after = available - title_width - 3
    if rule_after >= 0:
        lines = [
            _style(h, "96", color)
            + " "
            + _style(APP_TITLE, "1;96", color)
            + " "
            + _style(f"v{APP_VERSION}", "90", color)
            + " "
            + _style(h * rule_after, "96", color)
        ]
    else:
        lines = [_style(_truncate_display(f"{h} {APP_TITLE} v{APP_VERSION}", available, unicode), "1;96", color)]

    top_dashes = max(0, box_width - 11)
    lines.append(
        border(tl + h + " ")
        + _style("Status", "1;96", color)
        + border(" " + h * top_dashes + tr)
    )
    tone_colors = {
        "info": ("96", "97"),
        "good": ("92", "92"),
        "dim": ("90", "90"),
        "warn": ("93", "93"),
        "error": ("91", "91"),
    }
    for index, entry in enumerate(entries):
        tone = entry.get("tone", "info")
        marker_code, text_code = tone_colors.get(tone, tone_colors["info"])
        if index == 0:
            marker = "●" if unicode else "*"
        elif tone in ("warn", "error"):
            marker = "!"
        else:
            marker = " "
        text = _truncate_display(entry.get("text", ""), inner_width - 2, unicode)
        padding = " " * max(0, inner_width - 2 - len(text))
        body = _style(marker, marker_code, color) + " " + _style(text, text_code, color) + padding
        lines.append(border(v) + " " + body + " " + border(v))
    lines.append(border(bl + h * max(0, box_width - 2) + br))
    lines.append("")

    if color:
        arrow = "↑↓" if unicode else "UP/DN"
        legend = (
            " "
            + _style(arrow, "30;106", color)
            + " "
            + _style("move", "90", color)
            + "   "
            + _style("ENTER", "30;106", color)
            + " "
            + _style("select", "90", color)
            + "   "
            + _style("ESC", "30;47", color)
            + " "
            + _style("exit", "90", color)
        )
    else:
        arrow = "↑↓" if unicode else "Up/Down"
        legend = f" {arrow} move   ENTER select   ESC exit"
    lines.append(legend)
    lines.append("")
    lines.append(_style(_truncate_display("Choose an action", available, unicode), "1;96", color))
    lines.append("")
    label_width = max(1, available - 2)
    for index, (_key, label) in enumerate(MENU_ACTIONS):
        shown = _truncate_display(label, label_width, unicode)
        if index == selected:
            lines.append(_style("> ", "1;96", color) + _style(shown, "1;96", color))
        else:
            lines.append("  " + _style(shown, "97", color))
    return "\n".join(lines)


def decode_menu_key(first: str, second: str | None = None) -> str:
    if first in ("\x00", "\xe0"):
        return {"H": "up", "P": "down", "K": "left", "M": "right"}.get(second or "", "")
    if first in ("\r", "\n"):
        return "enter"
    if first == "\x1b":
        return "esc"
    if first == "\x03":
        return "interrupt"
    if first in ("k", "K"):
        return "up"
    if first in ("j", "J"):
        return "down"
    if first in ("q", "Q"):
        return "exit"
    if first in "012345":
        return "digit:" + first
    return ""


def next_menu_selection(index: int, key: str, count: int) -> int:
    if key == "up":
        return (index - 1) % count
    if key == "down":
        return (index + 1) % count
    if key.startswith("digit:"):
        try:
            digit = int(key.split(":", 1)[1])
        except ValueError:
            return index
        if digit == 0:
            return count - 1
        if 1 <= digit <= count - 1:
            return digit - 1
    return index


def read_menu_key() -> str:
    if os.name == "nt":
        import msvcrt

        first = msvcrt.getwch()
        if first in ("\x00", "\xe0"):
            second = msvcrt.getwch()
            return decode_menu_key(first, second)
        return decode_menu_key(first)
    fd = sys.stdin.fileno()
    import select
    import termios
    import tty

    old = termios.tcgetattr(fd)
    try:
        tty.setraw(fd)
        first_b = os.read(fd, 1)
        if first_b == b"\x1b":
            if not select.select([fd], [], [], 0.05)[0]:
                return "esc"
            second_b = os.read(fd, 1)
            if second_b in (b"[", b"O"):
                third = os.read(fd, 1)
                return {b"A": "up", b"B": "down"}.get(third, "")
            return "esc"
        return decode_menu_key(first_b.decode("utf-8", errors="ignore"))
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)


def wait_for_continue() -> None:
    print("\nPress Enter to return to the menu...")
    sys.stdout.flush()
    while True:
        key = read_menu_key()
        if key in ("enter", "esc", "exit"):
            return
        if key == "interrupt":
            raise KeyboardInterrupt


def ask_yes_no(prompt: str) -> bool:
    try:
        answer = input(prompt).strip().lower()
    except (EOFError, KeyboardInterrupt):
        print()
        return False
    return answer in ("y", "yes")


def install_from_menu(meta: dict, root_override: str | None, allow_running: bool = False) -> int:
    try:
        return cmd_install(meta, root_override, allow_running)
    except ForeignLoaderError as exc:
        print(f"\n[WARNING] {exc}")
        if ask_yes_no(
            "Back up this loader and replace it anyway? Uninstall will restore it. (y/N): "
        ):
            return cmd_install(meta, root_override, allow_running, allow_unknown=True)
        print("Cancelled. No files were changed.")
        return 1


def interactive_menu_plain(meta: dict, root_override: str | None, allow_running: bool = False) -> int:
    current_override = root_override
    while True:
        print()
        print("=" * 66)
        print(f" {APP_TITLE} v{APP_VERSION}")
        print(" Automatically transfers Apocalypse Auto traits after Apply in Boss Presets")
        print(" Uses the Boss Preset Absorb Plan, or the current scheme plan if not configured")
        print("=" * 66)
        print_short_status(meta, current_override)
        print()
        print("  1. Install / update to this version")
        print("  2. Check / install online update from GitHub")
        print("  3. Uninstall (restore original loader)")
        print("  4. Change game folder")
        print("  5. Detailed status and verification")
        print("  0. Exit")
        try:
            choice = input("\nSelect menu: ").strip()
        except (EOFError, KeyboardInterrupt):
            print()
            return 0
        try:
            if choice == "1":
                install_from_menu(meta, current_override, allow_running)
            elif choice == "2":
                cmd_update(meta)
            elif choice == "3":
                if ask_yes_no("Uninstall and restore the original loader? (y/N): "):
                    cmd_uninstall(meta, current_override, allow_running)
                else:
                    print("Cancelled.")
            elif choice == "4":
                try:
                    raw = input("Enter game folder (example: ...\\gnjoy\\roworldsea): ").strip()
                except (EOFError, KeyboardInterrupt):
                    print()
                    continue
                cmd_set_game_root(meta, raw)
                current_override = None
            elif choice == "5":
                cmd_verify(meta, current_override)
            elif choice == "0":
                return 0
            else:
                print("Please choose 0-5.")
        except AppError as exc:
            print(f"\n[ERROR] {exc}")
        except Exception as exc:  # keep the menu alive for unexpected failures
            print(f"\n[UNEXPECTED ERROR] {exc}")


def interactive_menu_tui(meta: dict, root_override: str | None, allow_running: bool = False) -> int:
    current_override = root_override
    selected = 0
    count = len(MENU_ACTIONS)
    out = sys.stdout
    try:
        while True:
            entries = build_menu_status(meta, current_override)
            frame = render_menu(meta, current_override, selected, color=True, unicode=True, entries=entries)
            out.write("\x1b[?25l\x1b[H\x1b[2J" + frame + "\n")
            out.flush()
            key = read_menu_key()
            if key == "interrupt":
                raise KeyboardInterrupt
            if key in ("esc", "exit"):
                return 0
            if key in ("up", "down") or key.startswith("digit:"):
                selected = next_menu_selection(selected, key, count)
                continue
            if key != "enter":
                continue
            action = MENU_ACTIONS[selected][0]
            if action == "exit":
                return 0
            out.write("\x1b[?25h\x1b[H\x1b[2J")
            out.flush()
            try:
                if action == "install":
                    install_from_menu(meta, current_override, allow_running)
                elif action == "update":
                    cmd_update(meta)
                elif action == "uninstall":
                    if ask_yes_no("Uninstall and restore the original loader? (y/N): "):
                        cmd_uninstall(meta, current_override, allow_running)
                    else:
                        print("Cancelled.")
                elif action == "change_root":
                    try:
                        raw = input("Enter game folder (example: ...\\gnjoy\\roworldsea): ").strip()
                    except (EOFError, KeyboardInterrupt):
                        print()
                    else:
                        cmd_set_game_root(meta, raw)
                        current_override = None
                elif action == "verify":
                    cmd_verify(meta, current_override)
            except AppError as exc:
                print(f"\n[ERROR] {exc}")
            except Exception as exc:  # keep the menu alive for unexpected failures
                print(f"\n[UNEXPECTED ERROR] {exc}")
            wait_for_continue()
    finally:
        try:
            out.write("\x1b[?25h\x1b[0m")
            out.flush()
        except Exception:
            pass


def interactive_menu(meta: dict, root_override: str | None, allow_running: bool = False) -> int:
    if tui_available():
        return interactive_menu_tui(meta, root_override, allow_running)
    return interactive_menu_plain(meta, root_override, allow_running)


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="rotnw-semicolon",
        description="Standalone loader and installer for rotnw-semicolon.",
    )
    actions = parser.add_mutually_exclusive_group()
    actions.add_argument("--install", action="store_true", help="install or update the bridge")
    actions.add_argument("--uninstall", action="store_true", help="restore the original game loader")
    actions.add_argument("--verify", "--status", dest="verify", action="store_true", help="show status and verify files")
    actions.add_argument("--update", action="store_true", help="check GitHub for updates and install if available")
    actions.add_argument("--check-update", action="store_true", help="check GitHub for updates without installing")
    actions.add_argument("--set-game-root", metavar="PATH", help="save a custom game folder")
    parser.add_argument("--game-root", metavar="PATH", help="use this game folder for this command only")
    parser.add_argument("--yes", action="store_true", help="assume yes when installing an update")
    parser.add_argument(
        "--allow-unknown",
        action="store_true",
        help="replace an unknown loader after backing it up (uninstall restores it)",
    )
    parser.add_argument("--version", action="store_true", help="print version and exit")
    parser.add_argument("--allow-running-game", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--apply-update", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--updater-pid", type=int, help=argparse.SUPPRESS)
    parser.add_argument("--updater-target", help=argparse.SUPPRESS)
    parser.add_argument("--updater-sha256", help=argparse.SUPPRESS)
    parser.add_argument("--cleanup-update", action="append", default=[], help=argparse.SUPPRESS)
    return parser


def main(argv: list[str] | None = None) -> int:
    configure_console()
    parser = build_parser()
    args = parser.parse_args(argv)
    if args.apply_update:
        return cmd_apply_update(args.updater_pid, args.updater_target, args.updater_sha256)
    if args.cleanup_update:
        cleanup_stale_updates(args.cleanup_update)
    if args.version:
        print(f"{APP_TITLE} v{APP_VERSION}")
        return 0
    try:
        meta = load_meta()
        if args.install:
            return cmd_install(meta, args.game_root, args.allow_running_game, args.allow_unknown)
        if args.uninstall:
            return cmd_uninstall(meta, args.game_root, args.allow_running_game)
        if args.verify:
            return cmd_verify(meta, args.game_root)
        if args.update:
            return cmd_update(meta, assume_yes=args.yes)
        if args.check_update:
            return cmd_update(meta, check_only=True)
        if args.set_game_root is not None:
            return cmd_set_game_root(meta, args.set_game_root)
        return interactive_menu(meta, args.game_root, args.allow_running_game)
    except AppError as exc:
        print(f"\n[ERROR] {exc}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        print()
        return 130


if __name__ == "__main__":
    raise SystemExit(main())
