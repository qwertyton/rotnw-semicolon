-- Runs Apocalypse Auto's trait transfers after a successful Boss Presets Apply.
-- If the applied Boss Preset has a custom Absorb plan configured, uses that
-- plan on the currently active Sky scheme. Otherwise falls back to Apocalypse
-- Auto's own plan and settings for the active scheme. Never switches schemes.
-- This version does not call ApocalypseAuto.Start and does not need the
-- Apocalypse Absorb page to be open. It uses Apocalypse Auto's public planning
-- functions and sends the same model/controller requests directly, waiting on
-- model state instead of UI events.

local function install()
  local root = rawget(_G, "BRTNW")
  if type(root) ~= "table" then
    return false
  end

  local boss = root.BossPresets
  local auto = root.ApocalypseAuto
  if type(boss) ~= "table" or type(auto) ~= "table" then
    return false
  end
  if type(boss.Run) ~= "function" then
    return false
  end
  if type(auto.NextMove) ~= "function" or type(auto.State) ~= "function"
    or type(auto.Planned) ~= "function" or type(auto.Settings) ~= "function"
    or type(auto.SlotKey) ~= "function" then
    return false
  end
  if boss.__BRTNW_ABSORB_AFTER_BOSS_V4 then
    return true
  end
  boss.__BRTNW_ABSORB_AFTER_BOSS_V4 = true

  local k_StartDelayMs = 200
  local k_PollMs = 200
  local k_ReplyTimeout = 10000
  local k_EditRetries = 20
  local k_MovesPerSlot = 8
  local k_DefaultSlotOrder = {4, 5, 6, 7, 8, 9, 10}

  local runner

  local function log(message)
    if type(root.Log) == "function" then
      pcall(root.Log, message)
    end
  end

  local function guard(fn)
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then
      log("BOSS_PRESETS_ABSORB error: " .. tostring(err))
      runner = nil
    end
  end

  local function schedule(ms, fn)
    if XHBattleMain == nil then
      return false
    end
    local add = XHBattleMain.AddTimer
    if type(add) ~= "function" then
      return false
    end
    local ok, err = pcall(add, XHBattleMain, ms, function()
      guard(fn)
    end)
    if not ok then
      log("BOSS_PRESETS_ABSORB timer error: " .. tostring(err))
      return false
    end
    return true
  end

  -- Auto's local SkyStarHelper is populated by an OnModule callback when the
  -- game module is loaded. SkyStarController and the SkyStar models may also
  -- be lazy-loaded by the Absorb page, so load them explicitly; the loader's
  -- require hook fires Auto's OnModule callbacks if they have not run yet.
  local k_NeededModules = {
    "MainGame/UI/Module/SkyStar/Model/SkyStarHelper",
    "MainGame/UI/Module/SkyStar/Model/SkyStarModel",
    "MainGame/UI/Module/SkyStar/Controller/SkyStarController",
    "MainGame/UI/Module/BagMain/Model/BagMainModel",
  }
  local function ensureSkyStarModules()
    if type(require) ~= "function" then
      return
    end
    for _, name in ipairs(k_NeededModules) do
      pcall(require, name)
    end
  end

  local function apocalypseEnabled()
    if type(root.Feature) ~= "function" then
      return true
    end
    local ok, feature = pcall(root.Feature, "apocalypse_auto_transfer")
    if not ok or nil == feature then
      return false
    end
    return feature.active ~= false and feature.enabled ~= false
  end

  local function autoRunning()
    if type(auto.Session) ~= "function" then
      return false
    end
    local ok, session = pcall(auto.Session)
    return ok and session ~= nil
  end

  local function slotOrder()
    local list, seen = {}, {}
    local source = k_DefaultSlotOrder
    if GameSettings ~= nil and GameSettings.EquipForgeAssemblyTypeSort ~= nil then
      source = GameSettings.EquipForgeAssemblyTypeSort
    end
    for _, value in ipairs(source) do
      local id = tonumber(value)
      if nil ~= id and id >= 4 and id <= 10 and not seen[id] then
        seen[id] = true
        list[#list + 1] = id
      end
    end
    if #list == 0 then
      for _, id in ipairs(k_DefaultSlotOrder) do
        list[#list + 1] = id
      end
    end
    return list
  end

  local function slotData(slotId)
    if SkyStarModel == nil then
      return nil
    end
    local ok, data = pcall(function()
      return SkyStarModel:GetSkyStarSlotDataBySlotId(slotId)
    end)
    if ok then
      return data
    end
    return nil
  end

  local function caseOf(slotId)
    local data = slotData(slotId)
    local id = data and tonumber(data.caseID) or 0
    return id or 0
  end

  local function activeScheme()
    if SkyStarModel == nil then
      return 0
    end
    local current = tonumber(SkyStarModel.currentEditSlotId)
    if nil ~= current then
      local id = caseOf(current)
      if 0 ~= id then
        return id
      end
    end
    local fallback = 0
    for _, slotId in ipairs(slotOrder()) do
      local data = slotData(slotId)
      local id = data and tonumber(data.caseID) or 0
      if 0 ~= id then
        if 0 == fallback then
          fallback = id
        end
        local equip = data and data.equipUUID
        if nil ~= equip and "" ~= equip then
          return id
        end
      end
    end
    return fallback
  end

  local function plannedFor(slotId, schemeId)
    local okKey, slotKey = pcall(auto.SlotKey, slotId)
    if not okKey or nil == slotKey then
      return nil, nil
    end
    local okList, list = pcall(auto.Planned, slotKey, schemeId)
    if okList and type(list) == "table" and #list > 0 then
      return list, slotKey
    end
    return nil, slotKey
  end

  local function defaultQualitySet()
    local allowed = {}
    for _, quality in ipairs({2, 3, 4, 5, 6}) do
      allowed[quality] = true
    end
    return allowed
  end

  local function qualitySet(source)
    if type(source) ~= "table" then
      return defaultQualitySet()
    end
    local allowed = {}
    for key, value in pairs(source) do
      local quality = tonumber(key)
      if nil ~= quality and value == true then
        allowed[quality] = true
      end
    end
    return allowed
  end

  local function absorbPlanFor(key)
    if nil == key then
      return nil
    end
    local value
    if type(boss.Absorb) == "function" then
      local ok, result = pcall(boss.Absorb, key)
      if ok then
        value = result
      end
    end
    if nil == value and type(boss.Preset) == "function" then
      local ok, preset = pcall(boss.Preset, key)
      if ok and type(preset) == "table" then
        value = preset.a
      end
    end
    if type(value) ~= "table" or type(value.p) ~= "table" then
      return nil
    end
    local plan = {
      p = {},
      settings = {
        q = qualitySet(value.q),
        h = value.h ~= false,
        s = value.s ~= false,
        f = value.f ~= false,
      },
    }
    local any = false
    for slotKey, list in pairs(value.p) do
      if type(slotKey) == "string" and type(list) == "table" and #list > 0 then
        local copy = {}
        for _, item in ipairs(list) do
          if type(item) == "string" and "" ~= item then
            copy[#copy + 1] = item
          end
        end
        if #copy > 0 then
          plan.p[slotKey] = copy
          any = true
        end
      end
    end
    if not any then
      return nil
    end
    return plan
  end

  local function lastAppliedKey()
    if type(boss.Store) == "function" then
      local ok, data = pcall(boss.Store)
      if ok and type(data) == "table" then
        return data.l
      end
    end
    return nil
  end

  local function finish(tag, detail)
    local r = runner
    if nil == r then
      return
    end
    runner = nil
    local extra = ""
    if nil ~= detail and "" ~= tostring(detail) then
      extra = " " .. tostring(detail)
    end
    if "done" == tag then
      log("BOSS_PRESETS_ABSORB done scheme=" .. tostring(r.schemeId) .. " moves=" .. tostring(r.sent or 0) .. extra)
    else
      log("BOSS_PRESETS_ABSORB " .. tostring(tag) .. " scheme=" .. tostring(r.schemeId)
        .. " sent=" .. tostring(r.sent or 0) .. extra)
    end
  end

  local function advanceSlot(r)
    r.index = r.index + 1
    r.slotMoves = 0
    r.editRetries = 0
    r.pendingMove = nil
  end

  local function sameMove(a, b)
    return nil ~= a and nil ~= b
      and a.pos == b.pos and a.replace == b.replace
      and nil ~= a.new and nil ~= b.new
      and a.new.uuid == b.new.uuid and a.new.pos == b.new.pos
  end

  local function targetOf(inst, pos)
    local entry = inst and inst.entry
    if nil == entry then
      return nil
    end
    local target = {pos = pos, shadow_type = entry.shadow_type, level = entry.level}
    if nil ~= entry.attr then
      target.attr_type = entry.attr.attr_type
      target.attr_value = entry.attr.attr_value
    end
    if nil ~= entry.buff then
      target.buff_id = entry.buff.buff_id
    end
    return target
  end

  local function transferApplied(slotId, target)
    if nil == target or BagMainModel == nil then
      return false
    end
    local ok, applied = pcall(function()
      local item = BagMainModel:GetSlotItem(slotId)
      local info = item and item:GetSkyStarInfo()
      local entries = info and info.entryAttrs
      if nil == entries then
        return false
      end
      local entry = entries[target.pos]
      if nil == entry or nil == entry.shadow_type then
        return false
      end
      if entry.shadow_type ~= target.shadow_type or entry.level ~= target.level then
        return false
      end
      if 1 == target.shadow_type then
        if nil == entry.attr then
          return false
        end
        return entry.attr.attr_type == target.attr_type and entry.attr.attr_value == target.attr_value
      elseif 2 == target.shadow_type then
        if nil == entry.buff then
          return false
        end
        return entry.buff.buff_id == target.buff_id
      end
      return false
    end)
    return ok and applied == true
  end

  local stepSlot
  local pollMove

  pollMove = function(r, slotId, move, target, elapsed)
    if runner ~= r then
      return
    end
    if transferApplied(slotId, target) then
      r.pending = nil
      if not schedule(20, function()
        if runner == r then
          stepSlot(r)
        end
      end) then
        finish("stopped", "timer unavailable")
      end
      return
    end
    elapsed = (elapsed or 0) + k_PollMs
    if elapsed >= k_ReplyTimeout then
      r.pending = nil
      finish("timeout", "slot=" .. tostring(slotId) .. " pos=" .. tostring(move.pos))
      return
    end
    if not schedule(k_PollMs, function()
      pollMove(r, slotId, move, target, elapsed)
    end) then
      r.pending = nil
      finish("stopped", "timer unavailable")
    end
  end

  local function sendPrepared(r, slotId, move)
    if runner ~= r then
      return
    end
    if SkyStarModel == nil or SkyStarController == nil or BagMainModel == nil then
      finish("stopped", "SkyStar modules unavailable")
      return
    end
    if not apocalypseEnabled() then
      finish("skipped", "feature disabled")
      return
    end
    if autoRunning() then
      finish("skipped", "Apocalypse Auto is running")
      return
    end
    if caseOf(slotId) ~= r.schemeId then
      advanceSlot(r)
      stepSlot(r)
      return
    end
    if tonumber(SkyStarModel.currentEditSlotId) ~= slotId then
      r.editRetries = (r.editRetries or 0) + 1
      if r.editRetries > k_EditRetries then
        r.pendingMove = nil
        finish("stopped", "could not select slot " .. tostring(slotId))
        return
      end
      local okEdit, errEdit = pcall(function()
        SkyStarModel:SetCurrentEditSlotId(slotId)
      end)
      if not okEdit then
        r.pendingMove = nil
        finish("stopped", "SetCurrentEditSlotId: " .. tostring(errEdit))
        return
      end
      if not schedule(50, function()
        sendPrepared(r, slotId, move)
      end) then
        r.pendingMove = nil
        finish("stopped", "timer unavailable")
      end
      return
    end

    local pending = r.pendingMove
    if nil == pending then
      finish("stopped", "missing pending move")
      return
    end
    local okNow, stateNow = pcall(auto.State, slotId)
    if not okNow or nil == stateNow then
      r.pendingMove = nil
      if not schedule(0, function()
        stepSlot(r)
      end) then
        finish("stopped", "timer unavailable")
      end
      return
    end
    local okNext, again = pcall(auto.NextMove, stateNow, pending.list, pending.settings)
    if not okNext then
      r.pendingMove = nil
      finish("stopped", "NextMove: " .. tostring(again))
      return
    end
    if not sameMove(again, move) then
      r.pendingMove = nil
      if not schedule(0, function()
        stepSlot(r)
      end) then
        finish("stopped", "timer unavailable")
      end
      return
    end

    local okData, data = pcall(function()
      return SkyStarModel:GetCultivateData()
    end)
    if not okData or nil == data then
      r.pendingMove = nil
      finish("stopped", "cultivate data unavailable")
      return
    end

    data.currentSelectStarCoreUUID = move.new.uuid
    data.currentSelectCandidatePos = move.new.pos
    data.currentSelectOwnedPos = move.pos

    local okRpc, errRpc = pcall(function()
      SkyStarController:ReqSkyStarAffix(move.replace)
    end)
    if not okRpc then
      r.pendingMove = nil
      finish("stopped", "ReqSkyStarAffix: " .. tostring(errRpc))
      return
    end

    r.pendingMove = nil
    r.slotMoves = (r.slotMoves or 0) + 1
    r.sent = (r.sent or 0) + 1
    r.pending = {slotId = slotId, move = move}

    local target = targetOf(move.new, move.pos)
    if nil == target then
      r.pending = nil
      finish("stopped", "move target missing slot=" .. tostring(slotId))
      return
    end
    if not schedule(k_PollMs, function()
      pollMove(r, slotId, move, target, 0)
    end) then
      r.pending = nil
      finish("stopped", "timer unavailable")
    end
  end

  stepSlot = function(r)
    if runner ~= r or r.pending ~= nil then
      return
    end
    if not apocalypseEnabled() then
      finish("skipped", "feature disabled")
      return
    end
    if autoRunning() then
      finish("skipped", "Apocalypse Auto is running")
      return
    end
    if SkyStarModel == nil or SkyStarController == nil or BagMainModel == nil then
      finish("stopped", "SkyStar modules unavailable")
      return
    end
    local slotId = r.slots[r.index]
    if nil == slotId then
      finish("done")
      return
    end
    if (r.slotMoves or 0) >= k_MovesPerSlot then
      advanceSlot(r)
      stepSlot(r)
      return
    end
    if caseOf(slotId) ~= r.schemeId then
      advanceSlot(r)
      stepSlot(r)
      return
    end
    local slotKey, list, planSettings
    if nil ~= r.plan then
      local okKey, value = pcall(auto.SlotKey, slotId)
      if not okKey or nil == value then
        advanceSlot(r)
        stepSlot(r)
        return
      end
      slotKey = tostring(value)
      local custom = r.plan.p[slotKey]
      if type(custom) == "table" and #custom > 0 then
        list = custom
        planSettings = r.plan.settings
      end
    else
      list, slotKey = plannedFor(slotId, r.schemeId)
    end
    if nil == list then
      advanceSlot(r)
      stepSlot(r)
      return
    end
    local okState, state = pcall(auto.State, slotId)
    if not okState or nil == state then
      advanceSlot(r)
      stepSlot(r)
      return
    end
    local settings = planSettings
    if nil == settings then
      local okSettings, value = pcall(auto.Settings)
      if not okSettings or nil == value then
        finish("stopped", "settings unavailable")
        return
      end
      settings = value
    end
    local okMove, move = pcall(auto.NextMove, state, list, settings)
    if not okMove then
      finish("stopped", "NextMove: " .. tostring(move))
      return
    end
    if nil == move or nil == move.new or nil == move.new.uuid then
      advanceSlot(r)
      stepSlot(r)
      return
    end
    r.pendingMove = {list = list, settings = settings, slotKey = slotKey}
    if tonumber(SkyStarModel.currentEditSlotId) ~= slotId then
      r.editRetries = 0
      local okEdit, errEdit = pcall(function()
        SkyStarModel:SetCurrentEditSlotId(slotId)
      end)
      if not okEdit then
        r.pendingMove = nil
        finish("stopped", "SetCurrentEditSlotId: " .. tostring(errEdit))
        return
      end
      if not schedule(50, function()
        sendPrepared(r, slotId, move)
      end) then
        r.pendingMove = nil
        finish("stopped", "timer unavailable")
      end
      return
    end
    sendPrepared(r, slotId, move)
  end

  local function start(key)
    if runner ~= nil then
      log("BOSS_PRESETS_ABSORB skipped: already running")
      return
    end
    if not apocalypseEnabled() then
      log("BOSS_PRESETS_ABSORB skipped: feature disabled")
      return
    end
    if autoRunning() then
      log("BOSS_PRESETS_ABSORB skipped: Apocalypse Auto is running")
      return
    end
    ensureSkyStarModules()
    if SkyStarModel == nil or SkyStarController == nil or BagMainModel == nil then
      log("BOSS_PRESETS_ABSORB skipped: SkyStar modules unavailable")
      return
    end
    if nil == key or "" == tostring(key) then
      key = lastAppliedKey()
    end
    local plan = absorbPlanFor(key)
    local okScheme, schemeId = pcall(activeScheme)
    if not okScheme then
      schemeId = 0
    end
    if nil == schemeId or 0 == schemeId then
      log("BOSS_PRESETS_ABSORB skipped: no active scheme")
      return
    end
    local slots = slotOrder()
    if nil == plan then
      local hasPlan = false
      for _, slotId in ipairs(slots) do
        if caseOf(slotId) == schemeId and plannedFor(slotId, schemeId) ~= nil then
          hasPlan = true
          break
        end
      end
      if not hasPlan then
        log("BOSS_PRESETS_ABSORB skipped: no plan for scheme " .. tostring(schemeId))
        return
      end
    end
    local r = {
      key = key,
      schemeId = schemeId,
      plan = plan,
      configured = plan ~= nil,
      slots = slots,
      index = 1,
      slotMoves = 0,
      sent = 0,
    }
    runner = r
    log("BOSS_PRESETS_ABSORB start scheme=" .. tostring(schemeId) .. (r.configured and " configured=1" or " configured=0"))
    if not schedule(0, function()
      if runner == r then
        stepSlot(r)
      end
    end) then
      runner = nil
      log("BOSS_PRESETS_ABSORB skipped: timer unavailable")
    end
  end

  local function startSoon(key)
    if not schedule(k_StartDelayMs, function()
      start(key)
    end) then
      start(key)
    end
  end

  local originalRun = boss.Run
  function boss.Run(plan, options)
    local appliedKey = type(plan) == "table" and plan.key or nil
    local originalFinish
    local wrapped = {}
    if type(options) == "table" then
      for k, v in pairs(options) do
        wrapped[k] = v
      end
      originalFinish = options.onFinish
    end
    wrapped.onFinish = function(session)
      if type(originalFinish) == "function" then
        originalFinish(session)
      end
      if session ~= nil and session.ok == true then
        local key = appliedKey
        if nil == key then
          key = lastAppliedKey()
        end
        startSoon(key)
      end
    end
    return originalRun(plan, wrapped)
  end

  return true
end

return install
