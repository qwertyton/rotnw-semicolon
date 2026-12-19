"""Exercise Boss Presets Absorb plan storage and per-boss persistence."""

from __future__ import annotations

from pathlib import Path

from lupa import lua54

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "src" / "boss_presets.lua").read_text(encoding="utf-8-sig")

L = lua54.LuaRuntime(encoding="utf-8")
env = L.globals()

helper = r'''
PREFS = {}
SAVES = 0

function JsonEncode(value)
  local function encode(item)
    local kind = type(item)
    if "table" == kind then
      local keys = {}
      for key in pairs(item) do
        keys[#keys + 1] = key
      end
      table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
      local parts = {}
      for _, key in ipairs(keys) do
        parts[#parts + 1] = "[" .. encode(key) .. "]=" .. encode(item[key])
      end
      return "{" .. table.concat(parts, ",") .. "}"
    elseif "string" == kind then
      return string.format("%q", item)
    elseif "number" == kind then
      return tostring(item)
    elseif "boolean" == kind then
      return item and "true" or "false"
    elseif "nil" == kind then
      return "nil"
    end
    error("unsupported type: " .. kind)
  end
  return "return " .. encode(value)
end

function JsonDecode(text)
  local chunk = assert(load(text, "@json", "t", {}))
  return chunk()
end

UnityEngine = {
  PlayerPrefs = {
    HasKey = function(key) return PREFS[key] ~= nil end,
    GetString = function(key) return PREFS[key] or "" end,
    SetString = function(key, value) PREFS[key] = value end,
    Save = function() SAVES = SAVES + 1 end,
  },
}
RoleInfoModel = {playerData = {playerId = 12345}}
'''

test = r'''
BRTNW = {
  Define = function(name, fn)
    F = {
      OnModule = function() end,
      Expect = function() end,
      After = function() end,
      OnToggle = function() end,
      enabled = true,
    }
    fn(F)
  end,
  Log = function() end,
}
'''

L.execute(helper)
L.execute(test)
env.DEFINE_SOURCE = SOURCE
L.execute("assert(load(DEFINE_SOURCE, '@boss_presets'))()")

