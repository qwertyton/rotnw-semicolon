"""Build the Boss Presets Absorb-plan patch and Apocalypse Auto bridge.

Inputs:
  * the currently installed Main.lua bundle (BetterRTNW loader bundle)
  * src/boss_presets.lua (Boss Presets feature with the Absorb planner)
  * src/bridge.lua

Outputs:
  * dist/BRTNW_Main.bundle   - ready to install over the game's loader bundle
  * dist/patch.json          - target path and hashes for the installer
  * build/wrapper.luac       - the generated bridge chunk (for inspection)

The Boss Presets feature prototype is replaced inside the outer BetterRTNW
loader chunk. The bridge is inserted in place of the embedded original Main.lua
bytecode, so the existing BetterRTNW loader, catalog and all other features
stay intact.
"""

from __future__ import annotations

import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path

from UnityPy.files.SerializedFile import SerializedFile
from UnityPy.streams import EndianBinaryReader

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))

import luac54dump  # noqa: E402
from odin_bundle import _dump_size, _read_size, read_bundle, write_bundle  # noqa: E402

DEFAULT_BUNDLE = Path(
    r"C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World"
    r"\v6\roworld\game_Data\PersistentData\Remote\d6"
    r"\e1889e3acd4a418f30206474ca439a19_9efc025d858f570ac6210b747e4811d6.bundle"
)
TARGET_IN_GAME = Path(
    r"Ragnarok The New World\v6\roworld\game_Data\PersistentData\Remote\d6"
    r"\e1889e3acd4a418f30206474ca439a19_9efc025d858f570ac6210b747e4811d6.bundle"
)
TARGET_GAME_ROOT = Path(r"C:\Users\thana\AppData\Roaming\gnjoy\roworldsea")
FEATURE_VERSION = "0.10.1"
BOSS_PRESETS_SOURCE = ROOT / "src" / "boss_presets.lua"
BOSS_PRESETS_MARKER = b"BRTNW_BossPresets_"
APOCALYPSE_AUTO_SOURCE = ROOT / "src" / "apocalypse_auto.lua"
APOCALYPSE_AUTO_MARKER = b"BRTNW_ApocalypseAuto_"
DISMANTLE_FILTERS_SOURCE = ROOT / "src" / "dismantle_filters.lua"
DISMANTLE_FILTERS_MARKER = b"BRTNW_DismantleFilters_"

