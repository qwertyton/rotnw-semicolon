import hashlib
import json
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from odin_bundle import read_bundle
from UnityPy.streams import EndianBinaryReader
from UnityPy.files.SerializedFile import SerializedFile
from lupa import lua54
import luac54dump

ROOT = Path(__file__).resolve().parents[1]
OUT_PATH = ROOT / "dist" / "BRTNW_Main.bundle"
WRAPPER = ROOT / "build" / "wrapper.luac"
META = json.loads((ROOT / "dist" / "patch.json").read_text(encoding="utf-8"))


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()


def find_base_bundle() -> Path:
    local = Path(os.environ.get("LOCALAPPDATA", r"C:\Users\thana\AppData\Local"))
    expected = META["baseBundleSha256"].upper()
    candidates = [
        local / "BRTNW-Absorb-After-Boss" / "base-BRTNW_Main.bundle",
        local / "BRTNW-Absorb-After-Boss" / f"foreign-BRTNW_Main-{expected}.bundle",
        local / "BetterRTNW" / "absorb-after-boss-preset" / "base-BRTNW_Main.bundle",
    ]
    for candidate in candidates:
        if candidate.is_file() and sha(candidate.read_bytes()) == expected:
            return candidate
    raise RuntimeError(f"missing base bundle matching {expected} in {candidates}")


BASE_BACKUP = find_base_bundle()


b0 = read_bundle(BASE_BACKUP)
b1 = read_bundle(OUT_PATH)
print("prefix same", b0.prefix == b1.prefix, "node", b1.nodes)


def scripts(data):
    sf = SerializedFile(EndianBinaryReader(data))
    out = {}
    for _, obj in sf.objects.items():
        if obj.type.name == "TextAsset":
            raw = obj.get_raw_data()
            nl = int.from_bytes(raw[:4], "little")
            p = 4 + nl
            sl = int.from_bytes(raw[p : p + 4], "little")
            out[raw[4:p].decode()] = raw[p + 4 : p + 4 + sl]
    return sf, out


sf0, s0 = scripts(b0.data)
sf1, s1 = scripts(b1.data)
print("object counts", len(sf0.objects), len(sf1.objects), "textassets", len(s0), len(s1))
diff = [k for k in s0 if s0[k] != s1.get(k)]
print("changed TextAssets", diff)
print("new size", len(s1["Main.lua"]), "base size", len(s0["Main.lua"]))
assert diff == ["Main.lua"]
assert sha(OUT_PATH.read_bytes()) == META["patchedBundleSha256"]
assert sha(OUT_PATH.read_bytes()) == sha(OUT_PATH.read_bytes()).upper()

L = lua54.LuaRuntime(encoding=None)
setter = L.eval("function(s) _c=s end")
for label, blob in [("base outer", s0["Main.lua"]), ("patched outer", s1["Main.lua"])]:
    setter(blob)
    print(label, L.execute("local f,e=load(_c,'@x','b'); if not f then error(e) end; return debug.getinfo(f,'S').what"))

patched = s1["Main.lua"]
wrapper = WRAPPER.read_bytes()
source_path = ROOT / "src" / "boss_presets.lua"
apocalypse_path = ROOT / "src" / "apocalypse_auto.lua"
dismantle_path = ROOT / "src" / "dismantle_filters.lua"
assert META["featureVersion"] == "0.10.0"
assert sha(wrapper) == META["wrapperSha256"]
assert len(wrapper) == META["wrapperSize"]
assert sha(patched) == META["patchedOuterSha256"]
assert sha(source_path.read_bytes()) == META["bossPresetsSourceSha256"]
assert sha(apocalypse_path.read_bytes()) == META["apocalypseAutoSourceSha256"]
assert sha(dismantle_path.read_bytes()) == META["dismantleFiltersSourceSha256"]
print("wrapper present in outer", wrapper in patched, "wrapper is valid")
setter(wrapper)
print("wrapper load", L.execute("local f,e=load(_c,'@w','b'); if not f then error(e) end; return debug.getinfo(f,'S').what"))
for term in [b"apocalypse_auto_transfer", b"boss_presets", b"BRTNW/Loader.lua", b"SkyStarHelper", b"ReqSkyStarAffix"]:
    print(term, patched.count(term))
assert wrapper in patched
assert b"BOSS_PRESETS_ABSORB" in patched

before_outer = s0["Main.lua"]
before_chunk = luac54dump.parse(before_outer)
after_chunk = luac54dump.parse(patched)
assert len(before_chunk.main.protos) == len(after_chunk.main.protos)
replaced = int(META["bossPresetsProtoIndex"])
replaced_apocalypse = int(META["apocalypseAutoProtoIndex"])
replaced_dismantle = int(META["dismantleFiltersProtoIndex"])
for index in range(len(before_chunk.main.protos)):
    if index in (replaced, replaced_apocalypse, replaced_dismantle):
        continue
    bs, be = before_chunk.main.proto_ranges[index]
    as_, ae = after_chunk.main.proto_ranges[index]
    assert before_outer[bs:be] == patched[as_:ae], f"top-level proto {index} unexpectedly changed"

as_, ae = after_chunk.main.proto_ranges[replaced]
assert ae - as_ == int(META["bossPresetsProtoSize"])
assert sha(patched[as_:ae]) == META["bossPresetsProtoSha256"]
replacement_strings = [value for value in after_chunk.main.protos[replaced].strings() if value]
for required in (b"Absorb Plan", b"Configure", b"AbsorbDraft", b"BRTNW_BossPresets_", b"SetAbsorb", b"Absorb"):
    assert any(required in value for value in replacement_strings), required
print("Boss Presets proto", replaced, "validated")

as_, ae = after_chunk.main.proto_ranges[replaced_apocalypse]
assert ae - as_ == int(META["apocalypseAutoProtoSize"])
assert sha(patched[as_:ae]) == META["apocalypseAutoProtoSha256"]
apocalypse_strings = [value for value in after_chunk.main.protos[replaced_apocalypse].strings() if value]
for required in (b"BRTNW_ApocalypseAuto_",):
    assert any(required in value for value in apocalypse_strings), required
print("Apocalypse Auto proto", replaced_apocalypse, "validated")

as_, ae = after_chunk.main.proto_ranges[replaced_dismantle]
assert ae - as_ == int(META["dismantleFiltersProtoSize"])
assert sha(patched[as_:ae]) == META["dismantleFiltersProtoSha256"]
dismantle_strings = [value for value in after_chunk.main.protos[replaced_dismantle].strings() if value]
for required in (b"BRTNW_DismantleFilters_", b"StarcoreKept"):
    assert any(required in value for value in dismantle_strings), required
assert not any(b"Top 2" in value or b"TopKeep" in value for value in dismantle_strings)
print("Dismantle Filters proto", replaced_dismantle, "validated; other top-level protos unchanged")
print("VERIFY BUNDLE PASSED")
