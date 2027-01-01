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

-- Auto switch flag is stored per preset and survives a reload.
assert_equal(M.IsAuto("bossAuto"), false, "auto switch off by default")
assert_equal(M.HasAuto(), false, "no auto switch initially")
assert_equal(M.SetAuto("bossAuto", true), true, "enable auto switch")
assert_equal(M.IsAuto("bossAuto"), true, "auto switch on")
assert_equal(M.HasAuto(), true, "has auto switch")
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert(data.b.bossAuto and data.b.bossAuto.auto == true, "auto flag persisted without other fields")
M.SetAuto("bossAuto", false)
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert(not data.b.bossAuto, "auto-only row dropped when switched off")
assert_equal(M.HasAuto(), false, "no auto switch after disabling")

-- Auto switch keeps existing cards / absorb data for the same preset.
local autoRow = M.Preset("bossAutoMix")
autoRow.c["4:card"] = "keep"
M.SetAbsorb("bossAutoMix", {p = {["5"] = {"a1"}}})
M.SetAuto("bossAutoMix", true)
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert_equal(data.b.bossAutoMix.auto, true, "auto stored with cards/absorb")
assert_equal(data.b.bossAutoMix.c["4:card"], "keep", "cards kept with auto")
assert_equal(data.b.bossAutoMix.a.p["5"][1], "a1", "absorb kept with auto")
M.SetAuto("bossAutoMix", false)
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert(not data.b.bossAutoMix.auto, "auto removed")
assert_equal(data.b.bossAutoMix.c["4:card"], "keep", "cards remain after auto off")

-- AutoMatches follows catalog order and only includes auto-enabled presets.
local oldCatalog = M.Catalog
local fakeCatalog = {
  contents = {
    {id = "cz", bosses = {
      {key = "cz:1", label = "A", monsterId = 111},
      {key = "cz:2", label = "B", monsterId = 222},
    }},
    {id = "mvp", bosses = {
      {key = "mvp:111", label = "A2", monsterId = 111},
      {key = "mvp:333", label = "C", monsterId = 333},
    }},
  },
  byKey = {},
}
for _, content in ipairs(fakeCatalog.contents) do
  for _, boss in ipairs(content.bosses) do
    fakeCatalog.byKey[boss.key] = boss
  end