# BetterRTNW v0.1.7 loader wrapped around the 2026-12-31 game patch bundle.
KNOWN_BASE_BUNDLE_SHA256 = "C025E42FBA86166665D314693ABDD3095A9489DE31B1F68D6E450C3F0413339C"
# Earlier BetterRTNW loader / stock game bundles that may still be installed or backed up.
LEGACY_BASE_BUNDLE_SHA256 = [
    "BB6573D49D1577DD9C09F7FD3FAFDD73FE67EB7CD1C406B60785B8443EE6237F",
    "BDB28B7CFC95CC3029759C346000F9A8E36A8D6EE1283AB973594FB8B46B81A5",
    "C6D06F8ECDEAE2B3827F7DDE665C82E7D4B902B40109EEE32A2FF563604FA2F9",
]
# Earlier patched bundles produced by this project that may still be installed.
LEGACY_PATCHED_BUNDLE_SHA256 = [
    "5296D8F3BD15CF67F4D0C6FF08A6AB999386EA211B44A5AE690B863BE034A034",
    "5B579D287AC7E62D5565A1532C16D8BFA63237611D877DE6C6E07E7909651EFE",
    "254718942528803B50FDEC416C513A0F6542AFFA8F0CE46C0C83DC1DC4EF3183",
    "F38568DB38EA09904895FD4B4DD860D7DFEE32E1D905C74E6CD5140A78A5AF4F",
    "1957D3E629C071372C7B60EBF84A3F62DD24263AFFD512D26406CF55F4F77453",
    "553E5C3CD6A325174419992DA2591090128E71E62D8C5419C9C881BF99D9CA35",
    "8488FBB6374BBED09282D1ED1C51B6141E5EF09C0B7FF07E28D58C5C10531088",
    "72923D52862900665472B0D1FD90E0FA7E4AA3713ADB5D863545160A4C3B6A87",
    "8C5E7070A9F80D336C30CD63BB21896B3CB82375E5284D39AAF28F75D7D13CF9",
    "0D3418953CE332CD598C9293094AA5EDCF78E4811879D8A7BE609B0E9D2F79E6",
    "5F7961583A47958F561C6B072FA86F5BF6767C32611A2829C4BBB2C88390BC94",
    "88C0FF618D6F0E26A7835DC16600264746CEBF47FAEFA8618D0BC780D3DD7FC4",
    "D03EBD0433A6950C7ABBBF0185407CB573AE85BDD54CD19DB65B62E852F7DDCD",
    "F423D50654F0F26B994B1947BBF365FE00F71723EEBD2156792665F0D335729A",
    "45CE38A2FCED1D7BC1A3476C835F9B1C9720EC92B0E8713A320B9DC31320D611",
    "B64E97A150E2EFEB0AEAC05D1CFCB65C42447C7F1923C5D137C8364E3BC70757",
    "C11A35274038B11C10062BED7AA3DF45434A0D140B64DC6D153CC4A532551846",
    "A27C271413888BDA1E2311FC0008EFC722B239C8E112BF327D1F67612D1E0C21",
    "5F159088755A0D2E345F660928776DBF6EB99D08974E7DF7BAF202A44D01D5BB",
    "264017B0E73168A3C25AC2C188C657800F68FB153605A705340A1CD7E2FFBCC8",
    "99293BD94CD6E06F611CED3826C28E21304FA973827BF4EBAFB4523B801A0B3F",
    "1F086BAC60EC4A4BBA2CB4EC367DFDA93EA2A388144D9E885AE917192DA18846",
    "83D63574090881945850E4EA33FAF4448D70F0BAB11DA48BCEF2BE4E9C25A07A",
    "9C658D9CC0F3AA0E5834D2FE62496087E6B5994F4AA409B77F753DFEABCCA700",
    "D08F0F812F30D2DDA83F9A17983E4801FA8C985E1E83CED786D2C61762C04B26",
    "7FB412E97B1DA41FD33D72F338E2DB6F1885B0D6846B0DBFEAE7DC83423B35E5",
    "D6453B00556E6094305AFEDED8691C7FC41D8BDCF86500568933DEF4A34A4BC3",
    "5296D8F3BD15CF67F4D0C6FF08A6AB999386EA211B44A5AE690B863BE034A034",
    "5B579D287AC7E62D5565A1532C16D8BFA63237611D877DE6C6E07E7909651EFE",
    "F7C8DC16D23363B54698D81D608716C9E971F2BA8DC7A9AFC5006D9E3EC31823",
    "C96D8B056749FBB54D7421AADB2CEBDDF661683A324C3468AA7871662BF1EE51",
    "6F3BAB22707202C0AFFDE034E51FCD5B20EB8E7587373FCFA65377E5D9B1BA56",
    "ABCB337F61A1A9D62414FA94C573095001E121F57E4C48F54CD6425606669D58",
    "320BC2481C73E533C21EEFC47C27D12CC529F88779C2F85B036C95422192A65E",
    "4DD65086D877B668C50C15B93A09EEB085F8DCD2F10A4EA4638372ACBF9DDE3F",
    "0371E87615863075487C22365B27B4479A6160840056CFCA3A127C14FA0DE4C1",
    "330898925532A76DEC4848952707CCC611C3AA2ACAB8554085A7DFF51F22909A",
    "680CBF5C949A2117725A6F5003C0D9672A1B98440676E0F9DE6063FDD09E49D4",
    "023637BE92AF317658B3A2D181F4A08D80B9AA666DAD10E55FD00BB162F94E11",
    "28615CF8738BE9E05B9F938A63F413DEA7ADD058ED699DDB47403FB721F2CC0B",
    "34D2818F4F8B99F2A27A9F97413C94A2717EC32BA18B87E00D464B657EA273AF",
    "266B05928C328663BF4D67BAED10A72BAE1139296913E50360FCC8656695EB65",
    "CBD1025AB657630DBD51EEC488CA91A949E0F54423D920594820ADEF78848B29",
    "40839FFCF16CB1634C9003AC9CEE46A90D615D240E0954C3DE736032D7BE0A7B",
    "E4CCA4D10F18E69DF7EE18863F16570E540379A7C13FA85B1B404A00C6C72D39",
    "EA55A12D340725768EAB9F4A7B18428ECEFE2B0DA0A30D5A46B1EC885F579C89",
    "7A5A2B235A69DA857CE8004F2B6772EE73E2E6B52C81053CA1D86CCA323EDF1F",
    "B2C869E07551FE771A99EF21C3AF889A5D34CB63C71B4CC283D724572CDA78E6",
]
BASE_BACKUP_CANDIDATES = [
    ROOT / "build" / "BRTNW_Main-d6-base.bundle",
    Path(os.environ.get("LOCALAPPDATA", r"C:\Users\thana\AppData\Local"))
    / "BRTNW-Absorb-After-Boss"
    / "base-BRTNW_Main.bundle",
    Path(os.environ.get("LOCALAPPDATA", r"C:\Users\thana\AppData\Local"))
    / "BRTNW-Absorb-After-Boss"
    / f"foreign-BRTNW_Main-{KNOWN_BASE_BUNDLE_SHA256}.bundle",
    Path(os.environ.get("LOCALAPPDATA", r"C:\Users\thana\AppData\Local"))
    / "BetterRTNW"
    / "absorb-after-boss-preset"
    / "base-BRTNW_Main.bundle",
]


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()


