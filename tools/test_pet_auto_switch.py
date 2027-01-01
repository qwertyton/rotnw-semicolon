"""Exercise the Pet Auto Switch button and battle pet rotation."""

from __future__ import annotations

from pathlib import Path

from lupa import lua54

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "src" / "features" / "pet-auto-switch.lua").read_text(encoding="utf-8")

L = lua54.LuaRuntime(encoding="utf-8")
env = L.globals()

SETUP = r'''
PREFS = {}
SAVES = 0

UnityEngine = {
  Application = { persistentDataPath = "/tmp" },
  PlayerPrefs = {
    HasKey = function(key) return PREFS[key] ~= nil end,
    GetInt = function(key, default) if PREFS[key] ~= nil then return PREFS[key] end return default or 0 end,
    SetInt = function(key, value) PREFS[key] = value end,
    Save = function() SAVES = SAVES + 1 end,
  },
  RectTransform = { kind = "rect" },
  TextAnchor = { MiddleCenter = 4 },
}

function is_nil(value)
  return value == nil
end

function typeof(value)
  return value
end

Vector2 = {
  New = function(x, y)
    return { x = x or 0, y = y or 0 }
  end,
}

Color = {
  New = function(r, g, b, a)
    return { r = r, g = g, b = b, a = a }
  end,
}

local RECT = UnityEngine.RectTransform
local SHAPE = { kind = "shape" }
local BUTTON = { kind = "button" }
local TEXT = { kind = "text" }
local IMAGE = { kind = "image" }
SGEngine = {
  UI = { SGRoundedRect = SHAPE, SGButton = BUTTON, SGText = TEXT, SGImage = IMAGE },
  Core = {
    ForLuaUtility = {
      GetOrAddComponent = function(go, componentType)
        local component = go.components[componentType]
        if nil == component then
          component = { gameObject = go, __type = componentType }
          if componentType == RECT then
            component.anchorMin = Vector2.New(0, 0)
            component.anchorMax = Vector2.New(0, 0)
            component.pivot = Vector2.New(0.5, 0.5)
            component.sizeDelta = Vector2.New(0, 0)
            component.anchoredPosition = Vector2.New(0, 0)
            component.offsetMin = Vector2.New(0, 0)
            component.offsetMax = Vector2.New(0, 0)
          elseif componentType == SHAPE then
            component.raycastTarget = true
          elseif componentType == TEXT then
            component.text = ""
            component.raycastTarget = true
          end
          go.components[componentType] = component
        end
        return component
      end,
    },
  },
}

function env_newGo(name)
  local go = { name = name, active = true, destroyed = false, components = {} }
  local transform = { parent = nil }
  transform.gameObject = go
  go.transform = transform
  function go:SetActive(value)
    self.active = value and true or false
  end
  function go:GetComponent(componentType)
    return self.components[componentType]
  end
  function go:GetComponentInChildren(componentType)
    return self.components[componentType]
  end
  return go
end

UnityEngine.GameObject = {
  New = function(name) return env_newGo(name) end,
  Destroy = function(go) go.destroyed = true end,
}

CommonUtil = {
  ResetTransform = function(transform, parent)
    transform.parent = parent
  end,
}

env_getComp = function(go, componentType)
  return go.components[componentType]
end

env_newComponent = function(go, componentType)
  return SGEngine.Core.ForLuaUtility.GetOrAddComponent(go, componentType)
end

env_RECT = RECT
env_SHAPE = SHAPE
env_BUTTON = BUTTON
env_TEXT = TEXT

RoleInfoModel = { playerData = { playerId = 12345 } }
PetInBattlePageType = { PetInBattle = 1, PetHelpBattle = 2 }
PetGameSettingConfig = { PetSwitchTime = 10000 }
XHRideModelType = { k_FlyRide = 7 }

DateTimeManager = { GetServerTimestamp = function() return env_now end }
env_now = 1000

XHObjectManager = { GetHero = function() return env_hero end }
env_hero = { m_ObjectID = 55 }

XHFightStateManager = {
  IsFighting = function() return env_fighting end,
}
env_fighting = true

WatchBattleModel = {
  GetIsInWatchBattle = function(self) return env_watching end,
}
env_watching = false

XHSGObjectBridge = {
  GetHeroObjectId = function() return env_heroId end,
  IsCanSummon = function(id) return env_canSummon end,
  IsClimbing = function(id) return env_climbing end,
  GetCurrentRideModelType = function(id) return env_ride end,
}
env_heroId = 55
env_canSummon = true
env_climbing = false
env_ride = 0

DungeonModel = { isInDungeon = false }
DungeonController = {
  CheckDungeonUIControl = function(self, control) return env_dungeonAllowed end,
}
ConstDefine = { DungeonUIControl = { PetList = 3 } }
env_dungeonAllowed = true

env_logs = {}
BRTNW = {
  Log = function(message)
    env_logs[#env_logs + 1] = tostring(message)
  end,
}

env_moduleHooks = {}
env_toggles = {}
env_feature = nil
env_f = nil

BRTNW.Define = function(name, body)
  local feature = { id = name, active = true, enabled = true }
  function feature:OnModule(moduleName, callback)
    local list = env_moduleHooks[moduleName]
    if nil == list then
      list = {}
      env_moduleHooks[moduleName] = list
    end
    list[#list + 1] = callback
  end
  function feature:OnToggle(callback)
    env_toggles[#env_toggles + 1] = callback
  end
  function feature:Expect(fn, key)
    return true
  end
  function feature:After(holder, key, callback, options)
    local original = holder[key]
    assert(type(original) == "function", "missing function " .. tostring(key))
    holder[key] = function(...)
      local results = table.pack(original(...))
      callback(results, ...)
      return table.unpack(results, 1, results.n)
    end
    return original
  end
  env_feature = feature
  env_f = feature
  body(feature)
end

function env_loadModule(moduleName, module)
  local list = env_moduleHooks[moduleName] or {}
  env_moduleHooks[moduleName] = {}
  for _, callback in ipairs(list) do
    callback(module)
  end
end

function env_setEnabled(enabled)
  env_feature.enabled = enabled
  for _, callback in ipairs(env_toggles) do
    callback(enabled)
  end
end

env_timers = {}
env_nextTimerId = 0
TimerManager = {
  AddTimer = function(owner, callback, interval, count)
    env_nextTimerId = env_nextTimerId + 1
    env_timers[env_nextTimerId] = { fn = callback, interval = interval, count = count, owner = owner }
    return env_nextTimerId
  end,
  RemoveTimer = function(id)
    env_timers[id] = nil
  end,
}

function env_timerCount()
  local count = 0
  for _ in pairs(env_timers) do
    count = count + 1
  end
  return count
end

function env_tick()
  local timer = nil
  for _, value in pairs(env_timers) do
    timer = value
    break
  end
  assert(timer ~= nil, "timer is not running")
  timer.fn()
end

function env_hasLog(needle)
  for _, line in ipairs(env_logs) do
    if string.find(line, needle, 1, true) then
      return true
    end
  end
  return false
end

function env_countLog(needle)
  local count = 0
  for _, line in ipairs(env_logs) do
    if string.find(line, needle, 1, true) then
      count = count + 1
    end
  end
  return count
end

env_positions = {}
env_off = {}
env_currentPet = 0
env_rpcCalls = {}

PetMainModel = {
  GetPetInBattlePosByPosId = function(self, pos)
    return env_positions[pos]
  end,
  GetBattleSummonPet = function(self)
    return env_currentPet
  end,
  GetBattleSummonOffPetData = function(self, petId)
    return env_off[petId]
  end,
}

PetMainController = {
  m_SummonPetRPC = false,
  OnRegister = function(self)
    self.registered = true
  end,
  RpcC2BSummonPet = function(self, petId)
    env_rpcCalls[#env_rpcCalls + 1] = petId
  end,
}

function env_rpcCount()
  return #env_rpcCalls
end

function env_rpcAt(index)
  return env_rpcCalls[index]
end

function env_clearRpc()
  env_rpcCalls = {}
end

env_views = {}
env_PetInBattleView = {
  OnInit = function(self)
    self.initCalled = true
  end,
  ShowPageInfo = function(self, pageType)
    self.m_curPageType = pageType
  end,
  OnDestroy = function(self)
    self.destroyCalled = true
  end,
}

function env_newView(name)
  local view = {
    m_GameObject = env_newGo(name or "PetInBattleView"),
    m_curPageType = PetInBattlePageType.PetInBattle,
    totalFightNum = { font = "FONT" },
    listeners = {},
  }
  function view:AddButtonListener(button, callback)
    self.listeners[button] = callback
  end
  local parent = { name = "Parent" }
  local tipsGo = env_newGo("TipsButton")
  tipsGo.transform.parent = parent
  local tipsRect = env_newComponent(tipsGo, env_RECT)
  tipsRect.anchorMin = Vector2.New(1, 1)
  tipsRect.anchorMax = Vector2.New(1, 1)
  tipsRect.pivot = Vector2.New(0.5, 0.5)
  tipsRect.sizeDelta = Vector2.New(52, 52)
  tipsRect.anchoredPosition = Vector2.New(-40, -40)
  view.inBattleTipsBtn = { gameObject = tipsGo }
  view.tipsGo = tipsGo
  view.parent = parent
  return view
end

function env_clickAuto(view)
  local root = view.m_BRTNWPetAutoButton
  assert(root ~= nil, "Auto button missing")
  local track = view.m_BRTNWPetAutoBg
  assert(track ~= nil, "Auto switch track missing")
  local button = track.gameObject:GetComponent(env_BUTTON)
  local callback = view.listeners[button]
  assert(callback ~= nil, "Auto button has no listener")
  callback()
end

function env_resetAutoState(on)
  local M = BRTNW.PetAutoSwitch
  M.SetOn(false)
  if on then
    M.SetOn(true)
  end
  env_clearRpc()
end

function env_resetBattle(spec)
  spec = spec or {}
  env_feature.enabled = true
  RoleInfoModel.playerData.playerId = 12345
  env_now = spec.now or 1000
  env_fighting = spec.fighting ~= false
  env_watching = spec.watching == true
  env_hero = spec.hero == nil and { m_ObjectID = 55 } or spec.hero
  env_heroId = spec.heroId == nil and 55 or spec.heroId
  env_canSummon = spec.canSummon ~= false
  env_climbing = spec.climbing == true
  env_ride = spec.ride or 0
  DungeonModel.isInDungeon = spec.inDungeon == true
  env_dungeonAllowed = spec.dungeonAllowed ~= false
  env_currentPet = spec.current or 0
  env_positions = spec.positions or {
    [1] = { id = 101, dead_time = 0 },
    [2] = { id = 102, dead_time = 0 },
    [3] = { id = 103, dead_time = 0 },
    [4] = { id = 104, dead_time = 0 },
  }
  env_off = spec.off or {}
  env_clearRpc()
  env_resetAutoState(spec.auto ~= false)
end

function env_confirmPet(petId)
  env_currentPet = petId
  env_tick()
end
'''

