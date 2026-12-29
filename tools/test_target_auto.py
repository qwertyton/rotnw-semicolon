"""Exercise the Auto Target Select feature defined by src/bridge.lua."""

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

local function makeEnv(opts)
  opts = opts or {}
  local env = setmetatable({}, {__index = _G})
  env._G = env
  env.logs = {}
  env.catalog = {entries = {}, tabs = {}, sections = {}}
  env.catalogIdOf = {}
  env.defines = {}
  env.features = {}
  env.moduleLists = {}
  env.setEnabledCalls = {}
  env.feature = {id = "auto_target_select", active = true, enabled = true}
  env.modules = {}
  env.timers = {}
  env.timerIndex = 0
  env.refreshes = 0
  env.selectCalls = 0
  env.setTargetCalls = {}
  env.invokeCalls = {}
  env.oldSetTargetCalls = {}
  env.oldInvokeCalls = {}
  env.teamFollow = false
  env.dungeonAuto = false
  env.featureActive = opts.featureActive ~= false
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
        guildData = env.guildName == nil and nil or {guildName = env.guildName, guildUUId = 123},
      },
    }
  end
  env.heroId = 9001
  env.names = opts.names or {[101] = "Alpha", [102] = "Bravo", [201] = "Charlie"}
  env.prefsData = opts.prefsData or {}
  env.UnityEngine = {
    PlayerPrefs = {
      GetString = function(key, default)
        local value = env.prefsData[key]
        if nil == value then return default or "" end
        return value
      end,
      SetString = function(key, value) env.prefsData[key] = tostring(value) end,
      DeleteKey = function(key) env.prefsData[key] = nil end,
      Save = function() end,
    },
  }

  env.XHBattleMain = {
    AddTimer = function(self, ms, fn)
      env.timers[#env.timers + 1] = {ms = ms, fn = fn}
    end,
    InvokeEvent = function(self, hero, eventId, objectId)
      env.oldInvokeCalls[#env.oldInvokeCalls + 1] = {hero = hero, eventId = eventId, objectId = objectId}
    end,
  }
  env.XHBattleBridge = {
    IsHeroInTeamFollow = function()
      return env.teamFollow == true
    end,
  }
  env.DungeonController = {
    IsOpenDungeonAutomation = function(self)
      return env.dungeonAuto == true
    end,
  }
  env.XHEventType = {k_HeroSelectTarget = 777}
  env.lockCalls = {}
  env.OperateModel = {curLockObject = nil, SetCurLockTarget = function(self, objectId)
    env.lockCalls[#env.lockCalls + 1] = objectId
    env.OperateModel.curLockObject = objectId
  end}
  env.XHFightTarget = {}
  env.XHObjectManager = {
    GetObjectName = function(target)
      if type(target) == "table" then target = target.m_ObjectID end
      return env.names[target]
    end,
  }
  env.MockHero = {m_XHSkillComponent = {SetSkillTargetID = function(self, id)
    env.oldSetTargetCalls[#env.oldSetTargetCalls + 1] = id
  end}}
  env.ObjectManager = {m_Hero = nil}

  if not opts.noNewBridge then
    env.XHSGObjectBridge = {
      GetHeroObjectId = function()
        return env.heroId
      end,
      GetObjectName = function(id)
        return env.names[id]
      end,
      SetSkillTargetId = function(heroId, objectId)
        env.selectCalls = env.selectCalls + 1
        env.setTargetCalls[#env.setTargetCalls + 1] = {heroId = heroId, objectId = objectId}
        if type(env.applySelect) == "function" then
          env.applySelect(heroId, objectId)
        end
      end,
      InvokeEvent = function(heroId, eventId, objectId)
        env.invokeCalls[#env.invokeCalls + 1] = {heroId = heroId, eventId = eventId, objectId = objectId}
      end,
    }
  end

  env.BRTNW = {
    Log = function(msg) env.logs[#env.logs + 1] = tostring(msg) end,
    Feature = function(id) return env.features[id] end,
    Catalog = env.catalog,
    CatalogIdOf = env.catalogIdOf,
    SetEnabled = function(id, on)
      local feature = env.features[id]
      if feature == nil then return false end
      local enabled = on and true or false
      env.setEnabledCalls[#env.setEnabledCalls + 1] = {id = id, on = enabled}
      if feature.enabled == enabled then return true end
      feature.enabled = enabled
      for _, fn in ipairs(feature.toggles or {}) do
        fn(enabled)
      end
      return true
    end,
    Define = function(id, body)
      local feature = {
        id = id,
        active = env.featureActive,
        enabled = env.featureEnabled,
        toggles = {},
        OnModule = function(self, name, callback)
          local list = env.moduleLists[name]
          if nil == list then
            list = {}
            env.moduleLists[name] = list
          end
          list[#list + 1] = callback
          env.modules[name] = function(...)
            local args = table.pack(...)
            for _, cb in ipairs(list) do
              cb(table.unpack(args, 1, args.n))
            end
          end
          return true
        end,
        OnToggle = function(self, fn)
          self.toggles[#self.toggles + 1] = fn
          return true
        end,
        After = function(self, holder, key, fn)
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
      }
      env.defines[id] = {body = body, feature = feature}
      env.features[id] = feature
      body(feature)
      return feature
    end,
    BossPresets = {
      Run = function(plan, options) return {ok = false} end,
      Absorb = function() return nil end,
      Store = function() return {} end,
    },
    ApocalypseAuto = {
      Session = function() return nil end,
      NextMove = function() end,
      State = function() end,
      Planned = function() end,
      Settings = function() return {} end,
      SlotKey = function() end,
    },
  }

  function env:installBridge()
    local chunk, err = load(bridgeSource, "@bridge", "t", self)
    assert(chunk, err)
    local install = chunk()
    assert(type(install) == "function")
    return install()
  end

  function env:makeView(list)
    local View = {m_targetObjectList = list or {}}
    function View:OnOpen()
      self.opened = true
    end
    function View:OnClose()
      self.closed = true
    end
    function View:RefreshTargetList(applyOpenSelect)
      env.refreshes = env.refreshes + 1
      self.m_targetObjectList = env.viewList or self.m_targetObjectList
    end
    function env:loadView()
      local callback = env.modules["MainGame/UI/Module/GuildGVG/View/TargetListView"]
      assert(type(callback) == "function", "TargetListView OnModule callback missing")
      callback(View)
      local view = setmetatable({}, {__index = View})
      view.targetListObj = {activeSelf = false}
      return view
    end
    function env:nextTimer()
      if env.timerIndex >= #env.timers then return false end
      env.timerIndex = env.timerIndex + 1
      local timer = env.timers[env.timerIndex]
      timer.fn()
      return true
    end
    return View
  end

  if opts.withUi then
    env.clickables = {}
    env.gos = {}
    local rectType, shapeType, textType, buttonType, imageType = {t="rect"}, {t="shape"}, {t="text"}, {t="button"}, {t="image"}
    local function newGo(name)
      local go = {name = name, active = true, comps = {}}
      go.transform = {parent = nil, go = go}
      function go.transform:SetAsLastSibling() end
      function go.transform:GetComponent(t) return self.go:GetComponent(t) end
      function go:SetActive(v) self.active = v ~= false end
      function go:GetComponent(t) return self.comps[t] end
      go.comps[rectType] = {anchorMin={x=0,y=0}, anchorMax={x=0,y=0}, pivot={x=0,y=0},
        sizeDelta={x=100,y=40}, anchoredPosition={x=0,y=0}}
      env.gos[#env.gos + 1] = go
      return go
    end
    env.newGo = newGo
    env.UnityEngine.Canvas = {t="canvas"}
    env.UnityEngine.RectTransform = rectType
    env.UnityEngine.TextAnchor = {MiddleLeft = 1, MiddleCenter = 2}
    env.UnityEngine.GameObject = {New = function(name) return newGo(name) end}
    env.UnityEngine.Object = {Destroy = function(go) if go then go.destroyed = true end end}
    env.UnityEngine.UI = {ScrollRect = {t="scroll"}}
    env.SGEngine = {
      Core = {ForLuaUtility = {}},
      UI = {SGRoundedRect=shapeType, SGText=textType, SGButton=buttonType, SGImage=imageType},
    }
    env.SGEngine.Core.ForLuaUtility.GetOrAddComponent = function(go, t)
      if not go.comps[t] then
        local comp = {__go = go, transform = go.transform, gameObject = go}
        function comp:GetComponent(tt) return self.__go:GetComponent(tt) end
        go.comps[t] = comp
      end
      return go.comps[t]
    end
    env.typeof = function(t) return t end
    env.Vector2 = {New = function(x, y) return {x=x, y=y} end}
    env.Color = {New = function(r, g, b, a) return {r=r, g=g, b=b, a=a} end}
    env.System = {Type = {GetType = function() return nil end}}
    env.CommonUtil = {ResetTransform = function(trans, parent) if trans then trans.parent = parent end end}
    env.makeHost = function()
      local host = {num = {font = {__font = true}}}
      function host:OnInit() end
      function host:AddButtonListener(btn, cb)
        btn.__click = cb
        env.clickables[#env.clickables + 1] = {btn = btn, cb = cb}
        return btn
      end
      return host
    end
  end

  env:makeView()

  if not opts.noInstall then
    assert_true(env:installBridge(), "bridge should install")
    env.feature = env.defines.auto_target_select and env.defines.auto_target_select.feature
  end
  return env
end

-- 1. Feature registration adds a Catalog entry and switch-key mapping.
do
  local env = makeEnv()
  assert_true(env.defines.auto_target_select ~= nil, "auto_target_select must be defined")
  assert_equal(env.catalogIdOf.auto_target_select, "auto-target-select", "catalog id mapping")
  local found = false
  for _, entry in ipairs(env.catalog.entries) do
    if entry.feature == "auto_target_select" then
      found = true
      assert_equal(entry.tab, "features", "entry tab")
      assert_equal(entry.section, "tools", "entry section")
      assert_true(entry.name ~= nil and entry.desc ~= nil, "entry text")
    end
  end
  assert_true(found, "catalog entry must be appended")
  assert_true(env.modules["MainGame/UI/Module/GuildGVG/View/TargetListView"] ~= nil, "module callback must be registered")
end

-- 2. Background refresh selects the first player when no target is locked.
do
  local env = makeEnv()
  local view = env:loadView()
  env.viewList = {101, 102}
  view:OnOpen()
  assert_true(env.timers[1] ~= nil, "background timer must start on open")
  assert_equal(view.opened, true, "original OnOpen result must run")
  env:nextTimer()
  assert_equal(env.refreshes, 1, "hidden list must be refreshed by timer")
  assert_equal(env.selectCalls, 1, "first target must be selected")
  assert_equal(env.setTargetCalls[1].heroId, 9001, "hero id passed")
  assert_equal(env.setTargetCalls[1].objectId, 101, "first object id selected")
  assert_equal(env.lockCalls[1], 101, "cur lock target must be updated")
  assert_equal(env.invokeCalls[1].eventId, 777, "event id passed")
  assert_equal(env.invokeCalls[1].objectId, 101, "event object id passed")
  assert_true(includes(env.logs, "TARGET_AUTO_SELECT selected id=101 name=Alpha index=1"), "selection log")
  -- Last auto target still on the list: no repeated selection if curLockObject lags.
  env:nextTimer()
  assert_equal(env.selectCalls, 1, "must not repeat selection while last target is on list")
  -- Once the next list drops it, the new first target is selected.
  env.viewList = {102}
  env:nextTimer()
  assert_equal(env.selectCalls, 2, "select new first target after old one leaves the list")
  assert_equal(env.setTargetCalls[2].objectId, 102, "new first id selected")
end

-- 3. A valid manual target is kept; an invalid one is replaced.
do
  local env = makeEnv()
  local view = env:loadView()
  env.viewList = {101, 102}
  view:OnOpen()
  env.OperateModel.curLockObject = 102
  env:nextTimer()
  assert_equal(env.selectCalls, 0, "manual valid target must be kept")
  env.OperateModel.curLockObject = 555
  env:nextTimer()
  assert_equal(env.selectCalls, 1, "stale target must be replaced")
  assert_equal(env.setTargetCalls[1].objectId, 101, "first list target selected")
end

-- 4. Visible list panel: our timer does not refresh again; game refresh triggers selection.
do
  local env = makeEnv()
  local view = env:loadView()
  env.viewList = {101}
  view.targetListObj.activeSelf = true
  view:OnOpen()
  env:nextTimer()
  assert_equal(env.refreshes, 0, "visible list is refreshed by the game's own timer")
  assert_equal(env.selectCalls, 0, "no selection before a game refresh")
  view.m_targetObjectList = {101, 102}
  view:RefreshTargetList(false)
  assert_equal(env.refreshes, 1, "game refresh runs")
  assert_equal(env.selectCalls, 1, "selection runs after game refresh")
  assert_equal(env.setTargetCalls[1].objectId, 101, "first target selected")
end

-- 5. Team follow and dungeon automation guards skip selection and log once.
do
  local env = makeEnv()
  local view = env:loadView()
  env.viewList = {101}
  env.teamFollow = true
  view:OnOpen()
  env:nextTimer()
  env:nextTimer()
  assert_equal(env.selectCalls, 0, "team follow must block selection")
  local count = 0
  for _, line in ipairs(env.logs) do
    if string.find(line, "skipped: team_follow", 1, true) then count = count + 1 end
  end
  assert_equal(count, 1, "skip reason logged once")
  env.teamFollow = false
  env.dungeonAuto = true
  env:nextTimer()
  assert_equal(env.selectCalls, 0, "dungeon automation must block selection")
  assert_true(includes(env.logs, "TARGET_AUTO_SELECT skipped: dungeon_auto"), "dungeon skip log")
end

-- 6. Old list entries (objects with m_ObjectID) use the ObjectManager fallback.
do
  local env = makeEnv({noNewBridge = true})
  env.ObjectManager.m_Hero = env.MockHero
  local view = env:loadView()
  env.viewList = {{m_ObjectID = 201}}
  view:OnOpen()
  env:nextTimer()
  assert_equal(#env.oldSetTargetCalls, 1, "old skill component target set")
  assert_equal(env.oldSetTargetCalls[1], 201, "old object id used")
  assert_equal(#env.oldInvokeCalls, 1, "old event invoked")
  assert_equal(env.oldInvokeCalls[1].hero, env.MockHero, "old hero passed")
  assert_equal(env.oldInvokeCalls[1].objectId, 201, "old event id")
  assert_true(includes(env.logs, "TARGET_AUTO_SELECT selected id=201 name=Charlie index=1"), "old selection log")
end

-- 7. Disabled feature does not refresh or select; re-enabling resumes.
do
  local env = makeEnv({featureEnabled = false})
  local view = env:loadView()
  env.viewList = {101}
  view:OnOpen()
  env:nextTimer()
  assert_equal(env.refreshes, 0, "disabled feature must not refresh")
  assert_equal(env.selectCalls, 0, "disabled feature must not select")
  env.feature.enabled = true
  env:nextTimer()
  assert_equal(env.refreshes, 1, "re-enabled feature refreshes")
  assert_equal(env.selectCalls, 1, "re-enabled feature selects")
end

-- 8. OnClose stops the background timer; original methods keep returning values.
do
  local env = makeEnv()
  local view = env:loadView()
  env.viewList = {101}
  view:OnOpen()
  view:OnClose()
  assert_equal(view.closed, true, "original OnClose must run")
  env:nextTimer()
  assert_equal(env.refreshes, 0, "closed view must not refresh")
  assert_equal(env.selectCalls, 0, "closed view must not select")
end

-- 9. Manually choosing a player in the list is held while valid, then auto resumes.
do
  local env = makeEnv()
  env.applySelect = function(_, objectId)
    env.OperateModel.curLockObject = objectId
  end
  local view = env:loadView()
  env.viewList = {101, 102}
  view:OnOpen()
  env:nextTimer()
  assert_equal(env.setTargetCalls[1].objectId, 101, "first target selected initially")
  -- User taps Bravo in the list.
  env.OperateModel.curLockObject = 102
  env:nextTimer()
  assert_true(includes(env.logs, "TARGET_AUTO_SELECT manual hold id=102 name=Bravo"), "manual hold log")
  assert_equal(env.selectCalls, 1, "manual pick must not be overridden")
  assert_equal(env.prefsData["BRTNW_AutoTarget_Name"], nil, "manual pick must not edit priority list")
  env:nextTimer()
  assert_equal(env.selectCalls, 1, "manual target kept while valid")
  assert_equal(env.OperateModel.curLockObject, 102, "lock remains on manual target")
  -- Bravo leaves the list, auto resumes with first target.
  env.viewList = {101}
  env:nextTimer()
  assert_equal(env.setTargetCalls[2].objectId, 101, "auto selects after manual target leaves")
end

-- 10. Ordered priority names: lowest order present is chosen; add/move/remove persist.
do
  local shared = {BRTNW_AutoTarget_Name = "  Bravo  \nAlpha"}
  local env = makeEnv({prefsData = shared})
  env.applySelect = function(_, objectId)
    env.OperateModel.curLockObject = objectId
  end
  local api = env.feature.AutoTarget
  assert_true(type(api) == "table" and type(api.Add) == "function", "AutoTarget API exposed")
  local list = api.List()
  assert_equal(#list, 2, "two loaded names")
  assert_equal(list[1], "Bravo", "loaded order 1")
  assert_equal(list[2], "Alpha", "loaded order 2")
  local view = env:loadView()
  env.viewList = {101, 102}
  view:OnOpen()
  env:nextTimer()
  assert_equal(env.setTargetCalls[1].objectId, 102, "lowest order name chosen first")
  assert_true(includes(env.logs, "TARGET_AUTO_SELECT selected id=102 name=Bravo index=2 order=1"), "order log")
  -- Remove order 1 (Bravo): Alpha becomes first and is selected.
  api.Remove(1)
  assert_equal(#api.List(), 1, "one name after remove")
  assert_equal(api.List()[1], "Alpha", "remaining name")
  assert_equal(env.prefsData["BRTNW_AutoTarget_Name"], "Alpha", "remove persisted")
  assert_equal(env.setTargetCalls[#env.setTargetCalls].objectId, 101, "next priority selected after remove")
  -- Add Bravo at the end then move it to order 1: Bravo wins again.
  api.Add("Bravo")
  assert_equal(api.List()[2], "Bravo", "added at end")
  assert_equal(env.prefsData["BRTNW_AutoTarget_Name"], "Alpha\nBravo", "add persisted")
  api.Move(2, -1)
  assert_equal(api.List()[1], "Bravo", "moved to order 1")
  assert_equal(api.List()[2], "Alpha", "moved down")
  assert_equal(env.prefsData["BRTNW_AutoTarget_Name"], "Bravo\nAlpha", "move persisted")
  assert_equal(env.setTargetCalls[#env.setTargetCalls].objectId, 102, "moved priority selected")
  -- Duplicate adds are ignored; missing priority names fall back to first target.
  local before = #api.List()
  api.Add("Bravo")
  assert_equal(#api.List(), before, "duplicate add ignored")
  env.viewList = {103}
  api.Add("Delta")
  api.Remove(1)
  api.Remove(1)
  assert_equal(#api.List(), 1, "only Delta remains")
  env.names[103] = "Delta"
  env:nextTimer()
  assert_equal(env.setTargetCalls[#env.setTargetCalls].objectId, 103, "Delta selected")
  env.viewList = {101}
  env:nextTimer()
  assert_equal(env.setTargetCalls[#env.setTargetCalls].objectId, 101, "fallback first when priority absent")
end

-- 11. Priority list survives a fresh load; priority always overrides a manual target.
do
  local shared = {BRTNW_AutoTarget_Name = "Alpha\nBravo"}
  local env = makeEnv({prefsData = shared})
  env.applySelect = function(_, objectId)
    env.OperateModel.curLockObject = objectId
  end
  local view = env:loadView()
  env.viewList = {101, 102}
  view:OnOpen()
  env:nextTimer()
  assert_equal(env.setTargetCalls[1].objectId, 101, "Alpha order 1 selected")
  -- User taps Bravo manually: Alpha (order 1) must still win on the next refresh.
  env.OperateModel.curLockObject = 102
  env:nextTimer()
  assert_equal(env.setTargetCalls[#env.setTargetCalls].objectId, 101, "priority overrides manual target")
  assert_equal(env.OperateModel.curLockObject, 101, "lock switched back to priority target")
  env:nextTimer()
  assert_equal(env.selectCalls, 2, "no repeated selection when already on priority target")
  -- Move Bravo to order 1: the new highest priority is selected.
  env.feature.AutoTarget.Move(2, -1)
  assert_equal(env.prefsData["BRTNW_AutoTarget_Name"], "Bravo\nAlpha", "move persisted")
  assert_equal(env.OperateModel.curLockObject, 102, "new order 1 target selected")
end

-- 13. A priority target entering the list interrupts a manually held target.
do
  local env = makeEnv({names = {[101] = "Alpha", [102] = "Bravo", [201] = "Charlie"}})
  env.applySelect = function(_, objectId)
    env.OperateModel.curLockObject = objectId
  end
  local api = env.feature.AutoTarget
  local view = env:loadView()
  env.viewList = {101, 102}
  view:OnOpen()
  env:nextTimer()
  assert_equal(env.setTargetCalls[1].objectId, 101, "first target selected initially")
  -- User manually picks Bravo; no priority name is in the list yet.
  env.OperateModel.curLockObject = 102
  env:nextTimer()
  assert_true(includes(env.logs, "manual hold id=102 name=Bravo"), "manual hold log")
  assert_equal(env.selectCalls, 1, "manual pick kept without priority in list")
  -- Charlie is added to Priority names but is not in the list yet.
  api.Add("Charlie")
  env:nextTimer()
  assert_equal(env.selectCalls, 1, "manual pick still kept while priority target is absent")
  assert_equal(env.OperateModel.curLockObject, 102, "lock remains on manual target")
  -- Charlie enters the list: auto selection must switch to Charlie immediately.
  env.viewList = {101, 102, 201}
  env:nextTimer()
  assert_equal(env.setTargetCalls[#env.setTargetCalls].objectId, 201, "priority target entering list selected")
  assert_equal(env.OperateModel.curLockObject, 201, "lock moved to priority target")
  assert_true(includes(env.logs, "selected id=201 name=Charlie index=3 order=1"), "priority selection log")
  env:nextTimer()
  assert_equal(env.selectCalls, 2, "no repeated selection while on priority target")
  -- Priority target leaves the list: manual hold was cleared, so fallback picks first.
  env.viewList = {101, 102}
  env:nextTimer()
  assert_equal(env.setTargetCalls[#env.setTargetCalls].objectId, 101, "fallback selects first when priority leaves")
  assert_equal(env.OperateModel.curLockObject, 101, "lock on fallback target")
end

-- 12. UI smoke test: build, open panel, redraw after priority change.
do
  local env = makeEnv({withUi = true})
  assert_true(env.modules["MainGame/UI/Module/Main/View/DwonRightView"] ~= nil, "font host module hooked")
  local hostClass = {OnInit = function(self) end}
  env.modules["MainGame/UI/Module/Main/View/DwonRightView"](hostClass)
  local host = env.makeHost()
  hostClass.OnInit(host)
  local view = env:loadView()
  env.viewList = {101, 102}
  view.targetObjTrigger = env.newGo("trigger")
  local canvasGo = env.newGo("Canvas")
  canvasGo.transform.GetComponent = function(self, t)
    if t == env.UnityEngine.Canvas then return {__canvas = true} end
    return nil
  end
  view.targetObjTrigger.transform.parent = canvasGo.transform
  view.settingObj = env.newGo("setting")
  view.settingTypeBtn5 = env.newGo("ref")
  view:OnOpen()
  local triggerButton
  for _, entry in ipairs(env.clickables) do
    if entry.btn.__go and entry.btn.__go.name == "AutoTargetListButton" then
      triggerButton = entry.btn
      break
    end
  end
  assert_true(triggerButton ~= nil, "AutoTargetListButton created in settings panel")
  triggerButton.__click()
  for _, line in ipairs(env.logs) do
    assert_true(not string.find(line, "ui build error", 1, true), "no ui build error: " .. line)
    assert_true(not string.find(line, "error:", 1, true), "no runtime error during open: " .. line)
  end
  env.feature.AutoTarget.Add("Bravo")
  assert_equal(env.feature.AutoTarget.List()[1], "Bravo", "panel redraw survived add")
  assert_true(includes(env.logs, "priority add name=Bravo order=1"), "add log")
end

-- 14. Both columns scroll independently and render every row.
do
  local priority = {}
  for i = 1, 20 do
    priority[i] = string.format("P%02d", i)
  end
  local env = makeEnv({withUi = true,
    prefsData = {BRTNW_AutoTarget_Name = table.concat(priority, "\n")}})
  local hostClass = {OnInit = function(self) end}
  env.modules["MainGame/UI/Module/Main/View/DwonRightView"](hostClass)
  local host = env.makeHost()
  hostClass.OnInit(host)
  local view = env:loadView()
  env.viewList = {}
  for i = 1, 40 do
    local id = 1000 + i
    env.names[id] = string.format("Target%03d", i)
    env.viewList[i] = id
  end
  view.targetObjTrigger = env.newGo("trigger")
  local canvasGo = env.newGo("Canvas")
  canvasGo.transform.GetComponent = function(self, t)
    if t == env.UnityEngine.Canvas then return {__canvas = true} end
    return nil
  end
  view.targetObjTrigger.transform.parent = canvasGo.transform
  view.settingObj = env.newGo("setting")
  view.settingTypeBtn5 = env.newGo("ref")
  view:OnOpen()
  local triggerButton
  for _, entry in ipairs(env.clickables) do
    if entry.btn.__go and entry.btn.__go.name == "AutoTargetListButton" then
      triggerButton = entry.btn
      break
    end
  end
  assert_true(triggerButton ~= nil, "trigger button exists for scroll test")
  triggerButton.__click()

  local scrollType = env.UnityEngine.UI.ScrollRect
  local scrolls = {}
  for _, go in ipairs(env.gos) do
    local comp = go.comps[scrollType]
    if comp ~= nil then
      scrolls[#scrolls + 1] = comp
    end
  end
  assert_equal(#scrolls, 2, "both list columns use ScrollRect")
  local leftScroll, rightScroll
  for _, scroll in ipairs(scrolls) do
    assert_equal(scroll.horizontal, false, "columns scroll vertically only")
    assert_equal(scroll.vertical, true, "vertical scrolling enabled")
    assert_equal(scroll.inertia, false, "no scroll inertia")
    assert_equal(scroll.scrollSensitivity, 36, "scroll sensitivity")
    if scroll.content.sizeDelta.y == 20 * 36 then
      leftScroll = scroll
    elseif scroll.content.sizeDelta.y == 40 * 36 then
      rightScroll = scroll
    end
  end
  assert_true(leftScroll ~= nil, "priority content holds all 20 rows")
  assert_true(rightScroll ~= nil, "current target content holds all 40 rows")
  assert_equal(leftScroll.viewport.sizeDelta.y, 572, "priority viewport height")
  assert_equal(rightScroll.viewport.sizeDelta.y, 572, "target viewport height")
  assert_true(rightScroll.content.sizeDelta.y > rightScroll.viewport.sizeDelta.y,
    "targets overflow viewport")

  local texts = {}
  for _, go in ipairs(env.gos) do
    local comp = go.comps[env.SGEngine.UI.SGText]
    if comp ~= nil and comp.text ~= nil then
      texts[comp.text] = true
    end
  end
  assert_true(texts["#20 P20"] == true, "last priority row rendered")
  assert_true(texts["40. Target040  +"] == true, "last target row rendered")
  for text in pairs(texts) do
    assert_true(not string.find(text, "more", 1, true), "no truncation marker: " .. tostring(text))
  end

  -- Scroll each column to a different offset; refresh must preserve both.
  leftScroll.content.anchoredPosition = env.Vector2.New(0, 100)
  rightScroll.content.anchoredPosition = env.Vector2.New(0, 500)
  local rightContentGo
  for _, go in ipairs(env.gos) do
    if go.name == "Content" and go.transform.parent == rightScroll.__go.transform then
      rightContentGo = go
      break
    end
  end
  assert_true(rightContentGo ~= nil, "right content node found")
  local row40Button
  for _, entry in ipairs(env.clickables) do
    local go = entry.btn.__go
    if go ~= nil and go.transform.parent == rightContentGo.transform then
      local rect = go.comps[env.UnityEngine.RectTransform]
      if rect ~= nil and rect.anchoredPosition.y == -39 * 36 then
        row40Button = entry.btn
      end
    end
  end
  assert_true(row40Button ~= nil, "last target row has a click hitbox")
  row40Button.__click()
  assert_equal(env.feature.AutoTarget.List()[21], "Target040", "clicking last row adds priority")
  assert_equal(rightScroll.content.anchoredPosition.y, 500, "target scroll preserved after add")
  assert_equal(leftScroll.content.anchoredPosition.y, 100, "priority scroll preserved independently")
  assert_equal(leftScroll.content.sizeDelta.y, 21 * 36, "priority content grew by one row")
  local addedFound = false
  for _, go in ipairs(env.gos) do
    local comp = go.comps[env.SGEngine.UI.SGText]
    if comp ~= nil and comp.text == "40. Target040  [added]" then
      addedFound = true
    end
  end
  assert_true(addedFound, "added target marked in the list")

  -- Reopening the panel resets both columns to the top.
  env.feature.AutoTarget.Open()
  env.feature.AutoTarget.Open()
  assert_equal(leftScroll.content.anchoredPosition.y, 0, "priority scroll reset on reopen")
  assert_equal(rightScroll.content.anchoredPosition.y, 0, "target scroll reset on reopen")

  -- Shrinking the target list clamps the scroll offset back into range.
  rightScroll.content.anchoredPosition = env.Vector2.New(0, 800)
  env.viewList = {env.viewList[1], env.viewList[2]}
  view:RefreshTargetList(false)
  assert_equal(rightScroll.content.sizeDelta.y, 2 * 36, "target content shrinks to two rows")
  assert_equal(rightScroll.content.anchoredPosition.y, 0, "scroll clamped when targets shrink")
end

-- 15. Guild gate hides Auto Target UI/settings until guild is exactly HorizOn.
local function pollGuild(env)
  local callback = env.modules["MainGame/UI/Module/RoleInfo/Model/RoleInfoModel"]
  assert_true(type(callback) == "function", "RoleInfoModel poll callback missing")
  callback({})
end

local function hasAutoTargetEntry(env)
  for _, entry in ipairs(env.catalog.entries) do
    if entry.feature == "auto_target_select" then return true end
  end
  return false
end

local function openUiView(env)
  local hostClass = {OnInit = function(self) end}
  local hostModule = env.modules["MainGame/UI/Module/Main/View/DwonRightView"]
  assert_true(type(hostModule) == "function", "font host module hooked")
  hostModule(hostClass)
  local host = env.makeHost()
  hostClass.OnInit(host)
  local view = env:loadView()
  env.viewList = {101, 102}
  view.targetObjTrigger = env.newGo("trigger")
  local canvasGo = env.newGo("Canvas")
  canvasGo.transform.GetComponent = function(self, t)
    if t == env.UnityEngine.Canvas then return {__canvas = true} end
    return nil
  end
  view.targetObjTrigger.transform.parent = canvasGo.transform
  view.settingObj = env.newGo("setting")
  view.settingTypeBtn5 = env.newGo("ref")
  return view
end

local function countDestroyed(env)
  local count = 0
  for _, go in ipairs(env.gos) do
    if go.destroyed then count = count + 1 end
  end
  return count
end

for _, baseOpts in ipairs({ {noRoleModel = true}, {guildName = "horizon"}, {guildName = "OtherGuild"} }) do
  local opts = {withUi = true}
  for key, value in pairs(baseOpts) do opts[key] = value end
  local env = makeEnv(opts)
  local feature = env.features.auto_target_select
  assert_equal(feature.enabled, false, "blocked before/without HorizOn")
  assert_true(not hasAutoTargetEntry(env), "settings entry hidden while blocked")
  assert_equal(env.BRTNW.SetEnabled("auto_target_select", true), false, "re-enable refused while blocked")
  assert_equal(feature.enabled, false, "still disabled after refused enable")
  assert_true(string.find(table.concat(env.logs, "\n"), "GUILD_GATE allowed=0", 1, true) ~= nil,
    "blocked gate log")

  local view = openUiView(env)
  local gosBefore = #env.gos
  view:OnOpen()
  assert_equal(#env.gos, gosBefore, "no Auto Target UI objects built while blocked")
  assert_equal(#env.clickables, 0, "no Auto Target button created while blocked")
  env:nextTimer()
  assert_equal(#env.gos, gosBefore, "timer must not build hidden UI")
  assert_equal(env.selectCalls, 0, "timer must not select while blocked")
  assert_equal(env.refreshes, 0, "timer must not refresh while blocked")
end

-- 16. Allowed HorizOn exposes UI; losing the guild destroys it; regaining rebuilds it.
do
  local env = makeEnv({withUi = true})
  local feature = env.features.auto_target_select
  assert_true(feature.enabled, "default HorizOn keeps feature enabled")
  assert_true(hasAutoTargetEntry(env), "settings entry visible when allowed")
  local view = openUiView(env)
  local gosBeforeOpen = #env.gos
  view:OnOpen()
  assert_true(#env.gos > gosBeforeOpen, "Auto Target UI built when allowed")
  local triggerButton
  for _, entry in ipairs(env.clickables) do
    if entry.btn.__go and entry.btn.__go.name == "AutoTargetListButton" then
      triggerButton = entry.btn
      break
    end
  end
  assert_true(triggerButton ~= nil, "Auto Target button visible when allowed")
  triggerButton.__click()

  env.RoleInfoModel.playerData.guildData.guildName = "OtherGuild"
  pollGuild(env)
  assert_equal(feature.enabled, false, "guild loss disables feature")
  assert_true(not hasAutoTargetEntry(env), "guild loss hides settings entry")
  assert_equal(env.BRTNW.SetEnabled("auto_target_select", true), false, "cannot enable while blocked")
  assert_true(countDestroyed(env) >= 2, "root and button destroyed on block")
  local gosBefore = #env.gos
  env:nextTimer()
  assert_equal(#env.gos, gosBefore, "timer must not rebuild hidden UI")

  env.RoleInfoModel.playerData.guildData.guildName = "HorizOn"
  pollGuild(env)
  assert_true(feature.enabled, "regaining HorizOn restores feature")
  assert_true(hasAutoTargetEntry(env), "regaining HorizOn restores settings entry")
  assert_true(#env.gos > gosBefore, "Auto Target UI rebuilt after allowed")
  view:RefreshTargetList(false)
  assert_equal(env.selectCalls, 1, "Auto Target works again after allowed")
end

-- 17. User's enabled preference is preserved across block/unblock transitions.
do
  local env = makeEnv()
  local feature = env.features.auto_target_select
  assert_true(env.BRTNW.SetEnabled("auto_target_select", false), "user can disable while allowed")
  assert_equal(feature.enabled, false)
  env.RoleInfoModel.playerData.guildData.guildName = "OtherGuild"
  pollGuild(env)
  assert_equal(feature.enabled, false)
  env.RoleInfoModel.playerData.guildData.guildName = "HorizOn"
  pollGuild(env)
  assert_equal(feature.enabled, false, "user-disabled feature stays disabled after allowed")
  assert_true(env.BRTNW.SetEnabled("auto_target_select", true), "user can enable while allowed")
  env.RoleInfoModel.playerData.guildData.guildName = "OtherGuild"
  pollGuild(env)
  assert_equal(feature.enabled, false)
  env.RoleInfoModel.playerData.guildData.guildName = "HorizOn"
  pollGuild(env)
  assert_equal(feature.enabled, true, "user-enabled feature is restored after allowed")
end

-- 17b. Extra playerId 60016915 is allowed even in another guild or without a guild.
do
  local env = makeEnv({withUi = true, guildName = "OtherGuild", playerId = 60016915})
  local feature = env.features.auto_target_select
  assert_true(feature.enabled, "extra playerId in another guild is allowed")
  assert_true(hasAutoTargetEntry(env), "settings entry visible for extra playerId")
  local logs = table.concat(env.logs, "\n")
  assert_true(string.find(logs, "GUILD_GATE allowed=1 guild=OtherGuild playerId=60016915", 1, true) ~= nil,
    "extra playerId allowed gate log")

  env.RoleInfoModel.playerData.guildData = nil
  pollGuild(env)
  assert_true(feature.enabled, "extra playerId without guild stays allowed")
  assert_true(hasAutoTargetEntry(env), "settings entry visible without guild for extra playerId")
  local logsNoGuild = table.concat(env.logs, "\n")
  assert_true(string.find(logsNoGuild, "GUILD_GATE allowed=1 guild=<none> playerId=60016915", 1, true) ~= nil,
    "extra playerId without guild allowed gate log")

  env.RoleInfoModel.playerData.playerId = 7001
  pollGuild(env)
  assert_equal(feature.enabled, false, "other playerId without guild stays blocked")
end

-- 18. Character switch / new scene: old scene timer is gone, Main view OnInit re-polls and restarts it.
do
  local env = makeEnv({withUi = true})
  local feature = env.features.auto_target_select
  assert_true(feature.enabled, "initial HorizOn allowed")
  env.RoleInfoModel.playerData.playerId = 999
  env.RoleInfoModel.playerData.name = "OtherChar"
  env.RoleInfoModel.playerData.guildData.guildName = "OtherGuild"
  -- The game clears its scene timers when leaving/entering with another character.
  env.timers = {}
  env.timerIndex = 0
  local hostClass = {OnInit = function(self) end}
  env.modules["MainGame/UI/Module/Main/View/DwonRightView"](hostClass)
  local host = env.makeHost()
  hostClass.OnInit(host)
  assert_equal(feature.enabled, false, "new scene OnInit must detect the other guild")
  assert_true(not hasAutoTargetEntry(env), "settings hidden after character switch")
  assert_true(#env.timers >= 1, "new scene timer must be scheduled")
  env.RoleInfoModel.playerData.guildData.guildName = "HorizOn"
  env:nextTimer()
  assert_true(feature.enabled, "restarted scene timer must follow the new guild")
  assert_true(hasAutoTargetEntry(env), "settings restored after allowed on new character")
end

-- Own guild watcher logs the live guild name from RoleInfoModel.
do
  local env = makeEnv()
  assert_true(env.defines.own_guild_watch ~= nil, "own_guild_watch must be defined")
  local callback = env.modules["MainGame/UI/Module/RoleInfo/Model/RoleInfoModel"]
  assert_true(callback ~= nil, "RoleInfoModel module must be hooked")
  env.RoleInfoModel = {
    playerData = {
      playerId = 60951053,
      name = "HZヽsemicolon",
      guildData = {guildName = "HorizOn", guildUUId = 777},
    },
  }
  callback({})
  local logs = table.concat(env.logs, "\n")
  assert_true(string.find(logs, "OWN_GUILD name=HorizOn", 1, true) ~= nil, "guild name logged")
  assert_true(string.find(logs, "role=HZヽsemicolon", 1, true) ~= nil, "role name logged")
  assert_equal(env.BRTNW.OwnGuildName(), "HorizOn", "OwnGuildName API")
  assert_true(#env.timers >= 1, "guild poll timer scheduled")

  env.RoleInfoModel.playerData.guildData.guildName = "NewGuild"
  local guard = 0
  while #env.timers > 0 and guard < 3 do
    local timer = table.remove(env.timers, 1)
    timer.fn()
    guard = guard + 1
  end
  logs = table.concat(env.logs, "\n")
  assert_true(string.find(logs, "OWN_GUILD name=NewGuild", 1, true) ~= nil, "guild change logged")
  assert_equal(env.BRTNW.OwnGuildName(), "NewGuild", "OwnGuildName follows change")

  env.RoleInfoModel.playerData.guildData.guildName = ""
  local last = env.timers[#env.timers]
  if last ~= nil then
    last.fn()
  end
  logs = table.concat(env.logs, "\n")
  assert_true(string.find(logs, "OWN_GUILD name=<none>", 1, true) ~= nil, "no-guild state logged")
  assert_equal(env.BRTNW.OwnGuildName(), nil, "OwnGuildName nil without guild")
end

return "ALL TARGET AUTO TESTS PASSED"
'''

result = L.execute(test)
print(result)
