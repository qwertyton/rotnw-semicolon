-- Runs Apocalypse Auto's trait transfers after a successful Boss Presets Apply.
-- If the applied Boss Preset has a custom Absorb plan configured, uses that
-- plan on the currently active Sky scheme; slots without a custom list fall
-- back to Apocalypse Auto's own plan (slot 6 and 6a share one configured list).
-- Otherwise uses Apocalypse Auto's own plan and settings for the active scheme.
-- Never switches schemes.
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

  -- Give the game time to settle models touched by Boss Presets Apply before
  -- Absorb starts. Special Skill swap can touch Armor (slot 4), which is the
  -- first slot Absorb processes, so a short delay avoids reading stale data.
  local k_AuditDelayMs = 400
  local k_AuditRetries = 1
  local k_StartDelayMs = 800
  local k_PollMs = 200
  local k_ReplyTimeout = 10000
  local k_EditRetries = 20
  local k_MovesPerSlot = 24
  local k_MoveRetries = 2
  local k_RetryDelayMs = 100
  local k_DefaultSlotOrder = {4, 5, 6, 7, 8, 9, 10}

  local runner
  local absorbPending = false
  local refreshGuildGate
  local ownGuildPoll
  local ownGuildRestartTimer
  local startSeq = 0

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

  local function slotGearQuality(slotId)
    if BagMainModel == nil or type(BagMainModel.GetSlotItem) ~= "function" then
      return 0
    end
    local ok, item = pcall(BagMainModel.GetSlotItem, BagMainModel, slotId)
    if not ok or item == nil then
      return 0
    end
    local configs = rawget(_G, "ItemConfig")
    local config = type(configs) == "table" and item.item_id and configs[item.item_id] or nil
    local quality = config and tonumber(config.Quality)
    if nil == quality then
      quality = tonumber(item.quality)
    end
    return quality or 0
  end

  -- Weapon (slot 5) and Off-Hand (slot 6 / 6a) share the same Starcore
  -- candidate pool. Process the higher-quality weapon first so the better
  -- quality/red weapon keeps the best traits; ties keep the game's order.
  local function prioritizeWeaponSlots(slots)
    local index5, index6
    for index, slotId in ipairs(slots) do
      if 5 == slotId then
        index5 = index
      elseif 6 == slotId then
        index6 = index
      end
    end
    if nil == index5 or nil == index6 then
      return slots, nil
    end
    local quality5 = slotGearQuality(5)
    local quality6 = slotGearQuality(6)
    local swapped = false
    if quality6 > quality5 and index5 < index6 then
      slots[index5], slots[index6] = slots[index6], slots[index5]
      swapped = true
    elseif quality5 > quality6 and index6 < index5 then
      slots[index5], slots[index6] = slots[index6], slots[index5]
      swapped = true
    end
    return slots, {quality5 = quality5, quality6 = quality6, swapped = swapped}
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

  local function runeLog(text)
    log("BOSS_PRESETS_RUNE " .. tostring(text))
  end

  local k_RuneModules = {
    "MainGame/UI/Module/Scheme/Model/SchemeModel",
    "MainGame/UI/Module/Scheme/Controller/SchemeController",
  }

  local function gameGlobal(name)
    local value = rawget(_G, name)
    if nil == value then
      value = rawget(_ENV, name)
    end
    return value
  end

  local function ensureRuneModules()
    if type(require) ~= "function" then
      return
    end
    if nil ~= gameGlobal("SchemeModel") and nil ~= gameGlobal("SchemeController") then
      return
    end
    for _, name in ipairs(k_RuneModules) do
      pcall(require, name)
    end
  end

  local function runeType()
    local const = gameGlobal("CONST")
    local scheme = const and const.Scheme
    local types = scheme and scheme.Type
    return types and types.Talent
  end

  local function isGameValue(value)
    local kind = type(value)
    return "table" == kind or "userdata" == kind
  end

  local function runeSchemeName(data)
    if not isGameValue(data) then
      return ""
    end
    local ok, name = pcall(function()
      local getter = data.GetName
      if type(getter) == "function" then
        return getter(data)
      end
      return data.name
    end)
    if ok and nil ~= name then
      local text = tostring(name)
      if "" ~= text then
        return text
      end
    end
    local okCfg, cfg = pcall(function()
      return data.schoolConfig
    end)
    if okCfg and isGameValue(cfg) then
      local okName, cfgName = pcall(function()
        return cfg.Name
      end)
      if okName and nil ~= cfgName then
        return tostring(cfgName)
      end
    end
    return ""
  end

  local function runeSchemeList()
    ensureRuneModules()
    local model = gameGlobal("SchemeModel")
    local schemeType = runeType()
    if nil == schemeType or not isGameValue(model)
      or type(model.GetSchemeListByType) ~= "function" then
      return nil, nil, "rune-engine-unavailable"
    end
    local ok, list = pcall(model.GetSchemeListByType, model, schemeType)
    if not ok or not isGameValue(list) then
      return nil, nil, "rune-engine-unavailable"
    end
    return list, schemeType, nil
  end

  local function runePresetNames()
    local list = runeSchemeList()
    if nil == list then
      return {}
    end
    local out, seen = {}, {}
    for _, data in ipairs(list) do
      local name = runeSchemeName(data)
      if "" ~= name and not seen[name] then
        seen[name] = true
        out[#out + 1] = name
      end
    end
    return out
  end

  local function switchRunePreset(name)
    local list, schemeType, err = runeSchemeList()
    if nil == list then
      return false, err
    end
    local target
    for _, data in ipairs(list) do
      if runeSchemeName(data) == name then
        target = data
        break
      end
    end
    if nil == target then
      return false, "preset-missing"
    end
    local okUnlock, unlocked = pcall(function()
      if type(target.GetUnLockStatus) == "function" then
        return target:GetUnLockStatus()
      end
      return true
    end)
    if okUnlock and unlocked == false then
      return false, "locked"
    end
    local controller = gameGlobal("SchemeController")
    if not isGameValue(controller) or type(controller.ChangeScheme) ~= "function" then
      return false, "rune-engine-unavailable"
    end
    local okFields, cfg, targetId = pcall(function()
      return target.schoolConfig, target.id
    end)
    if not okFields then
      return false, "invalid-preset"
    end
    local targetType = isGameValue(cfg) and cfg.Type or schemeType
    if nil == targetType or nil == targetId then
      return false, "invalid-preset"
    end
    local okCall, accepted = pcall(controller.ChangeScheme, controller,
      targetType, targetId, nil, false, false)
    if not okCall then
      return false, "error: " .. tostring(accepted):gsub("%s+", " ")
    end
    if accepted == false then
      return false, "rejected"
    end
    return true, nil, targetId
  end

  local function runeNameFor(key)
    if nil == key or "" == tostring(key) then
      key = lastAppliedKey()
    end
    if nil == key or "" == tostring(key) then
      return nil, nil
    end
    key = tostring(key)
    if type(boss.Rune) == "function" then
      local ok, name = pcall(boss.Rune, key)
      if ok then
        if type(name) == "string" and "" ~= name then
          return name, key
        end
        return nil, key
      end
    end
    if type(boss.Preset) == "function" then
      local ok, preset = pcall(boss.Preset, key)
      if ok and type(preset) == "table" and type(preset.r) == "string" and "" ~= preset.r then
        return preset.r, key
      end
    end
    return nil, key
  end

  local function applyRuneFor(key)
    local name, resolvedKey = runeNameFor(key)
    local shownKey = tostring(resolvedKey or key or "?")
    if nil == name then
      runeLog("skip key=" .. shownKey .. " reason=not-set")
      return false
    end
    if not refreshGuildGate() then
      runeLog("skip key=" .. shownKey .. " name=" .. name .. " reason=guild-not-allowed")
      return false
    end
    local ok, result, detail, targetId = pcall(switchRunePreset, name)
    if not ok then
      runeLog("skip key=" .. shownKey .. " name=" .. name .. " reason=error: "
        .. tostring(result):gsub("%s+", " "))
      return false
    end
    if not result then
      runeLog("skip key=" .. shownKey .. " name=" .. name .. " reason=" .. tostring(detail or "failed"))
      return false
    end
    runeLog("done key=" .. shownKey .. " name=" .. name
      .. (nil ~= targetId and (" id=" .. tostring(targetId)) or ""))
    return true
  end

  boss.RunePresets = function()
    local ok, result = pcall(runePresetNames)
    if ok and type(result) == "table" then
      return result
    end
    return {}
  end

  local function finish(tag, detail)
    local r = runner
    if nil == r then
      return
    end
    runner = nil
    local extra = ""
    if "done" == tag then
      if (r.failed or 0) > 0 then
        extra = extra .. " failed=" .. tostring(r.failed)
      end
      if (r.skipped or 0) > 0 then
        extra = extra .. " skipped=" .. tostring(r.skipped)
      end
      local counts = r.slotCounts or {}
      local parts = {}
      for _, slotId in ipairs(r.slots or {}) do
        local count = counts[slotId] or 0
        if count > 0 then
          parts[#parts + 1] = tostring(slotId) .. ":" .. tostring(count)
        end
      end
      if #parts > 0 then
        extra = extra .. " slots=" .. table.concat(parts, ",")
      end
    end
    if nil ~= detail and "" ~= tostring(detail) then
      extra = extra .. " " .. tostring(detail)
    end
    if "done" == tag then
      log("BOSS_PRESETS_ABSORB done scheme=" .. tostring(r.schemeId) .. " moves=" .. tostring(r.sent or 0) .. extra)
    else
      log("BOSS_PRESETS_ABSORB " .. tostring(tag) .. " scheme=" .. tostring(r.schemeId)
        .. " sent=" .. tostring(r.sent or 0) .. extra)
    end
    if "replaced" ~= tag then
      applyRuneFor(r.key)
    end
  end

  local function advanceSlot(r)
    local current = r.slots and r.slots[r.index]
    if nil ~= current and (r.slotMoves or 0) > 0 then
      r.slotCounts = r.slotCounts or {}
      r.slotCounts[current] = (r.slotCounts[current] or 0) + r.slotMoves
    end
    r.index = r.index + 1
    r.slotMoves = 0
    r.editRetries = 0
    r.moveRetries = 0
    r.pendingMove = nil
  end

  local function resolveSlotPlan(r, slotId)
    local slotKey, list, planSettings
    if nil ~= r.plan then
      local okKey, value = pcall(auto.SlotKey, slotId)
      if not okKey or nil == value then
        return nil, nil, nil, "slot key unavailable"
      end
      slotKey = tostring(value)
      local custom = r.plan.p[slotKey]
      if (type(custom) ~= "table" or #custom == 0) and 6 == slotId then
        local alternate = ("6a" == slotKey) and "6" or "6a"
        if type(r.plan.p[alternate]) == "table" and #r.plan.p[alternate] > 0 then
          slotKey = alternate
          custom = r.plan.p[alternate]
        end
      end
      if type(custom) == "table" and #custom > 0 then
        list = custom
        planSettings = r.plan.settings
      else
        -- Slot has no custom list: fall back to Apocalypse Auto's own plan
        -- for the active scheme instead of silently leaving it unchanged.
        list, slotKey = plannedFor(slotId, r.schemeId)
      end
    else
      list, slotKey = plannedFor(slotId, r.schemeId)
    end
    if nil == list then
      return nil, nil, slotKey, "no plan"
    end
    local settings = planSettings
    if nil == settings then
      local okSettings, value = pcall(auto.Settings)
      if not okSettings or nil == value then
        return nil, nil, slotKey, "settings unavailable"
      end
      settings = value
    end
    return list, settings, slotKey, nil
  end

  local function plannedKeysOf(list)
    local keys, seen = {}, {}
    if type(auto.Levels) == "function" then
      local ok, entries = pcall(auto.Levels, list)
      if ok and type(entries) == "table" then
        for _, entry in ipairs(entries) do
          local key = entry and entry.key
          if nil ~= key and not seen[key] then
            seen[key] = true
            keys[#keys + 1] = tostring(key)
          end
        end
      end
    end
    if #keys == 0 then
      for _, item in ipairs(list or {}) do
        local key = tostring(item):gsub("^=", "")
        if "" ~= key and not seen[key] then
          seen[key] = true
          keys[#keys + 1] = key
        end
      end
    end
    return keys
  end

  local function ownedKeysOf(state)
    local keys, seen = {}, {}
    for _, inst in ipairs((state and state.owned) or {}) do
      local key = inst and inst.key
      if nil ~= key and not seen[key] then
        seen[key] = true
        keys[#keys + 1] = tostring(key)
      end
    end
    return keys, seen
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

  local function sameValue(a, b)
    if a == b then
      return true
    end
    local na, nb = tonumber(a), tonumber(b)
    if nil ~= na and nil ~= nb then
      local scale = math.max(1, math.abs(na), math.abs(nb))
      return math.abs(na - nb) <= 1e-6 * scale
    end
    return nil ~= a and nil ~= b and tostring(a) == tostring(b)
  end

  local function readEntry(slotId, pos)
    if BagMainModel == nil then
      return nil
    end
    local ok, copy = pcall(function()
      local item = BagMainModel:GetSlotItem(slotId)
      local info = item and item:GetSkyStarInfo()
      local entries = info and info.entryAttrs
      local entry = entries and entries[pos]
      if nil == entry then
        return nil
      end
      return {
        shadow_type = entry.shadow_type,
        level = entry.level,
        attr_type = entry.attr and entry.attr.attr_type or nil,
        attr_value = entry.attr and entry.attr.attr_value or nil,
        buff_id = entry.buff and entry.buff.buff_id or nil,
      }
    end)
    if not ok then
      return nil
    end
    return copy
  end

  local function entryMatches(entry, target)
    if entry.shadow_type ~= target.shadow_type then
      return false
    end
    if not sameValue(entry.level, target.level) then
      return false
    end
    if 1 == target.shadow_type then
      if nil == entry.attr then
        return false
      end
      return sameValue(entry.attr.attr_type, target.attr_type)
        and sameValue(entry.attr.attr_value, target.attr_value)
    elseif 2 == target.shadow_type then
      if nil == entry.buff then
        return false
      end
      return sameValue(entry.buff.buff_id, target.buff_id)
    end
    return false
  end

  local function entryChanged(before, entry)
    if nil == before then
      return false
    end
    if not sameValue(entry.shadow_type, before.shadow_type) then
      return true
    end
    if not sameValue(entry.level, before.level) then
      return true
    end
    if 1 == entry.shadow_type then
      if nil == entry.attr then
        return false
      end
      return not sameValue(entry.attr.attr_type, before.attr_type)
        or not sameValue(entry.attr.attr_value, before.attr_value)
    elseif 2 == entry.shadow_type then
      if nil == entry.buff then
        return false
      end
      return not sameValue(entry.buff.buff_id, before.buff_id)
    end
    return false
  end

  local function transferApplied(slotId, target, before)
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
      if entryMatches(entry, target) then
        return true
      end
      -- The server may store the applied entry in a slightly different form
      -- than move.new (rounding, level normalization). Treat the position as
      -- updated when it changed from the pre-RPC snapshot with the same type.
      return entry.shadow_type == target.shadow_type and entryChanged(before, entry)
    end)
    return ok and applied == true
  end

  local stepSlot
  local pollMove
  local audit

  local function retryLater(r)
    if not schedule(0, function()
      if runner == r then
        stepSlot(r)
      end
    end) then
      finish("stopped", "timer unavailable")
    end
  end

  local function skipSlot(r, slotId, reason)
    r.pending = nil
    r.pendingMove = nil
    r.skipped = (r.skipped or 0) + 1
    log("BOSS_PRESETS_ABSORB skip slot=" .. tostring(slotId) .. " reason=" .. tostring(reason))
    advanceSlot(r)
    retryLater(r)
  end

  local function failMove(r, slotId, reason, detail)
    r.pending = nil
    r.pendingMove = nil
    local text = tostring(reason)
    if nil ~= detail and "" ~= tostring(detail) then
      text = text .. " " .. tostring(detail)
    end
    r.moveRetries = (r.moveRetries or 0) + 1
    if r.moveRetries <= k_MoveRetries then
      log("BOSS_PRESETS_ABSORB retry slot=" .. tostring(slotId) .. " attempt=" .. tostring(r.moveRetries) .. " " .. text)
      if not schedule(k_RetryDelayMs, function()
        if runner == r then
          stepSlot(r)
        end
      end) then
        finish("stopped", "timer unavailable")
      end
      return
    end
    r.moveRetries = 0
    r.failed = (r.failed or 0) + 1
    log("BOSS_PRESETS_ABSORB move failed slot=" .. tostring(slotId) .. " " .. text)
    advanceSlot(r)
    retryLater(r)
  end

  pollMove = function(r, slotId, move, target, before, elapsed)
    if runner ~= r then
      return
    end
    if transferApplied(slotId, target, before) then
      r.pending = nil
      r.moveRetries = 0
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
      failMove(r, slotId, "timeout", "pos=" .. tostring(move.pos))
      return
    end
    if not schedule(k_PollMs, function()
      pollMove(r, slotId, move, target, before, elapsed)
    end) then
      r.pending = nil
      finish("stopped", "timer unavailable")
    end
  end

  local function sendPrepared(r, slotId, move)
    if runner ~= r then
      return
    end
    if not refreshGuildGate() then
      finish("skipped", "guild not allowed")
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
      skipSlot(r, slotId, "scheme changed")
      return
    end
    if tonumber(SkyStarModel.currentEditSlotId) ~= slotId then
      r.editRetries = (r.editRetries or 0) + 1
      if r.editRetries > k_EditRetries then
        skipSlot(r, slotId, "could not select slot")
        return
      end
      local okEdit, errEdit = pcall(function()
        SkyStarModel:SetCurrentEditSlotId(slotId)
      end)
      if not okEdit then
        skipSlot(r, slotId, "SetCurrentEditSlotId: " .. tostring(errEdit))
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
      skipSlot(r, slotId, "missing pending move")
      return
    end
    local okNow, stateNow = pcall(auto.State, slotId)
    if not okNow or nil == stateNow then
      skipSlot(r, slotId, "state unavailable")
      return
    end
    local okNext, again = pcall(auto.NextMove, stateNow, pending.list, pending.settings)
    if not okNext then
      skipSlot(r, slotId, "NextMove: " .. tostring(again))
      return
    end
    if not sameMove(again, move) then
      r.pendingMove = nil
      retryLater(r)
      return
    end

    local okData, data = pcall(function()
      return SkyStarModel:GetCultivateData()
    end)
    if not okData or nil == data then
      skipSlot(r, slotId, "cultivate data unavailable")
      return
    end

    data.currentSelectStarCoreUUID = move.new.uuid
    data.currentSelectCandidatePos = move.new.pos
    data.currentSelectOwnedPos = move.pos

    local before = readEntry(slotId, move.pos)
    local okRpc, errRpc = pcall(function()
      SkyStarController:ReqSkyStarAffix(move.replace)
    end)
    if not okRpc then
      failMove(r, slotId, "ReqSkyStarAffix", tostring(errRpc))
      return
    end

    r.pendingMove = nil
    r.slotMoves = (r.slotMoves or 0) + 1
    r.sent = (r.sent or 0) + 1
    r.pending = {slotId = slotId, move = move}

    local target = targetOf(move.new, move.pos)
    if nil == target then
      failMove(r, slotId, "move target missing")
      return
    end
    if not schedule(k_PollMs, function()
      pollMove(r, slotId, move, target, before, 0)
    end) then
      r.pending = nil
      finish("stopped", "timer unavailable")
    end
  end

  stepSlot = function(r)
    if runner ~= r or r.pending ~= nil then
      return
    end
    if not refreshGuildGate() then
      finish("skipped", "guild not allowed")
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
      if r.auditing then
        return
      end
      r.auditing = true
      if not schedule(k_AuditDelayMs, function()
        audit(r)
      end) then
        r.auditing = false
        finish("done", "verify=skipped timer unavailable")
      end
      return
    end
    if (r.slotMoves or 0) >= k_MovesPerSlot then
      skipSlot(r, slotId, "move limit reached")
      return
    end
    if caseOf(slotId) ~= r.schemeId then
      skipSlot(r, slotId, "scheme mismatch")
      return
    end
    local list, settings, slotKey, planErr = resolveSlotPlan(r, slotId)
    if nil == list then
      if "settings unavailable" == planErr then
        finish("stopped", "settings unavailable")
      else
        skipSlot(r, slotId, planErr or "no plan")
      end
      return
    end
    local okState, state = pcall(auto.State, slotId)
    if not okState or nil == state then
      skipSlot(r, slotId, "state unavailable")
      return
    end
    local okMove, move = pcall(auto.NextMove, state, list, settings)
    if not okMove then
      skipSlot(r, slotId, "NextMove: " .. tostring(move))
      return
    end
    if nil == move or nil == move.new or nil == move.new.uuid then
      advanceSlot(r)
      retryLater(r)
      return
    end
    r.pendingMove = {list = list, settings = settings, slotKey = slotKey}
    if tonumber(SkyStarModel.currentEditSlotId) ~= slotId then
      r.editRetries = 0
      local okEdit, errEdit = pcall(function()
        SkyStarModel:SetCurrentEditSlotId(slotId)
      end)
      if not okEdit then
        skipSlot(r, slotId, "SetCurrentEditSlotId: " .. tostring(errEdit))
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

  -- Final audit: wait for the game model to settle, then verify every slot
  -- against the same plan/settings used while transferring. Any remaining
  -- NextMove is real pending work; listed keys not currently worn are logged
  -- separately as "missing" because tie/capacity lists may intentionally
  -- keep only the best subset of the configured traits.
  audit = function(r)
    if runner ~= r or r.pending ~= nil then
      return
    end
    local pendingSlots = {}
    for _, slotId in ipairs(r.slots or {}) do
      if caseOf(slotId) ~= r.schemeId then
        log("BOSS_PRESETS_ABSORB verify slot=" .. tostring(slotId) .. " ok=0 skipped=scheme_mismatch")
      else
        local list, settings, slotKey, planErr = resolveSlotPlan(r, slotId)
        if nil == list then
          log("BOSS_PRESETS_ABSORB verify slot=" .. tostring(slotId) .. " ok=0 skipped=" .. tostring(planErr or "no plan"))
        else
          local okState, state = pcall(auto.State, slotId)
          if not okState or nil == state then
            pendingSlots[#pendingSlots + 1] = slotId
            log("BOSS_PRESETS_ABSORB verify slot=" .. tostring(slotId)
              .. " ok=0 key=" .. tostring(slotKey) .. " error=state unavailable")
          else
            local okMove, move = pcall(auto.NextMove, state, list, settings)
            local ownedKeys, ownedSet = ownedKeysOf(state)
            local desiredKeys = plannedKeysOf(list)
            local missing = {}
            for _, key in ipairs(desiredKeys) do
              if not ownedSet[key] then
                missing[#missing + 1] = key
              end
            end
            local pending = (not okMove)
              or (nil ~= move and nil ~= move.new and nil ~= move.new.uuid)
            if pending then
              pendingSlots[#pendingSlots + 1] = slotId
            end
            local line = "BOSS_PRESETS_ABSORB verify slot=" .. tostring(slotId)
              .. " ok=" .. (pending and "0" or "1")
              .. " key=" .. tostring(slotKey)
              .. " keys=" .. (#ownedKeys > 0 and table.concat(ownedKeys, ",") or "-")
            if #missing > 0 then
              line = line .. " missing=" .. table.concat(missing, ",")
            end
            if not okMove then
              line = line .. " error=" .. tostring(move):gsub("%s+", " ")
            elseif pending then
              line = line .. " pending=pos" .. tostring(move.pos)
                .. " new=" .. tostring(move.new and move.new.key or "?")
            end
            log(line)
          end
        end
      end
    end
    if #pendingSlots > 0 then
      if (r.auditPass or 0) < k_AuditRetries and (r.failed or 0) == 0 then
        r.auditPass = (r.auditPass or 0) + 1
        log("BOSS_PRESETS_ABSORB verify retry pass=" .. tostring(r.auditPass)
          .. " slots=" .. table.concat(pendingSlots, ","))
        r.auditing = false
        r.index = 1
        r.slotMoves = 0
        r.editRetries = 0
        r.moveRetries = 0
        r.pendingMove = nil
        r.pending = nil
        retryLater(r)
        return
      end
      r.auditing = false
      finish("done", "verify=mismatch slots=" .. table.concat(pendingSlots, ","))
      return
    end
    r.auditing = false
    finish("done", "verify=ok")
  end

  -- Guild gate: characters whose guild name is exactly "HorizOn" may use the
  -- features added or modified by rotnw-semicolon. Extra playerIds listed in
  -- k_GuildGateExtraPlayerIds are also allowed regardless of their guild
  -- (including no guild at all). The state starts blocked until the live
  -- RoleInfoModel confirms the guild name or the playerId. Blocked only
  -- disables the gated features (never rewrites their saved PlayerPrefs
  -- preference) and hides their entries from Semicolon Settings.
  local k_GuildGateName = "HorizOn"
  local k_GuildGateExtraPlayerIds = {
    ["60016915"] = true,
  }
  local k_GatedFeatureList = {"boss_presets", "dismantle_filters", "auto_target_select"}
  local k_GatedFeatureSet = {}
  for _, id in ipairs(k_GatedFeatureList) do
    k_GatedFeatureSet[id] = true
  end
  local guildGate = {
    name = nil,
    playerId = nil,
    allowed = false,
    seen = false,
    prefs = {},
    features = {},
    catalogAll = nil,
  }

  local function trimGuildName(value)
    if type(value) ~= "string" then
      return nil
    end
    return string.match(value, "^%s*(.-)%s*$")
  end

  local function readOwnGuildInfo()
    local model = rawget(_G, "RoleInfoModel")
    if nil == model then
      return nil
    end
    local player = model.playerData
    if nil == player then
      return nil
    end
    local guild = player.guildData
    if nil == guild then
      return "", nil, trimGuildName(player.name) or "", player.playerId
    end
    return trimGuildName(guild.guildName) or "", guild.guildUUId,
      trimGuildName(player.name) or "", player.playerId
  end

  local function setFeatureEnabledRaw(feature, enabled)
    if feature.enabled == enabled then
      return
    end
    feature.enabled = enabled
    local toggles = feature.toggles
    if type(toggles) == "table" then
      for _, fn in ipairs(toggles) do
        local ok, err = pcall(fn, enabled)
        if not ok then
          log("GUILD_GATE toggle error " .. tostring(feature.id) .. ": " .. tostring(err))
        end
      end
    end
  end

  local function applyCatalogVisibility()
    local catalog = root.Catalog
    if type(catalog) ~= "table" or type(catalog.entries) ~= "table" or nil == guildGate.catalogAll then
      return
    end
    local entries = catalog.entries
    local kept = {}
    for _, entry in ipairs(guildGate.catalogAll) do
      local featureId = type(entry) == "table" and entry.feature or nil
      if guildGate.allowed or not k_GatedFeatureSet[featureId] then
        kept[#kept + 1] = entry
      end
    end
    for index = #entries, 1, -1 do
      entries[index] = nil
    end
    for index, entry in ipairs(kept) do
      entries[index] = entry
    end
  end

  local function applyGuildGate()
    for _, id in ipairs(k_GatedFeatureList) do
      local feature = guildGate.features[id]
      if nil == feature and type(root.Feature) == "function" then
        local ok, found = pcall(root.Feature, id)
        if ok and type(found) == "table" then
          feature = found
          guildGate.features[id] = feature
        end
      end
      if type(feature) == "table" then
        if nil == guildGate.prefs[id] then
          guildGate.prefs[id] = feature.enabled ~= false
        end
        local target = guildGate.allowed and guildGate.prefs[id] or false
        if feature.enabled ~= target then
          setFeatureEnabledRaw(feature, target)
        end
      end
    end
    applyCatalogVisibility()
  end

  local function setGuildName(rawName, rawPlayerId)
    local name = trimGuildName(rawName)
    local inGuild = name ~= nil and "" ~= name
    local playerId = nil
    if type(rawPlayerId) == "number" then
      playerId = tostring(rawPlayerId)
    elseif type(rawPlayerId) == "string" and "" ~= rawPlayerId then
      playerId = rawPlayerId
    end
    local guildAllowed = name ~= nil and name == k_GuildGateName
    local idAllowed = playerId ~= nil and k_GuildGateExtraPlayerIds[playerId] == true
    local allowed = guildAllowed or idAllowed
    if guildGate.seen and guildGate.allowed == allowed and guildGate.name == name
      and guildGate.playerId == playerId then
      return
    end
    guildGate.seen = true
    guildGate.allowed = allowed
    guildGate.name = name
    guildGate.playerId = playerId
    applyGuildGate()
    local shown = inGuild and name or "<none>"
    log("GUILD_GATE allowed=" .. (allowed and "1" or "0") .. " guild=" .. shown
      .. " playerId=" .. (playerId or "<none>"))
    if not allowed and runner ~= nil then
      finish("skipped", "guild not allowed")
    end
  end

  refreshGuildGate = function()
    local okRead, name, _, _, playerId = pcall(readOwnGuildInfo)
    if not okRead then
      name = nil
      playerId = nil
    end
    setGuildName(name, playerId)
    return guildGate.allowed
  end

  local function installGuildGate()
    local catalog = root.Catalog
    if type(catalog) == "table" and type(catalog.entries) == "table" and nil == guildGate.catalogAll then
      guildGate.catalogAll = {}
      for index, entry in ipairs(catalog.entries) do
        guildGate.catalogAll[index] = entry
      end
    end
    local originalSetEnabled = root.SetEnabled
    if type(originalSetEnabled) == "function" and not root.__BRTNW_GUILD_GATE_SETENABLED then
      root.__BRTNW_GUILD_GATE_SETENABLED = true
      root.SetEnabled = function(id, on)
        if k_GatedFeatureSet[id] and not guildGate.allowed then
          return false
        end
        local result = originalSetEnabled(id, on)
        if k_GatedFeatureSet[id] and guildGate.allowed then
          guildGate.prefs[id] = on and true or false
        end
        return result
      end
    end
    applyGuildGate()
    refreshGuildGate()
    return true
  end

  local function start(key)
    if not refreshGuildGate() then
      log("BOSS_PRESETS_ABSORB skipped: guild not allowed")
      return
    end
    if runner ~= nil then
      log("BOSS_PRESETS_ABSORB replacing active run")
      finish("replaced", "new apply")
    end
    if not apocalypseEnabled() then
      log("BOSS_PRESETS_ABSORB skipped: feature disabled")
      applyRuneFor(key)
      return
    end
    if autoRunning() then
      log("BOSS_PRESETS_ABSORB skipped: Apocalypse Auto is running")
      applyRuneFor(key)
      return
    end
    ensureSkyStarModules()
    if SkyStarModel == nil or SkyStarController == nil or BagMainModel == nil then
      log("BOSS_PRESETS_ABSORB skipped: SkyStar modules unavailable")
      applyRuneFor(key)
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
      applyRuneFor(key)
      return
    end
    local slots, weaponInfo = prioritizeWeaponSlots(slotOrder())
    if nil ~= weaponInfo then
      log("BOSS_PRESETS_ABSORB weapon priority order=" .. table.concat(slots, ",")
        .. " quality5=" .. tostring(weaponInfo.quality5)
        .. " quality6=" .. tostring(weaponInfo.quality6)
        .. " swapped=" .. (weaponInfo.swapped and "1" or "0"))
    end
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
        applyRuneFor(key)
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
      slotCounts = {},
      auditPass = 0,
      moveRetries = 0,
      failed = 0,
      skipped = 0,
      sent = 0,
    }
    runner = r
    log("BOSS_PRESETS_ABSORB start scheme=" .. tostring(schemeId)
      .. (r.configured and " configured=1" or " configured=0")
      .. " key=" .. tostring(key))
    if not schedule(0, function()
      if runner == r then
        stepSlot(r)
      end
    end) then
      runner = nil
      log("BOSS_PRESETS_ABSORB skipped: timer unavailable")
      applyRuneFor(key)
    end
  end

  local function startSoon(key)
    if not refreshGuildGate() then
      log("BOSS_PRESETS_ABSORB skipped: guild not allowed")
      return
    end
    startSeq = startSeq + 1
    local seq = startSeq
    absorbPending = true
    if runner ~= nil then
      log("BOSS_PRESETS_ABSORB replacing active run")
      finish("replaced", "new apply")
    end
    local function begin()
      if seq == startSeq then
        absorbPending = false
        start(key)
      end
    end
    if not schedule(k_StartDelayMs, begin) then
      begin()
    end
  end

  -- Auto Target Select: picks the first valid target from the in-game Target
  -- List (GuildGVG TargetListView) when the player has no current target that
  -- is still on the list. Keeps a manually chosen target while it stays valid.
  -- The list is refreshed in the background even when its panel is collapsed.
  local function installTargetAuto()
    if type(root.Define) ~= "function" then
      return false
    end
    if root.__BRTNW_TARGET_AUTO_SELECT_INSTALLED then
      return true
    end
    root.__BRTNW_TARGET_AUTO_SELECT_INSTALLED = true

    if type(root.CatalogIdOf) == "table" then
      root.CatalogIdOf.auto_target_select = "auto-target-select"
    end
    local catalog = root.Catalog
    if type(catalog) == "table" and type(catalog.entries) == "table" then
      local exists = false
      for _, entry in ipairs(catalog.entries) do
        if type(entry) == "table" and entry.feature == "auto_target_select" then
          exists = true
          break
        end
      end
      if not exists then
        catalog.entries[#catalog.entries + 1] = {
          id = "auto-target-select",
          tab = "features",
          section = "tools",
          name = "Auto Target Select",
          desc = "Automatically selects the first valid target from the in-game Target List whenever you have no current target. Keeps your manual target while it is still on the list.",
          feature = "auto_target_select",
        }
      end
    end

    local okDefine, errDefine = pcall(root.Define, "auto_target_select", function(F)
      local state = {
        view = nil,
        token = 0,
        lastId = nil,
        lastSkip = nil,
        lastError = nil,
        names = {},
        synced = false,
        observed = nil,
        autoId = nil,
        manualId = nil,
        font = nil,
        uiHost = nil,
        ui = nil,
        uiOpen = false,
        uiSig = nil,
      }
      local k_RefreshMs = 1000
      local k_PrefKey = "BRTNW_AutoTarget_Name"
      local k_MaxNames = 24

      local function targetLog(text)
        log("TARGET_AUTO_SELECT " .. tostring(text))
      end

      local function isOn()
        return F.active == true and F.enabled == true
      end

      local function targetSchedule(ms, fn)
        if XHBattleMain == nil then
          return false
        end
        local add = XHBattleMain.AddTimer
        if type(add) ~= "function" then
          return false
        end
        local ok, err = pcall(add, XHBattleMain, ms, function()
          local callOk, callErr = xpcall(fn, debug.traceback)
          if not callOk then
            targetLog("timer error: " .. tostring(callErr))
          end
        end)
        return ok
      end

      local function globalTable(name)
        local value = rawget(_G, name)
        if type(value) == "table" then
          return value
        end
        return nil
      end

      local function normalizeName(value)
        if type(value) ~= "string" then
          return nil
        end
        local name = string.match(value, "^%s*(.-)%s*$")
        if nil == name or "" == name then
          return nil
        end
        return name
      end

      local function prefsApi()
        local ue = globalTable("UnityEngine")
        local prefs = ue ~= nil and ue.PlayerPrefs or nil
        if prefs ~= nil then
          return prefs
        end
        return nil
      end

      local function loadPreferredNames()
        local names, seen = {}, {}
        local prefs = prefsApi()
        if prefs == nil then
          return names
        end
        local ok, value = pcall(function()
          return prefs.GetString(k_PrefKey)
        end)
        if not ok or type(value) ~= "string" then
          return names
        end
        for line in string.gmatch(value .. "\n", "([^\n]*)\n") do
          local name = normalizeName(line)
          if nil ~= name and not seen[name] and #names < k_MaxNames then
            seen[name] = true
            names[#names + 1] = name
          end
        end
        return names
      end

      local function savePreferredNames()
        local prefs = prefsApi()
        if prefs == nil then
          return false
        end
        local text = table.concat(state.names, "\n")
        return (pcall(function()
          if "" == text then
            if type(prefs.DeleteKey) == "function" then
              prefs.DeleteKey(k_PrefKey)
            end
          else
            prefs.SetString(k_PrefKey, text)
          end
          if type(prefs.Save) == "function" then
            prefs.Save()
          end
        end))
      end

      local function nameIndex(name)
        for index = 1, #state.names do
          if state.names[index] == name then
            return index
          end
        end
        return nil
      end

      state.names = loadPreferredNames()

      local function entryId(entry)
        if type(entry) == "number" then
          if entry ~= 0 then
            return entry
          end
          return nil
        end
        if type(entry) == "string" then
          if "" ~= entry then
            return entry
          end
          return nil
        end
        if type(entry) == "table" then
          local id = entry.m_ObjectID
          if nil ~= id and id ~= 0 and "" ~= id then
            return id
          end
        end
        return nil
      end

      local function entryName(entry, id)
        local bridge = globalTable("XHSGObjectBridge")
        if bridge ~= nil and type(bridge.GetObjectName) == "function" then
          local ok, name = pcall(bridge.GetObjectName, id)
          if ok and type(name) == "string" then
            return name
          end
        end
        local manager = globalTable("XHObjectManager")
        if manager ~= nil and type(manager.GetObjectName) == "function" then
          local target = type(entry) == "table" and entry or id
          local ok, name = pcall(manager.GetObjectName, target)
          if ok and type(name) == "string" then
            return name
          end
        end
        return nil
      end

      local lockUnavailableLogged = false
      local function lockCurTarget(id)
        local operate = globalTable("OperateModel")
        if operate == nil then
          return false
        end
        local setter = operate.SetCurLockTarget
        if type(setter) == "function" then
          local ok, err = pcall(setter, operate, id)
          if not ok then
            ok, err = pcall(setter, id)
          end
          if ok then
            return true
          end
          if not lockUnavailableLogged then
            lockUnavailableLogged = true
            targetLog("SetCurLockTarget error: " .. tostring(err))
          end
          return false
        end
        if not lockUnavailableLogged then
          lockUnavailableLogged = true
          local names = {}
          for key, value in pairs(operate) do
            if type(value) == "function" then
              names[#names + 1] = tostring(key)
            end
          end
          local meta = getmetatable(operate)
          if type(meta) == "table" then
            local index = meta.__index
            if type(index) == "table" then
              for key, value in pairs(index) do
                if type(value) == "function" then
                  names[#names + 1] = tostring(key)
                end
              end
            end
          end
          table.sort(names)
          targetLog("SetCurLockTarget missing operate fns=" .. table.concat(names, ","))
        end
        return false
      end

      local function selectTarget(entry, id)
        local battleBridge = globalTable("XHBattleBridge")
        if battleBridge ~= nil and type(battleBridge.IsHeroInTeamFollow) == "function" then
          local ok, follow = pcall(battleBridge.IsHeroInTeamFollow)
          if ok and follow then
            return false, "team_follow"
          end
        end
        local dungeon = globalTable("DungeonController")
        if dungeon ~= nil and type(dungeon.IsOpenDungeonAutomation) == "function" then
          local ok, auto = pcall(dungeon.IsOpenDungeonAutomation, dungeon)
          if ok and auto then
            return false, "dungeon_auto"
          end
        end
        local events = globalTable("XHEventType")
        local eventId = events ~= nil and events.k_HeroSelectTarget or nil
        if nil == eventId then
          return false, "no_event"
        end

        local bridge = globalTable("XHSGObjectBridge")
        if bridge ~= nil and type(bridge.SetSkillTargetId) == "function"
          and type(bridge.GetHeroObjectId) == "function" then
          local heroId = bridge.GetHeroObjectId()
          if nil ~= heroId then
            bridge.SetSkillTargetId(heroId, id)
            lockCurTarget(id)
            if type(bridge.InvokeEvent) == "function" then
              bridge.InvokeEvent(heroId, eventId, id)
            end
            return true
          end
        end

        local manager = globalTable("ObjectManager")
        local hero = manager ~= nil and manager.m_Hero or nil
        if type(hero) == "table" then
          local skill = hero.m_XHSkillComponent
          if type(skill) == "table" and type(skill.SetSkillTargetID) == "function" then
            local targetId = id
            if type(entry) == "table" and nil ~= entry.m_ObjectID then
              targetId = entry.m_ObjectID
            end
            skill:SetSkillTargetID(targetId)
            lockCurTarget(targetId)
            local battle = globalTable("XHBattleMain")
            if battle ~= nil and type(battle.InvokeEvent) == "function" then
              battle:InvokeEvent(hero, eventId, targetId)
            end
            return true
          end
        end
        return false, "no_api"
      end

      local function refreshAuto(view)
        if not refreshGuildGate() then
          return
        end
        local list = view ~= nil and view.m_targetObjectList or nil
        if type(list) ~= "table" or #list == 0 then
          state.lastId = nil
          return
        end

        local current = nil
        local operate = globalTable("OperateModel")
        if operate ~= nil then
          local value = operate.curLockObject
          if nil ~= value and 0 ~= value and "" ~= value then
            current = value
          end
        end

        local order = {}
        for index = 1, #state.names do
          local name = state.names[index]
          if nil == order[name] then
            order[name] = index
          end
        end
        local hasOrder = next(order) ~= nil

        local firstEntry, firstId, firstIndex
        local currentEntry
        local preferredEntry, preferredId, preferredIndex, bestOrder
        local hasLast = false
        for index = 1, #list do
          local entry = list[index]
          local id = entryId(entry)
          if nil ~= id then
            if nil == firstId then
              firstEntry, firstId, firstIndex = entry, id, index
            end
            if nil ~= current and id == current then
              currentEntry = entry
            end
            if nil ~= state.lastId and id == state.lastId then
              hasLast = true
            end
            if hasOrder then
              local name = normalizeName(entryName(entry, id))
              local rank = nil ~= name and order[name] or nil
              if nil ~= rank and (nil == bestOrder or rank < bestOrder) then
                preferredEntry, preferredId, preferredIndex, bestOrder = entry, id, index, rank
              end
            end
          end
        end
        if nil == firstId then
          return
        end

        if not state.synced then
          state.synced = true
          state.observed = current
        else
          if current ~= nil and current ~= state.observed and current ~= state.autoId
            and current ~= state.manualId and nil ~= currentEntry then
            state.manualId = current
            state.autoId = nil
            state.lastSkip = nil
            local manualName = normalizeName(entryName(currentEntry, current))
            targetLog("manual hold id=" .. tostring(current) .. " name=" .. tostring(manualName or "?"))
          end
          if nil ~= state.autoId and current == state.autoId then
            state.autoId = nil
          end
          state.observed = current
        end

        local chosenEntry, chosenId, chosenIndex
        if nil ~= preferredId then
          -- Priority names always win: even a manually picked target is
          -- switched away from while a priority name is in the list.
          if nil ~= current and current == preferredId then
            state.manualId = nil
            state.lastId = nil
            state.lastSkip = nil
            return
          end
          if nil == current and state.lastId == preferredId then
            state.manualId = nil
            return
          end
          state.manualId = nil
          chosenEntry, chosenId, chosenIndex = preferredEntry, preferredId, preferredIndex
        else
          if nil ~= state.manualId then
            if nil ~= current and current == state.manualId and nil ~= currentEntry then
              state.lastId = nil
              state.lastSkip = nil
              return
            end
            state.manualId = nil
          end
          if nil ~= current and nil ~= currentEntry then
            state.lastId = nil
            state.lastSkip = nil
            return
          elseif nil == current and hasLast then
            return
          else
            chosenEntry, chosenId, chosenIndex = firstEntry, firstId, firstIndex
          end
        end

        local ok, done, reason = pcall(selectTarget, chosenEntry, chosenId)
        if not ok then
          local message = tostring(done)
          if state.lastError ~= message then
            state.lastError = message
            targetLog("select error: " .. message)
          end
          return
        end
        if done then
          state.lastId = chosenId
          state.autoId = chosenId
          state.lastSkip = nil
          state.lastError = nil
          local name = entryName(chosenEntry, chosenId)
          targetLog("selected id=" .. tostring(chosenId) .. " name=" .. tostring(name or "?")
            .. " index=" .. tostring(chosenIndex)
            .. (nil ~= bestOrder and (" order=" .. tostring(bestOrder)) or ""))
        elseif state.lastSkip ~= tostring(reason) then
          state.lastSkip = tostring(reason)
          targetLog("skipped: " .. tostring(reason))
        end
      end

      local buildUi, togglePanel, refreshPanel, updateUiFromView

      local function destroyUi()
        local ui = state.ui
        state.ui = nil
        state.uiOpen = false
        state.uiSig = nil
        if nil ~= ui then
          pcall(function()
            if nil ~= ui.root then
              UnityEngine.Object.Destroy(ui.root)
            end
            if nil ~= ui.button then
              UnityEngine.Object.Destroy(ui.button)
            end
          end)
        end
      end

      local function ensureTimer()
        state.token = state.token + 1
        local token = state.token
        local function tick()
          if token ~= state.token then
            return
          end
          local view = state.view
          if view ~= nil then
            refreshGuildGate()
            if isOn() then
              local targetListObj = view.targetListObj
              local active = targetListObj ~= nil and targetListObj.activeSelf == true
              if not active then
                local ok, err = pcall(function()
                  view:RefreshTargetList(false)
                end)
                if ok then
                  state.lastError = nil
                elseif state.lastError ~= tostring(err) then
                  state.lastError = tostring(err)
                  targetLog("refresh error: " .. tostring(err))
                end
              end
            end
            if isOn() and nil == state.ui then
              pcall(buildUi, view)
            end
            if nil ~= updateUiFromView then
              pcall(updateUiFromView)
            end
          end
          targetSchedule(k_RefreshMs, tick)
        end
        targetSchedule(k_RefreshMs, tick)
      end

      local function wrapAfter(holder, key, callback)
        if type(holder) ~= "table" then
          return false
        end
        local original = holder[key]
        if type(original) ~= "function" then
          return false
        end
        holder[key] = function(...)
          local args = table.pack(...)
          local results = table.pack(original(table.unpack(args, 1, args.n)))
          local ok, err = xpcall(function()
            callback(table.unpack(args, 1, args.n))
          end, debug.traceback)
          if not ok then
            targetLog(key .. " error: " .. tostring(err))
          end
          return table.unpack(results, 1, results.n)
        end
        return true
      end

      local function listTargets()
        local targets = {}
        local view = state.view
        local list = view ~= nil and view.m_targetObjectList or nil
        if type(list) ~= "table" then
          return targets
        end
        for index = 1, #list do
          local entry = list[index]
          local id = entryId(entry)
          if nil ~= id then
            local name = normalizeName(entryName(entry, id))
            if nil ~= name then
              targets[#targets + 1] = {id = id, name = name, index = index}
            end
          end
        end
        return targets
      end

      local function afterNamesChanged()
        savePreferredNames()
        state.lastId = nil
        state.lastSkip = nil
        state.manualId = nil
        state.uiSig = nil
        if nil ~= refreshPanel and state.ui ~= nil and state.uiOpen then
          pcall(refreshPanel)
        end
        if state.view ~= nil then
          pcall(function()
            state.view:RefreshTargetList(false)
          end)
        end
      end

      local function addPreferred(name)
        name = normalizeName(name)
        if nil == name or nil ~= nameIndex(name) or #state.names >= k_MaxNames then
          return
        end
        state.names[#state.names + 1] = name
        targetLog("priority add name=" .. name .. " order=" .. tostring(#state.names))
        afterNamesChanged()
      end

      local function removePreferred(index)
        local name = state.names[index]
        if nil == name then
          return
        end
        table.remove(state.names, index)
        targetLog("priority remove name=" .. name)
        afterNamesChanged()
      end

      local function movePreferred(index, delta)
        local target = index + delta
        local name = state.names[index]
        if nil == name or target < 1 or target > #state.names then
          return
        end
        state.names[index], state.names[target] = state.names[target], state.names[index]
        targetLog("priority move name=" .. name .. " order=" .. tostring(target))
        afterNamesChanged()
      end

      local function makeKit(ui, font)
        local Core = SGEngine.Core.ForLuaUtility
        local K = {
          rectType = typeof(UnityEngine.RectTransform),
          shapeType = typeof(SGEngine.UI.SGRoundedRect),
          textType = typeof(SGEngine.UI.SGText),
          buttonType = typeof(SGEngine.UI.SGButton),
          TextAnchor = UnityEngine.TextAnchor,
          Core = Core,
        }

        function K.node(name, parent)
          local go = UnityEngine.GameObject.New(name)
          local rect = Core.GetOrAddComponent(go, K.rectType)
          CommonUtil.ResetTransform(go.transform, parent)
          return go, rect
        end

        function K.centered(rect, width, height, x, y)
          rect.anchorMin = Vector2.New(0.5, 0.5)
          rect.anchorMax = Vector2.New(0.5, 0.5)
          rect.pivot = Vector2.New(0.5, 0.5)
          rect.sizeDelta = Vector2.New(width, height)
          rect.anchoredPosition = Vector2.New(x or 0, y or 0)
        end

        function K.blocker(go, onClick)
          ui:AddButtonListener(Core.GetOrAddComponent(go, K.buttonType), onClick or function()
          end)
        end

        function K.scroll(parent, x, y, width, height)
          local viewportGo, viewportRect = K.node("List", parent)
          viewportRect.anchorMin = Vector2.New(0, 1)
          viewportRect.anchorMax = Vector2.New(0, 1)
          viewportRect.pivot = Vector2.New(0, 1)
          viewportRect.sizeDelta = Vector2.New(width, height)
          viewportRect.anchoredPosition = Vector2.New(x, -y)
          local maskType = System.Type.GetType("UnityEngine.UI.RectMask2D, UnityEngine.UI")
          if nil ~= maskType then
            Core.GetOrAddComponent(viewportGo, maskType)
          end
          local viewportImage = Core.GetOrAddComponent(viewportGo, typeof(SGEngine.UI.SGImage))
          viewportImage.IsEmpty = true
          viewportImage.raycastTarget = true
          local contentGo, contentRect = K.node("Content", viewportGo.transform)
          contentRect.anchorMin = Vector2.New(0, 1)
          contentRect.anchorMax = Vector2.New(1, 1)
          contentRect.pivot = Vector2.New(0.5, 1)
          contentRect.sizeDelta = Vector2.New(0, 0)
          local scroll = Core.GetOrAddComponent(viewportGo, typeof(UnityEngine.UI.ScrollRect))
          scroll.viewport = viewportRect
          scroll.content = contentRect
          scroll.horizontal = false
          scroll.vertical = true
          return contentGo, contentRect, viewportGo, scroll
        end

        function K.layer(parent)
          local L = {parent = parent, pools = {}, used = {}}

          function L:make(kind)
            local go, rect = K.node("BRTNW_AutoTarget_" .. kind, self.parent)
            rect.anchorMin = Vector2.New(0, 1)
            rect.anchorMax = Vector2.New(0, 1)
            rect.pivot = Vector2.New(0, 1)
            local w = {go = go, rect = rect}
            if "box" == kind then
              w.shape = Core.GetOrAddComponent(go, K.shapeType)
              w.button = Core.GetOrAddComponent(go, K.buttonType)
              ui:AddButtonListener(w.button, function()
                if nil ~= w.onClick then
                  w.onClick()
                end
              end)
            else
              w.text = Core.GetOrAddComponent(go, K.textType)
              w.text.localizationKey = 2147483646
              w.text.font = font
              w.text.supportRichText = true
              w.text.raycastTarget = false
            end
            return w
          end

          function L:take(kind)
            self.used[kind] = (self.used[kind] or 0) + 1
            self.pools[kind] = self.pools[kind] or {}
            local w = self.pools[kind][self.used[kind]]
            if nil == w then
              w = self:make(kind)
              self.pools[kind][self.used[kind]] = w
            end
            w.go:SetActive(true)
            w.go.transform:SetAsLastSibling()
            return w
          end

          function L:begin()
            self.used = {}
          end

          function L:finish()
            for kind, list in pairs(self.pools) do
              for i = (self.used[kind] or 0) + 1, #list do
                list[i].go:SetActive(false)
                list[i].onClick = nil
              end
            end
          end

          local function at(w, x, y, width, height)
            w.rect.sizeDelta = Vector2.New(width, height)
            w.rect.anchoredPosition = Vector2.New(x, -y)
            return w
          end

          function L:box(x, y, width, height, color, onClick)
            local w = at(self:take("box"), x, y, width, height)
            w.shape.color = color
            w.shape.raycastTarget = nil ~= onClick
            w.onClick = onClick
            return w
          end

          function L:label(x, y, width, height, str, size, color, align, fit)
            local w = at(self:take("text"), x, y, width, height)
            w.text.text = str or ""
            w.text.fontSize = size
            w.text.color = color
            w.text.alignment = align or K.TextAnchor.MiddleLeft
            w.text.resizeTextForBestFit = true == fit
            if fit then
              w.text.resizeTextMinSize = math.floor(size * 0.55)
              w.text.resizeTextMaxSize = size
            end
            return w
          end

          return L
        end

        return K
      end

      local function findCanvasRoot(transform)
        local okType, rectType = pcall(function()
          return typeof(UnityEngine.RectTransform)
        end)
        local topRect = nil
        local current = transform
        for _ = 1, 64 do
          if nil == current then
            break
          end
          if okType and nil ~= rectType then
            local ok, component = pcall(function()
              return current:GetComponent(rectType)
            end)
            if ok and nil ~= component then
              topRect = current
            end
          end
          local okParent, parent = pcall(function()
            return current.parent
          end)
          if not okParent or nil == parent then
            break
          end
          current = parent
        end
        if nil ~= topRect then
          return topRect
        end
        local okTr, tr = pcall(function()
          return transform.parent
        end)
        if okTr and nil ~= tr then
          return tr
        end
        return nil
      end

      local function findFontFromView(view)
        local okType, textType = pcall(function()
          return typeof(SGEngine.UI.SGText)
        end)
        if not okType or nil == textType then
          return nil
        end
        local roots = {view.targetObjTrigger, view.settingObj, view.settingTypeBtn5, view.targetListObj}
        for index = 1, #roots do
          local root = roots[index]
          if nil ~= root then
            local ok, found = pcall(function()
              local tr = root.transform or root
              return tr:GetComponentInChildren(textType)
            end)
            if not ok or nil == found then
              ok, found = pcall(function()
                local tr = root.transform or root
                return tr:GetComponentInChildren(textType, true)
              end)
            end
            if ok and nil ~= found and nil ~= found.font then
              return found.font
            end
          end
        end
        return nil
      end

      local function findBossPresetKit()
        local boss = root.BossPresets
        if type(boss) ~= "table" or type(boss.Hud) ~= "function" then
          return nil, 0
        end
        local ok, list = pcall(boss.Hud)
        if not ok or type(list) ~= "table" then
          return nil, 0
        end
        for index = 1, #list do
          local h = list[index]
          local kit = type(h) == "table" and h.kit or nil
          if type(kit) == "table" and type(kit.layer) == "function" then
            return kit, #list
          end
        end
        return nil, #list
      end

      buildUi = function(view)
        if not isOn() or state.ui ~= nil or nil == view then
          return state.ui ~= nil
        end
        local bossKit, hudCount = findBossPresetKit()
        local useBossKit = bossKit ~= nil
        if not useBossKit then
          if nil == state.uiHost and nil ~= view then
            state.uiHost = view
          end
          if nil == state.font and nil ~= view then
            local okFont, font = pcall(findFontFromView, view)
            if okFont and nil ~= font then
              state.font = font
              state.fontSource = "view"
            end
          end
        end
        local host, font = state.uiHost, state.font
        if (not useBossKit)
          and (nil == host or nil == font or nil == view.targetObjTrigger or nil == view.settingObj) then
          local note = "missing host=" .. tostring(host ~= nil) .. " font=" .. tostring(font ~= nil)
            .. " trigger=" .. tostring(view.targetObjTrigger ~= nil) .. " setting=" .. tostring(view.settingObj ~= nil)
            .. " source=" .. tostring(state.fontSource or "none") .. " hud=" .. tostring(hudCount)
          if state.uiNote ~= note then
            state.uiNote = note
            targetLog(note)
          end
          return false
        end
        local okBuild, result = pcall(function()
          local K
          if useBossKit then
            K = bossKit
            state.fontSource = "bosspresetskit"
          else
            K = makeKit(host, font)
          end
          local function makeLayer(parent)
            local base = K.layer(parent)
            if not useBossKit then
              return base
            end
            local L = {}
            function L:begin() return base:begin() end
            function L:finish() return base:finish() end
            function L:box(x, y, width, height, color, onClick)
              return base:box(nil, x, y, width, height, color, onClick)
            end
            function L:label(x, y, width, height, str, size, color, align, fit)
              return base:label(x, y, width, height, str, size, color, align, fit)
            end
            return L
          end
          local TextAnchor = K.TextAnchor
          local COL = {
            bg = Color.New(0.17, 0.18, 0.22, 0.92),
            button = Color.New(0.35, 0.64, 0.96, 1),
            white = Color.New(1, 1, 1, 1),
            dim = Color.New(1, 1, 1, 0.82),
            hit = Color.New(0, 0, 0, 0),
            clear = Color.New(0, 0, 0, 0),
          }
          local PW, PH = 660, 720

          local triggerTransform = view.targetObjTrigger.transform
          local rootParent = findCanvasRoot(triggerTransform) or triggerTransform.parent
          if nil == rootParent then
            return false
          end

          local rootGo, rootRect = K.node("BRTNW_AutoTargetUI", rootParent)
          rootRect.anchorMin = Vector2.New(0.5, 0.5)
          rootRect.anchorMax = Vector2.New(0.5, 0.5)
          rootRect.pivot = Vector2.New(0.5, 0.5)
          rootRect.sizeDelta = Vector2.New(0, 0)
          rootRect.anchoredPosition = Vector2.New(0, 0)

          local catcherGo, catcherRect = K.node("Bg", rootGo.transform)
          K.centered(catcherRect, 6000, 6000)
          local catcher = K.Core.GetOrAddComponent(catcherGo, K.shapeType)
          catcher.color = COL.clear
          catcher.raycastTarget = true
          K.blocker(catcherGo, function()
            togglePanel(view)
          end)

          local frameGo, frameRect = K.node("Frame", rootGo.transform)
          K.centered(frameRect, PW, PH)
          local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
          frame.color = COL.bg
          frame.raycastTarget = true
          K.blocker(frameGo)
          local panel = makeLayer(frameGo.transform)

          local layout = {
            colL = 24,
            colR = 344,
            colW = 292,
            listTop = 136,
            rowH = 32,
            pitch = 36,
          }
          layout.listHeight = PH - layout.listTop - 12
          local leftContent, leftRect, _, leftScroll = K.scroll(frameGo.transform, layout.colL,
            layout.listTop, layout.colW, layout.listHeight)
          local rightContent, rightRect, _, rightScroll = K.scroll(frameGo.transform, layout.colR,
            layout.listTop, layout.colW, layout.listHeight)
          for _, scroll in ipairs({leftScroll, rightScroll}) do
            if nil ~= scroll then
              pcall(function()
                scroll.horizontal = false
                scroll.vertical = true
                scroll.inertia = false
                scroll.scrollSensitivity = 36
              end)
            end
          end
          local leftList = makeLayer(leftContent.transform)
          local rightList = makeLayer(rightContent.transform)

          -- Trigger button appears with the white filter panel (settingObj) and
          -- sits just outside its top-right corner.
          local btnGo, btnRect = K.node("AutoTargetListButton", view.settingObj.transform)
          local btnW, btnH = 190, 46
          btnRect.anchorMin = Vector2.New(1, 1)
          btnRect.anchorMax = Vector2.New(1, 1)
          btnRect.pivot = Vector2.New(0, 1)
          btnRect.sizeDelta = Vector2.New(btnW, btnH)
          btnRect.anchoredPosition = Vector2.New(10, -8)
          local btnShape = K.Core.GetOrAddComponent(btnGo, K.shapeType)
          btnShape.color = COL.button
          btnShape.raycastTarget = true
          K.blocker(btnGo, function()
            togglePanel(view)
          end)
          local btnLayer = makeLayer(btnGo.transform)
          btnLayer:begin()
          btnLayer:label(0, 0, btnW, btnH, "Auto Target List", 22, COL.white,
            TextAnchor.MiddleCenter, true)
          btnLayer:finish()
          btnGo.transform:SetAsLastSibling()

          state.ui = {
            view = view,
            K = K,
            colors = COL,
            root = rootGo,
            rootRect = rootRect,
            frame = frameGo,
            panel = panel,
            button = btnGo,
            width = PW,
            height = PH,
            layout = layout,
            leftList = leftList,
            rightList = rightList,
            leftContent = leftRect,
            rightContent = rightRect,
            leftScroll = leftScroll,
            rightScroll = rightScroll,
          }
          rootGo:SetActive(false)
          return true
        end)
        if not okBuild or not result then
          if not okBuild then
            targetLog("ui build error: " .. tostring(result))
          end
          state.ui = nil
          return false
        end
        targetLog("ui ready fontSource=" .. tostring(state.fontSource or "none"))
        return true
      end

      local function clampList(contentRect, contentHeight, viewHeight)
        if nil == contentRect then
          return
        end
        contentRect.sizeDelta = Vector2.New(0, contentHeight)
        local ok, offset = pcall(function()
          local pos = contentRect.anchoredPosition
          return pos ~= nil and tonumber(pos.y) or 0
        end)
        if not ok or nil == offset then
          offset = 0
        end
        local limit = math.max(0, contentHeight - viewHeight)
        local clamped = offset
        if clamped < 0 then
          clamped = 0
        elseif clamped > limit then
          clamped = limit
        end
        if clamped ~= offset then
          contentRect.anchoredPosition = Vector2.New(0, clamped)
        end
      end

      local function resetPanelScroll(ui)
        if nil == ui then
          return
        end
        pcall(function()
          if nil ~= ui.leftContent then
            ui.leftContent.anchoredPosition = Vector2.New(0, 0)
          end
          if nil ~= ui.rightContent then
            ui.rightContent.anchoredPosition = Vector2.New(0, 0)
          end
          if nil ~= ui.leftScroll then
            ui.leftScroll:StopMovement()
          end
          if nil ~= ui.rightScroll then
            ui.rightScroll:StopMovement()
          end
        end)
      end

      refreshPanel = function()
        local ui = state.ui
        if nil == ui then
          return
        end
        local panel, COL, K = ui.panel, ui.colors, ui.K
        local TextAnchor = K.TextAnchor
        local PW, PH = ui.width, ui.height
        local layout = ui.layout
        local colL, colR, colW = layout.colL, layout.colR, layout.colW
        local rowH, pitch = layout.rowH, layout.pitch
        panel:begin()
        panel:label(24, 14, PW - 110, 44, "Auto Target List", 30, COL.white, TextAnchor.MiddleLeft)
        panel:label(PW - 64, 14, 44, 44, "X", 28, COL.white, TextAnchor.MiddleCenter)
        panel:box(PW - 68, 14, 52, 44, COL.hit, function()
          togglePanel(ui.view)
        end)
        panel:label(24, 60, PW - 48, 30, "Lowest order is chosen first. Tap a target to add it.", 20, COL.dim,
          TextAnchor.MiddleLeft, true)
        local headY = 102
        panel:label(colL, headY, colW, 30, "Priority names (" .. tostring(#state.names) .. ")", 23, COL.white,
          TextAnchor.MiddleLeft)
        panel:label(colR, headY, colW, 30, "Current targets (tap to add)", 23, COL.white, TextAnchor.MiddleLeft)
        panel:finish()

        local left = ui.leftList
        left:begin()
        for orderIndex = 1, #state.names do
          local name = state.names[orderIndex]
          local ry = (orderIndex - 1) * pitch
          left:label(0, ry, 160, rowH, "#" .. tostring(orderIndex) .. " " .. name, 21, COL.white,
            TextAnchor.MiddleLeft, true)
          local bx = 164
          left:label(bx, ry, 36, rowH, "UP", 18, COL.white, TextAnchor.MiddleCenter)
          left:label(bx + 38, ry, 36, rowH, "DN", 18, COL.white, TextAnchor.MiddleCenter)
          left:label(bx + 76, ry, 28, rowH, "X", 20, COL.white, TextAnchor.MiddleCenter)
          local captured = orderIndex
          left:box(bx, ry, 36, rowH, COL.hit, function()
            movePreferred(captured, -1)
          end)
          left:box(bx + 38, ry, 36, rowH, COL.hit, function()
            movePreferred(captured, 1)
          end)
          left:box(bx + 76, ry, 28, rowH, COL.hit, function()
            removePreferred(captured)
          end)
        end
        if #state.names == 0 then
          left:label(0, 0, colW, rowH, "No priority names yet.", 21, COL.dim, TextAnchor.MiddleLeft)
        end
        left:finish()
        local leftHeight = #state.names > 0 and #state.names * pitch or rowH
        clampList(ui.leftContent, leftHeight, layout.listHeight)

        local targets = listTargets()
        local right = ui.rightList
        right:begin()
        if #targets == 0 then
          right:label(0, 0, colW, rowH, "No targets in the list right now.", 21, COL.dim,
            TextAnchor.MiddleLeft, true)
        else
          for targetIndex = 1, #targets do
            local target = targets[targetIndex]
            local ry = (targetIndex - 1) * pitch
            local added = nil ~= nameIndex(target.name)
            local text = tostring(target.index) .. ". " .. target.name .. (added and "  [added]" or "  +")
            right:label(0, ry, colW, rowH, text, 21, added and COL.dim or COL.white,
              TextAnchor.MiddleLeft, true)
            if not added then
              local addName = target.name
              right:box(0, ry, colW, rowH, COL.hit, function()
                addPreferred(addName)
              end)
            end
          end
        end
        right:finish()
        local rightHeight = #targets > 0 and #targets * pitch or rowH
        clampList(ui.rightContent, rightHeight, layout.listHeight)
      end

      updateUiFromView = function()
        if state.ui == nil or not state.uiOpen or nil == refreshPanel then
          return
        end
        local parts = {}
        local targets = listTargets()
        for index = 1, #targets do
          local target = targets[index]
          parts[#parts + 1] = tostring(target.index) .. ":" .. target.name
        end
        local sig = table.concat(parts, "|")
        if sig ~= state.uiSig then
          state.uiSig = sig
          local ok, err = pcall(refreshPanel)
          if not ok then
            targetLog("panel error: " .. tostring(err))
          end
        end
      end

      togglePanel = function(view)
        if not isOn() then
          return
        end
        if state.ui == nil and not buildUi(view) then
          return
        end
        local ui = state.ui
        if nil == ui then
          return
        end
        state.uiOpen = not state.uiOpen
        ui.root:SetActive(state.uiOpen)
        if state.uiOpen then
          ui.root.transform:SetAsLastSibling()
          if type(view.RefreshTargetList) == "function" then
            pcall(function()
              view:RefreshTargetList(false)
            end)
          end
          state.uiSig = nil
          local ok, err = pcall(refreshPanel)
          if not ok then
            targetLog("panel error: " .. tostring(err))
          end
          updateUiFromView()
          resetPanelScroll(ui)
        end
      end

      F:OnModule("MainGame/UI/Module/GuildGVG/View/TargetListView", function(View)
        wrapAfter(View, "OnOpen", function(self)
          refreshGuildGate()
          destroyUi()
          state.view = self
          state.lastId = nil
          state.lastSkip = nil
          state.lastError = nil
          state.synced = false
          state.observed = nil
          state.autoId = nil
          state.manualId = nil
          if isOn() then
            local okOpenUi, openedUi = pcall(buildUi, self)
            targetLog("open uiHost=" .. tostring(state.uiHost ~= nil) .. " font=" .. tostring(state.font ~= nil)
              .. " ui=" .. tostring(state.ui ~= nil) .. " ok=" .. tostring(okOpenUi and openedUi == true))
          end
          ensureTimer()
        end)
        wrapAfter(View, "OnClose", function(self)
          if state.view == self then
            if state.uiOpen and state.ui ~= nil then
              state.uiOpen = false
              pcall(function()
                state.ui.root:SetActive(false)
              end)
            end
            state.view = nil
            state.token = state.token + 1
            state.lastId = nil
            state.manualId = nil
          end
        end)
        wrapAfter(View, "RefreshTargetList", function(self)
          if not isOn() then
            return
          end
          refreshAuto(self)
          updateUiFromView()
        end)
      end)

      local function bindFontHost(moduleName)
        F:OnModule(moduleName, function(View)
          wrapAfter(View, "OnInit", function(self)
            if nil ~= self.num and nil ~= self.num.font then
              state.font = self.num.font
              state.fontSource = "host"
            end
            state.uiHost = self
            if nil ~= state.view and nil == state.ui then
              pcall(buildUi, state.view)
            end
          end)
        end)
      end
      bindFontHost("MainGame/UI/Module/Main/View/DwonRightView")
      bindFontHost("MainGame/UI/Module/Main/PCView/SkillView_PC")

      local function onFeatureToggle(enabled)
        if not enabled then
          destroyUi()
        elseif state.view ~= nil then
          pcall(buildUi, state.view)
        end
      end
      if type(F.OnToggle) == "function" then
        F:OnToggle(onFeatureToggle)
      end

      F.AutoTarget = {
        Add = addPreferred,
        Remove = removePreferred,
        Move = movePreferred,
        List = function()
          local out = {}
          for index = 1, #state.names do
            out[index] = state.names[index]
          end
          return out
        end,
        Open = function()
          if nil ~= state.view and isOn() then
            togglePanel(state.view)
          end
        end,
      }
    end)

    if not okDefine then
      log("TARGET_AUTO_SELECT define error: " .. tostring(errDefine))
      return false
    end
    return true
  end

  installTargetAuto()
  installGuildGate()

  -- Own guild check: log the active character's guild name from the live
  -- RoleInfoModel so any user can verify it from rotnw-semicolon.log. The name is
  -- logged once when first available and again whenever it changes.
  local function installOwnGuildWatch()
    if type(root.Define) ~= "function" then
      return false
    end
    if root.__BRTNW_OWN_GUILD_WATCH_INSTALLED then
      return true
    end
    root.__BRTNW_OWN_GUILD_WATCH_INSTALLED = true

    local ok, err = pcall(root.Define, "own_guild_watch", function(F)
      local k_PollMs = 2000
      local timerGen = 0
      local lastKey
      local lastError

      local function trim(value)
        if type(value) ~= "string" then
          return nil
        end
        return string.match(value, "^%s*(.-)%s*$")
      end

      local function readOwn()
        local model = rawget(_G, "RoleInfoModel")
        if nil == model then
          return nil
        end
        local player = model.playerData
        if nil == player then
          return nil
        end
        local guild = player.guildData
        if nil == guild then
          return "", nil, trim(player.name) or "", player.playerId
        end
        return trim(guild.guildName) or "", guild.guildUUId, trim(player.name) or "", player.playerId
      end

      local function poll()
        local okRead, name, guildId, roleName, playerId = pcall(readOwn)
        if not okRead then
          setGuildName(nil)
          local text = tostring(name)
          if text ~= lastError then
            lastError = text
            log("OWN_GUILD read error: " .. text)
          end
          return
        end
        lastError = nil
        if nil == name then
          setGuildName(nil)
          lastKey = nil
          return
        end
        setGuildName(name, playerId)
        local key = tostring(name) .. "|" .. tostring(guildId or "") .. "|" .. tostring(roleName) .. "|" .. tostring(playerId or "")
        if key == lastKey then
          return
        end
        lastKey = key
        local shown = "" ~= name and name or "<none>"
        log("OWN_GUILD name=" .. shown .. " role=" .. tostring(roleName)
          .. " playerId=" .. tostring(playerId or "") .. " guildId=" .. tostring(guildId or ""))
      end

      local function addTimer(ms, fn)
        local battle = rawget(_G, "XHBattleMain")
        if nil == battle then
          return false
        end
        local okAdd, add = pcall(function()
          return battle.AddTimer
        end)
        if not okAdd or type(add) ~= "function" then
          return false
        end
        local okTimer = pcall(add, battle, ms, function()
          local okCall, callErr = xpcall(fn, debug.traceback)
          if not okCall then
            log("OWN_GUILD timer error: " .. tostring(callErr))
          end
        end)
        return okTimer
      end

      -- XHBattleMain timers belong to the current scene and stop when the
      -- player logs out or switches characters. Each new timer gets a new
      -- generation; older timer chains exit on their next tick, so calling
      -- ensureTimer again from a fresh scene keeps polling alive.
      local function ensureTimer()
        timerGen = timerGen + 1
        local gen = timerGen
        local function tick()
          if gen ~= timerGen then
            return
          end
          poll()
          addTimer(k_PollMs, tick)
        end
        addTimer(k_PollMs, tick)
      end

      F:OnModule("MainGame/UI/Module/RoleInfo/Model/RoleInfoModel", function()
        poll()
        ensureTimer()
      end)

      -- The main HUD views are rebuilt when entering the game or switching
      -- characters. Re-read the guild and restart the scene timer there so the
      -- gate follows the newly logged-in character instead of a dead timer.
      -- Wrap OnInit directly (same approach as Auto Target Select) to avoid
      -- touching BetterRTNW's fingerprint table.
      local function bindViewRefresh(moduleName)
        F:OnModule(moduleName, function(View)
          if type(View) ~= "table" or rawget(View, "__BRTNW_GUILD_GATE_ONINIT") then
            return
          end
          local original = View.OnInit
          if type(original) ~= "function" then
            return
          end
          View.__BRTNW_GUILD_GATE_ONINIT = true
          View.OnInit = function(self, ...)
            local results = table.pack(original(self, ...))
            local ok, err = pcall(function()
              poll()
              ensureTimer()
            end)
            if not ok then
              log("OWN_GUILD init hook error: " .. tostring(err))
            end
            return table.unpack(results, 1, results.n)
          end
        end)
      end
      bindViewRefresh("MainGame/UI/Module/Main/View/DwonRightView")
      bindViewRefresh("MainGame/UI/Module/Main/PCView/SkillView_PC")

      ownGuildPoll = poll
      ownGuildRestartTimer = ensureTimer

      root.OwnGuildName = function()
        local okRead, name = pcall(readOwn)
        if okRead and type(name) == "string" and "" ~= name then
          return name
        end
        return nil
      end
    end, {fixed = true})

    if not ok then
      log("OWN_GUILD define error: " .. tostring(err))
    end
    return ok
  end

  installOwnGuildWatch()

  -- True while a delayed Absorb start is scheduled or an Absorb run is active.
  -- Boss target auto-switch waits for this to clear instead of replacing a run.
  boss.AbsorbBusy = function()
    return runner ~= nil or absorbPending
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
        if refreshGuildGate() then
          local key = appliedKey
          if nil == key then
            key = lastAppliedKey()
          end
          startSoon(key)
        else
          log("BOSS_PRESETS_ABSORB skipped: guild not allowed")
        end
      end
    end
    return originalRun(plan, wrapped)
  end

  return true
end

return install
