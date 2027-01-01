"""Build the standalone rotnw-semicolon loader bundle from the stock game bundle.

No BetterRTNW base bundle is needed: the loader source, framework and all
feature sources live in this repository. The build:
  1. reads the stock Main.lua bytecode from assets/stock-main-d6.bundle
  2. compiles the combined loader (framework + every feature + bridge)
  3. remaps the stock Lua 5.4.4 opcodes to the game's rotated VM
  4. writes dist/BRTNW_Main.bundle and dist/patch.json
"""

from __future__ import annotations

import hashlib
import json
import os
import sys
from pathlib import Path

from UnityPy.files.SerializedFile import SerializedFile
from UnityPy.streams import EndianBinaryReader

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))

import luac54dump  # noqa: E402
from compile_lua544 import compile_lua  # noqa: E402
from build_patch import get_main_textasset, patch_serialized  # noqa: E402
from odin_bundle import read_bundle, write_bundle  # noqa: E402

FEATURE_VERSION = "1.2.0"
LOADER_MARKER = b"__SEMICOLON_HOOK_LOADER__"

STOCK_BUNDLE = ROOT / "assets" / "stock-main-d6.bundle"
LOADER_TEMPLATE = ROOT / "src" / "loader_base.lua"
BRIDGE_SOURCE = ROOT / "src" / "bridge.lua"
OUR_FEATURES = [
    ROOT / "src" / "boss_presets.lua",
    ROOT / "src" / "apocalypse_auto.lua",
    ROOT / "src" / "dismantle_filters.lua",
]
EXTRA_FEATURE_DIR = ROOT / "src" / "features"

TARGET_RELATIVE_PATH = (
    r"Ragnarok The New World\v6\roworld\game_Data\PersistentData\Remote\d6"
    r"\e1889e3acd4a418f30206474ca439a19_9efc025d858f570ac6210b747e4811d6.bundle"
)
STOCK_BUNDLE_SHA256 = "C6D06F8ECDEAE2B3827F7DDE665C82E7D4B902B40109EEE32A2FF563604FA2F9"
ORIGINAL_MAIN_SHA256 = "E390E4F9F3F9428876A983FF005D40208A0ABBAB7A26D18135C42B08CC28F6F8"

# Earlier BetterRTNW loader bundles that may be installed or backed up.
LEGACY_BASE_BUNDLE_SHA256 = [
    "C025E42FBA86166665D314693ABDD3095A9489DE31B1F68D6E450C3F0413339C",
    "BB6573D49D1577DD9C09F7FD3FAFDD73FE67EB7CD1C406B60785B8443EE6237F",
    "BDB28B7CFC95CC3029759C346000F9A8E36A8D6EE1283AB973594FB8B46B81A5",
]
# Earlier patched bundles produced by this project.
LEGACY_PATCHED_BUNDLE_SHA256 = [
    "0A6F944C979E928977EC5110338005B69A59F1AB4255CBC26ED0C114C2A92BC7",
    "64B2179CDABF921EDB2C323AAC50568703C888AC4E10AAA29AF6A87C0127A087",
    "B2C869E07551FE771A99EF21C3AF889A5D34CB63C71B4CC283D724572CDA78E6",
    "7A5A2B235A69DA857CE8004F2B6772EE73E2E6B52C81053CA1D86CCA323EDF1F",
    "EA55A12D340725768EAB9F4A7B18428ECEFE2B0DA0A30D5A46B1EC885F579C89",
    "E4CCA4D10F18E69DF7EE18863F16570E540379A7C13FA85B1B404A00C6C72D39",
    "40839FFCF16CB1634C9003AC9CEE46A90D615D240E0954C3DE736032D7BE0A7B",
    "CBD1025AB657630DBD51EEC488CA91A949E0F54423D920594820ADEF78848B29",
    "266B05928C328663BF4D67BAED10A72BAE1139296913E50360FCC8656695EB65",
    "34D2818F4F8B99F2A27A9F97413C94A2717EC32BA18B87E00D464B657EA273AF",
    "28615CF8738BE9E05B9F938A63F413DEA7ADD058ED699DDB47403FB721F2CC0B",
    "023637BE92AF317658B3A2D181F4A08D80B9AA666DAD10E55FD00BB162F94E11",
    "680CBF5C949A2117725A6F5003C0D9672A1B98440676E0F9DE6063FDD09E49D4",
    "330898925532A76DEC4848952707CCC611C3AA2ACAB8554085A7DFF51F22909A",
    "0371E87615863075487C22365B27B4479A6160840056CFCA3A127C14FA0DE4C1",
    "4DD65086D877B668C50C15B93A09EEB085F8DCD2F10A4EA4638372ACBF9DDE3F",
    "320BC2481C73E533C21EEFC47C27D12CC529F88779C2F85B036C95422192A65E",
    "4DD65086D877B668C50C15B93A09EEB085F8DCD2F10A4EA4638372ACBF9DDE3F",
    "ABCB337F61A1A9D62414FA94C573095001E121F57E4C48F54CD6425606669D58",
    "6F3BAB22707202C0AFFDE034E51FCD5B20EB8E7587373FCFA65377E5D9B1BA56",
    "C96D8B056749FBB54D7421AADB2CEBDDF661683A324C3468AA7871662BF1EE51",
    "7FB412E97B1DA41FD33D72F338E2DB6F1885B0D6846B0DBFEAE7DC83423B35E5",
    "D6453B00556E6094305AFEDED8691C7FC41D8BDCF86500568933DEF4A34A4BC3",
    "F7C8DC16D23363B54698D81D608716C9E971F2BA8DC7A9AFC5006D9E3EC31823",
    "9C658D9CC0F3AA0E5834D2FE62496087E6B5994F4AA409B77F753DFEABCCA700",
    "D08F0F812F30D2DDA83F9A17983E4801FA8C985E1E83CED786D2C61762C04B26",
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
    "3CFDDC9A85B580F8876F64726F7F93E7E0F1490CAF463B6D4A8971CD60D11015",
    "7E937C5EFF39413A7DAD0C48BBCE65689C32298C7C27B3DC84A87D1D9D65B080",
    "527B2AA4E801CDDF27A813A771183753F58CE0388838FF833ADA011CF89BD4E8",
]

