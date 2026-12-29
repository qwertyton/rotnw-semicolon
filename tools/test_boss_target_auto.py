"""Exercise Boss Presets auto-switch after the first hit on a matching boss."""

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

RoleInfoModel = {playerData = {playerId = 9001}}
MonsterConfig = {
  [1001] = {Name = "Boss A"},
  [1002] = {Name = "Boss B"},
  [2001] = {Name = "Boss C"},
}

env = _G
env.logs = {}
env.timers = {}
env.runCalls = {}
env.runMode = "ok"
env.battleStarted = false
env.busyFlag = false
env.absorbBusy = false
env.operateLock = nil
env.realBusy = nil

XHBattleMain = {
  AddTimer = function(self, ms, fn)
    env.timers[#env.timers + 1] = {ms = ms, fn = fn}
  end,
}

local catalog = {
  contents = {
    {id = "cz", bosses = {
      {key = "cz:101", label = "Boss A", monsterId = 1001},
      {key = "cz:102", label = "Boss B", monsterId = 1002},
    }},
    {id = "mvp", bosses = {
      {key = "mvp:1001", label = "Boss A MVP", monsterId = 1001},
      {key = "mvp:2001", label = "Boss C", monsterId = 2001},
    }},
  },
  byKey = {},
}
for _, content in ipairs(catalog.contents) do
  for _, boss in ipairs(content.bosses) do
    catalog.byKey[boss.key] = boss
  end
end
env.fakeCatalog = catalog

env.objects = {}
env.hero = {m_ObjectID = 900, _cfg = 1, _hp = 1000}
env.objects[900] = env.hero
env.otherPlayer = {m_ObjectID = 901, _cfg = 51, _hp = 1000}
env.objects[901] = env.otherPlayer
env.pet = {m_ObjectID = 902, _cfg = 52, _hp = 1000, _master = env.hero}
env.objects[902] = env.pet

function env:addMonster(id, cfg, hp)
  local obj = {m_ObjectID = id, _cfg = cfg, _hp = hp or 100}
  obj.m_AttrComponent = {
    GetHP = function(self) return obj._hp end,
  }
  self.objects[id] = obj
  return obj
end

XHObjectManager = {
  GetHero = function() return env.hero end,
  GetObject = function(id)
    if "table" == type(id) then
      id = id.m_ObjectID
    end
    return env.objects[id]
  end,
  GetConfigID = function(obj) return obj and obj._cfg or nil end,
  GetAncestorObject = function(obj) return obj and obj._ancestor or nil end,
  GetMasterObject = function(obj) return obj and obj._master or nil end,
}

StringUtil = {
  Format = function(fmt, ...)
    return tostring(fmt)
  end,
}
AlertController = {
  ShowTips = function()
    env.tips = (env.tips or 0) + 1
  end,
}

OperateModel = setmetatable({}, {
  __index = function(_, key)
    if "curLockObject" == key then
      return env.operateLock
    end
    return nil
  end,
})

env.fakeDisplay = {
  Init = function(self, a, b, c)
    return "original-result", nil, "extra-result"
  end,
}

env.moduleLists = {}
BRTNW = {
  Log = function(message)
    env.logs[#env.logs + 1] = tostring(message)
  end,
  Define = function(name, fn)
    local feature = {
      id = name,
      active = true,
      enabled = true,
      toggles = {},
      OnModule = function(self, moduleName, callback)
        local list = env.moduleLists[moduleName]
        if nil == list then
          list = {}
          env.moduleLists[moduleName] = list
        end
        list[#list + 1] = callback
        return true
      end,
      OnToggle = function(self, fn)
        self.toggles[#self.toggles + 1] = fn
        return true
      end,
      After = function(self, holder, key, fn)
        if holder == env.fakeDisplay and key == "Init" then
          error("no fingerprint for MainGame/BattleLibs/Damage/XHDamageShow|Init")
        end
        local original = holder[key]
        if type(original) ~= "function" then
          return nil
        end
        holder[key] = function(...)
          local results = table.pack(original(...))
          fn(results, ...)
          return table.unpack(results, 1, results.n)
        end
        return original
      end,
      Expect = function() end,
    }
    env.F = feature
    env.feature = feature
    fn(feature)
  end,
}

function env:loadModule(name, module)
  local list = self.moduleLists[name] or {}
  self.moduleLists[name] = {}
  for _, callback in ipairs(list) do
    callback(module)
  end
end

function env:setEnabled(value)
  self.feature.enabled = value
  for _, fn in ipairs(self.feature.toggles) do
    fn(value)
  end
end

function env:setActive(value)
  self.feature.active = value
end

function env:hasLog(needle)
  for _, line in ipairs(self.logs) do
    if string.find(line, needle, 1, true) then
      return true
    end
  end
  return false
end

function env:countLog(needle)
  local count = 0
  for _, line in ipairs(self.logs) do
    if string.find(line, needle, 1, true) then
      count = count + 1
    end
  end
  return count
end

function env:runTimer()
  local timer = table.remove(self.timers, 1)
  if nil == timer then
    return nil
  end
  timer.fn()
  return timer.ms
end

function env:clearTimers()
  self.timers = {}
end

function env:hit(target, caster, opts)
  opts = opts or {}
  if "number" == type(target) then
    target = self.objects[target]
  end
  local extra = {
    {},
    target,
    {ID = 77, SkillID = 88},
    caster,
    0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 1,
  }
  if opts.dot then
    return self.fakeDisplay.Init(table.unpack(extra))
  end
  return self.fakeDisplay:Init(table.unpack(extra))
end
'''

L.execute(helper)
env.DEFINE_SOURCE = SOURCE
L.execute("assert(load(DEFINE_SOURCE, '@boss_presets'))()")

# Wire XHDamageShow.Init and replace planning/run with fakes while keeping the
# real ApplyTo / last-applied bookkeeping under test.
setup = r'''
local M = BRTNW.BossPresets
assert(type(M) == "table", "BossPresets missing")
assert(type(M.IsAuto) == "function", "IsAuto missing")
assert(type(M.SetAuto) == "function", "SetAuto missing")
assert(type(M.AutoMatches) == "function", "AutoMatches missing")
assert(type(M.ApplyTo) == "function", "ApplyTo missing")
assert(type(M.Busy) == "function", "Busy missing")
env.realBusy = M.Busy

M.Catalog = function() return env.fakeCatalog end
M.Selected = function()
  return env.fakeCatalog.contents[1], env.fakeCatalog.byKey["cz:101"], 1, 1
end
M.Context = function(boss)
  if boss and boss.monsterId then
    return {key = boss.key, monsterId = boss.monsterId}
  end
  return nil
end
M.Plan = function(ctx) return {key = ctx.key} end
M.BattleStarted = function() return env.battleStarted end
M.AbsorbBusy = function() return env.absorbBusy end
M.Run = function(plan, options)
  local call = {plan = plan, options = options}
  env.runCalls[#env.runCalls + 1] = call
  local mode = env.runMode
  if "busy" == mode then
    return nil
  end
  local session = {steps = {{}}, index = 1, running = false, ok = "ok" == mode, empty = "empty" == mode}
  if options and type(options.onFinish) == "function" then
    options.onFinish(session)
  end
  return session
end

env:loadModule("MainGame/BattleLibs/Damage/XHDamageShow", env.fakeDisplay)
assert(type(env.fakeDisplay.Init) == "function", "Init wrapper not installed")
assert(env:hasLog("BOSS_PRESETS_AUTO hook ready XHDamageShow.Init"), "hook ready log missing")
do
  env.feature.active = false
  local a, b, c = env.fakeDisplay:Init({}, nil, {})
  env.feature.active = true
  assert(a == "original-result" and b == nil and c == "extra-result",
    "Init wrapper must preserve all original results")
  -- Loading the module again must not double-wrap Init.
  local wrapped = env.fakeDisplay.Init
  env.moduleLists["MainGame/BattleLibs/Damage/XHDamageShow"] = {function(Display)
    assert(rawget(Display, "__BRTNW_TARGET_AUTO_HOOK") == true, "hook marker missing")
  end}
  env:loadModule("MainGame/BattleLibs/Damage/XHDamageShow", env.fakeDisplay)
  assert(env.fakeDisplay.Init == wrapped, "Init must be wrapped only once")
end

function env:reset(autoKeys)
  self.feature.active = true
  self:setEnabled(false)
  self:setEnabled(true)
  self.timers = {}
  self.logs = {}
  self.runCalls = {}
  self.runMode = "ok"
  self.battleStarted = false
  self.busyFlag = false
  self.absorbBusy = false
  self.operateLock = nil
  M.Busy = env.realBusy
  for key in pairs(self.fakeCatalog.byKey) do
    if M.IsAuto(key) then
      M.SetAuto(key, false)
    end
  end
  for _, key in ipairs(autoKeys or {}) do
    M.SetAuto(key, true)
  end
  self.hero._hp = 1000
  for id, obj in pairs(self.objects) do
    if type(obj) == "table" and obj._cfg and MonsterConfig[obj._cfg] then
      obj._hp = 100
    end
  end
end
'''

L.execute(setup)

test_one = r'''
local M = BRTNW.BossPresets
local function assert_true(v, m) if not v then error(m or "assertion failed", 2) end end
local function assert_equal(a, b, m)
  if a ~= b then error((m or "assertion failed") .. ": expected " .. tostring(b) .. ", got " .. tostring(a), 2) end
end

-- 1. First hit on a matching monster schedules then applies the preset once.
env:reset({"cz:101"})
env:addMonster(5001, 1001)
assert_equal(env:hit(5001, 900), "original-result", "original Init result preserved")
assert_equal(#env.runCalls, 0, "no immediate apply before timer")
assert_equal(#env.timers, 1, "one start timer")
assert_equal(env.timers[1].ms, 100, "short start delay")
env:runTimer()
assert_equal(#env.runCalls, 1, "applied after timer")
assert_equal(env.runCalls[1].plan.key, "cz:101", "matched preset key")
assert_equal(env.runCalls[1].options.auto, true, "auto flag passed to Run")
assert_true(env:hasLog("BOSS_PRESETS_AUTO hit target=5001 monster=1001 name=Boss A key=cz:101"), "hit log")
assert_true(env:hasLog("BOSS_PRESETS_AUTO applied key=cz:101 target=5001 monster=1001"), "applied log")
assert_equal(M.Store().l, "cz:101", "last applied key stored")
assert_equal(#env.timers, 0, "no timer left after apply")
-- Second hit on the same target does nothing.
env:hit(5001, 900)
assert_equal(#env.timers, 0, "same target not re-queued")
assert_equal(#env.runCalls, 1, "same target not re-applied")
-- New target of the same boss while the same preset is active is skipped.
env:addMonster(5002, 1001)
env:hit(5002, 900)
assert_equal(#env.timers, 0, "already active not queued")
assert_equal(#env.runCalls, 1, "already active not re-applied")
assert_true(env:hasLog("BOSS_PRESETS_AUTO skip key=cz:101 reason=already-active"), "already active log")

-- 2. No auto preset for the target keeps the current setup; another boss works.
env:reset({"cz:102"})
env:addMonster(5003, 1001)
env:hit(5003, 900)
assert_equal(#env.timers, 0, "no match: no timer")
assert_equal(#env.runCalls, 0, "no match: no apply")
assert_true(not env:hasLog("BOSS_PRESETS_AUTO hit"), "no match: no hit log")
env:addMonster(5004, 1002)
env:hit(5004, 900)
env:runTimer()
assert_equal(#env.runCalls, 1, "second boss applied")
assert_equal(env.runCalls[1].plan.key, "cz:102", "second boss key")

-- 3. Duplicate monster ids use catalog order and log candidates.
env:reset({"mvp:1001"})
env:addMonster(5010, 1001)
env:hit(5010, 900)
env:runTimer()
assert_equal(#env.runCalls, 1, "single candidate")
assert_equal(env.runCalls[1].plan.key, "mvp:1001", "only auto-enabled duplicate")
assert_true(not env:hasLog("candidates="), "single candidate not listed")

env:reset({"cz:101", "mvp:1001"})
env:addMonster(5011, 1001)
env:hit(5011, 900)
env:runTimer()
assert_equal(#env.runCalls, 1, "duplicate match applied once")
assert_equal(env.runCalls[1].plan.key, "cz:101", "first catalog entry wins")
assert_true(env:hasLog("candidates=cz:101,mvp:1001"), "candidates logged")

-- 4. Hits from other casters are ignored; our pet counts as ours.
env:reset({"cz:101"})
env:addMonster(5020, 1001)
env:hit(5020, 901)
assert_equal(#env.timers, 0, "other player's hit ignored")
assert_equal(#env.runCalls, 0, "other player's hit does not apply")
env:hit(5020, 902)
env:runTimer()
assert_equal(#env.runCalls, 1, "pet hit counts as hero hit")
assert_equal(env.runCalls[1].plan.key, "cz:101", "pet hit applied")

-- 5. Unresolved caster falls back to the locked target only.
env:reset({"cz:101"})
env:addMonster(5030, 1001)
env:hit(5030, 7777)
assert_equal(#env.timers, 0, "unresolved caster without lock ignored")
env.operateLock = 5030
env:hit(5030, 7777)
assert_equal(#env.timers, 1, "locked target accepted as ours")
env:runTimer()
assert_equal(#env.runCalls, 1, "locked target applied")
env.operateLock = nil

-- 6. Busy queue keeps only the latest target; dead pending target is dropped.
env:reset({"cz:101", "cz:102"})
env:addMonster(5040, 1001)
env:addMonster(5041, 1002)
env.busyFlag = true
M.Busy = function() return env.busyFlag end
env:hit(5040, 900)
assert_true(env:hasLog("queued key=cz:101 target=5040 reason=busy"), "first target queued")
assert_equal(env.timers[1].ms, 500, "queued poll delay")
env:runTimer()
assert_equal(#env.runCalls, 0, "busy: not applied yet")
assert_equal(#env.timers, 1, "busy: poll rescheduled")
env:hit(5041, 900)
assert_true(env:hasLog("queued key=cz:102 target=5041 reason=busy"), "latest target queued")
env.objects[5041]._hp = 0
env.busyFlag = false
env:runTimer()
assert_equal(#env.runCalls, 0, "dead pending target not applied")
assert_true(env:hasLog("drop key=cz:102 target=5041 reason=target-dead"), "dead pending dropped")
assert_equal(#env.timers, 0, "no timer after drop")
env:addMonster(5042, 1001)
env.busyFlag = true
env:hit(5042, 900)
env.busyFlag = false
env:runTimer()
assert_equal(#env.runCalls, 1, "pending applied once idle")
assert_equal(env.runCalls[1].plan.key, "cz:101", "pending preset applied")

-- 7. Absorb busy from the bridge keeps queued work waiting.
env:reset({"cz:101"})
M.Busy = env.realBusy
env:addMonster(5050, 1001)
env.absorbBusy = true
env:hit(5050, 900)
assert_equal(#env.timers, 1, "absorb busy: poll scheduled")
env:runTimer()
assert_equal(#env.runCalls, 0, "absorb busy: not applied")
env.absorbBusy = false
env:runTimer()
assert_equal(#env.runCalls, 1, "applied after absorb idle")

-- 8. Apply failure skips the target; a new target retries; battle blocks.
env:reset({"cz:101"})
env:addMonster(5060, 1001)
env.runMode = "fail"
env:hit(5060, 900)
env:runTimer()
assert_equal(#env.runCalls, 1, "failed apply attempted")
assert_true(env:hasLog("BOSS_PRESETS_AUTO failed key=cz:101 target=5060"), "failed log")
assert_equal(#env.timers, 0, "failure not retried")
env:hit(5060, 900)
assert_equal(#env.timers, 0, "same target not retried after failure")
env:addMonster(5061, 1001)
env.runMode = "ok"
env:hit(5061, 900)
env:runTimer()
assert_equal(#env.runCalls, 2, "new target retried")
assert_equal(M.Store().l, "cz:101", "new target applied ok")
M.SetAuto("cz:102", true)
env:addMonster(5062, 1002)
env.battleStarted = true
env:hit(5062, 900)
env:runTimer()
assert_equal(#env.runCalls, 2, "battle started blocks auto apply")
assert_true(env:hasLog("skip key=cz:102 reason=battle-started"), "battle started log")
assert_equal(#env.timers, 0, "battle skip leaves no timer")

-- 9. Manual Apply clears a queued auto switch.
env:reset({"cz:102"})
env:addMonster(5070, 1002)
env.busyFlag = true
M.Busy = function() return env.busyFlag end
env:hit(5070, 900)
assert_true(env:hasLog("queued key=cz:102 target=5070"), "queued before manual apply")
M.Apply()
assert_equal(#env.runCalls, 1, "manual apply ran")
assert_equal(env.runCalls[1].plan.key, "cz:101", "manual apply used selected boss")
env.busyFlag = false
env:runTimer()
assert_equal(#env.runCalls, 1, "queued auto apply cleared by manual apply")
assert_equal(M.Store().l, "cz:101", "manual apply wins")

-- 10. Disabled feature (guild gate) ignores hits; re-enable resets state.
env:reset({"cz:101"})
env:addMonster(5080, 1001)
env:setEnabled(false)
env:hit(5080, 900)
assert_equal(#env.timers, 0, "disabled: hit ignored")
assert_equal(#env.runCalls, 0, "disabled: no apply")
env:setEnabled(true)
env:hit(5080, 900)
env:runTimer()
assert_equal(#env.runCalls, 1, "re-enabled applies on next hit")
env:addMonster(5081, 1001)
env.busyFlag = true
M.Busy = function() return env.busyFlag end
env:hit(5081, 900)
env:setEnabled(false)
env:setEnabled(true)
env:clearTimers()
env.busyFlag = false
assert_equal(#env.runCalls, 1, "toggle clears queued pending work")

-- 11. No-target calls only log a small probe sample.
env:reset({"cz:101"})
env.logs = {}
for i = 1, 4 do
  env:hit(env.otherPlayer, 900)
end
assert_equal(#env.runCalls, 0, "player target never applies")
assert_equal(env:countLog("BOSS_PRESETS_AUTO probe"), 2, "probe capped at two logs")

-- 12. Character switch resets the session-applied key.
env:reset({"cz:101"})
env:addMonster(5090, 1001)
env:hit(5090, 900)
env:runTimer()
assert_equal(#env.runCalls, 1, "first character applied")
RoleInfoModel.playerData.playerId = 9002
M.SetAuto("cz:101", true)
env:addMonster(5091, 1001)
env:hit(5091, 900)
env:runTimer()
assert_equal(#env.runCalls, 2, "new character reapplies same preset")

return "BOSS PRESETS TARGET AUTO TESTS PASSED"
'''

print(L.execute(test_one))
