from pathlib import Path
from lupa import lua54

ROOT = Path(__file__).resolve().parents[1]
bridge = (ROOT / "src" / "bridge.lua").read_bytes()

L = lua54.LuaRuntime(encoding=None)
set_source = L.eval("function(s) bridgeSource = s end")
set_source(bridge)

test = r'''
local function assert_true(value, message)
  if not value then error(message or "assertion failed", 2) end
end

local function assert_equal(actual, expected, message)
  if actual ~= expected then
    error((message or "assertion failed") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
  end
end

local function includes(list, needle)
  for _, value in ipairs(list) do
    if string.find(tostring(value), needle, 1, true) then
      return true
    end
  end
  return false
end

local function attrEntry(level, attrType, value)
  return {shadow_type = 1, level = level, attr = {attr_type = attrType, attr_value = value}}
end

local function buffEntry(level, buffId)
  return {shadow_type = 2, level = level, buff = {buff_id = buffId}}
end

local function makeMove(uuid, pos, newPos, replace, entry)
  return {pos = pos, replace = replace, new = {uuid = uuid, pos = newPos, entry = entry}}
end

local function makeEnv(opts)
  opts = opts or {}
  local env = setmetatable({}, {__index = _G})
  env._G = env
  env.logs = {}
  env.rpcs = {}
  env.startCalls = 0
  env.schemeSwitchCalls = 0
  env.schemeSwitchArgs = {}
  env.attackModeSwitchCalls = 0
  env.dialogCalls = 0
  env.runCalls = 0
  env.editSlotSetCalls = 0
  env.rpcCalls = 0
  env.timers = {}
  env.timersHead = 1
  env.timersAdded = 0
  env.manualSession = opts.manualSession == true
  env.featureEnabled = opts.featureEnabled ~= false
  env.guildName = opts.guildName
  if env.guildName == nil and not opts.noGuild then
    env.guildName = "HorizOn"
  end
  if not opts.noRoleModel then
    env.RoleInfoModel = {
      playerData = {
        playerId = opts.playerId or 7001,
        name = "Tester",
        guildData = opts.noGuild and nil or {guildName = env.guildName, guildUUId = 42},
      },
    }
  end
  env.serverApply = opts.serverApply ~= false
  env.rpcError = opts.rpcError == true
  env.applyOk = opts.applyOk ~= false
  env.attackStatus = opts.attackStatus == true
  env.switchBehavior = opts.switchBehavior or "apply"
  env.absorbByKey = {}
  env.lastAppliedKey = nil
  env.runeByKey = {}
  env.originalFinishCalled = false
  env.requireCalls = {}
  env.require = function(name)
    table.insert(env.requireCalls, name)
    return {}
  end

  env.XHBattleMain = {
    AddTimer = function(self, ms, fn)
      env.timersAdded = env.timersAdded + 1
      env.timers[env.timersAdded] = {ms = ms, fn = fn}
    end,
  }
  env.AlertController = {
    ShowTips = function() env.dialogCalls = env.dialogCalls + 1 end,
    ShowPopup = function() env.dialogCalls = env.dialogCalls + 1 end,
  }
  env.SchemeController = {
    CheckAllCondition = function(self, schemeId, slotId)
      env.schemeSwitchCalls = env.schemeSwitchCalls + 1
      table.insert(env.schemeSwitchArgs, {schemeId = schemeId, slotId = slotId})
      if "error" == env.switchBehavior then
        error("mock switch failure")
      end
      if "apply" == env.switchBehavior then
        for id, data in pairs(env.slots) do
          if 0 == slotId or id == slotId then
            data.caseID = schemeId
          end
        end
      end
    end,
  }
  env.CONST = {Scheme = {Type = {Talent = "Talent", Sky = "Sky", All = "All", Equip = "Equip", Card = "Card"}}}
  env.talentSchemes = {}
  env.changeCalls = {}
  env.changeResult = true
  env.SchemeModel = {
    schemeMap = {},
    GetSchemeListByType = function(self, schemeType)
      if schemeType == env.CONST.Scheme.Type.Talent then
        return env.talentSchemes
      end
      return {}
    end,
  }
  env.SchemeController = {
    CheckAllCondition = function(self, schemeId, slotId)
      env.schemeSwitchCalls = env.schemeSwitchCalls + 1
      table.insert(env.schemeSwitchArgs, {schemeId = schemeId, slotId = slotId})
    end,
    ChangeScheme = function(self, schemeType, schemeId, groupId, isShowTip, refineChangeStatus)
      table.insert(env.changeCalls, {
        schemeType = schemeType, schemeId = schemeId, groupId = groupId,
        isShowTip = isShowTip, refineChangeStatus = refineChangeStatus,
      })
      return env.changeResult
    end,
  }

  env.slots = opts.slots or {
    [4] = {caseID = 100, equipUUID = "eq4"},
    [5] = {caseID = 100, equipUUID = "eq5"},
    [6] = {caseID = 100, equipUUID = ""},
    [7] = {caseID = 100, equipUUID = ""},
    [8] = {caseID = 100, equipUUID = ""},
    [9] = {caseID = 100, equipUUID = ""},
    [10] = {caseID = 100, equipUUID = ""},
  }
  env.cultivate = {
    attackStatus = false,
    currentSelectStarCoreUUID = nil,
    currentSelectCandidatePos = nil,
    currentSelectOwnedPos = nil,
  }
  env.SkyStarModel = {
    currentEditSlotId = opts.currentEditSlotId or 4,
    GetSkyStarSlotDataBySlotId = function(self, slotId) return env.slots[slotId] end,
    GetCultivateData = function(self) return env.cultivate end,
    SetCurrentEditSlotId = function(self, slotId)
      env.SkyStarModel.currentEditSlotId = slotId
      env.editSlotSetCalls = env.editSlotSetCalls + 1
    end,
  }
  env.gear = {}
  env.pending = {}
  env.plans = {}
  env.nextCalls = {}
  env.SkyStarController = {
    ReqUseAtkSkyStar = function(self)
      env.attackModeSwitchCalls = env.attackModeSwitchCalls + 1
    end,
    ReqSkyStarAffix = function(self, replace)
      env.rpcCalls = env.rpcCalls + 1
      local slotId = env.SkyStarModel.currentEditSlotId
      local call = {
        slotId = slotId,
        replace = replace,
        uuid = env.cultivate.currentSelectStarCoreUUID,
        candidatePos = env.cultivate.currentSelectCandidatePos,
        ownedPos = env.cultivate.currentSelectOwnedPos,
      }
      table.insert(env.rpcs, call)
      if env.rpcError then error("mock rpc failure") end
      local queue = env.pending[slotId]
      if not queue or not queue[1] then error("no pending move for slot " .. tostring(slotId)) end
      local move = queue[1]
      if call.uuid ~= move.new.uuid or call.candidatePos ~= move.new.pos or call.ownedPos ~= move.pos then
        error("selection mismatch for slot " .. tostring(slotId))
      end
      if env.serverApply then
        table.remove(queue, 1)
        env.gear[slotId].entryAttrs[move.pos] = move.new.entry
      end
    end,
  }
  env.SkyStarHelper = {
    CheckIsActiveSkyStar = function(slotId)
      local slot = env.slots[slotId]
      return nil ~= slot and nil ~= slot.equipUUID and "" ~= slot.equipUUID
    end,
  }
  env.BagMainModel = {
    slotItemList = setmetatable({}, {__index = function(_, slotId)
      local slot = env.slots[slotId]
      if nil ~= slot and nil ~= slot.equipUUID and "" ~= slot.equipUUID then
        return true
      end
      return nil
    end}),
    GetSlotItem = function(self, slotId)
      local gear = env.gear[slotId]
      if not gear then return nil end
      return {
        GetSkyStarInfo = function()
          return {entryAttrs = gear.entryAttrs, basicAttrs = gear.basicAttrs or {}}
        end,
      }
    end,
  }
  env.GameSettings = {EquipForgeAssemblyTypeSort = {4, 5, 6, 7, 8, 9, 10}}
  env.auto = {
    SlotKey = function(slotId)
      if 6 == slotId and env.attackStatus then
        return "6a"
      end
      return tostring(slotId)
    end,
    Planned = function(slotKey, schemeId) return env.plans[slotKey .. ":" .. tostring(schemeId)] end,
    Settings = function() return {q = {[1] = true, [2] = true}, h = true, s = true, f = true} end,
    State = function(slotId) return {slot = slotId} end,
    NextMove = function(state, list, settings)
      env.nextCalls[#env.nextCalls + 1] = {slot = state.slot, list = list, settings = settings}
      local queue = env.pending[state.slot]
      if queue and queue[1] then return queue[1] end
      return nil
    end,
    Session = function() return env.manualSession and {} or nil end,
    Start = function()
      env.startCalls = env.startCalls + 1
      return true
    end,
  }
  env.BRTNW = {
    Log = function(msg) table.insert(env.logs, tostring(msg)) end,
    Feature = function(id)
      if id == "apocalypse_auto_transfer" then
        return {active = true, enabled = env.featureEnabled}
      end
      return nil
    end,
    BossPresets = {
      Run = function(plan, options)
        env.runCalls = env.runCalls + 1
        local session = {ok = env.applyOk, running = false, marker = plan and plan.marker}
        if session.ok then
          env.lastAppliedKey = plan and plan.key or nil
        end
        if options and options.onFinish then options.onFinish(session) end
        return session
      end,
      Absorb = function(key)
        return env.absorbByKey[key]
      end,
      Rune = function(key)
        return env.runeByKey[key]
      end,
      Store = function()
        return {l = env.lastAppliedKey}
      end,
    },
    ApocalypseAuto = env.auto,
  }

  function env:setAbsorb(key, schemeId)
    self.absorbByKey[key] = schemeId
  end
  function env:addPlan(slotId, schemeId, list)
    local slotKey = self.auto and self.auto.SlotKey(slotId) or tostring(slotId)
    self.plans[slotKey .. ":" .. tostring(schemeId)] = list
  end
  function env:addGear(slotId, entries)
    self.gear[slotId] = {entryAttrs = entries or {}, basicAttrs = {}}
  end
  function env:addMove(slotId, move)
    self.pending[slotId] = self.pending[slotId] or {}
    table.insert(self.pending[slotId], move)
  end
  function env:addRuneScheme(id, name, unlocked)
    self.talentSchemes[#self.talentSchemes + 1] = {
      id = id,
      name = name,
      unlock = unlocked ~= false,
      schoolConfig = {Id = id, Type = self.CONST.Scheme.Type.Talent},
      GetName = function(self2) return self2.name end,
      GetUnLockStatus = function(self2) return self2.unlock end,
    }
  end
  function env:setRune(key, name)
    self.runeByKey[key] = name
  end
  function env:installBridge()
    local chunk, err = load(bridgeSource, "@bridge", "t", self)
    assert(chunk, err)
    local install = chunk()
    assert(type(install) == "function")
    return install()
  end
  function env:drain(max)
    local count = 0
    max = max or 800
    while self.timersHead <= self.timersAdded and count < max do
      local timer = self.timers[self.timersHead]
      self.timers[self.timersHead] = nil
      self.timersHead = self.timersHead + 1
      count = count + 1
      timer.fn()
    end
    return count
  end
  function env:apply(plan, options)
    local session = self.BRTNW.BossPresets.Run(plan or {marker = 7}, options)
    self:drain()
    return session
  end

  return env
end

-- 1. Basic successful apply: one transfer, silent, scheme unchanged.
do
  local env = makeEnv()
  env:addPlan(4, 100, {"a201"})
  local old = attrEntry(5, 202, 50)
  local new = attrEntry(10, 201, 100)
  env:addGear(4, {old})
  env:addMove(4, makeMove("u1", 1, 1, true, new))

  assert_true(env:installBridge(), "bridge should install")
  local session = env:apply({marker = 7}, {onFinish = function(s) s.finished = true end})
  assert_true(session.finished == true, "original onFinish must run")
  assert_equal(session.marker, 7, "original result must be preserved")
  assert_equal(env.rpcCalls, 1, "one RPC expected")
  assert_equal(env.startCalls, 0, "ApocalypseAuto.Start must not be called")
  assert_equal(env.schemeSwitchCalls, 0, "scheme must not be switched")
  assert_equal(env.dialogCalls, 0, "no dialogs expected")
  assert_equal(env.rpcs[1].slotId, 4, "slot id")
  assert_equal(env.rpcs[1].replace, true, "replace flag")
  assert_equal(env.rpcs[1].uuid, "u1", "selected core uuid")
  assert_equal(env.rpcs[1].candidatePos, 1, "candidate position")
  assert_equal(env.rpcs[1].ownedPos, 1, "owned position")
  assert_true(env.gear[4].entryAttrs[1] == new, "target gear entry must be updated")
  assert_equal(env.slots[4].caseID, 100, "active scheme must stay")
  assert_true(includes(env.logs, "BOSS_PRESETS_ABSORB start scheme=100"), "start log")
  assert_true(includes(env.logs, "BOSS_PRESETS_ABSORB done scheme=100 moves=1"), "finish log")
  assert_true(includes(env.logs, "BOSS_PRESETS_ABSORB verify slot=4 ok=1"), "verify log")
  assert_true(includes(env.logs, "verify=ok"), "verify ok log")
  assert_true(includes(env.requireCalls, "MainGame/UI/Module/SkyStar/Model/SkyStarHelper"), "SkyStarHelper must be loaded")
  assert_true(includes(env.requireCalls, "MainGame/UI/Module/SkyStar/Controller/SkyStarController"), "SkyStarController must be loaded")
  assert_true(includes(env.requireCalls, "MainGame/UI/Module/BagMain/Model/BagMainModel"), "BagMainModel must be loaded")
  assert_true(not includes(env.requireCalls, "MainGame/UI/Module/Scheme/Controller/SchemeController"), "SchemeController must not be required")
end

-- 2. Multiple slots and multiple moves per slot.
do
  local env = makeEnv()
  local new1 = attrEntry(10, 201, 100)
  local new2 = buffEntry(8, 301)
  local new3 = attrEntry(12, 202, 200)
  env:addPlan(4, 100, {"a201", "b301"})
  env:addPlan(5, 100, {"a202"})
  env:addGear(4, {attrEntry(5, 202, 50), attrEntry(6, 203, 60)})
  env:addGear(5, {attrEntry(5, 204, 70)})
  env:addMove(4, makeMove("u1", 1, 1, true, new1))
  env:addMove(4, makeMove("u2", 2, 2, true, new2))
  env:addMove(5, makeMove("u3", 1, 1, true, new3))

  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 3, "three moves across two slots")
  assert_equal(env.rpcs[1].slotId, 4)
  assert_equal(env.rpcs[2].slotId, 4)
  assert_equal(env.rpcs[3].slotId, 5)
  assert_true(env.editSlotSetCalls >= 1, "edit slot must be moved to slot 5")
  assert_true(env.gear[4].entryAttrs[1] == new1)
  assert_true(env.gear[4].entryAttrs[2] == new2)
  assert_true(env.gear[5].entryAttrs[1] == new3)
  assert_true(includes(env.logs, "done scheme=100 moves=3"))
end

-- 3. Failed Apply: no transfer and original onFinish still runs.
do
  local env = makeEnv({applyOk = false})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  local session = env:apply(nil, {onFinish = function(s) env.originalFinishCalled = true end})
  assert_true(env.originalFinishCalled, "original onFinish must run on failure")
  assert_equal(session.ok, false)
  assert_equal(env.rpcCalls, 0, "no RPC after failed apply")
  assert_true(not includes(env.logs, "BOSS_PRESETS_ABSORB"), "no absorb log after failed apply")
end

-- 4. Feature disabled: silently skipped.
do
  local env = makeEnv({featureEnabled = false})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 0, "no RPC while feature disabled")
  assert_true(includes(env.logs, "feature disabled"))
end

-- 5. Manual Apocalypse Auto session already running: skip instead of colliding.
do
  local env = makeEnv({manualSession = true})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 0, "no RPC while manual Auto is running")
  assert_true(includes(env.logs, "Apocalypse Auto is running"))
end

-- 6. No plan for the active scheme: skip.
do
  local env = makeEnv()
  env:addGear(4, {attrEntry(5, 202, 50)})
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 0)
  assert_true(includes(env.logs, "no plan for scheme 100"))
end

-- 7. No active scheme: skip.
do
  local env = makeEnv({slots = {
    [4] = {caseID = 0, equipUUID = "eq4"},
    [5] = {caseID = 0, equipUUID = "eq5"},
    [6] = {caseID = 0, equipUUID = ""},
    [7] = {caseID = 0, equipUUID = ""},
    [8] = {caseID = 0, equipUUID = ""},
    [9] = {caseID = 0, equipUUID = ""},
    [10] = {caseID = 0, equipUUID = ""},
  }})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 0)
  assert_true(includes(env.logs, "no active scheme"))
end

-- 8. Fallback active scheme when currentEditSlotId has no case.
do
  local env = makeEnv({currentEditSlotId = 9})
  env.slots[9] = {caseID = 0, equipUUID = ""}
  env.slots[4] = {caseID = 100, equipUUID = "eq4"}
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 1)
  assert_true(includes(env.logs, "start scheme=100"))
  assert_equal(env.editSlotSetCalls, 1, "slot must be selected for the transfer")
  assert_equal(env.SkyStarModel.currentEditSlotId, 4)
end

-- 9. Timeout: RPC does not update model, retries then continues other slots.
do
  local env = makeEnv({serverApply = false})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 3, "initial send plus two retries")
  assert_true(includes(env.logs, "retry slot=4 attempt=1 timeout"))
  assert_true(includes(env.logs, "move failed slot=4 timeout pos=1"))
  assert_true(includes(env.logs, "done scheme=100 moves=3 failed=1"), "done log")
  assert_true(includes(env.logs, "BOSS_PRESETS_ABSORB verify slot=4 ok=0"), "verify mismatch slot log")
  assert_true(includes(env.logs, "verify=mismatch slots=4"), "verify mismatch summary")
  assert_equal(env.timersHead, env.timersAdded + 1, "timer queue must be empty after timeout")
end

-- 10. RPC failure: retries, logs, and still finishes remaining slots.
do
  local env = makeEnv({rpcError = true})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 3, "three RPC attempts")
  assert_true(includes(env.logs, "ReqSkyStarAffix"))
  assert_true(includes(env.logs, "move failed slot=4 ReqSkyStarAffix"))
  assert_true(includes(env.logs, "done scheme=100 moves=0 failed=1"))
end

-- 11. Installing twice must not wrap Run twice.
do
  local env = makeEnv()
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  local firstRun = env.BRTNW.BossPresets.Run
  assert_true(env:installBridge())
  assert_true(env.BRTNW.BossPresets.Run == firstRun, "Run must not be wrapped twice")
  assert_true(env.BRTNW.BossPresets.__BRTNW_ABSORB_AFTER_BOSS_V4 == true)
  env:apply()
  assert_equal(env.rpcCalls, 1)
end

-- 12. A second Apply while the background transfer is running is skipped, not duplicated.
do
  local env = makeEnv()
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  local session = env.BRTNW.BossPresets.Run({marker = 1}, {})
  -- do not drain yet: the 200 ms start timer is queued, runner starts after it.
  local before = #env.logs
  env.BRTNW.BossPresets.Run({marker = 2}, {})
  -- drain both starts and the transfer
  env:drain()
  assert_equal(env.rpcCalls, 1)
  assert_true(includes(env.logs, "already running") or includes(env.logs, "done scheme=100 moves=1"))
  assert_equal(env.startCalls, 0)
end

-- 13. Per-Boss-Preset Absorb plan: uses current scheme, no switch, custom list.
do
  local env = makeEnv()
  env:setAbsorb("bossA", {
    p = {["4"] = {"a701"}},
    q = {["2"] = true, ["3"] = true, ["4"] = true, ["5"] = true, ["6"] = true},
    h = true, s = true, f = true,
  })
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u701", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 8})
  assert_equal(env.rpcCalls, 1, "configured plan transfer must run")
  assert_equal(env.rpcs[1].slotId, 4, "transfer slot")
  assert_equal(env.nextCalls[1].list[1], "a701", "custom trait list used")
  assert_equal(env.slots[4].caseID, 100, "current scheme must stay unchanged")
  assert_equal(env.schemeSwitchCalls, 0, "scheme must not be switched")
  assert_true(includes(env.logs, "start scheme=100 configured=1"), "start log")
  assert_true(includes(env.logs, "done scheme=100 moves=1"), "finish log")
  assert_true(not includes(env.logs, "switch"), "no switch log expected")
  assert_equal(env.startCalls, 0, "ApocalypseAuto.Start must not be called")
  assert_equal(env.dialogCalls, 0, "no dialogs expected")
end

-- 14. Custom plan quality filter and toggles override global Auto settings.
do
  local env = makeEnv()
  env:setAbsorb("bossA", {
    p = {["4"] = {"a401"}},
    q = {["2"] = true, ["3"] = true, ["4"] = false, ["5"] = false, ["6"] = true},
    h = false, s = false, f = true,
  })
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u401", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 9})
  assert_equal(env.rpcCalls, 1)
  local settings = env.nextCalls[1].settings
  assert_equal(settings.h, false, "h override")
  assert_equal(settings.s, false, "s override")
  assert_equal(settings.f, true, "f override")
  assert_equal(settings.q[2], true, "quality 2 allowed")
  assert_equal(settings.q[3], true, "quality 3 allowed")
  assert_equal(settings.q[6], true, "quality 6 allowed")
  assert_equal(settings.q[4], nil, "quality 4 filtered")
  assert_equal(settings.q[5], nil, "quality 5 filtered")
  assert_equal(settings.q[1], nil, "global quality 1 not inherited")
  assert_equal(env.nextCalls[1].list[1], "a401", "custom list")
end

-- 15. Custom plan slots use the custom list; other slots fall back to the global Auto plan.
do
  local env = makeEnv()
  env:setAbsorb("bossA", {p = {["4"] = {"a401"}}})
  env:addPlan(4, 100, {"aGlobal4"})
  env:addPlan(5, 100, {"aGlobal5"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addGear(5, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u4", 1, 1, true, attrEntry(10, 201, 100)))
  env:addMove(5, makeMove("u5", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 10})
  assert_equal(env.rpcCalls, 2, "configured slot plus fallback slot transfer")
  assert_equal(env.rpcs[1].slotId, 4, "slot 4 transfer")
  assert_equal(env.rpcs[1].replace, true, "slot 4 replace flag")
  assert_equal(env.rpcs[2].slotId, 5, "slot 5 fallback transfer")
  local slot4List, slot5List
  for _, call in ipairs(env.nextCalls) do
    if call.slot == 4 then slot4List = call.list end
    if call.slot == 5 then slot5List = call.list end
  end
  assert_equal(slot4List[1], "a401", "custom list used for slot 4")
  assert_equal(slot5List[1], "aGlobal5", "global list used for slot 5")
  assert_equal(env.nextCalls[1].slot, 4, "slot 4 checked first")
  assert_true(includes(env.logs, "done scheme=100 moves=2"), "done log")
end

-- 16. Configured plan with no work still finishes with moves=0, not skipped.
do
  local env = makeEnv()
  env:setAbsorb("bossA", {p = {["4"] = {"a401"}}})
  env:addGear(4, {attrEntry(5, 202, 50)})
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 11})
  assert_equal(env.rpcCalls, 0, "no move available")
  assert_equal(env.slots[4].caseID, 100, "scheme stays current")
  assert_true(includes(env.logs, "start scheme=100 configured=1"), "configured start")
  assert_true(includes(env.logs, "done scheme=100 moves=0"), "done log with zero moves")
end

-- 17. Absorb plan is per Boss Preset key: another key falls back to global Auto plan.
do
  local env = makeEnv()
  env:setAbsorb("bossA", {p = {["4"] = {"aForA"}}})
  env:addPlan(4, 100, {"aGlobal"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u100", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply({key = "bossB", marker = 12})
  assert_equal(env.rpcCalls, 1, "fallback transfer runs")
  assert_equal(env.nextCalls[1].list[1], "aGlobal", "global plan list used")
  assert_equal(env.slots[4].caseID, 100, "scheme stays active")
  assert_true(includes(env.logs, "start scheme=100 configured=0"), "fallback start log")
end

-- 18. Empty/invalid plan table falls back to global Auto plan.
do
  local env = makeEnv()
  env:setAbsorb("bossA", {p = {["4"] = {}}, q = {["2"] = true}})
  env:addPlan(4, 100, {"aGlobal"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u100", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 13})
  assert_equal(env.rpcCalls, 1, "fallback transfer runs")
  assert_equal(env.nextCalls[1].list[1], "aGlobal", "global plan list used")
  assert_true(includes(env.logs, "start scheme=100 configured=0"), "fallback start log")
end

-- 19. Off-hand/attack mode 6a: custom 6a plan used and attack mode not switched.
do
  local env = makeEnv({attackStatus = true})
  env.slots[6] = {caseID = 100, equipUUID = "eq6"}
  env:setAbsorb("bossA", {p = {["6a"] = {"a6a"}}})
  env:addGear(6, {attrEntry(5, 202, 50)})
  env:addMove(6, makeMove("u6a", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 14})
  assert_equal(env.rpcCalls, 1, "transfer must use 6a plan")
  assert_equal(env.rpcs[1].slotId, 6, "slot 6 transfer")
  assert_equal(env.nextCalls[1].list[1], "a6a", "custom 6a list")
  assert_true(env.attackStatus == true, "attack mode must remain as before")
  assert_equal(env.attackModeSwitchCalls, 0, "bridge must not call ReqUseAtkSkyStar")
  assert_equal(env.slots[6].caseID, 100, "scheme must stay unchanged")
  assert_true(includes(env.logs, "done scheme=100 moves=1"), "finish log")
end

-- 20. Slot 6 and 6a share one configured list whichever mode the game reports.
do
  local env = makeEnv({attackStatus = true})
  env.slots[6] = {caseID = 100, equipUUID = "eq6"}
  env:setAbsorb("bossA", {p = {["6"] = {"a6shared"}}})
  env:addGear(6, {attrEntry(5, 202, 50)})
  env:addMove(6, makeMove("u6alt", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 15})
  assert_equal(env.rpcCalls, 1, "slot 6 must use the alternate configured key")
  assert_equal(env.nextCalls[1].list[1], "a6shared", "slot 6 shared list")
end

-- 21. A new Apply replaces an active absorb run instead of being skipped.
do
  local env = makeEnv()
  env:setAbsorb("bossA", {p = {["4"] = {"aA"}}})
  env:setAbsorb("bossB", {p = {["4"] = {"aB"}}})
  local new1 = attrEntry(10, 201, 100)
  local new2 = attrEntry(11, 202, 150)
  env:addGear(4, {attrEntry(5, 203, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, new1))
  assert_true(env:installBridge())
  env.BRTNW.BossPresets.Run({key = "bossA", marker = 1}, {})
  -- Run only the start timer and the first step so the first transfer is pending.
  for _ = 1, 2 do
    local timer = env.timers[env.timersHead]
    env.timers[env.timersHead] = nil
    env.timersHead = env.timersHead + 1
    timer.fn()
  end
  assert_equal(env.rpcCalls, 1, "first apply sent its move")
  env:addMove(4, makeMove("u2", 2, 2, true, new2))
  env.BRTNW.BossPresets.Run({key = "bossB", marker = 2}, {})
  env:drain()
  assert_equal(env.rpcCalls, 2, "second apply must run after replacing the first")
  assert_equal(env.rpcs[2].uuid, "u2", "second preset transfer sent")
  assert_true(includes(env.logs, "replacing active run"), "replacement logged")
  local lastList
  for _, call in ipairs(env.nextCalls) do
    if call.slot == 4 and call.list[1] == "aB" then lastList = call.list end
  end
  assert_true(lastList ~= nil, "second preset list used")
end

-- 22. Guild gate blocks Absorb-after-Boss for non-HorizOn, missing, and wrong-case guilds.
do
  for _, opts in ipairs({ {guildName = "OtherGuild"}, {guildName = "horizon"}, {guildName = "HorizOn2"},
    {guildName = ""}, {noGuild = true}, {noRoleModel = true} }) do
    local env = makeEnv(opts)
    env:addPlan(4, 100, {"a201"})
    env:addGear(4, {attrEntry(5, 202, 50)})
    env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
    assert_true(env:installBridge())
    env:apply()
    assert_equal(env.rpcCalls, 0, "blocked guild must not transfer")
    assert_true(includes(env.logs, "GUILD_GATE allowed=0"), "blocked gate log")
    assert_true(includes(env.logs, "BOSS_PRESETS_ABSORB skipped: guild not allowed"), "blocked absorb log")
  end
end

-- 23. Guild gate allows exact HorizOn (trimmed) and skips when guild changes mid-run.
do
  local env = makeEnv({guildName = "  HorizOn  "})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 1, "trimmed exact guild name allowed")
  assert_true(includes(env.logs, "GUILD_GATE allowed=1 guild=HorizOn"), "allowed gate log")
end

do
  local env = makeEnv()
  env:setAbsorb("bossA", {p = {["4"] = {"a4"}, ["5"] = {"a5"}}})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addGear(5, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u4", 1, 1, true, attrEntry(10, 201, 100)))
  env:addMove(5, makeMove("u5", 1, 1, true, attrEntry(11, 202, 100)))
  local originalRpc = env.SkyStarController.ReqSkyStarAffix
  env.SkyStarController.ReqSkyStarAffix = function(self, replace)
    originalRpc(self, replace)
    env.RoleInfoModel.playerData.guildData.guildName = "OtherGuild"
  end
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 16})
  assert_equal(env.rpcCalls, 1, "running absorb must stop after guild change")
  assert_true(includes(env.logs, "GUILD_GATE allowed=0 guild=OtherGuild"), "mid-run block logged")
  assert_true(includes(env.logs, "BOSS_PRESETS_ABSORB skipped"), "mid-run skip logged")
end

-- 24. Gate becomes allowed when a live RoleInfoModel appears later.
do
  local env = makeEnv({noRoleModel = true})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 0, "no model blocks")
  env.RoleInfoModel = {playerData = {playerId = 7001, name = "Tester",
    guildData = {guildName = "HorizOn", guildUUId = 42}}}
  env.BRTNW.BossPresets.Run({marker = 17}, {})
  env:drain()
  assert_equal(env.rpcCalls, 1, "later live model allows transfer")
  assert_true(includes(env.logs, "GUILD_GATE allowed=1 guild=HorizOn"), "allowed after model load")
end

-- 24b. Extra playerId 60016915 is allowed outside HorizOn with or without a guild.
do
  for _, opts in ipairs({ {guildName = "OtherGuild"}, {guildName = ""}, {noGuild = true} }) do
    opts.playerId = 60016915
    local env = makeEnv(opts)
    env:addPlan(4, 100, {"a201"})
    env:addGear(4, {attrEntry(5, 202, 50)})
    env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
    assert_true(env:installBridge())
    env:apply()
    assert_equal(env.rpcCalls, 1, "extra playerId allowed regardless of guild")
    local shown = (opts.guildName ~= nil and opts.guildName ~= "") and opts.guildName or "<none>"
    assert_true(includes(env.logs, "GUILD_GATE allowed=1 guild=" .. shown
      .. " playerId=60016915"), "extra playerId allowed gate log")
  end
end

do
  local env = makeEnv({guildName = "OtherGuild", playerId = 7001})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 0, "other playerId outside HorizOn stays blocked")
  assert_true(includes(env.logs, "GUILD_GATE allowed=0"), "blocked gate log")

  local noModel = makeEnv({noRoleModel = true, playerId = 60016915})
  assert_true(noModel:installBridge())
  assert_true(includes(noModel.logs, "GUILD_GATE allowed=0"), "extra playerId blocked until model loads")
end

do
  local env = makeEnv({guildName = "OtherGuild", playerId = 60016915})
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  local originalRpc = env.SkyStarController.ReqSkyStarAffix
  local calls = 0
  env.SkyStarController.ReqSkyStarAffix = function(self, replace)
    originalRpc(self, replace)
    calls = calls + 1
    if calls == 1 then
      env.RoleInfoModel.playerData.playerId = 7001
    end
  end
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcCalls, 1, "switching away from extra playerId stops absorb")
  assert_true(includes(env.logs, "GUILD_GATE allowed=0 guild=OtherGuild playerId=7001"),
    "extra playerId revoked after character switch")
end

-- 25. Higher-quality weapon is processed before lower-quality weapon (red first).
do
  local env = makeEnv({
    currentEditSlotId = 5,
    slots = {
      [5] = {caseID = 100, equipUUID = "eq5"},
      [6] = {caseID = 100, equipUUID = "eq6"},
    },
  })
  env.ItemConfig = {w5 = {Quality = 5}, w6 = {Quality = 6}}
  env:addGear(5, {attrEntry(1, 1, 1)})
  env:addGear(6, {attrEntry(1, 1, 1)})
  local baseGetSlotItem = env.BagMainModel.GetSlotItem
  local itemIds = {[5] = "w5", [6] = "w6"}
  env.BagMainModel.GetSlotItem = function(self, slotId)
    local item = baseGetSlotItem(self, slotId)
    if item and itemIds[slotId] then
      return {item_id = itemIds[slotId], GetSkyStarInfo = function() return item:GetSkyStarInfo() end}
    end
    return item
  end
  env:addPlan(5, 100, {"a201"})
  env:addPlan(6, 100, {"a201"})
  env:addMove(5, makeMove("u5", 1, 1, true, attrEntry(10, 201, 100)))
  env:addMove(6, makeMove("u6", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply()
  assert_equal(env.rpcs[1].slotId, 6, "red/higher quality weapon must be processed first")
  assert_equal(env.rpcs[2].slotId, 5, "lower quality weapon processed second")
  assert_true(includes(env.logs, "weapon priority order=4,6,5,7,8,9,10"), "weapon order log")
  assert_true(includes(env.logs, "quality5=5 quality6=6 swapped=1"), "weapon quality log")
end

-- 26. AbsorbBusy is true while the delayed start is scheduled or a run is active.
do
  local env = makeEnv()
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge(), "bridge should install")
  local busy = env.BRTNW.BossPresets.AbsorbBusy
  assert_true(type(busy) == "function", "AbsorbBusy must be exposed")
  assert_true(busy() == false, "idle before any apply")
  local session = env.BRTNW.BossPresets.Run({marker = 1}, {})
  assert_true(session.ok == true, "run ok")
  assert_true(busy() == true, "busy while absorb start is scheduled")
  env:drain()
  assert_true(busy() == false, "idle after absorb finished")
end

-- 27. Rune preset names are listed from the live game scheme model.
do
  local env = makeEnv()
  env:addRuneScheme(1, "Preset A")
  env:addRuneScheme(2, "7ช/7ล")
  assert_true(env:installBridge())
  local names = env.BRTNW.BossPresets.RunePresets()
  assert_equal(#names, 2, "two rune presets")
  assert_equal(names[1], "Preset A", "first rune preset")
  assert_equal(names[2], "7ช/7ล", "second rune preset")
end

-- 28. Rune switch runs last, after Absorb finishes, with silent flags.
do
  local env = makeEnv()
  env:addRuneScheme(1, "Preset A")
  env:addRuneScheme(2, "Preset B")
  env:setRune("bossA", "Preset B")
  env:setAbsorb("bossA", {p = {["4"] = {"a701"}}})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u701", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 18})
  assert_equal(#env.changeCalls, 1, "one rune switch")
  assert_equal(env.changeCalls[1].schemeType, env.CONST.Scheme.Type.Talent, "runes use Talent scheme type")
  assert_equal(env.changeCalls[1].schemeId, 2, "target scheme id")
  assert_equal(env.changeCalls[1].groupId, nil, "no scheme group")
  assert_equal(env.changeCalls[1].isShowTip, false, "silent rune switch")
  assert_equal(env.changeCalls[1].refineChangeStatus, false, "no refine status")
  local absorbAt, runeAt
  for i, line in ipairs(env.logs) do
    if string.find(line, "BOSS_PRESETS_ABSORB done", 1, true) and not absorbAt then absorbAt = i end
    if string.find(line, "BOSS_PRESETS_RUNE done", 1, true) and not runeAt then runeAt = i end
  end
  assert_true(absorbAt ~= nil and runeAt ~= nil, "absorb and rune logs present")
  assert_true(absorbAt < runeAt, "rune runs after absorb")
  assert_true(includes(env.logs, "BOSS_PRESETS_RUNE done key=bossA name=Preset B id=2"), "rune done log")
end

-- 29. Rune still switches when Absorb is skipped because no plan is configured.
do
  local env = makeEnv()
  env:addRuneScheme(1, "Preset A")
  env:setRune("bossA", "Preset A")
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 19})
  assert_equal(#env.changeCalls, 1, "rune switch without absorb plan")
  assert_true(includes(env.logs, "no plan for scheme 100"), "absorb skipped log")
  assert_true(includes(env.logs, "BOSS_PRESETS_RUNE done key=bossA name=Preset A id=1"), "rune done log")
end

-- 30. Missing game preset keeps current runes and logs skip.
do
  local env = makeEnv()
  env:addRuneScheme(1, "Preset A")
  env:setRune("bossA", "Gone")
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 20})
  assert_equal(#env.changeCalls, 0, "missing preset must not switch")
  assert_true(includes(env.logs, "BOSS_PRESETS_RUNE skip key=bossA name=Gone reason=preset-missing"),
    "missing preset log")
end

-- 31. Locked game preset keeps current runes without calling the controller.
do
  local env = makeEnv()
  env:addRuneScheme(2, "Locked", false)
  env:setRune("bossA", "Locked")
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 21})
  assert_equal(#env.changeCalls, 0, "locked preset must not switch")
  assert_true(includes(env.logs, "BOSS_PRESETS_RUNE skip key=bossA name=Locked reason=locked"),
    "locked preset log")
end

-- 32. Guild gate blocks rune switching too.
do
  local env = makeEnv({guildName = "OtherGuild"})
  env:addRuneScheme(1, "Preset A")
  env:setRune("bossA", "Preset A")
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 22})
  assert_equal(#env.changeCalls, 0, "blocked guild must not switch runes")
  assert_true(includes(env.logs, "GUILD_GATE allowed=0"), "guild gate log")
  assert_true(not includes(env.logs, "BOSS_PRESETS_RUNE done"), "no rune done while blocked")
end

-- 33. Hotkey keys use the same Rune lookup and switching path.
do
  local env = makeEnv()
  env:addRuneScheme(1, "Preset A")
  env:setRune("hk:1", "Preset A")
  assert_true(env:installBridge())
  env:apply({key = "hk:1", marker = 23})
  assert_equal(#env.changeCalls, 1, "hotkey rune switch")
  assert_true(includes(env.logs, "BOSS_PRESETS_RUNE done key=hk:1 name=Preset A id=1"),
    "hotkey rune log")
end

-- 34. Rune still runs after Absorb ends with failed moves.
do
  local env = makeEnv({rpcError = true})
  env:addRuneScheme(1, "Preset A")
  env:setRune("bossA", "Preset A")
  env:addPlan(4, 100, {"a201"})
  env:addGear(4, {attrEntry(5, 202, 50)})
  env:addMove(4, makeMove("u1", 1, 1, true, attrEntry(10, 201, 100)))
  assert_true(env:installBridge())
  env:apply({key = "bossA", marker = 24})
  assert_equal(#env.changeCalls, 1, "rune runs even after absorb failures")
  local failedAt, runeAt
  for i, line in ipairs(env.logs) do
    if string.find(line, "BOSS_PRESETS_ABSORB done", 1, true) and not failedAt then failedAt = i end
    if string.find(line, "BOSS_PRESETS_RUNE done", 1, true) and not runeAt then runeAt = i end
  end
  assert_true(failedAt ~= nil and runeAt ~= nil and failedAt < runeAt,
    "rune runs after failed absorb")
end

-- 35. Controller rejection is logged and does not fail the preset apply.
do
  local env = makeEnv()
  env.changeResult = false
  env:addRuneScheme(1, "Preset A")
  env:setRune("bossA", "Preset A")
  assert_true(env:installBridge())
  local session = env:apply({key = "bossA", marker = 25})
  assert_true(session.ok == true, "preset apply still succeeds")
  assert_equal(#env.changeCalls, 1, "controller was called")
  assert_true(includes(env.logs, "BOSS_PRESETS_RUNE skip key=bossA name=Preset A reason=rejected"),
    "rejected rune log")
end

-- 36. Real game objects are userdata: accept them when listing and switching.
do
  local env = makeEnv()
  local function userdataScheme(id, name, unlocked)
    local ud = io.tmpfile()
    local fields = {
      id = id,
      name = name,
      unlock = unlocked ~= false,
      schoolConfig = {Id = id, Type = env.CONST.Scheme.Type.Talent},
      GetName = function(self) return self.name end,
      GetUnLockStatus = function(self) return self.unlock end,
    }
    debug.setmetatable(ud, {__index = fields})
    return ud
  end
  local schemes = {userdataScheme(7, "UD Preset"), userdataScheme(8, "UD Other")}
  local listUd = io.tmpfile()
  debug.setmetatable(listUd, {
    __index = function(_, k) return schemes[k] end,
    __len = function() return #schemes end,
  })
  env.SchemeModel.GetSchemeListByType = function()
    return listUd
  end
  env:setRune("bossA", "UD Preset")
  assert_true(env:installBridge())
  local names = env.BRTNW.BossPresets.RunePresets()
  assert_equal(#names, 2, "userdata rune presets listed")
  assert_equal(names[1], "UD Preset", "userdata scheme name")
  env:apply({key = "bossA", marker = 26})
  assert_equal(#env.changeCalls, 1, "userdata scheme switched")
  assert_equal(env.changeCalls[1].schemeId, 7, "userdata scheme id")
end

return "ALL TESTS PASSED"
'''

result = L.execute(test)
print(result)