L.execute(SETUP)
env.SOURCE = SOURCE
L.execute("assert(load(SOURCE, '@pet_auto_switch'))()")

# Basic definition wiring.
env.env_loadModule(
    "MainGame/UI/Module/PetMain/Controller/PetMainController",
    env.PetMainController,
)
env.PetMainController.OnRegister(env.PetMainController)
assert env.env_feature.active is True
assert env.env_timerCount() == 1, "timer should start"
assert env.BRTNW.PetAutoSwitch is not None

# Load the PetInBattleView hooks and open the Auto button beside the ? button.
env.env_loadModule(
    "MainGame/UI/Module/PetMain/View/PetInBattleView",
    env.env_PetInBattleView,
)

UI_TEST = r'''
local M = BRTNW.PetAutoSwitch
local view = env_newView()
env_PetInBattleView.OnInit(view)
assert(view.initCalled, "original OnInit must run")
assert(view.m_BRTNWPetAutoButton ~= nil, "Auto button not created")
local root = view.m_BRTNWPetAutoButton
assert(root.name == "BRTNW_PetAutoSwitchButton", root.name)
assert(root.transform.parent == view.parent, "switch must share the ? parent")
local rect = env_getComp(root, env_RECT)
assert(math.abs(rect.sizeDelta.x - 50) < 0.01 and math.abs(rect.sizeDelta.y - 26) < 0.01, "switch size")
assert(math.abs(rect.anchoredPosition.x - 15) < 0.01, tostring(rect.anchoredPosition.x))
assert(math.abs(rect.anchoredPosition.y - (-40)) < 0.01, tostring(rect.anchoredPosition.y))
assert(root.active == true, "switch visible on the battle page")
local bg = view.m_BRTNWPetAutoBg
local knobRect = view.m_BRTNWPetAutoKnobRect
assert(knobRect ~= nil, "switch knob missing")
assert(bg.color.r > 0.5 and bg.color.b > 0.6, "off track color expected")
assert(math.abs(knobRect.anchoredPosition.x - (-12)) < 0.01, "knob starts left")

-- Click toggles on and persists per character.
env_clickAuto(view)
assert(M.IsOn(), "click should enable Auto")
assert(PREFS["BRTNW_PetAutoSwitch_12345"] == 1, tostring(PREFS["BRTNW_PetAutoSwitch_12345"]))
assert(SAVES > 0, "prefs saved")
assert(bg.color.b > 0.85 and bg.color.r < 0.5, "on track color expected")
assert(math.abs(knobRect.anchoredPosition.x - 12) < 0.01, "knob moves right when on")
assert(env_hasLog("PET_AUTO_SWITCH toggle player=12345 on=true"), "toggle log")

-- Hidden on the Assist page, visible again on the battle page.
env_PetInBattleView.ShowPageInfo(view, PetInBattlePageType.PetHelpBattle)
assert(root.active == false, "must hide on Assist page")
env_PetInBattleView.ShowPageInfo(view, PetInBattlePageType.PetInBattle)
assert(root.active == true, "must show on battle page")

-- Turning the Auto button off persists and updates visuals.
env_clickAuto(view)
assert(not M.IsOn(), "second click should disable Auto")
assert(PREFS["BRTNW_PetAutoSwitch_12345"] == 0, "off persisted")
assert(bg.color.r > 0.5, "off color restored")
assert(math.abs(knobRect.anchoredPosition.x - (-12)) < 0.01, "knob returns left")

-- Per-character state.
env_clickAuto(view)
RoleInfoModel.playerData.playerId = 777
M.Refresh()
assert(not M.IsOn(), "new character starts Off")
assert(bg.color.r > 0.5, "new character shows Off")
env_clickAuto(view)
assert(M.IsOn(), "new character can enable")
assert(PREFS["BRTNW_PetAutoSwitch_777"] == 1, "new character key")
assert(PREFS["BRTNW_PetAutoSwitch_12345"] == 1, "old character key kept")
RoleInfoModel.playerData.playerId = 12345
M.Refresh()
assert(M.IsOn(), "old character still On")

-- Feature toggle hides the button and stops the timer; re-enable restores both.
env_setEnabled(false)
assert(root.active == false, "disabled feature must hide button")
assert(env_timerCount() == 0, "disabled feature stops timer")
env_PetInBattleView.ShowPageInfo(view, PetInBattlePageType.PetInBattle)
assert(root.active == false, "disabled feature stays hidden after page refresh")
env_setEnabled(true)
assert(root.active == true, "re-enabled feature shows button")
assert(env_timerCount() == 1, "re-enabled feature restarts timer")
assert(M.IsOn(), "auto state kept across feature toggle")

-- Destroy cleans up the cloned button.
env_PetInBattleView.OnDestroy(view)
assert(root.destroyed == true, "button should be destroyed")
assert(view.m_BRTNWPetAutoButton == nil, "view reference cleared")
'''

