#!/usr/bin/env python3
"""Standalone installer for the BetterRTNW Absorb After Boss Preset bridge.

This program embeds a ready-to-install BRTNW_Main.bundle and replaces the
BetterRTNW loader bundle in the game folder. It needs no Python installation
when built with PyInstaller, and it keeps a verified backup of the original
BetterRTNW loader so it can always restore it.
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
import subprocess
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path, PureWindowsPath

APP_VERSION = "0.4.6"
APP_TITLE = "rotnw-semicolon"
BUNDLE_FILENAME = "BRTNW_Main.bundle"
BASE_BACKUP_FILENAME = "base-BRTNW_Main.bundle"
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
        raise AppError(f"ไม่พบไฟล์ข้อมูล patch.json ภายในโปรแกรม: {path}")
    try:
        meta = json.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:
        raise AppError(f"อ่าน patch.json ไม่สำเร็จ: {exc}") from exc
    if not isinstance(meta, dict):
        raise AppError("patch.json มีรูปแบบไม่ถูกต้อง")
    required = ("targetRelativePath", "baseBundleSha256", "patchedBundleSha256")
    for key in required:
        if not meta.get(key):
            raise AppError(f"patch.json ขาดข้อมูล {key}")
    meta["baseBundleSha256"] = str(meta["baseBundleSha256"]).upper()
    meta["patchedBundleSha256"] = str(meta["patchedBundleSha256"]).upper()
    meta["legacyPatchedBundleSha256"] = [str(x).upper() for x in meta.get("legacyPatchedBundleSha256", [])]
    return meta


def embedded_bundle(meta: dict) -> bytes:
    path = data_dir() / BUNDLE_FILENAME
    if not path.is_file():
        raise AppError(f"ไม่พบไฟล์ {BUNDLE_FILENAME} ภายในโปรแกรม: {path}")
    data = path.read_bytes()
    digest = sha256_bytes(data).upper()
    expected = meta["patchedBundleSha256"]
    if digest != expected:
        raise AppError(
            "ไฟล์ BRTNW_Main.bundle ภายในโปรแกรมไม่ตรงกับ patch.json\n"
            f"คาดหวัง: {expected}\nพบ:      {digest}"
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
            f"เขียนไฟล์ไม่สำเร็จ: {path}\n{exc}\n"
            "ถ้าเกมเปิดอยู่ ให้ปิดเกมให้สนิทแล้วลองอีกครั้ง"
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
        raise AppError("กรุณาระบุโฟลเดอร์เกม")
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
        raise AppError(f"ไม่พบโฟลเดอร์เกม: {root}")
    candidates = target_candidates(root, meta)
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    searched = "\n".join(f"  - {candidate}" for candidate in candidates)
    raise AppError(
        "ไม่พบไฟล์ loader ของ BetterRTNW ในโฟลเดอร์เกมนี้\n"
        f"โฟลเดอร์ที่ตรวจ: {root}\nไฟล์ที่ค้นหา:\n{searched}\n"
        "ตรวจสอบว่าติดตั้ง BetterRTNW และเลือกโฟลเดอร์เกมถูกต้อง"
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


def classify_digest(digest: str, meta: dict) -> str:
    digest = digest.upper()
    if digest == meta["patchedBundleSha256"]:
        return "patched"
    if digest == meta["baseBundleSha256"]:
        return "base"
    if digest in meta["legacyPatchedBundleSha256"]:
        return "legacy"
    return "unknown"


def kind_label(kind: str, meta: dict) -> str:
    if kind == "base":
        return "BetterRTNW loader เดิม (ยังไม่ได้ติดตั้ง Absorb After Boss)"
    if kind == "patched":
        return f"ติดตั้ง Absorb After Boss รุ่นนี้แล้ว (v{meta.get('featureVersion', APP_VERSION)})"
    if kind == "legacy":
        return "ติดตั้งรุ่นเก่ากว่า (ควรอัปเกรดเป็นรุ่นนี้)"
    return "ไม่รู้จัก loader นี้ (อาจถูกแก้โดยโปรแกรมอื่น)"


def verify_backup_file(path: Path, meta: dict) -> bool:
    if not path.is_file():
        return False
    try:
        return sha256_file(path) == meta["baseBundleSha256"]
    except OSError:
        return False


def find_valid_base_backup(meta: dict) -> Path | None:
    for path in (base_backup_file(), legacy_base_backup_file()):
        if verify_backup_file(path, meta):
            return path
    return None


def ensure_base_backup(meta: dict, target: Path, target_digest: str) -> Path:
    expected = meta["baseBundleSha256"]
    destination = base_backup_file()
    existing = find_valid_base_backup(meta)
    if existing is not None:
        if existing.resolve() != destination.resolve():
            data = existing.read_bytes()
            if sha256_bytes(data) != expected:
                raise AppError("ไฟล์สำรอง loader เดิมเสียหาย ไม่สามารถคัดลอกได้")
            write_atomic(destination, data)
            if not verify_backup_file(destination, meta):
                raise AppError("ตรวจสอบไฟล์สำรอง loader เดิมหลังคัดลอกไม่ผ่าน")
            print(f"ใช้ไฟล์สำรองเดิมจาก: {existing}")
            print(f"คัดลอกไฟล์สำรองไปที่: {destination}")
        return destination
    if target_digest == expected:
        data = target.read_bytes()
        if sha256_bytes(data) != expected:
            raise AppError("อ่าน loader เดิมได้ข้อมูลไม่ตรงกับ SHA-256 ที่คาดไว้")
        write_atomic(destination, data)
        if not verify_backup_file(destination, meta):
            raise AppError("ตรวจสอบไฟล์สำรอง loader เดิมหลังสร้างไม่ผ่าน")
        return destination
    raise AppError(
        "ไม่พบไฟล์สำรอง BetterRTNW loader เดิมที่ถูกต้อง จึงไม่สามารถอัปเกรดหรือคืนค่าได้อย่างปลอดภัย\n"
        f"ตำแหน่งที่ค้นหา:\n  - {base_backup_file()}\n  - {legacy_base_backup_file()}\n"
        "اگرเคยติดตั้งรุ่นเก่าไว้ ให้ใช้ตัวถอนการติดตั้งของรุ่นเก่าเพื่อคืน loader เดิมก่อน "
        "แล้วจึงติดตั้งรุ่นนี้ใหม่"
    )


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
            "ตรวจพบโปรแกรมเกมกำลังทำงาน: " + ", ".join(processes) + "\n"
            "กรุณาบันทึกเกมและปิดเกมให้สนิทก่อนติดตั้ง/ถอนการติดตั้ง แล้วลองอีกครั้ง"
        )


# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------


def cmd_install(meta: dict, root_override: str | None, allow_running: bool = False) -> int:
    bundle = embedded_bundle(meta)
    root = game_root_for(meta, root_override)
    target = locate_target(root, meta)
    target_digest = sha256_file(target)
    kind = classify_digest(target_digest, meta)
    patched_hash = meta["patchedBundleSha256"]

    print(f"โฟลเดอร์เกม: {root}")
    print(f"ไฟล์ loader: {target}")
    print(f"SHA-256 ปัจจุบัน: {target_digest}")
    print(f"สถานะ: {kind_label(kind, meta)}")

    if kind == "patched":
        backup = find_valid_base_backup(meta)
        state = load_state()
        state["gameRoot"] = str(root)
        state.setdefault("lastInstall", {})
        save_state(state)
        print("\nติดตั้งรุ่นนี้อยู่แล้ว ไม่มีการเปลี่ยนไฟล์")
        if backup is None:
            print("[คำเตือน] ไม่พบไฟล์สำรอง loader เดิมสำหรับถอนการติดตั้ง")
        else:
            print(f"ไฟล์สำรอง loader เดิม: {backup}")
        return 0

    if kind == "unknown":
        raise AppError(
            "loader ที่ติดตั้งอยู่ไม่ตรงกับรุ่นที่โปรแกรมนี้รู้จัก จึงไม่เขียนทับ\n"
            f"SHA-256 ที่พบ: {target_digest}\n"
            f"SHA-256 ของ loader เดิมที่รู้จัก: {meta['baseBundleSha256']}"
        )

    ensure_game_closed(allow_running)
    backup = ensure_base_backup(meta, target, target_digest)
    previous_kind = kind
    write_atomic(target, bundle)
    new_digest = sha256_file(target)
    if new_digest != patched_hash:
        try:
            restore_data = backup.read_bytes()
            write_atomic(target, restore_data)
        except Exception:
            pass
        raise AppError(
            "ตรวจสอบ SHA-256 หลังติดตั้งไม่ผ่าน ระบบได้พยายามคืนไฟล์ loader เดิมแล้ว\n"
            f"คาดหวัง: {patched_hash}\nพบ:      {new_digest}"
        )

    state = load_state()
    state["gameRoot"] = str(root)
    state["lastInstall"] = {
        "at": utc_now(),
        "appVersion": APP_VERSION,
        "target": str(target),
        "previousKind": previous_kind,
        "baseSha256": meta["baseBundleSha256"],
        "installedSha256": patched_hash,
    }
    save_state(state)

    print("\nติดตั้งสำเร็จ: " + APP_TITLE + f" v{APP_VERSION}")
    if previous_kind == "legacy":
        print("อัปเกรดจากรุ่นเก่าเรียบร้อย โดยใช้ไฟล์สำรอง loader เดิมที่มีอยู่")
    print(f"ติดตั้งไปที่: {target}")
    print(f"SHA-256 ใหม่: {new_digest}")
    print(f"ไฟล์สำรอง loader เดิม: {backup}")
    print("\nขั้นตอนต่อไป:")
    print("  1. ถ้าเกมเปิดอยู่ ให้ปิดเกมให้สนิทแล้วเปิดใหม่")
    print("  2. กด Apply ใน Boss Presets ได้ตามปกติ ระบบจะโอน traits ของ Apocalypse Auto")
    print("     ให้อัตโนมัติแบบเงียบ ๆ โดยไม่ต้องเปิดหน้า Apocalypse Absorb")
    print("     ถ้าตั้ง Absorb Plan ไว้สำหรับ Boss Preset นั้น จะใช้แผนการโอนของ Boss Preset นั้น")
    print("     กับ Sky scheme ปัจจุบัน (ไม่สลับ scheme) ถ้าไม่ได้ตั้ง จะใช้แผนของ scheme ปัจจุบัน")
    print("     และไม่เปลี่ยนโหมดโจมตี 6/6a")
    print("  3. ตรวจสอบ log ได้ที่ BRTNW_loader.log โดยค้นหาคำว่า BOSS_PRESETS_ABSORB")
    return 0


def cmd_uninstall(meta: dict, root_override: str | None, allow_running: bool = False) -> int:
    root = game_root_for(meta, root_override)
    target = locate_target(root, meta)
    target_digest = sha256_file(target)
    kind = classify_digest(target_digest, meta)

    print(f"โฟลเดอร์เกม: {root}")
    print(f"ไฟล์ loader: {target}")
    print(f"สถานะ: {kind_label(kind, meta)}")

    if kind == "base":
        print("\nloader เป็นของ BetterRTNW เดิมอยู่แล้ว ไม่ต้องคืนค่า")
        return 0
    if kind == "unknown":
        raise AppError(
            "loader ที่ติดตั้งอยู่ไม่ตรงกับรุ่นที่โปรแกรมนี้รู้จัก จึงไม่คืนทับ\n"
            f"SHA-256 ที่พบ: {target_digest}"
        )

    backup = find_valid_base_backup(meta)
    if backup is None:
        raise AppError(
            "ไม่พบไฟล์สำรอง BetterRTNW loader เดิมที่ถูกต้อง จึงไม่สามารถคืนค่าได้อย่างปลอดภัย\n"
            f"ตำแหน่งที่ค้นหา:\n  - {base_backup_file()}\n  - {legacy_base_backup_file()}"
        )

    backup_data = backup.read_bytes()
    if sha256_bytes(backup_data) != meta["baseBundleSha256"]:
        raise AppError("ไฟล์สำรอง loader เดิมเสียหาย จึงไม่คืนค่า")

    ensure_game_closed(allow_running)
    write_atomic(target, backup_data)
    restored_digest = sha256_file(target)
    if restored_digest != meta["baseBundleSha256"]:
        raise AppError(
            "ตรวจสอบ SHA-256 หลังคืนค่าไม่ผ่าน\n"
            f"คาดหวัง: {meta['baseBundleSha256']}\nพบ:      {restored_digest}"
        )

    state = load_state()
    state["gameRoot"] = str(root)
    state.pop("lastInstall", None)
    save_state(state)

    print("\nคืนค่า BetterRTNW loader เดิมเรียบร้อยแล้ว")
    print(f"ไฟล์ loader: {target}")
    print(f"SHA-256: {restored_digest}")
    print("ปิดเกมแล้วเปิดใหม่เพื่อให้เกมโหลด loader เดิม")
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
                raise AppError(f"ดาวน์โหลด{label}ไม่สำเร็จ (HTTP {status})")
            chunks: list[bytes] = []
            total = 0
            while True:
                chunk = response.read(65536)
                if not chunk:
                    break
                total += len(chunk)
                if total > max_bytes:
                    raise AppError(f"ไฟล์{label}มีขนาดใหญ่เกินกำหนด")
                chunks.append(chunk)
            return b"".join(chunks)
    except AppError:
        raise
    except urllib.error.HTTPError as exc:
        if exc.code == 404:
            raise AppError(
                f"ไม่พบข้อมูลอัปเดตที่ {UPDATE_REPO_URL}\n"
                "ตรวจสอบว่า repository เป็นสาธารณะและมี Release ล่าสุดแล้ว"
            ) from exc
        raise AppError(f"ตรวจสอบอัปเดตไม่สำเร็จ (HTTP {exc.code}): {exc}") from exc
    except urllib.error.URLError as exc:
        raise AppError(f"เชื่อมต่อ GitHub ไม่สำเร็จ: {exc.reason}") from exc
    except (TimeoutError, OSError) as exc:
        raise AppError(f"เชื่อมต่อ GitHub ไม่สำเร็จ: {exc}") from exc


def parse_version(text: str) -> tuple[int, ...]:
    value = str(text or "").strip()
    if value[:1] in ("v", "V"):
        value = value[1:]
    match = re.match(r"^(\d+(?:\.\d+)*)", value)
    if not match:
        raise AppError(f"รูปแบบเวอร์ชันไม่ถูกต้อง: {text!r}")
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
        raise AppError("ข้อมูล Release จาก GitHub มีรูปแบบไม่ถูกต้อง")
    assets = release_asset_map(payload)
    tag = str(payload.get("tag_name") or payload.get("name") or "").strip()
    version = tag
    exe_name = PROGRAM_FILENAME
    checksum = ""
    notes = str(payload.get("body") or "").strip()

    manifest_asset = assets.get("version.json")
    if manifest_asset is not None:
        raw_manifest = http_get_bytes(manifest_asset["browser_download_url"], 256 * 1024, " version.json")
        try:
            manifest = json.loads(raw_manifest.decode("utf-8-sig"))
        except Exception as exc:
            raise AppError(f"อ่าน version.json ของ Release ไม่สำเร็จ: {exc}") from exc
        if not isinstance(manifest, dict):
            raise AppError("version.json ของ Release มีรูปแบบไม่ถูกต้อง")
        if manifest.get("version"):
            version = str(manifest["version"]).strip()
        if manifest.get("exe"):
            exe_name = str(manifest["exe"]).strip()
        if not notes and manifest.get("notes"):
            notes = str(manifest["notes"]).strip()
        checksum = normalize_sha256(manifest.get("exe_sha256")) or normalize_sha256(manifest.get("sha256"))

    if not tag and not version:
        raise AppError("Release ไม่มีข้อมูลเวอร์ชัน")
    if version[:1] in ("v", "V"):
        version = version[1:]
    if Path(exe_name).name != exe_name or not exe_name.lower().endswith(".exe"):
        raise AppError(f"ชื่อไฟล์โปรแกรมใน Release ไม่ถูกต้อง: {exe_name!r}")
    parse_version(version)

    exe_asset = assets.get(exe_name.lower())
    if exe_asset is None:
        # In the common case the asset uses the default program name.
        alternative = assets.get(PROGRAM_FILENAME.lower()) if exe_name != PROGRAM_FILENAME else None
        if alternative is not None:
            exe_name = PROGRAM_FILENAME
            exe_asset = alternative
    if exe_asset is None:
        raise AppError(f"Release นี้ไม่มีไฟล์ {exe_name} ให้ดาวน์โหลด")

    api_checksum = normalize_sha256(exe_asset.get("digest"))
    if not checksum and api_checksum:
        checksum = api_checksum
    if not checksum:
        sums_asset = assets.get("sha256sums.txt")
        if sums_asset is not None:
            sums_data = http_get_bytes(sums_asset["browser_download_url"], 512 * 1024, " SHA256SUMS.txt")
            checksum = parse_sha256sums(sums_data, exe_name)
    if not checksum:
        raise AppError("Release ไม่มี checksum SHA-256 ของไฟล์โปรแกรม จึงไม่สามารถอัปเดตอย่างปลอดภัยได้")
    if api_checksum and api_checksum != checksum:
        raise AppError("checksum ของ GitHub ไม่ตรงกับ checksum ใน manifest ของ Release")

    download_url = str(exe_asset.get("browser_download_url") or "").strip()
    if not download_url:
        raise AppError("Release ไม่มีลิงก์ดาวน์โหลดไฟล์โปรแกรม")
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
    print(f"กำลังตรวจสอบอัปเดตจาก {UPDATE_REPO_URL} ...")
    try:
        data = http_get_bytes(update_api_url(), 2 * 1024 * 1024, "ข้อมูล Release")
    except AppError:
        raise
    try:
        payload = json.loads(data.decode("utf-8-sig"))
    except Exception as exc:
        raise AppError(f"อ่านข้อมูล Release จาก GitHub ไม่สำเร็จ: {exc}") from exc
    return release_info_from_payload(payload)


def download_release_exe(release: dict, destination: Path) -> str:
    url = release["url"]
    expected_sha = normalize_sha256(release.get("sha256"))
    if not expected_sha:
        raise AppError("ไม่มี SHA-256 สำหรับตรวจสอบไฟล์อัปเดต")
    expected_size = int(release.get("size") or 0)
    print(f"กำลังดาวน์โหลด {release.get('exe_name') or PROGRAM_FILENAME} ...")
    digest = hashlib.sha256()
    written = 0
    total = expected_size
    last_percent = -1
    try:
        request = urllib.request.Request(url, headers=request_headers())
        with urllib.request.urlopen(request, timeout=60) as response:
            status = getattr(response, "status", 200)
            if status != 200:
                raise AppError(f"ดาวน์โหลดไฟล์อัปเดตไม่สำเร็จ (HTTP {status})")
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
                        raise AppError("ไฟล์อัปเดตมีขนาดใหญ่เกินกำหนด")
                    handle.write(chunk)
                    digest.update(chunk)
                    if total > 0:
                        percent = min(100, int(written * 100 / total))
                        if percent == 100 or percent >= last_percent + 20:
                            print(f"  ดาวน์โหลดแล้ว {percent}%")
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
        raise AppError(f"ดาวน์โหลดไฟล์อัปเดตไม่สำเร็จ (HTTP {exc.code})") from exc
    except urllib.error.URLError as exc:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise AppError(f"เชื่อมต่อเซิร์ฟเวอร์อัปเดตไม่สำเร็จ: {exc.reason}") from exc
    except OSError as exc:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise AppError(f"บันทึกไฟล์อัปเดตไม่สำเร็จ: {exc}") from exc

    if expected_size > 0 and written != expected_size:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise AppError(f"ขนาดไฟล์อัปเดตไม่ตรงตามที่ระบุ: คาดหวัง {expected_size} ได้รับ {written}")
    actual_sha = digest.hexdigest().upper()
    if actual_sha != expected_sha:
        try:
            destination.unlink(missing_ok=True)
        except OSError:
            pass
        raise AppError(
            "SHA-256 ของไฟล์อัปเดตไม่ตรงกับ manifest จึงยกเลิกการอัปเดต\n"
            f"คาดหวัง: {expected_sha}\nพบ:      {actual_sha}"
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
        raise AppError(f"เริ่มโปรแกรมอัปเดตไม่สำเร็จ: {exc}") from exc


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
        raise AppError(f"ไม่พบไฟล์อัปเดต: {source}")
    if not target.name.lower().endswith(".exe"):
        raise AppError(f"ไฟล์เป้าหมายไม่ใช่ .exe: {target}")
    expected = normalize_sha256(expected_sha)
    if not expected:
        raise AppError("SHA-256 ของไฟล์อัปเดตไม่ถูกต้อง")
    try:
        data = source.read_bytes()
    except OSError as exc:
        raise AppError(f"อ่านไฟล์อัปเดตไม่สำเร็จ: {exc}") from exc
    if len(data) > UPDATE_MAX_EXE_BYTES:
        raise AppError("ไฟล์อัปเดตมีขนาดใหญ่เกินกำหนด")
    actual = sha256_bytes(data)
    if actual != expected:
        raise AppError(
            "SHA-256 ของไฟล์อัปเดตไม่ตรงก่อนติดตั้ง\n"
            f"คาดหวัง: {expected}\nพบ:      {actual}"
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
            raise AppError(f"เขียนทับโปรแกรมไม่สำเร็จ: {last_error}")
    finally:
        try:
            temp.unlink(missing_ok=True)
        except OSError:
            pass
    if sha256_file(target) != expected:
        raise AppError("ตรวจสอบ SHA-256 ของโปรแกรมหลังอัปเดตไม่ผ่าน")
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
            raise AppError("ข้อมูลสำหรับอัปเดตไม่ครบถ้วน")
        expected = normalize_sha256(expected_sha)
        if not expected:
            raise AppError("SHA-256 ของไฟล์อัปเดตไม่ถูกต้อง")
        target_path = Path(target).resolve()
        source_path = Path(sys.executable).resolve()
        cleanup_path = source_path
        update_log(f"apply-update start source={source_path} target={target_path} pid={pid}")
        if not wait_for_process_exit(int(pid or 0), 60):
            raise AppError("รอโปรแกรมเดิมปิดไม่สำเร็จ")
        time.sleep(0.2)
        replace_program_from_file(source_path, target_path, expected)
        update_log(f"apply-update replaced target={target_path} sha256={expected}")
        if os.environ.get("ROTNW_UPDATE_NO_RELAUNCH") == "1":
            return 0
        launch_relaunched_program(target_path, cleanup_path)
        update_log(f"apply-update relaunched target={target_path}")
        return 0
    except Exception as exc:
        message = f"อัปเดตอัตโนมัติไม่สำเร็จ: {exc}"
        update_log(message)
        if os.environ.get("ROTNW_UPDATE_NO_RELAUNCH") != "1":
            notify_update_error(message)
        return 1


def cmd_update(meta: dict, assume_yes: bool = False, check_only: bool = False) -> int:
    print(APP_TITLE + f" v{APP_VERSION}")
    print(f"ช่องทางอัปเดตออนไลน์: {UPDATE_REPO_URL}")
    release = fetch_latest_release()
    remote_version = release["version"]
    print(f"เวอร์ชันในโปรแกรม: v{APP_VERSION}")
    print(f"เวอร์ชันล่าสุดบน GitHub: v{remote_version}")
    local_tuple = parse_version(APP_VERSION)
    remote_tuple = parse_version(remote_version)
    if remote_tuple == local_tuple:
        print("โปรแกรมเป็นเวอร์ชันล่าสุดแล้ว")
        return 0
    if not version_is_newer(remote_version, APP_VERSION):
        print("เวอร์ชันในเครื่องใหม่กว่า Release ล่าสุดบน GitHub")
        return 0

    notes = str(release.get("notes") or "").strip()
    if notes:
        print("\nรายละเอียดรุ่นใหม่:")
        for line in notes.splitlines()[:30]:
            print("  " + line)
    size = int(release.get("size") or 0)
    if size > 0:
        print(f"ขนาดไฟล์อัปเดต: {size / (1024 * 1024):.2f} MB")
    if check_only:
        print(f"\nมีอัปเดตใหม่ v{remote_version} (ใช้ --update เพื่อติดตั้ง)")
        return 0
    if not assume_yes:
        if not ask_yes_no(f"\nต้องการอัปเดตโปรแกรมเป็น v{remote_version} หรือไม่? (y/N): "):
            print("ยกเลิกการอัปเดตแล้ว")
            return 0

    if not getattr(sys, "frozen", False) and os.environ.get("ROTNW_UPDATE_TARGET_EXE") is None:
        raise AppError("การอัปเดตอัตโนมัติรองรับเฉพาะไฟล์ .exe ที่ build แล้ว")
    target = current_program_path()
    staging = stage_update(release, target)
    print(f"ดาวน์โหลดและตรวจสอบ SHA-256 ผ่านแล้ว: {release['sha256']}")
    try:
        launch_updater(staging, target, release["sha256"])
    except Exception:
        try:
            staging.unlink(missing_ok=True)
        except OSError:
            pass
        raise
    update_log(f"spawned updater version={remote_version} target={target} staging={staging}")
    print(f"กำลังอัปเดตเป็น v{remote_version} ... โปรแกรมเดิมจะปิดและเปิดเวอร์ชันใหม่ให้อัตโนมัติ")
    print("หลังเปิดโปรแกรมใหม่ ให้เลือกเมนู 1 เพื่ออัปเดต loader ของเกมให้ตรงกับรุ่นนี้ (ถ้ามีรุ่นใหม่)")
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
    print(f"บันทึกโฟลเดอร์เกมแล้ว: {root}")
    print(f"ไฟล์ loader: {target}")
    print(f"สถานะ: {kind_label(kind, meta)}")
    return 0


def collect_status(meta: dict, root_override: str | None) -> tuple[list[str], bool]:
    lines: list[str] = []
    ok = True
    lines.append(f"{APP_TITLE} v{APP_VERSION}")
    lines.append(f"ข้อมูล patch: v{meta.get('featureVersion', '?')}")

    try:
        bundle_digest = sha256_bytes(embedded_bundle(meta)).upper()
        lines.append(f"bundle ภายในโปรแกรม: ถูกต้อง ({bundle_digest})")
    except AppError as exc:
        ok = False
        lines.append(f"bundle ภายในโปรแกรม: ผิดพลาด ({exc})")

    try:
        root = game_root_for(meta, root_override)
        target = locate_target(root, meta)
        digest = sha256_file(target)
        kind = classify_digest(digest, meta)
        lines.append(f"โฟลเดอร์เกม: {root}")
        lines.append(f"ไฟล์ loader: {target}")
        lines.append(f"SHA-256: {digest}")
        lines.append(f"สถานะ: {kind_label(kind, meta)}")
        if kind == "unknown":
            ok = False
        backup = find_valid_base_backup(meta)
        if backup is not None:
            lines.append(f"ไฟล์สำรอง loader เดิม: ถูกต้อง ({backup})")
        else:
            lines.append("ไฟล์สำรอง loader เดิม: ไม่พบ")
            if kind in ("patched", "legacy"):
                ok = False
    except AppError as exc:
        ok = False
        lines.append(f"ตรวจสอบเกม: {exc}")

    processes = running_game_processes()
    if processes:
        lines.append("เกมกำลังทำงาน: " + ", ".join(processes) + " (ปิดเกมก่อนติดตั้ง/ถอน)")
    else:
        lines.append("เกมกำลังทำงาน: ไม่พบ")
    return lines, ok


def cmd_verify(meta: dict, root_override: str | None) -> int:
    lines, ok = collect_status(meta, root_override)
    print("\n".join(lines))
    print("\nผลตรวจสอบ: " + ("ผ่าน" if ok else "ไม่ผ่าน"))
    return 0 if ok else 1


def print_short_status(meta: dict, root_override: str | None) -> None:
    try:
        root = game_root_for(meta, root_override)
        target = locate_target(root, meta)
        digest = sha256_file(target)
        kind = classify_digest(digest, meta)
        backup = find_valid_base_backup(meta)
        print(f"  โฟลเดอร์เกม: {root}")
        print(f"  สถานะ loader: {kind_label(kind, meta)}")
        if backup is not None:
            print("  ไฟล์สำรอง loader เดิม: พร้อมใช้งาน")
        elif kind in ("patched", "legacy"):
            print("  ไฟล์สำรอง loader เดิม: ไม่พบ (ไม่สามารถถอนได้)")
        else:
            print("  ไฟล์สำรอง loader เดิม: ยังไม่มี (จะสร้างตอนติดตั้ง)")
        processes = running_game_processes()
        if processes:
            print("  เกมกำลังทำงาน: " + ", ".join(processes) + " (ควรปิดก่อนติดตั้ง)")
    except AppError as exc:
        first_line = str(exc).splitlines()[0]
        print(f"  ยังไม่พร้อม: {first_line}")


# ---------------------------------------------------------------------------
# Interactive menu
# ---------------------------------------------------------------------------


def ask_yes_no(prompt: str) -> bool:
    try:
        answer = input(prompt).strip().lower()
    except (EOFError, KeyboardInterrupt):
        print()
        return False
    return answer in ("y", "yes", "ใช่", "ยืนยัน")


def interactive_menu(meta: dict, root_override: str | None, allow_running: bool = False) -> int:
    current_override = root_override
    while True:
        print()
        print("=" * 66)
        print(f" {APP_TITLE} v{APP_VERSION}")
        print(" โอน traits ของ Apocalypse Auto อัตโนมัติหลังกด Apply ใน Boss Presets")
        print(" ใช้ Absorb Plan ที่ตั้งไว้ต่อ Boss Preset หรือแผนของ scheme ปัจจุบันถ้าไม่ได้ตั้ง")
        print("=" * 66)
        print_short_status(meta, current_override)
        print()
        print("  1. ติดตั้ง / อัปเดตเป็นรุ่นนี้")
        print("  2. ตรวจสอบ / อัปเดตออนไลน์จาก GitHub")
        print("  3. ถอนการติดตั้ง (คืน loader เดิม)")
        print("  4. เปลี่ยนโฟลเดอร์เกม")
        print("  5. ตรวจสอบสถานะแบบละเอียด")
        print("  0. ออก")
        try:
            choice = input("\nเลือกเมนู: ").strip()
        except (EOFError, KeyboardInterrupt):
            print()
            return 0
        try:
            if choice == "1":
                cmd_install(meta, current_override, allow_running)
            elif choice == "2":
                cmd_update(meta)
            elif choice == "3":
                if ask_yes_no("ยืนยันถอนการติดตั้งและคืน loader เดิม? (y/N): "):
                    cmd_uninstall(meta, current_override, allow_running)
                else:
                    print("ยกเลิกแล้ว")
            elif choice == "4":
                try:
                    raw = input("ใส่โฟลเดอร์เกม (เช่น ...\\gnjoy\\roworldsea): ").strip()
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
                print("กรุณาเลือก 0-5")
        except AppError as exc:
            print(f"\n[ผิดพลาด] {exc}")
        except Exception as exc:  # keep the menu alive for unexpected failures
            print(f"\n[ผิดพลาดไม่คาดคิด] {exc}")


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="rotnw-semicolon",
        description="Standalone installer for the BetterRTNW Absorb After Boss Preset bridge.",
    )
    actions = parser.add_mutually_exclusive_group()
    actions.add_argument("--install", action="store_true", help="install or update the bridge")
    actions.add_argument("--uninstall", action="store_true", help="restore the original BetterRTNW loader")
    actions.add_argument("--verify", "--status", dest="verify", action="store_true", help="show status and verify files")
    actions.add_argument("--update", action="store_true", help="check GitHub for updates and install if available")
    actions.add_argument("--check-update", action="store_true", help="check GitHub for updates without installing")
    actions.add_argument("--set-game-root", metavar="PATH", help="save a custom game folder")
    parser.add_argument("--game-root", metavar="PATH", help="use this game folder for this command only")
    parser.add_argument("--yes", action="store_true", help="assume yes when installing an update")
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
            return cmd_install(meta, args.game_root, args.allow_running_game)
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
        print(f"\n[ผิดพลาด] {exc}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        print()
        return 130


if __name__ == "__main__":
    raise SystemExit(main())