assert env.BRTNW.BossPresets is not None
result = L.execute(
    r'''
local M = BRTNW.BossPresets
local function assert_equal(actual, expected, label)
  if actual ~= expected then
    error((label or "assertion failed") .. ": expected " .. tostring(expected) ..
      ", got " .. tostring(actual), 2)
  end
end

-- Unset by default; draft defaults match Apocalypse Auto defaults.
assert_equal(M.Absorb("bossA"), nil, "default absorb")
local draft = M.AbsorbDraft("bossA")
assert_equal(type(draft.p), "table", "draft plans")
assert_equal(next(draft.p), nil, "draft plans empty")
for _, q in ipairs({2, 3, 4, 5, 6}) do
  assert_equal(draft.q[tostring(q)], true, "draft quality " .. q)
end
assert_equal(draft.h, true, "draft h")
assert_equal(draft.s, true, "draft s")
assert_equal(draft.f, true, "draft f")

-- Per-boss plan with traits, quality filter and toggles.
local plan = {
  p = {
    ["4"] = {"a201", "=a202"},
    ["6a"] = {"a301"},
  },
  q = {["2"] = true, ["3"] = false, ["4"] = true, ["5"] = false, ["6"] = true},
  h = false,
  s = true,
  f = false,
}
M.SetAbsorb("bossA", plan)
local got = M.Absorb("bossA")
assert(got ~= nil, "absorb set")
assert_equal(got.p["4"][1], "a201", "slot 4 first")
assert_equal(got.p["4"][2], "=a202", "slot 4 tied")
assert_equal(got.p["6a"][1], "a301", "slot 6a first")
assert_equal(got.q["2"], true, "quality 2")
assert_equal(got.q["3"], false, "quality 3")
assert_equal(got.q["5"], false, "quality 5")
assert_equal(got.h, false, "h false")
assert_equal(got.s, true, "s true")
assert_equal(got.f, false, "f false")

-- Returned plan is a copy and does not mutate stored state.
got.p["4"][1] = "changed"
assert_equal(M.Absorb("bossA").p["4"][1], "a201", "getter returns copy")

local saved = PREFS["BRTNW_BossPresets_12345"]
local data = saved and JsonDecode(saved)
assert(data and data.b and data.b.bossA and data.b.bossA.a, "bossA plan persisted")
assert_equal(data.b.bossA.a.p["4"][1], "a201", "persisted slot 4")
assert_equal(data.b.bossA.a.p["4"][2], "=a202", "persisted tie")
assert_equal(data.b.bossA.a.p["6a"][1], "a301", "persisted slot 6a")
assert_equal(data.b.bossA.a.q["3"], false, "persisted quality 3")
assert_equal(data.b.bossA.a.h, false, "persisted h")
assert_equal(data.b.bossA.a.f, false, "persisted f")

-- Other boss keys stay independent.
M.SetAbsorb("bossB", {p = {["5"] = {"a401"}}})
assert_equal(M.Absorb("bossA").p["4"][1], "a201", "bossA intact")
assert_equal(M.Absorb("bossB").p["5"][1], "a401", "bossB set")
assert_equal(M.Absorb("bossB").h, true, "missing h defaults true")
assert_equal(M.Absorb("bossB").q["2"], true, "missing q defaults true")

-- Empty plan clears absorb and drops the preset row when nothing else is stored.
M.SetAbsorb("bossB", {p = {}, q = {["2"] = true}})
assert_equal(M.Absorb("bossB"), nil, "empty plan clears absorb")
data = JsonDecode(PREFS["BRTNW_BossPresets_12345"])
assert(not data.b.bossB, "empty cleared preset must be dropped")

-- Legacy numeric value from v0.3.0 is ignored.
local legacy = M.Preset("bossLegacy")
legacy.a = 701
M.Save()
assert_equal(M.Absorb("bossLegacy"), nil, "numeric legacy absorb ignored")
data = JsonDecode(PREFS["BRTNW_BossPresets_12345"])
assert(not data.b.bossLegacy, "legacy numeric row dropped")

-- Invalid entries are sanitized; duplicate keys and unknown slots are removed.
M.SetAbsorb("bossC", {
  p = {
    ["4"] = {"a1", "=a1", "", 5, "=a2"},
    ["99"] = {"a1"},
  },
  q = {},
})
local clean = M.Absorb("bossC")
assert(clean ~= nil, "sanitized plan exists")
assert_equal(#clean.p["4"], 2, "sanitized slot 4 length")
assert_equal(clean.p["4"][1], "a1", "sanitized first")
assert_equal(clean.p["4"][2], "=a2", "sanitized second")
assert_equal(clean.p["99"], nil, "unknown slot removed")
assert_equal(clean.q["2"], false, "empty quality table respected")

-- Absorb survives with other preset data; clearing keeps the cards.
local preset = M.Preset("bossD")
preset.c["4:card"] = "keep"
M.SetAbsorb("bossD", {p = {["7"] = {"a501"}}})
data = JsonDecode(PREFS["BRTNW_BossPresets_12345"])
assert_equal(data.b.bossD.a.p["7"][1], "a501", "absorb stored with cards")
assert_equal(data.b.bossD.c["4:card"], "keep", "cards stored with absorb")
M.SetAbsorb("bossD", nil)
data = JsonDecode(PREFS["BRTNW_BossPresets_12345"])
assert(not data.b.bossD.a, "cleared absorb removed")
assert_equal(data.b.bossD.c["4:card"], "keep", "cards remain after clearing absorb")

-- Decode path reads existing plan from storage after player/key change.
RoleInfoModel.playerData.playerId = 54321
PREFS["BRTNW_BossPresets_54321"] = "return {b={bossE={c={},s={},a={p={['8']={'a601'}},q={['2']=true},h=true,s=false,f=true}}}}"
local loaded = M.Absorb("bossE")
assert(loaded ~= nil, "decode existing plan")
assert_equal(loaded.p["8"][1], "a601", "decoded plan list")
assert_equal(loaded.s, false, "decoded toggle")

return "BOSS PRESETS STORAGE TESTS PASSED"
'''
)
print(result)
