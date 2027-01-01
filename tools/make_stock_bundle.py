"""Create a stock-content base bundle from the old BetterRTNW-wrapped base.

The old base bundle contains the untouched original Main.lua bytecode inside
its wrapper constant. Restoring that bytecode into the TextAsset gives a clean,
stock-content bundle that the new standalone loader can be built on top of.
"""

from __future__ import annotations

import hashlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))

from odin_bundle import read_bundle, write_bundle  # noqa: E402
import build_patch  # noqa: E402


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()


def main() -> int:
    source = ROOT / "build" / "BRTNW_Main-d6-base.bundle"
    target = ROOT / "assets" / "stock-main-d6.bundle"
    bundle = read_bundle(source)
    sf, (_, main_asset) = build_patch.get_main_textasset(bundle.data)
    raw = bytes(main_asset.get_raw_data())
    name_len = int.from_bytes(raw[0:4], "little")
    pos = 4 + name_len
    script_len = int.from_bytes(raw[pos : pos + 4], "little")
    outer = raw[pos + 4 : pos + 4 + script_len]
    _, _, _, original_main = build_patch.find_embedded_main(outer)
    expected = "E390E4F9F3F9428876A983FF005D40208A0ABBAB7A26D18135C42B08CC28F6F8"
    if sha256(original_main) != expected:
        raise SystemExit(f"unexpected original Main hash: {sha256(original_main)}")
    serialized = build_patch.patch_serialized(bundle.data, original_main)
    target.parent.mkdir(exist_ok=True)
    write_bundle(bundle, serialized, target)
    written = target.read_bytes()
    print(f"wrote {target.relative_to(ROOT)} ({len(written)} bytes)")
    print(f"sha256 {sha256(written)}")
    print(f"original Main {len(original_main)} bytes {sha256(original_main)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