FEATURE_MARKERS = {
    "boss_presets": b"BRTNW_BossPresets_",
    "apocalypse_auto_transfer": b"BRTNW_ApocalypseAuto_",
    "dismantle_filters": b"BRTNW_DismantleFilters_",
    "auto_target_select": b"TARGET_AUTO_SELECT",
    "compact_channel_ui": b"compact_channel_ui",
    "short_crystal_attempt_text": b"short_crystal_attempt_text",
    "infinity_tower_first_floor": b"infinity_tower_first_floor",
    "compact_legend_cup_button": b"compact_legend_cup_button",
    "fade_out_of_range_players": b"fade_out_of_range_players",
    "suppress_raid_popup_in_combat": b"suppress_raid_popup_in_combat",
    "claims_event_widget": b"claims_event_widget",
    "full_map_chests": b"full_map_chests",
    "guild_league_battle_export": b"guild_league_battle_export",
    "party_random_teleport": b"party_random_teleport",
    "char_sim_export": b"char_sim_export",
    "combat_log": b"combat_log",
    "extended_options": b"extended_options",
    "bag_weight": b"bag_weight",
    "nameplate_filter": b"nameplate_filter",
    "banquet_frame_switch": b"banquet_frame_switch",
    "chat_channel_filter": b"chat_channel_filter",
    "tweaks": b"tweaks",
    "pet_auto_switch": b"pet_auto_switch",
    "options_menu": b"options_menu",
}


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()


def lua_literal(data: bytes) -> str:
    return "".join(f"\\x{byte:02x}" for byte in data)


def feature_files() -> list[Path]:
    extras = sorted(EXTRA_FEATURE_DIR.glob("*.lua"))
    if not extras:
        raise RuntimeError("no upstream feature sources found in src/features")
    return OUR_FEATURES + extras


def build_combined_source(original_main: bytes) -> str:
    template = LOADER_TEMPLATE.read_text(encoding="utf-8")
    marker = "local brtnwMainBytes = ORIGINAL_MAIN_BYTECODE"
    index = template.find(marker)
    if index < 0:
        raise RuntimeError("loader_base.lua is missing the ORIGINAL_MAIN_BYTECODE placeholder")
    prefix = template[:index]

    bridge = BRIDGE_SOURCE.read_text(encoding="utf-8")
    bridge_marker = "\nreturn install\n"
    if not bridge.endswith(bridge_marker):
        raise RuntimeError("bridge.lua must end with 'return install'")
    bridge = bridge[: -len(bridge_marker)]

    parts = [prefix.rstrip() + "\n"]
    for path in feature_files():
        parts.append(f"\n-- ==== feature: {path.name} ====\n")
        parts.append(path.read_text(encoding="utf-8").rstrip() + "\n")
    parts.append("\n-- ==== bridge (absorb after boss, auto target, guild gate) ====\n")
    parts.append(bridge + "\n")
    parts.append(
        "\n-- ==== original game Main.lua ====\n"
        "local brtnwMainBytes = \"" + lua_literal(original_main) + "\"\n"
        "local brtnwMainChunk, brtnwMainError = load(brtnwMainBytes, \"@Main\", \"b\")\n"
        "if not brtnwMainChunk then\n"
        "  BRTNW.Log(\"MAIN_LOAD_FAILED \" .. tostring(brtnwMainError))\n"
        "  error(brtnwMainError)\n"
        "end\n"
        "local brtnwMainResults = table.pack(brtnwMainChunk(...))\n"
        "BRTNW.Report(\"main_chunk\")\n"
        "local brtnwBridgeOk, brtnwBridgeError = pcall(install)\n"
        "if not brtnwBridgeOk then\n"
        "  BRTNW.Log(\"BRIDGE_FAILED \" .. tostring(brtnwBridgeError))\n"
        "end\n"
        "return table.unpack(brtnwMainResults, 1, brtnwMainResults.n)\n"
    )
    return "".join(parts)