def resolve_base_bundle(arg: str | None) -> Path:
    if arg:
        return Path(arg)
    if DEFAULT_BUNDLE.exists() and sha256(DEFAULT_BUNDLE.read_bytes()) == KNOWN_BASE_BUNDLE_SHA256:
        return DEFAULT_BUNDLE
    for candidate in BASE_BACKUP_CANDIDATES:
        if candidate.exists() and sha256(candidate.read_bytes()) == KNOWN_BASE_BUNDLE_SHA256:
            return candidate
    if DEFAULT_BUNDLE.exists():
        digest = sha256(DEFAULT_BUNDLE.read_bytes())
        raise RuntimeError(
            f"the installed loader hash is {digest}, not the known original base bundle. "
            "Refusing to wrap a loader that may already be patched. Restore the base backup "
            "or pass the original base bundle path explicitly."
        )
    raise RuntimeError(
        f"no original base bundle found. Pass the base bundle path explicitly "
        f"(known backups checked: {', '.join(str(p) for p in BASE_BACKUP_CANDIDATES)})"
    )


def lua_literal(data: bytes) -> str:
    return "".join(f"\\x{byte:02x}" for byte in data)


def lua544_python() -> Path:
    """Return the Python that has Lupa 1.11 (Lua 5.4.4)."""
    configured = os.environ.get("RTNW_LUA544_PYTHON")
    candidates = [
        Path(configured) if configured else None,
        ROOT.parent / "tools" / "py310" / "python" / "python.exe",
    ]
    for candidate in candidates:
        if candidate is not None and candidate.exists():
            return candidate
    raise RuntimeError(
        "Python 3.10 with Lupa 1.11 (Lua 5.4.4) was not found. "
        "Set RTNW_LUA544_PYTHON to a compatible python.exe; stock Lua 5.4.8 "
        "bytecode does not execute correctly in the game's renumbered VM."
    )


