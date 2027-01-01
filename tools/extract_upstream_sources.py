"""Extract full BetterRTNW v0.1.42 Lua sources from local patch-pack diffs.

The BetterRTNW update pack stores each feature and the loader as an
"add whole file" diff (`@@ -0,0 +1,N @@`). This helper was used once to copy
those sources into this repository so the build no longer needs BetterRTNW.
"""

from __future__ import annotations

import argparse
import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

DEFAULT_PATCH_DIR = (
    Path(os.environ.get("LOCALAPPDATA", ""))
    / "BetterRTNW"
    / "cache"
    / "releases"
    / "sea"
    / "v0.1.42"
    / "patches"
)

OUR_FEATURES = {"boss-presets", "apocalypse-auto", "dismantle-filters"}
LOADER_FILE = "loader_base.lua"


def extract_added_file(text: str) -> str:
    lines = text.splitlines()
    body = []
    in_body = False
    for line in lines:
        if line.startswith("@@"):
            in_body = True
            continue
        if not in_body:
            continue
        if line.startswith("+"):
            body.append(line[1:])
        elif line.startswith("\\"):
            continue
        else:
            raise ValueError(f"unexpected diff line: {line[:80]!r}")
    return "\n".join(body) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--patches", type=Path, default=DEFAULT_PATCH_DIR)
    args = parser.parse_args()
    patches = args.patches
    if not patches.is_dir():
        raise SystemExit(f"patch directory not found: {patches}")

    features_dir = ROOT / "src" / "features"
    features_dir.mkdir(parents=True, exist_ok=True)

    pattern = re.compile(r"^patch-sea-v6-20260827-(?P<name>.+)-lua-01\.diff\.txt$")
    written = []
    for path in sorted(patches.iterdir()):
        matched = pattern.match(path.name)
        if not matched:
            continue
        name = matched.group("name")
        source = extract_added_file(path.read_text(encoding="utf-8"))
        if "betterrtnw-loader" in name:
            out = ROOT / "src" / LOADER_FILE
        elif name in OUR_FEATURES:
            # Keep our enhanced version; save upstream copy for diffing.
            out = ROOT / "build" / "upstream" / (name + ".lua")
            out.parent.mkdir(parents=True, exist_ok=True)
        else:
            out = features_dir / (name + ".lua")
        out.write_text(source, encoding="utf-8", newline="\n")
        written.append(out.relative_to(ROOT))

    for item in written:
        print(item)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