def main() -> int:
    build = ROOT / "build"
    dist = ROOT / "dist"
    build.mkdir(exist_ok=True)
    dist.mkdir(exist_ok=True)

    if not STOCK_BUNDLE.is_file():
        raise RuntimeError(f"stock base bundle not found: {STOCK_BUNDLE}")
    stock_bytes = STOCK_BUNDLE.read_bytes()
    if sha256(stock_bytes) != STOCK_BUNDLE_SHA256:
        raise RuntimeError("assets/stock-main-d6.bundle does not match the known stock SHA-256")

    stock_bundle = read_bundle(STOCK_BUNDLE)
    if len(stock_bundle.nodes) != 1:
        raise RuntimeError("stock bundle does not have one node")
    sf, (_, main_asset) = get_main_textasset(stock_bundle.data)
    raw = bytes(main_asset.get_raw_data())
    name_len = int.from_bytes(raw[0:4], "little")
    pos = 4 + name_len
    script_len = int.from_bytes(raw[pos : pos + 4], "little")
    original_main = raw[pos + 4 : pos + 4 + script_len]
    if sha256(original_main) != ORIGINAL_MAIN_SHA256:
        raise RuntimeError(f"unexpected original Main SHA-256: {sha256(original_main)}")
    print(f"stock bundle: {STOCK_BUNDLE.relative_to(ROOT)} ({len(stock_bytes)} bytes)")
    print(f"original Main.lua: {len(original_main)} bytes")

    source = build_combined_source(original_main)
    source_path = build / "loader_combined.lua"
    stock_luac = build / "loader_combined.stock.luac"
    source_path.write_text(source, encoding="utf-8", newline="\n")

    compile_lua(source_path, stock_luac)
    stock_chunk = stock_luac.read_bytes()
    game_chunk = luac54dump.stock_to_game_bytecode(stock_chunk)
    luac54dump.parse(game_chunk)
    if LOADER_MARKER not in game_chunk:
        raise RuntimeError("compiled loader is missing the loader marker")
    for feature_id, marker in FEATURE_MARKERS.items():
        if marker not in game_chunk:
            raise RuntimeError(f"compiled loader is missing feature marker: {feature_id}")
    print(f"compiled loader: {len(game_chunk)} bytes (stock {len(stock_chunk)} bytes)")

    serialized = patch_serialized(stock_bundle.data, game_chunk)
    out_bundle = dist / "BRTNW_Main.bundle"
    write_bundle(stock_bundle, serialized, out_bundle)
    rebuilt = read_bundle(out_bundle)
    if rebuilt.data != serialized:
        raise RuntimeError("repacked bundle data mismatch")

    (build / "loader.luac").write_bytes(game_chunk)
    (build / "loader.stock.luac").write_bytes(stock_chunk)

    source_hashes = {}
    for path in feature_files():
        source_hashes[path.relative_to(ROOT).as_posix()] = sha256(path.read_bytes())

    metadata = {
        "name": "rotnw-semicolon",
        "featureVersion": FEATURE_VERSION,
        "targetGameRoot": str(Path(os.environ.get("APPDATA", "")) / "gnjoy" / "roworldsea")
        if os.environ.get("APPDATA")
        else "",
        "targetRelativePath": TARGET_RELATIVE_PATH,
        "stockGameBundleSha256": [STOCK_BUNDLE_SHA256],
        "stockGameBundleSize": len(stock_bytes),
        "baseBundleSha256": STOCK_BUNDLE_SHA256,
        "baseBundleSize": len(stock_bytes),
        "legacyBaseBundleSha256": LEGACY_BASE_BUNDLE_SHA256,
        "legacyPatchedBundleSha256": LEGACY_PATCHED_BUNDLE_SHA256,
        "originalMainSha256": ORIGINAL_MAIN_SHA256,
        "originalMainSize": len(original_main),
        "loaderSourceSha256": sha256(source.encode("utf-8")),
        "loaderChunkSha256": sha256(game_chunk),
        "loaderChunkSize": len(game_chunk),
        "loaderStockChunkSha256": sha256(stock_chunk),
        "featureSourceSha256": source_hashes,
        "patchedBundleSha256": sha256(out_bundle.read_bytes()),
        "patchedBundleSize": out_bundle.stat().st_size,
    }
    (dist / "patch.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
    standalone_data = ROOT / "standalone" / "data"
    standalone_data.mkdir(parents=True, exist_ok=True)
    (standalone_data / "BRTNW_Main.bundle").write_bytes(out_bundle.read_bytes())
    (standalone_data / "patch.json").write_text(
        json.dumps(metadata, indent=2) + "\n", encoding="utf-8"
    )
    print(f"wrote {out_bundle.relative_to(ROOT)} ({out_bundle.stat().st_size} bytes)")
    print(f"patched bundle sha256: {metadata['patchedBundleSha256']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
