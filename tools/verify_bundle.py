"""Verify the standalone loader bundle built from the stock game bundle."""

from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from odin_bundle import read_bundle  # noqa: E402
from UnityPy.streams import EndianBinaryReader  # noqa: E402
from UnityPy.files.SerializedFile import SerializedFile  # noqa: E402
import luac54dump  # noqa: E402
from build_loader import FEATURE_MARKERS, FEATURE_VERSION, ROOT  # noqa: E402

STOCK_PATH = ROOT / "assets" / "stock-main-d6.bundle"
OUT_PATH = ROOT / "dist" / "BRTNW_Main.bundle"
META_PATH = ROOT / "dist" / "patch.json"
BUILD_CHUNK = ROOT / "build" / "loader.luac"


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()


def scripts(data: bytes) -> tuple[SerializedFile, dict[str, bytes]]:
    sf = SerializedFile(EndianBinaryReader(data))
    out = {}
    for _, obj in sf.objects.items():
        if obj.type.name != "TextAsset":
            continue
        raw = bytes(obj.get_raw_data())
        name_len = int.from_bytes(raw[:4], "little")
        name = raw[4 : 4 + name_len].decode()
        pos = 4 + name_len
        script_len = int.from_bytes(raw[pos : pos + 4], "little")
        out[name] = raw[pos + 4 : pos + 4 + script_len]
    return sf, out


def main() -> int:
    meta = json.loads(META_PATH.read_text(encoding="utf-8"))
    assert meta["featureVersion"] == FEATURE_VERSION
    stock_meta = meta["stockGameBundleSha256"]
    stock_hash = stock_meta[0] if isinstance(stock_meta, list) else stock_meta
    assert sha(STOCK_PATH.read_bytes()) == str(stock_hash).upper()
    assert STOCK_PATH.stat().st_size == meta["stockGameBundleSize"]
    assert sha(OUT_PATH.read_bytes()) == meta["patchedBundleSha256"]
    assert OUT_PATH.stat().st_size == meta["patchedBundleSize"]

    b0 = read_bundle(STOCK_PATH)
    b1 = read_bundle(OUT_PATH)
    assert b0.prefix == b1.prefix, "bundle prefix changed"
    assert len(b0.nodes) == len(b1.nodes) == 1
    sf0, s0 = scripts(b0.data)
    sf1, s1 = scripts(b1.data)
    print("text assets", len(s0), "->", len(s1))
    assert set(s0) == set(s1), f"text asset set changed: {set(s0) ^ set(s1)}"
    diff = [name for name in s0 if s0[name] != s1[name]]
    print("changed text assets:", diff)
    assert diff == ["Main.lua"], f"unexpected changed text assets: {diff}"
    assert len(sf0.objects) == len(sf1.objects)

    stock_main = s0["Main.lua"]
    patched_main = s1["Main.lua"]
    assert sha(stock_main) == meta["originalMainSha256"]
    assert len(stock_main) == meta["originalMainSize"]
    assert sha(patched_main) == meta["loaderChunkSha256"]
    assert len(patched_main) == meta["loaderChunkSize"]
    if BUILD_CHUNK.is_file():
        assert BUILD_CHUNK.read_bytes() == patched_main
    luac54dump.parse(patched_main)
    assert stock_main in patched_main, "original Main bytecode is not embedded in the loader"
    assert b"__SEMICOLON_HOOK_LOADER__" in patched_main
    for feature_id, marker in FEATURE_MARKERS.items():
        assert marker in patched_main, f"missing feature marker: {feature_id}"
    assert b"BetterRTNW_loader" not in patched_main
    assert b"BRTNW_loader.log" not in patched_main

    source_hashes = meta.get("featureSourceSha256") or {}
    for relative, expected in source_hashes.items():
        path = ROOT / relative
        assert path.is_file(), f"source file missing: {relative}"
        assert sha(path.read_bytes()) == expected, f"source hash changed: {relative}"
    feature_files = sorted((ROOT / "src" / "features").glob("*.lua"))
    expected_files = [
        "src/apocalypse_auto.lua",
        "src/boss_presets.lua",
        "src/dismantle_filters.lua",
        *[p.relative_to(ROOT).as_posix() for p in feature_files],
    ]
    assert sorted(source_hashes) == sorted(expected_files), "feature source list changed"

    for copy_path, source_path in (
        (ROOT / "standalone" / "data" / "BRTNW_Main.bundle", OUT_PATH),
        (ROOT / "standalone" / "data" / "patch.json", META_PATH),
    ):
        assert copy_path.is_file(), f"missing standalone data copy: {copy_path}"
        assert copy_path.read_bytes() == source_path.read_bytes(), f"stale copy: {copy_path}"

    print("VERIFY BUNDLE PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