def compile_wrapper(original_main: bytes) -> bytes:
    bridge_source = (ROOT / "src" / "bridge.lua").read_text(encoding="utf-8")
    marker = "\nreturn install\n"
    if not bridge_source.endswith(marker):
        raise RuntimeError("bridge.lua must end with 'return install'")
    bridge_source = bridge_source[: -len(marker)]

    source = (
        bridge_source
        + "\n\n"
        + "local brtnwOriginalMainBytes = \""
        + lua_literal(original_main)
        + "\"\n"
        + "local brtnwOriginalMainChunk, brtnwOriginalMainError = load("
        + "brtnwOriginalMainBytes, \"@Main\", \"b\")\n"
        + "if not brtnwOriginalMainChunk then error(brtnwOriginalMainError) end\n"
        + "local brtnwOriginalMainResults = table.pack(brtnwOriginalMainChunk(...))\n"
        + "install()\n"
        + "return table.unpack(brtnwOriginalMainResults, 1, brtnwOriginalMainResults.n)\n"
    )

    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    source_path = build / "wrapper.lua"
    stock_path = build / "wrapper.stock.luac"
    source_path.write_text(source, encoding="utf-8")

    helper = Path(__file__).resolve().with_name("compile_lua544.py")
    result = subprocess.run(
        [str(lua544_python()), str(helper), str(source_path), str(stock_path)],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise RuntimeError(
            "Lua 5.4.4 compile failed:\n" + result.stdout + "\n" + result.stderr
        )

    stock = stock_path.read_bytes()
    # The game's ToLua# VM runs Lua 5.4.4 with a rotated opcode enum.
    bytecode = luac54dump.stock_to_game_bytecode(stock)
    if original_main not in bytecode:
        raise RuntimeError("compiled wrapper does not contain the original Main chunk")
    return bytecode


def validate_lua_chunk(chunk: bytes) -> None:
    # Structural validation. The game VM-specific load is checked separately.
    try:
        luac54dump.parse(chunk)
    except Exception as error:
        raise RuntimeError(f"invalid Lua 5.4 chunk: {error}") from error


def proto_has_string(proto, marker: bytes) -> bool:
    for tag, value in proto.constants:
        if tag == 4 and isinstance(value, (bytes, bytearray)) and marker in value:
            return True
    return any(proto_has_string(child, marker) for child in proto.protos)


def compile_boss_presets_proto() -> bytes:
    """Compile the modified Boss Presets feature as a game-VM function proto."""
    if not BOSS_PRESETS_SOURCE.is_file():
        raise RuntimeError(f"missing Boss Presets source: {BOSS_PRESETS_SOURCE}")
    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    stock_path = build / "boss_presets.stock.luac"
    helper = Path(__file__).resolve().with_name("compile_lua544.py")
    result = subprocess.run(
        [str(lua544_python()), str(helper), str(BOSS_PRESETS_SOURCE), str(stock_path)],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise RuntimeError(
            "Boss Presets compile failed:\n" + result.stdout + "\n" + result.stderr
        )

    stock = stock_path.read_bytes()
    stock_chunk = luac54dump.parse(stock)
    if len(stock_chunk.main.proto_ranges) != 1:
        raise RuntimeError(
            "Boss Presets source must compile to one top-level BRTNW.Define closure, "
            f"found {len(stock_chunk.main.proto_ranges)}"
        )
    child_proto = stock_chunk.main.protos[0]
    if not proto_has_string(child_proto, BOSS_PRESETS_MARKER):
        raise RuntimeError("compiled Boss Presets closure is missing its store marker")
    if not proto_has_string(child_proto, b"Absorb Plan"):
        raise RuntimeError("compiled Boss Presets closure is missing the Absorb planner UI")

    start, end = stock_chunk.main.proto_ranges[0]
    game_chunk = luac54dump.stock_to_game_bytecode(stock)
    proto = game_chunk[start:end]
    (build / "boss_presets.luac").write_bytes(game_chunk)
    (build / "boss_presets_proto.luac").write_bytes(proto)
    return proto


def compile_apocalypse_auto_proto() -> bytes:
    """Compile the modified Apocalypse Auto feature as a game-VM proto."""
    if not APOCALYPSE_AUTO_SOURCE.is_file():
        raise RuntimeError(f"missing Apocalypse Auto source: {APOCALYPSE_AUTO_SOURCE}")
    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    stock_path = build / "apocalypse_auto.stock.luac"
    helper = Path(__file__).resolve().with_name("compile_lua544.py")
    result = subprocess.run(
        [str(lua544_python()), str(helper), str(APOCALYPSE_AUTO_SOURCE), str(stock_path)],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise RuntimeError(
            "Apocalypse Auto compile failed:\n" + result.stdout + "\n" + result.stderr
        )

    stock = stock_path.read_bytes()
    stock_chunk = luac54dump.parse(stock)
    if len(stock_chunk.main.proto_ranges) != 1:
        raise RuntimeError(
            "Apocalypse Auto source must compile to one top-level BRTNW.Define closure, "
            f"found {len(stock_chunk.main.proto_ranges)}"
        )
    child_proto = stock_chunk.main.protos[0]
    if not proto_has_string(child_proto, APOCALYPSE_AUTO_MARKER):
        raise RuntimeError("compiled Apocalypse Auto closure is missing its store marker")
    if not proto_has_string(child_proto, b"APOCALYPSE_AUTO "):
        raise RuntimeError("compiled Apocalypse Auto closure is missing its log marker")

    start, end = stock_chunk.main.proto_ranges[0]
    game_chunk = luac54dump.stock_to_game_bytecode(stock)
    proto = game_chunk[start:end]
    (build / "apocalypse_auto.luac").write_bytes(game_chunk)
    (build / "apocalypse_auto_proto.luac").write_bytes(proto)
    return proto


def compile_dismantle_filters_proto() -> bytes:
    """Compile the Dismantle Filters feature as a game-VM proto."""
    if not DISMANTLE_FILTERS_SOURCE.is_file():
        raise RuntimeError(f"missing Dismantle Filters source: {DISMANTLE_FILTERS_SOURCE}")
    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    stock_path = build / "dismantle_filters.stock.luac"
    helper = Path(__file__).resolve().with_name("compile_lua544.py")
    result = subprocess.run(
        [str(lua544_python()), str(helper), str(DISMANTLE_FILTERS_SOURCE), str(stock_path)],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise RuntimeError(
            "Dismantle Filters compile failed:\n" + result.stdout + "\n" + result.stderr
        )

    stock = stock_path.read_bytes()
    stock_chunk = luac54dump.parse(stock)
    if len(stock_chunk.main.proto_ranges) != 1:
        raise RuntimeError(
            "Dismantle Filters source must compile to one top-level BRTNW.Define closure, "
            f"found {len(stock_chunk.main.proto_ranges)}"
        )
    child_proto = stock_chunk.main.protos[0]
    if not proto_has_string(child_proto, DISMANTLE_FILTERS_MARKER):
        raise RuntimeError("compiled Dismantle Filters closure is missing its store marker")
    if not proto_has_string(child_proto, b"StarcoreKept"):
        raise RuntimeError("compiled Dismantle Filters closure is missing its Starcore filter")

    start, end = stock_chunk.main.proto_ranges[0]
    game_chunk = luac54dump.stock_to_game_bytecode(stock)
    proto = game_chunk[start:end]
    (build / "dismantle_filters.luac").write_bytes(game_chunk)
    (build / "dismantle_filters_proto.luac").write_bytes(proto)
    return proto


def find_outer_proto_index(outer: bytes, marker: bytes) -> int:
    chunk = luac54dump.parse(outer)
    found = [
        index
        for index, proto in enumerate(chunk.main.protos)
        if proto_has_string(proto, marker)
    ]
    if len(found) != 1:
        raise RuntimeError(
            f"expected one outer loader proto with marker {marker!r}, found {len(found)}"
        )
    return found[0]


def replace_outer_proto(
    outer: bytes,
    proto_index: int,
    new_proto: bytes,
    marker: bytes,
    required: tuple[bytes, ...] = (),
) -> bytes:
    """Replace one top-level child proto of the outer loader chunk."""
    chunk = luac54dump.parse(outer)
    if proto_index < 0 or proto_index >= len(chunk.main.protos):
        raise RuntimeError(
            f"outer loader has no top-level proto {proto_index} "
            f"(found {len(chunk.main.protos)})"
        )
    original_proto = chunk.main.protos[proto_index]
    if not proto_has_string(original_proto, marker):
        raise RuntimeError(
            f"outer loader proto {proto_index} does not match marker "
            f"{marker!r}"
        )
    start, end = chunk.main.proto_ranges[proto_index]
    patched = outer[:start] + new_proto + outer[end:]
    check = luac54dump.parse(patched)
    if len(check.main.protos) != len(chunk.main.protos):
        raise RuntimeError("patched outer loader changed its prototype count")
    if not proto_has_string(check.main.protos[proto_index], marker):
        raise RuntimeError(f"patched outer proto {proto_index} lost its marker")
    for term in required:
        if not proto_has_string(check.main.protos[proto_index], term):
            raise RuntimeError(
                f"patched outer proto {proto_index} lost required text {term!r}"
            )
    return patched


def find_embedded_main(outer: bytes) -> tuple[int, int, int, bytes]:
    """Find the long-string constant that holds the original Main.lua chunk."""
    marker = b"\x1bLuaT"
    found = []
    search = 0
    while True:
        pos = outer.find(marker, search)
        if pos < 0:
            break
        search = pos + 1
        for tag_pos in range(max(0, pos - 12), pos - 2):
            if outer[tag_pos] not in (0x04, 0x14):
                continue
            try:
                size, end = _read_size(outer, tag_pos + 1)
            except ValueError:
                continue
            if end != pos:
                continue
            length = size - 1
            if length < 100 or pos + length > len(outer):
                continue
            candidate = outer[pos:pos + length]
            if not candidate.startswith(marker):
                continue
            if b"@Main.lua" not in candidate[:128]:
                continue
            found.append((tag_pos, pos, length, candidate))
    if len(found) != 1:
        raise RuntimeError(f"expected one embedded Main.lua chunk, found {len(found)}")
    return found[0]


def replace_embedded_main(outer: bytes, original_main: bytes, wrapper: bytes) -> bytes:
    tag_pos, pos, length, old = find_embedded_main(outer)
    if old != original_main:
        raise RuntimeError("embedded Main.lua chunk does not match the expected bytes")
    new_constant = b"\x14" + _dump_size(len(wrapper) + 1) + wrapper
    patched = outer[:tag_pos] + new_constant + outer[pos + length:]
    validate_lua_chunk(patched)
    # The embedded original must still be present inside the wrapper.
    if old not in patched:
        raise RuntimeError("original Main.lua chunk disappeared from patched loader")
    return patched


def get_main_textasset(serialized: bytes):
    sf = SerializedFile(EndianBinaryReader(serialized))
    matches = []
    for object_id, obj in sf.objects.items():
        if obj.type.name != "TextAsset":
            continue
        name = getattr(obj.read(), "m_Name", None)
        if name == "Main.lua":
            matches.append((object_id, obj))
    if len(matches) != 1:
        raise RuntimeError(f"expected one Main.lua TextAsset, found {len(matches)}")
    return sf, matches[0]


def patch_serialized(serialized: bytes, new_script: bytes) -> bytes:
    sf, (object_id, obj) = get_main_textasset(serialized)
    raw = obj.get_raw_data()
    name_len = int.from_bytes(raw[0:4], "little")
    pos = 4 + name_len
    script_len = int.from_bytes(raw[pos:pos + 4], "little")
    old_script = raw[pos + 4:pos + 4 + script_len]
    trailing = raw[pos + 4 + script_len:]
    if trailing.strip(b"\0"):
        raise RuntimeError("unexpected trailing TextAsset fields")
    new_raw = raw[:pos] + len(new_script).to_bytes(4, "little") + new_script
    # Unity aligns TextAsset object data to four bytes. Without this, the
    # trailing string padding is missing and readers overrun the object.
    new_raw += b"\0" * ((4 - len(new_raw) % 4) % 4)
    obj.set_raw_data(new_raw)
    patched = sf.save()
    # Verify before writing.
    sf2, (_, obj2) = get_main_textasset(patched)
    raw2 = obj2.get_raw_data()
    script_len2 = int.from_bytes(raw2[pos:pos + 4], "little")
    if raw2[pos + 4:pos + 4 + script_len2] != new_script:
        raise RuntimeError("patched SerializedFile does not contain the new Main.lua")
    return patched


def main() -> int:
    args = sys.argv[1:]
    base_bundle_path = resolve_base_bundle(args[0] if args else None)
    print(f"base bundle: {base_bundle_path}")
    dist = ROOT / "dist"
    build = ROOT / "build"
    dist.mkdir(exist_ok=True)
    build.mkdir(exist_ok=True)

    base_bundle = read_bundle(base_bundle_path)
    if len(base_bundle.nodes) != 1:
        raise RuntimeError("base bundle does not have one node")
    base_serialized = base_bundle.data

    sf, (_, main_asset) = get_main_textasset(base_serialized)
    raw = main_asset.get_raw_data()
    name_len = int.from_bytes(raw[0:4], "little")
    pos = 4 + name_len
    script_len = int.from_bytes(raw[pos:pos + 4], "little")
    outer = raw[pos + 4:pos + 4 + script_len]
    if not outer.startswith(b"\x1bLuaT"):
        raise RuntimeError("Main.lua TextAsset is not Lua 5.4 bytecode")

    tag_pos, pos_main, length, original_main = find_embedded_main(outer)
    print(f"found embedded Main.lua at {pos_main}, length {length}")
    print(f"outer loader bytes: {len(outer)}")

    boss_proto_index = find_outer_proto_index(outer, BOSS_PRESETS_MARKER)
    apocalypse_proto_index = find_outer_proto_index(outer, APOCALYPSE_AUTO_MARKER)
    dismantle_proto_index = find_outer_proto_index(outer, DISMANTLE_FILTERS_MARKER)
    boss_proto = compile_boss_presets_proto()
    feature_outer = replace_outer_proto(
        outer,
        boss_proto_index,
        boss_proto,
        BOSS_PRESETS_MARKER,
        (b"Absorb Plan",),
    )
    print(
        f"patched Boss Presets proto {boss_proto_index}: "
        f"{len(boss_proto)} bytes, outer now {len(feature_outer)} bytes"
    )

    apocalypse_proto = compile_apocalypse_auto_proto()
    feature_outer = replace_outer_proto(
        feature_outer,
        apocalypse_proto_index,
        apocalypse_proto,
        APOCALYPSE_AUTO_MARKER,
        (b"APOCALYPSE_AUTO ",),
    )
    print(
        f"patched Apocalypse Auto proto {apocalypse_proto_index}: "
        f"{len(apocalypse_proto)} bytes, outer now {len(feature_outer)} bytes"
    )

    dismantle_proto = compile_dismantle_filters_proto()
    feature_outer = replace_outer_proto(
        feature_outer,
        dismantle_proto_index,
        dismantle_proto,
        DISMANTLE_FILTERS_MARKER,
        (b"StarcoreKept",),
    )
    print(
        f"patched Dismantle Filters proto {dismantle_proto_index}: "
        f"{len(dismantle_proto)} bytes, outer now {len(feature_outer)} bytes"
    )

    wrapper = compile_wrapper(original_main)
    validate_lua_chunk(wrapper)
    print(f"compiled bridge bytes: {len(wrapper)}")

    patched_outer = replace_embedded_main(feature_outer, original_main, wrapper)
    patched_serialized = patch_serialized(base_serialized, patched_outer)

    out_bundle = dist / "BRTNW_Main.bundle"
    write_bundle(base_bundle, patched_serialized, out_bundle)
    rebuilt = read_bundle(out_bundle)
    if rebuilt.data != patched_serialized:
        raise RuntimeError("repacked bundle data mismatch")
    print(f"wrote {out_bundle} ({out_bundle.stat().st_size} bytes)")

    (build / "wrapper.luac").write_bytes(wrapper)
    (build / "outer-main.luac").write_bytes(patched_outer)
    (build / "serialized.bin").write_bytes(patched_serialized)

    metadata = {
        "name": "absorb-after-boss-preset",
        "featureVersion": FEATURE_VERSION,
        "targetGameRoot": str(TARGET_GAME_ROOT),
        "targetRelativePath": str(TARGET_IN_GAME),
        "baseBundleSha256": sha256(base_bundle_path.read_bytes()),
        "baseBundleSize": base_bundle_path.stat().st_size,
        "legacyBaseBundleSha256": LEGACY_BASE_BUNDLE_SHA256,
        "legacyPatchedBundleSha256": LEGACY_PATCHED_BUNDLE_SHA256,
        "baseOuterSha256": sha256(outer),
        "originalMainSha256": sha256(original_main),
        "bossPresetsProtoIndex": boss_proto_index,
        "bossPresetsSourceSha256": sha256(BOSS_PRESETS_SOURCE.read_bytes()),
        "bossPresetsProtoSha256": sha256(boss_proto),
        "bossPresetsProtoSize": len(boss_proto),
        "apocalypseAutoProtoIndex": apocalypse_proto_index,
        "apocalypseAutoSourceSha256": sha256(APOCALYPSE_AUTO_SOURCE.read_bytes()),
        "apocalypseAutoProtoSha256": sha256(apocalypse_proto),
        "apocalypseAutoProtoSize": len(apocalypse_proto),
        "dismantleFiltersProtoIndex": dismantle_proto_index,
        "dismantleFiltersSourceSha256": sha256(DISMANTLE_FILTERS_SOURCE.read_bytes()),
        "dismantleFiltersProtoSha256": sha256(dismantle_proto),
        "dismantleFiltersProtoSize": len(dismantle_proto),
        "wrapperSha256": sha256(wrapper),
        "patchedOuterSha256": sha256(patched_outer),
        "patchedBundleSha256": sha256(out_bundle.read_bytes()),
        "patchedBundleSize": out_bundle.stat().st_size,
        "originalMainSize": len(original_main),
        "wrapperSize": len(wrapper),
    }
    (dist / "patch.json").write_text(json.dumps(metadata, indent=2), encoding="utf-8")
    print(json.dumps(metadata, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