L.execute(UI_TEST)

LOGIC_TEST = r'''
local M = BRTNW.PetAutoSwitch
local hold = 5 -- each pet is kept active for 5 seconds

-- 1. Order: battle position -> reserve 1..3 -> wrap, holding 5s per pet and waiting for cooldown.
env_resetBattle({ auto = true, current = 101, now = 1000 })
env_tick()
assert(env_rpcCount() == 0, "current pet must be held for 5s first")
env_now = 1004
env_tick()
assert(env_rpcCount() == 0, "still holding before 5s")
env_now = 1005
env_tick()
assert(env_rpcCount() == 1 and env_rpcAt(1) == 102, "first request after 5s should be 102")
env_tick()
assert(env_rpcCount() == 1, "must not duplicate while pending")
env_currentPet = 102
env_off[101] = { id = 101, time = 1005 }
env_tick() -- confirmation tick; hold restarts for 102
assert(env_rpcCount() == 1, "confirmation tick must not send another request")
env_now = 1010
env_tick()
assert(env_rpcCount() == 2 and env_rpcAt(2) == 103, "next request after 5s should be 103")
env_currentPet = 103
env_off[102] = { id = 102, time = 1010 }
env_tick()
env_now = 1015
env_tick()
assert(env_rpcCount() == 3 and env_rpcAt(3) == 104, "next request after 5s should be 104")
env_currentPet = 104
env_off[103] = { id = 103, time = 1015 }
env_tick()
env_now = 1020
env_tick()
assert(env_rpcCount() == 4 and env_rpcAt(4) == 101, "wraps back to 101 when ready")
env_currentPet = 101
env_off[104] = { id = 104, time = 1020 }
env_tick()
env_now = 1025
env_tick()
assert(env_rpcCount() == 5 and env_rpcAt(5) == 102, "102 ready after its cooldown")

-- A pet that is still on cooldown at 5s waits for the cooldown to finish.
env_resetBattle({ auto = true, current = 111, now = 1100 })
env_positions[1] = { id = 111, dead_time = 0 }
env_positions[2] = { id = 112, dead_time = 0 }
env_positions[3] = nil
env_positions[4] = nil
env_off[112] = { id = 112, time = 1100 }
env_tick()
env_now = 1105
env_tick()
assert(env_rpcCount() == 0, "112 still on cooldown at 5s")
env_now = 1110
env_tick()
assert(env_rpcCount() == 1 and env_rpcAt(1) == 112, "112 ready at cooldown end")

-- 2. Skip dead pets and empty slots.
env_resetBattle({
  auto = true,
  now = 2000,
  current = 201,
  positions = {
    [1] = { id = 201, dead_time = 0 },
    [2] = { id = 202, dead_time = 2010 },
    [3] = { id = 203, dead_time = 0 },
  },
})
env_tick()
env_now = 2005
env_tick()
assert(env_rpcCount() == 1 and env_rpcAt(1) == 203, "dead 202 and empty slot 4 must be skipped")
env_resetBattle({
  auto = true,
  now = 2000,
  current = 201,
  positions = {
    [1] = { id = 201, dead_time = 0 },
    [2] = { id = 202, dead_time = 2099 },
  },
})
env_tick()
env_now = 2005
env_tick()
assert(env_rpcCount() == 0, "no ready pet means no request")

-- 3. Wait for the next pet's summon-off cooldown.
env_resetBattle({
  auto = true,
  now = 3000,
  current = 301,
  positions = {
    [1] = { id = 301, dead_time = 0 },
    [2] = { id = 302, dead_time = 0 },
  },
  off = { [302] = { id = 302, time = 3001 } },
})
env_tick()
env_now = 3005
env_tick()
assert(env_rpcCount() == 0, "302 cooldown not finished")
env_now = 3010
env_tick()
assert(env_rpcCount() == 0, "302 still cooling down")
env_now = 3011
env_tick()
assert(env_rpcCount() == 1 and env_rpcAt(1) == 302, "302 ready at time + 10s")

-- 4. Dead current pet and no active pet skip the hold delay.
env_resetBattle({
  auto = true,
  now = 4000,
  current = 401,
  positions = {
    [1] = { id = 401, dead_time = 4010 },
    [2] = { id = 402, dead_time = 0 },
  },
})
env_tick()
assert(env_rpcCount() == 1 and env_rpcAt(1) == 402, "dead current pet must be switched immediately")
env_resetBattle({
  auto = true,
  now = 4000,
  current = 0,
  positions = {
    [1] = { id = 411, dead_time = 0 },
    [2] = { id = 412, dead_time = 0 },
  },
})
env_tick()
assert(env_rpcCount() == 1 and env_rpcAt(1) == 411, "no active pet starts at battle position immediately")

-- 5. Manual switch resyncs from the new active pet and restarts its 5s hold.
env_resetBattle({ auto = true, now = 5000, current = 101 })
env_tick()
env_now = 5005
env_tick()
assert(env_rpcCount() == 1 and env_rpcAt(1) == 102, "request before manual switch")
env_currentPet = 103
env_tick()
assert(env_rpcCount() == 1, "manual switch must clear pending request")
assert(env_hasLog("resync current=103 pending=102"), "resync log")
env_tick()
assert(env_rpcCount() == 1, "must hold the manually selected pet for 5s")
env_now = 5010
env_tick()
assert(env_rpcCount() == 2 and env_rpcAt(2) == 104, "continues after new active pet hold")

-- 6. Request timeout backs off instead of spamming.
env_resetBattle({ auto = true, now = 6000, current = 101 })
env_tick()
env_now = 6005
env_tick()
assert(env_rpcCount() == 1 and env_rpcAt(1) == 102, "initial request")
env_now = 6008
env_tick()
assert(env_rpcCount() == 1, "timeout tick must not send")
env_now = 6009
env_tick()
assert(env_rpcCount() == 1, "timeout tick must not send")
assert(env_hasLog("timeout pet=102"), "timeout logged")
env_now = 6010
env_tick()
assert(env_rpcCount() == 1, "retry backoff still active")
env_now = 6011
env_tick()
assert(env_rpcCount() == 2 and env_rpcAt(2) == 102, "retry after backoff")

-- 7. Freshly left pet waits for its cooldown.
env_resetBattle({
  auto = true,
  now = 7000,
  current = 701,
  positions = {
    [1] = { id = 701, dead_time = 0 },
    [2] = { id = 702, dead_time = 0 },
  },
})
env_tick()
env_now = 7005
env_tick()
assert(env_rpcCount() == 1 and env_rpcAt(1) == 702, "request 702")
env_currentPet = 702
env_off[701] = { id = 701, time = 7005 }
env_tick()
assert(env_rpcCount() == 1, "confirmation")
env_tick()
assert(env_rpcCount() == 1, "hold after switch")
env_now = 7010
env_tick()
assert(env_rpcCount() == 1, "701 cooldown still blocks it")
assert(env_hasLog("confirmed pet=702"), "confirmation logged")
env_now = 7015
env_tick()
assert(env_rpcCount() == 2 and env_rpcAt(2) == 701, "701 request after cooldown")

-- 8. Guards: not fighting, spectating, summon blocked, climbing/flying, dungeon, Auto Off.
local function expectBlocked(label, spec)
  env_resetBattle(spec)
  env_now = env_now + hold
  env_tick()
  assert(env_rpcCount() == 0, label .. " must not request")
end
expectBlocked("auto off", { auto = false, current = 101 })
expectBlocked("not fighting", { auto = true, current = 101, fighting = false })
expectBlocked("spectating", { auto = true, current = 101, watching = true })
expectBlocked("cannot summon", { auto = true, current = 101, canSummon = false })
expectBlocked("climbing", { auto = true, current = 101, climbing = true })
expectBlocked("flying", { auto = true, current = 101, ride = XHRideModelType.k_FlyRide })
expectBlocked("dungeon pet list disabled", {
  auto = true,
  current = 101,
  inDungeon = true,
  dungeonAllowed = false,
})
env_resetBattle({ auto = true, current = 101, inDungeon = true, dungeonAllowed = true })
env_tick()
env_now = env_now + hold
env_tick()
assert(env_rpcCount() == 1, "allowed dungeon fight should still switch")

env_resetBattle({ auto = true, current = 101 })
env_setEnabled(false)
assert(env_timerCount() == 0, "disabled feature stops its timer")
M.Tick()
assert(env_rpcCount() == 0, "disabled feature must not switch")
env_setEnabled(true)
assert(env_timerCount() == 1, "feature re-enable restarts timer")
M.SetOn(true)
env_tick()
env_now = env_now + hold
env_tick()
assert(env_rpcCount() == 1, "feature re-enable with Auto On resumes")
'''

L.execute(LOGIC_TEST)

print("PET AUTO SWITCH TESTS PASSED")