end
M.Catalog = function() return fakeCatalog end
M.SetAuto("cz:1", true)
M.SetAuto("mvp:111", true)
M.SetAuto("mvp:333", true)
local matches = M.AutoMatches(111)
assert_equal(#matches, 2, "two auto presets match monster 111")
assert_equal(matches[1].key, "cz:1", "catalog order first")
assert_equal(matches[2].key, "mvp:111", "catalog order second")
assert_equal(#M.AutoMatches(222), 0, "preset without auto does not match")
assert_equal(#M.AutoMatches(333), 1, "single match")
M.SetAuto("cz:1", false)
matches = M.AutoMatches(111)
assert_equal(#matches, 1, "disabled auto preset excluded")
assert_equal(matches[1].key, "mvp:111", "remaining match")
M.SetAuto("mvp:111", false)
M.SetAuto("mvp:333", false)
assert_equal(M.HasAuto(), false, "auto cleanup")

-- ApplyTo applies a specific boss silently without touching the selection.
local oldRun, oldPlan, oldContext, oldBattleStarted = M.Run, M.Plan, M.Context, M.BattleStarted
local runCalls = {}
M.Context = function(boss)
  if boss and boss.key == "mvp:111" then
    return {key = "mvp:111", monsterId = 111}
  end
  return nil
end
M.Plan = function(ctx) return {key = ctx.key, marker = "plan"} end
M.BattleStarted = function() return false end
M.Run = function(plan, options)
  runCalls[#runCalls + 1] = {plan = plan, options = options}
  local s = {steps = {{}}, index = 1, running = false, ok = true}
  if options.onFinish then options.onFinish(s) end
  return s
end
M.Select(1, 1)
local selectedBefore = select(2, M.Selected()).key
local callbackKey
local session = M.ApplyTo(fakeCatalog.byKey["mvp:111"], {auto = true, silent = true, onFinish = function(done, ctx)
  callbackKey = done.ok and ctx.key
end})
assert(session ~= nil and session.ok == true, "ApplyTo ran")
assert_equal(#runCalls, 1, "one run call")
assert_equal(runCalls[1].plan.marker, "plan", "plan built for target boss")
assert_equal(runCalls[1].options.auto, true, "auto flag passed to Run")
assert_equal(callbackKey, "mvp:111", "onFinish receives applied ctx")
assert_equal(M.Store().l, "mvp:111", "last applied key stored")
assert_equal(select(2, M.Selected()).key, selectedBefore, "selection unchanged")
M.Run, M.Plan, M.Context, M.BattleStarted, M.Catalog = oldRun, oldPlan, oldContext, oldBattleStarted, oldCatalog

-- Hotkey presets: fixed keys hk:1..hk:9, no Content/Boss, persisted per player.
assert_equal(M.HotkeyKey(1), "hk:1", "hotkey key 1")
assert_equal(M.HotkeyKey(9), "hk:9", "hotkey key 9")
assert_equal(M.HotkeyKey(10), nil, "hotkey key out of range")
assert_equal(M.HotkeyLabel(3), "Ctrl+3", "hotkey label")
local hk = M.HotkeyPreset(1)
assert(hk ~= nil and hk.hk == true, "hotkey preset marked")
assert_equal(M.CardMode(hk, 4, 1), "keep", "hotkey card defaults to keep")
assert_equal(M.HotkeyConfigured(1), false, "empty hotkey not configured")
hk.c["4:1"] = {u = "card-uuid"}
hk.s["5"] = {t = 10}
M.SetAbsorb("hk:1", {p = {["4"] = {"a201"}}, q = {["6"] = true}})
assert_equal(M.HotkeyConfigured(1), true, "configured hotkey")
assert_equal(type(M.CardMode(hk, 4, 1)), "table", "cards stay explicit pins")
assert_equal(M.CardMode(hk, 4, 1).u, "card-uuid", "exact card pin")
assert_equal(M.Absorb("hk:1").p["4"][1], "a201", "hotkey absorb plan")
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert(data.b["hk:1"] and data.b["hk:1"].hk == true, "hotkey flag persisted")
assert_equal(data.b["hk:1"].c["4:1"].u, "card-uuid", "hotkey card persisted")
assert_equal(data.b["hk:1"].s["5"].t, 10, "hotkey skill persisted")
assert_equal(data.b["hk:1"].a.p["4"][1], "a201", "hotkey absorb persisted")

-- Rune preset is stored per preset as a trimmed string and survives reload.
assert_equal(M.Rune("bossRune"), nil, "rune unset by default")
assert_equal(M.SetRune("bossRune", "  7ช/7ล  "), "7ช/7ล", "rune trimmed")
assert_equal(M.Rune("bossRune"), "7ช/7ล", "rune stored")
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert_equal(data.b.bossRune.r, "7ช/7ล", "rune persisted")
assert(data.b.bossRune.c ~= nil and data.b.bossRune.s ~= nil, "rune row keeps card/stunt tables")
assert_equal(M.SetRune("bossRune", "   "), nil, "blank rune clears")
assert_equal(M.Rune("bossRune"), nil, "rune cleared")
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert(not data.b.bossRune, "rune-only row dropped after clearing")

-- Rune alone marks a hotkey configured and is returned in both plan builders.
local runeHk = M.HotkeyPreset(2)
M.SetRune("hk:2", "Preset A")
assert_equal(M.HotkeyConfigured(2), true, "rune-only hotkey configured")
assert_equal(M.Rune("hk:2"), "Preset A", "hotkey rune stored")
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert_equal(data.b["hk:2"].r, "Preset A", "hotkey rune persisted")
M.SetRune("hk:2", nil)
assert_equal(M.HotkeyConfigured(2), false, "clearing rune unconfigures empty hotkey")

-- Applying a hotkey uses the shared Run pipeline with key hk:N.
local oldApplyBusy, oldApplyBattle, oldApplyPlan, oldApplyRun, oldApplyLog = M.Busy, M.BattleStarted, M.PlanHotkey, M.Run, BRTNW.Log
local applyLogs, applyRuns = {}, {}
BRTNW.Log = function(msg) applyLogs[#applyLogs + 1] = tostring(msg) end
M.Busy = function() return false end
M.BattleStarted = function() return false end
M.PlanHotkey = function(id)
  return {key = "hk:" .. tostring(id), hotkey = id, marker = "hkplan"}
end
M.Run = function(plan, options)
  applyRuns[#applyRuns + 1] = {plan = plan, options = options}
  local s = {steps = {{}, {}}, index = 2, running = false, ok = true}
  if options.onFinish then options.onFinish(s) end
  return s
end
local hkSession = M.ApplyHotkey(1, {silent = true})
assert(hkSession ~= nil and hkSession.ok == true, "hotkey ApplyHotkey ran")
assert_equal(#applyRuns, 1, "one hotkey run")
assert_equal(applyRuns[1].plan.key, "hk:1", "hotkey plan key")
assert_equal(applyRuns[1].options.hotkey, true, "hotkey option flag")
local hasApplyLog, hasDoneLog = false, false
for _, line in ipairs(applyLogs) do
  if string.find(line, "HOTKEY_PRESETS apply hotkey=Ctrl+1 key=hk:1", 1, true) then hasApplyLog = true end
  if string.find(line, "HOTKEY_PRESETS done hotkey=Ctrl+1 key=hk:1", 1, true) then hasDoneLog = true end
end
assert(hasApplyLog and hasDoneLog, "hotkey apply logs")
M.Busy = function() return true end
assert_equal(M.ApplyHotkey(1, {silent = true}), nil, "hotkey blocked while busy")
M.Busy = function() return false end
M.BattleStarted = function() return true end
assert_equal(M.ApplyHotkey(1, {silent = true}), nil, "hotkey blocked after battle started")
M.BattleStarted = function() return false end
assert_equal(M.ApplyHotkey(7, {silent = true}), nil, "unconfigured hotkey skipped")

-- Hotkey polling detects Ctrl+1..Ctrl+9 only and respects popup/Chat blocking.
local pollApplied = {}
local oldPollApply = M.ApplyHotkey
M.ApplyHotkey = function(id) pollApplied[#pollApplied + 1] = id; return {} end
local oldInput, oldKeyCode, oldUIManager, oldWindow = UnityEngine.Input, UnityEngine.KeyCode, UIManager, Window
local keyDown, ctrlDown = {}, false
local codes = {LeftControl = "LC", RightControl = "RC"}
for i = 1, 9 do codes["Alpha" .. i] = "K" .. i end
UnityEngine.KeyCode = codes
UnityEngine.Input = {
  GetKey = function(k) return ctrlDown and (k == "LC" or k == "RC") end,
  GetKeyDown = function(k) return keyDown[k] == true end,
}
UIManager, Window = nil, nil
ctrlDown, keyDown = true, {["K1"] = true}
assert_equal(M.PollHotkeys(), true, "Ctrl+1 detected")
assert_equal(pollApplied[1], 1, "hotkey 1 triggered")
pollApplied = {}
keyDown = {["K1"] = true}
ctrlDown = false
assert_equal(M.PollHotkeys(), false, "hotkey requires Ctrl")
assert_equal(#pollApplied, 0, "no trigger without Ctrl")
ctrlDown, keyDown = true, {["K9"] = true}
assert_equal(M.PollHotkeys(), false, "unconfigured Ctrl+9 does nothing")
UIManager = {IsActive = function(self, w) return w == "popup" end}
Window = {PopupView = "popup"}
keyDown = {["K1"] = true}
assert_equal(M.PollHotkeys(), false, "hotkey blocked while popup active")
UIManager, Window = nil, nil
M.ApplyHotkey, UnityEngine.Input, UnityEngine.KeyCode = oldPollApply, oldInput, oldKeyCode
UIManager, Window = oldUIManager, oldWindow
M.Busy, M.BattleStarted, M.PlanHotkey, M.Run, BRTNW.Log = oldApplyBusy, oldApplyBattle, oldApplyPlan, oldApplyRun, oldApplyLog

-- User-defined Absorb templates: save, use, copy, delete, max 10, per player.
local tpl, tplErr = M.SaveAbsorbTemplate("  Boss A  ", {
  p = {["4"] = {"a1", "=a2"}, ["6a"] = {"a3"}},
  q = {["6"] = true},
  h = false, s = true, f = false,
})
assert(tpl ~= nil and tplErr == nil, "template saved")
assert_equal(tpl.name, "Boss A", "template name trimmed")
assert_equal(tpl.plan.p["4"][1], "a1", "template slot 4")
assert_equal(tpl.plan.p["4"][2], "=a2", "template tie")
assert_equal(tpl.plan.q["6"], true, "template quality")
assert_equal(tpl.plan.q["5"], false, "template quality false")
assert_equal(tpl.plan.h, false, "template h")
assert_equal(#M.AbsorbTemplates(), 1, "one template")
assert_equal(M.AbsorbTemplateAt(1).name, "Boss A", "template at index")
assert_equal(M.AbsorbTemplateAt(2), nil, "template out of range")

local copied, copyErr = M.CopyAbsorbTemplate(1, "Boss B")
assert(copied ~= nil and copyErr == nil, "template copied")
assert_equal(copied.name, "Boss B", "copy name")
assert_equal(copied.plan.p["6a"][1], "a3", "copy plan")
assert_equal(#M.AbsorbTemplates(), 2, "two templates after copy")
local dup, dupErr = M.CopyAbsorbTemplate(1, "Boss B")
assert(dup == nil and dupErr == "name exists", "copy rejects duplicate name")

-- Save same name updates existing template without consuming another slot.
local updated = assert(M.SaveAbsorbTemplate("Boss A", {p = {["7"] = {"a9"}}}))
assert_equal(updated.name, "Boss A", "save upsert name")
assert_equal(#M.AbsorbTemplates(), 2, "save upsert keeps count")
assert_equal(M.AbsorbTemplateAt(1).plan.p["7"][1], "a9", "save upsert plan")
-- Copy is a snapshot, not linked to the source template.
M.SaveAbsorbTemplate("Boss A", {p = {["8"] = {"a10"}}})
assert_equal(M.AbsorbTemplateAt(2).plan.p["6a"][1], "a3", "copy snapshot independent")

for i = 3, 10 do
  assert(M.SaveAbsorbTemplate("T" .. tostring(i), {p = {["5"] = {"a" .. tostring(i)}}}), "template " .. i)
end
assert_equal(#M.AbsorbTemplates(), 10, "ten templates")
local full, fullErr = M.SaveAbsorbTemplate("T11", {p = {["5"] = {"x"}}})
assert(full == nil and fullErr == "max templates", "template limit enforced")
local fullCopy, fullCopyErr = M.CopyAbsorbTemplate(1, "Boss C")
assert(fullCopy == nil and fullCopyErr == "max templates", "copy limit enforced")
assert_equal(M.DeleteAbsorbTemplate(2), true, "delete template")
assert_equal(#M.AbsorbTemplates(), 9, "nine after delete")
assert_equal(M.DeleteAbsorbTemplate(99), false, "delete missing")
local copied2, copyErr2 = M.CopyAbsorbTemplate(1, "Boss C")
assert(copied2 ~= nil and copyErr2 == nil, "copy after delete")
assert_equal(#M.AbsorbTemplates(), 10, "ten after copy")
local blank, blankErr = M.SaveAbsorbTemplate("   ", {p = {}})
assert(blank == nil and blankErr == "name required", "template name required")
local tdata = JsonDecode(PREFS["BRTNW_AbsorbTemplates_54321"])
assert(tdata and type(tdata.t) == "table", "templates persisted")
assert_equal(#tdata.t, 10, "persisted template count")
assert_equal(tdata.t[1].n, "Boss A", "persisted template name")
assert_equal(tdata.t[1].p.p["8"][1], "a10", "persisted template plan")
assert_equal(M.AbsorbTemplateAt(10).name, "Boss C", "last copied template")

-- Ammo / Element options follow the current job and JobSpecialSwitchButtonConfig.
-- (picked from the live game JobSpecialSwitchButtonConfig rows)
ItemConfig = {}
for i, id in ipairs({11832001, 11834001, 11835001, 11835002, 11835003, 11835004, 11835006}) do
  ItemConfig[id] = {Icon = "icon_arrow_" .. tostring(i), Name = "Arrow " .. tostring(i)}
end
for i, id in ipairs({11839002, 11839003, 11839004, 11839007, 11839005, 11839006}) do
  ItemConfig[id] = {Icon = "icon_bullet_" .. tostring(i), Name = "Bullet " .. tostring(i)}
end
for i, id in ipairs({11761009, 11761010, 11761011, 11761012}) do
  ItemConfig[id] = {Icon = "icon_element_" .. tostring(i), Name = "Element " .. tostring(i)}
end
JobSpecialSwitchButtonConfig = {
  [1] = {[2] = 401, [4] = {11832001, 11834001, 11835001, 11835002, 11835003, 11835004, 11835006}, [5] = 11831001},
  [2] = {[2] = 801, [4] = {11839002, 11839003, 11839004, 11839007, 11839005, 11839006}, [5] = 11839001},
  [3] = {[2] = 101, [4] = {11761009, 11761010, 11761011, 11761012}, [5] = 11761013, [6] = 1},
}
PlayerConfig = {
  [412] = {[65] = 401, [66] = {413}},
  [812] = {[65] = 801, [66] = {813}},
}
RoleInfoModel.playerData.jobData = {jobId = 401}
local archerOptions = M.AmmoOptions()
assert_equal(#archerOptions, 7, "archer arrow option count")
assert_equal(archerOptions[1].itemId, 11832001, "archer first arrow")
assert_equal(archerOptions[1].icon, "icon_arrow_1", "archer first arrow icon")
assert_equal(archerOptions[1].name, "Arrow 1", "archer first arrow name")
RoleInfoModel.playerData.jobData.jobId = 412
assert_equal(#M.AmmoOptions(), 7, "hunter inherits archer arrows")
RoleInfoModel.playerData.jobData.jobId = 801
local gunOptions = M.AmmoOptions()
assert_equal(#gunOptions, 6, "gunslinger bullet option count")
assert_equal(gunOptions[1].itemId, 11839002, "gunslinger first bullet")
RoleInfoModel.playerData.jobData.jobId = 812
assert_equal(#M.AmmoOptions(), 6, "rebel inherits gunslinger bullets")
RoleInfoModel.playerData.jobData.jobId = 201
local otherOptions = M.AmmoOptions()
assert_equal(#otherOptions, 4, "other jobs fall back to element options")
assert_equal(otherOptions[1].itemId, 11761009, "default element first item")
RoleInfoModel.playerData.jobData.jobId = 101
assert_equal(#M.AmmoOptions(), 4, "novice element options")

-- Ammo item is stored per preset, survives reload and marks hotkeys configured.
assert_equal(M.Ammo("bossAmmo"), nil, "ammo unset by default")
assert_equal(M.SetAmmo("bossAmmo", 11832001), 11832001, "ammo set")
assert_equal(M.Ammo("bossAmmo"), 11832001, "ammo stored")
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert_equal(data.b.bossAmmo.e, 11832001, "ammo persisted")
assert(data.b.bossAmmo.c ~= nil and data.b.bossAmmo.s ~= nil, "ammo row keeps card/stunt tables")
assert_equal(M.SetAmmo("bossAmmo", "bad"), nil, "invalid ammo clears")
assert_equal(M.Ammo("bossAmmo"), nil, "invalid ammo cleared")
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert(not data.b.bossAmmo, "ammo-only row dropped after clearing")
M.SetAmmo("hk:3", 11839002)
assert_equal(M.HotkeyConfigured(3), true, "ammo-only hotkey configured")
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert_equal(data.b["hk:3"].e, 11839002, "hotkey ammo persisted")
M.SetAmmo("hk:3", nil)
assert_equal(M.HotkeyConfigured(3), false, "clearing ammo unconfigures empty hotkey")

-- Plan builders include the ammo item.
local oldAmmoStunts, oldAmmoCards = M.PlanStunts, M.PlanCards
M.PlanStunts = function() return {rows = {}, pairs = {}} end
M.PlanCards = function() return {rows = {}, moves = {}} end
XHElementsType = {k_Neutral = 1}
XHRaceType = {k_Human = 1}
XHBodyType = {k_Normal = 1}
XHMonsterType = {k_Player = 1}
M.SetAmmo("bossAmmo", 11832001)
assert_equal(M.Plan({key = "bossAmmo"}).ammo, 11832001, "boss plan ammo")
M.SetAmmo("hk:4", 11761009)
assert_equal(M.PlanHotkey(4).ammo, 11761009, "hotkey plan ammo")
M.PlanStunts, M.PlanCards = oldAmmoStunts, oldAmmoCards

-- Apply step calls BagMainController:SetArrowType and waits for the model event.
local ammoLogs, setCalls, doneValues = {}, {}, {}
BRTNW.Log = function(msg) ammoLogs[#ammoLogs + 1] = tostring(msg) end
BagMainModel = {
  arrow_type = 11831001,
  count = 1,
  GetArrowType = function(self) return self.arrow_type end,
  GetItemNumByConfigID = function(self, itemId) return self.count end,
}
EventDefine = {OnReceiveArrowTypeData = "arrowType"}
local arrowListeners = {}
Dispatcher = {
  AddEventListener = function(event, fn) arrowListeners[#arrowListeners + 1] = fn end,
  RemoveEventListener = function(event, fn)
    for i = #arrowListeners, 1, -1 do
      if arrowListeners[i] == fn then table.remove(arrowListeners, i) end
    end
  end,
}
BagMainController = {
  SetArrowType = function(self, itemId)
    setCalls[#setCalls + 1] = itemId
    BagMainModel.arrow_type = itemId
    for _, fn in ipairs(arrowListeners) do fn() end
  end,
}
XHBattleMain = {AddTimer = function() return true end}
assert_equal(M.SetAmmo("bossAmmo", 11832001), 11832001, "ammo set for step")
local steps = M.Steps({key = "bossAmmo", ammo = 11832001, stunts = {pairs = {}}, cards = {moves = {}}})
assert_equal(#steps, 1, "ammo step added")
steps[1](function(ok) doneValues[#doneValues + 1] = ok end)
assert_equal(#setCalls, 1, "SetArrowType called once")
assert_equal(setCalls[1], 11832001, "SetArrowType item id")
assert_equal(doneValues[1], true, "ammo step done")
local foundDone = false
for _, line in ipairs(ammoLogs) do
  if string.find(line, "BOSS_PRESETS_AMMO done key=bossAmmo item=11832001", 1, true) then foundDone = true end
end
assert(foundDone, "ammo done log")
assert_equal(#M.Steps({key = "bossAmmo", stunts = {pairs = {}}, cards = {moves = {}}}), 0, "no ammo step when unset")

-- Missing item or same item is skipped without failing Apply.
setCalls = {}
doneValues = {}
BagMainModel.arrow_type = 11831001
BagMainModel.count = 0
local zeroSteps = M.Steps({key = "bossAmmo", ammo = 11832001, stunts = {pairs = {}}, cards = {moves = {}}})
zeroSteps[1](function(ok) doneValues[#doneValues + 1] = ok end)
assert_equal(#setCalls, 0, "no SetArrowType when item count is zero")
assert_equal(doneValues[1], true, "missing item soft-skips")
doneValues = {}
BagMainModel.count = 1
BagMainModel.arrow_type = 11832001
local sameSteps = M.Steps({key = "bossAmmo", ammo = 11832001, stunts = {pairs = {}}, cards = {moves = {}}})
sameSteps[1](function(ok) doneValues[#doneValues + 1] = ok end)
assert_equal(#setCalls, 0, "no SetArrowType when already selected")
assert_equal(doneValues[1], true, "already-selected soft-skips")

-- None is stored as 0 and still counts as a configured ammo option.
assert_equal(M.SetAmmo("bossNone", 0), 0, "none ammo set")
assert_equal(M.Ammo("bossNone"), 0, "none ammo stored")
data = JsonDecode(PREFS["BRTNW_BossPresets_54321"])
assert_equal(data.b.bossNone.e, 0, "none ammo persisted")
M.SetAmmo("hk:5", 0)
assert_equal(M.HotkeyConfigured(5), true, "none-only hotkey configured")
M.SetAmmo("hk:5", nil)
assert_equal(M.HotkeyConfigured(5), false, "clearing none unconfigures hotkey")

-- Ammo step runs before Special Skills and Cards.
setCalls = {}
doneValues = {}
BagMainModel.count = 1
BagMainModel.arrow_type = 11831001
local orderedSteps = M.Steps({
  key = "bossAmmo",
  ammo = 11834001,
  stunts = {pairs = {{leftItemData = {}, rightItemData = {}}}},
  cards = {moves = {}},
})
assert_equal(#orderedSteps, 2, "ammo + special skill steps")
local orderOk = pcall(function()
  orderedSteps[1](function(ok) doneValues[#doneValues + 1] = ok end)
end)
assert(orderOk, "first step is ammo and runs cleanly")
assert_equal(#setCalls, 1, "ammo applies before special skill step")
assert_equal(setCalls[1], 11834001, "first step changes ammo")

-- None resolves to the current job's default/base item without needing stock.
setCalls = {}
doneValues = {}
ammoLogs = {}
BagMainModel.arrow_type = 11832001
BagMainModel.count = 0
local noneSteps = M.Steps({key = "bossNone", ammo = 0, stunts = {pairs = {}}, cards = {moves = {}}})
noneSteps[1](function(ok) doneValues[#doneValues + 1] = ok end)
assert_equal(#setCalls, 1, "none calls SetArrowType")
assert_equal(setCalls[1], 11761013, "none uses job config default id")
assert_equal(doneValues[1], true, "none step done")
local foundNoneDone = false
for _, line in ipairs(ammoLogs) do
  if string.find(line, "BOSS_PRESETS_AMMO done key=bossNone item=none(11761013)", 1, true) then foundNoneDone = true end
end
assert(foundNoneDone, "none done log")

setCalls = {}
doneValues = {}
BagMainModel.arrow_type = 11761013
noneSteps[1](function(ok) doneValues[#doneValues + 1] = ok end)
assert_equal(#setCalls, 0, "no SetArrowType when already none")
assert_equal(doneValues[1], true, "already-none soft-skips")

setCalls = {}
doneValues = {}
ammoLogs = {}
BagMainModel.arrow_type = 11832001
local savedDefault = JobSpecialSwitchButtonConfig[3][5]
JobSpecialSwitchButtonConfig[3][5] = nil
noneSteps[1](function(ok) doneValues[#doneValues + 1] = ok end)
JobSpecialSwitchButtonConfig[3][5] = savedDefault
assert_equal(#setCalls, 0, "no SetArrowType when default config missing")
assert_equal(doneValues[1], true, "missing default soft-skips")
local foundNoDefault = false
for _, line in ipairs(ammoLogs) do
  if string.find(line, "BOSS_PRESETS_AMMO skip key=bossNone item=none(?) reason=no-default", 1, true) then foundNoDefault = true end
end
assert(foundNoDefault, "missing default skip log")

return "BOSS PRESETS STORAGE TESTS PASSED"
'''
)
print(result)
