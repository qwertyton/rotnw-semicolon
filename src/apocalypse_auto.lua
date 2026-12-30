BRTNW.Define("apocalypse_auto_transfer", function(F)
  local k_StoreKey = "BRTNW_ApocalypseAuto_"
  local k_NoConfirmKey = "BRTNW_ApocalypseAutoNoConfirm"
  local k_StarCoreItemType = 130
  local k_ReplyTimeout = 10000
  local k_ViewTimeout = 4000
  local k_MovesPerSlot = 8
  local k_ViewDepthUnit = 50
  local k_Qualities = {2, 3, 4, 5, 6}
  local k_CategoryOrder = {[6] = 1, [5] = 2, [1] = 3, [3] = 4, [4] = 5, [2] = 6}
  local k_PercentFirst = {a201 = "a28", a202 = "a31"}
  local k_SlotOrder = {4, 5, 6, 7, 8, 9, 10}
  local k_TextColor = {
    [1] = "#7F8892",
    [2] = "#75C278",
    [3] = "#79AEF2",
    [4] = "#BD7DEA",
    [5] = "#F99855",
    [6] = "#FA7575"
  }
  local TEXT = {
    title = "Apocalypse Auto",
    preset = "Preset",
    auto = "Auto",
    add = "+ Add",
    copy = "Copy",
    clear = "Clear",
    done = "Done",
    copyTo = "Copy this list to:",
    copyToSlot = "Copy this list to another gear slot:",
    copyAsk = "Copy this list to {0}?",
    overwrite = "The list there is replaced.",
    copiedSome = "Copied {0} of {1} traits to {2}",
    stop = "Stop",
    all = "All",
    copied = "Copied to {0}",
    empty = "Nothing picked yet. Tap + Add.",
    traits = "Starcore traits",
    replaceHigher = "Swap unwanted regardless of quality",
    stellar = "Prefer Stellar Power",
    qualityFirst = "Quality before rank",
    qualityHelp = "On: a higher quality trait wins over one ranked above it on your list. Your order decides between traits of the same quality.\nOff: your order always decides, and = links let quality decide inside a group.\n{0} traits (skills) and Aggressive or Defensive are always taken first, in your order.",
    clearAsk = "Clear this list?\n{0}",
    stellarHelp = "On: Auto may take a higher quality trait from further down your list when that raises the slot's Stellar Power.\n{0} traits (skills) are never given up for it.\nAggressive or Defensive is only given up when the higher Stellar Power adds more of that stat than the trait has.",
    on = "On",
    off = "Off",
    ok = "OK",
    cancel = "Cancel",
    dontAsk = "Don't ask again",
    askEach = "Ask before each change",
    skipButton = "Skip",
    start = "Start",
    seasonHelp = "After a season change, expired skills are never used. Of the same trait the stronger one is taken: higher quality for skills, higher current value for stats.\nWith Prefer Stellar Power on, new season traits go first when they fill all positions of a slot, because old ones do not count for it.",
    override = "Override",
    overrideHint = "Tap a trait you want to change",
    swapFor = "Swap it for:",
    noTraits = "No traits in this slot",
    noCore = "No Starcore trait available",
    sameType = "Trait type already in this slot",
    hide = "Hide",
    show = "Show",
    shownTab = "Shown",
    hiddenTab = "Hidden",
    hiddenCount = "Hidden ({0})",
    noHidden = "No hidden traits",
    allHidden = "All matching traits are hidden",
    overrideHelp = "Change a few traits once, without touching the preset's list.\n\nIn each gear slot, tap a trait, then tap the Starcore trait you want instead. Start then swaps exactly these. The settings in the Preset window do not apply here.\nNot listed: traits already picked for another trait or gear slot, and trait types the slot already has.\nHide keeps a trait out of this list in every preset and is saved. Every gear slot has its own hidden traits. Tap it under Hidden to bring it back.\n\nA swapped-out trait goes back into the Starcore. The traits you pick are for this run only: the next Auto follows the preset's list again.",
    now = "Now: {0}",
    new = "New: {0}",
    noPlan = "Set up a preset first",
    running = "Apocalypse Auto is running",
    startWith = "Start with {0}?",
    startSwitch = "All gear slots switch to {0}.",
    modeSwitch = "Off-Hand: switch {0} to {1} to fill its {2} list?",
    modeLine = "Off-Hand: {0}",
    switchNext = "{0} done. Continue with {1}?\nAll gear slots switch to {1}.",
    continueNext = "{0} done. Continue with {1}?",
    switchBack = "Switch these gear slots back?\n{0}",
    nothing = "Nothing to transfer",
    finished = "Apocalypse Auto finished",
    stopped = "Apocalypse Auto stopped",
    replaceHelp = "On: a trait that is not on your list is swapped out for a wanted one, even if the wanted one has lower quality.\nOff: such a trait is kept when the wanted one has lower quality.\nEither way, a trait on your list is never swapped out for a lower quality roll of itself, and nothing is swapped when it would lower the slot's Stellar Power while Aggressive or Defensive is on your list, unless the new trait adds more of that stat than the lower Stellar Power takes away.",
    help = "Pick the traits you want for each gear slot and preset, best first. Auto fills the preset with the best of them that your Starcores have.\n\nEvery change is shown before it happens. Skip keeps the current trait and moves on, Cancel stops Auto.\nA swapped-out trait goes back into the Starcore, so nothing is lost.\n= links a trait to the one above: when there is no room for both, the higher quality one is kept, then the higher value.\nPresets are filled from left to right, so the left one gets the best traits first.\n\nStarcore traits: only traits of these qualities are taken.",
  }

  local M = {}
  BRTNW.ApocalypseAuto = M
  local SkyStarHelper

  local function prefs()
    return UnityEngine.PlayerPrefs
  end

  local function safe(fn, ...)
    local ok, err = xpcall(fn, debug.traceback, ...)
    if not ok then
      BRTNW.Log("APOCALYPSE_AUTO " .. tostring(err))
    end
    return ok
  end

  local store
  function M.Store()
    local key = k_StoreKey .. tostring(RoleInfoModel.playerData.playerId)
    if nil ~= store and store.key == key then
      return store.data
    end
    local data
    if prefs().HasKey(key) then
      local ok, value = pcall(JsonDecode, prefs().GetString(key))
      if ok and "table" == type(value) then
        data = value
      end
    end
    data = data or {}
    if "table" ~= type(data.p) then
      data.p = {}
    end
    if "table" ~= type(data.q) then
      data.q = {}
      for _, q in ipairs(k_Qualities) do
        data.q[tostring(q)] = true
      end
    end
    if "boolean" ~= type(data.h) then
      data.h = true
    end
    if "boolean" ~= type(data.s) then
      data.s = true
    end
    if "boolean" ~= type(data.f) then
      data.f = true
    end
    if "table" ~= type(data.o) then
      data.o = {}
    end
    if "table" ~= type(data.x) then
      data.x = {}
    end
    store = {key = key, data = data}
    return data
  end

  function M.Save()
    if nil == store then
      return
    end
    local out = {p = {}, q = store.data.q, h = store.data.h, s = store.data.s, f = store.data.f, o = store.data.o, x = store.data.x}
    for k, list in pairs(store.data.p) do
      if "table" == type(list) and #list > 0 then
        out.p[k] = list
      end
    end
    prefs().SetString(store.key, JsonEncode(out))
    prefs().Save()
  end

  function M.Settings()
    local data = M.Store()
    local allowed = {}
    for k, v in pairs(data.q) do
      if true == v then
        allowed[tonumber(k)] = true
      end
    end
    return {q = allowed, h = data.h, s = data.s, f = data.f}
  end

  function M.List(slotKey, schemeId)
    local data = M.Store()
    local key = slotKey .. ":" .. tostring(schemeId)
    local list = data.p[key]
    if "table" ~= type(list) then
      list = {}
      data.p[key] = list
    end
    return list
  end

  function M.Entry(item)
    if "=" == string.sub(item, 1, 1) then
      return string.sub(item, 2), true
    end
    return item, false
  end

  function M.Levels(list)
    local entries, level = {}, 0
    for i, item in ipairs(list) do
      local key, tied = M.Entry(item)
      tied = tied and i > 1
      if not tied then
        level = level + 1
      end
      entries[i] = {key = key, tied = tied, level = level}
    end
    return entries
  end

  function M.FilterFor(list, slotKey)
    local byKey = M.Catalog(slotKey).byKey
    local out, prevKept = {}, false
    for _, item in ipairs(list) do
      local key, tied = M.Entry(item)
      if nil ~= byKey[key] then
        out[#out + 1] = (tied and prevKept and #out > 0) and ("=" .. key) or key
        prevKept = true
      else
        prevKept = false
      end
    end
    return out
  end

  function M.Planned(slotKey, schemeId)
    local list = M.Store().p[slotKey .. ":" .. tostring(schemeId)]
    if "table" == type(list) and #list > 0 then
      return list
    end
    return nil
  end

  local overrides = {}
  function M.ClearOverrides(schemeId)
    if nil == schemeId then
      overrides = {}
    else
      overrides[schemeId] = nil
    end
  end

  function M.SetOverride(schemeId, slotKey, pos, from, to)
    overrides[schemeId] = overrides[schemeId] or {}
    local picks = overrides[schemeId]
    picks[slotKey] = picks[slotKey] or {}
    picks[slotKey][pos] = nil ~= to and {from = from, to = to} or nil
  end

  local function sameRoll(a, b)
    if nil == a.entry or nil == b.entry or a.key ~= b.key or a.entry.level ~= b.entry.level then
      return false
    end
    return (a.entry.attr and a.entry.attr.attr_value) == (b.entry.attr and b.entry.attr.attr_value)
  end

  function M.OverrideList(state, schemeId, slotKey)
    local picks = overrides[schemeId] and overrides[schemeId][slotKey]
    local list
    for pos, inst in ipairs(state.owned) do
      local pick = picks and picks[pos]
      if nil ~= pick and sameRoll(inst, pick.from) then
        list = list or {override = true}
        list[pos] = pick
      end
    end
    return list
  end

  function M.AskEachStep()
    return not (prefs().HasKey(k_NoConfirmKey) and 0 ~= prefs().GetInt(k_NoConfirmKey))
  end

  function M.SetAskEachStep(on)
    prefs().SetInt(k_NoConfirmKey, on and 0 or 1)
    prefs().Save()
  end

  local function attackMode()
    return true == SkyStarModel:GetCultivateData().attackStatus
  end

  function M.SlotKey(slotId)
    if 6 == slotId and attackMode() then
      return "6a"
    end
    return tostring(slotId)
  end

  local function slotIdOf(slotKey)
    return tonumber(string.match(slotKey, "^(%d+)"))
  end

  local function assemblyOf(slotKey)
    if "6a" == slotKey then
      return 5
    end
    return slotIdOf(slotKey)
  end

  function M.SlotName(slotKey)
    local slotId = slotIdOf(slotKey)
    local config = AssemblyTypeConfig[slotId]
    local name = config and (config.TypeNameOne or config.TypeName) or tostring(slotId)
    if 6 == slotId then
      local suffix = "6a" == slotKey and "SkyStarText125" or "SkyStarText124"
      name = StringUtil.Format("{0}{1}", config and config.TypeName or name, GameTextConfig[suffix].Value)
    end
    return name
  end

  function M.Schemes()
    local list = {}
    for _, data in ipairs(SchemeModel:GetSchemeListByType(CONST.Scheme.Type.Sky)) do
      list[#list + 1] = data
    end
    table.sort(list, function(a, b)
      return a.id < b.id
    end)
    return list
  end

  function M.OrderedSchemes()
    local list, byId, seen = {}, {}, {}
    for _, data in ipairs(M.Schemes()) do
      byId[data.id] = data
    end
    for _, id in ipairs(M.Store().o) do
      local data = byId[tonumber(id)]
      if nil ~= data and not seen[data.id] then
        seen[data.id] = true
        list[#list + 1] = data
      end
    end
    for _, data in ipairs(M.Schemes()) do
      if not seen[data.id] then
        list[#list + 1] = data
      end
    end
    return list
  end

  function M.MoveScheme(schemeId, delta)
    local list = M.OrderedSchemes()
    for i, data in ipairs(list) do
      if data.id == schemeId then
        local j = i + delta
        if j >= 1 and j <= #list then
          list[i], list[j] = list[j], list[i]
          local order = {}
          for k, d in ipairs(list) do
            order[k] = d.id
          end
          M.Store().o = order
          M.Save()
        end
        return
      end
    end
  end

  local function schemeName(schemeId)
    local data = SchemeModel.schemeMap[schemeId]
    return data and data:GetName() or tostring(schemeId)
  end

  local function attrLabel(attrId)
    local specialId = SkyStarModel:CheckSpecialAttribute(attrId)
    if nil ~= specialId then
      return DisasterDungeonSeasonAttrConfig[specialId].ShowName
    end
    local config = AttributeConfig[attrId]
    return config and config.ShowName or tostring(attrId)
  end

  local buffKeys
  local function buffKey(buffId)
    if nil == buffKeys then
      buffKeys = {}
      local byName = {}
      for _, row in pairs(SkyStarEntryAttributeTableConfig) do
        if CONST.BagTips.ValueType.buff == row.Type and nil ~= row.BuffId and 0 ~= row.BuffId then
          local config = BuffConfigTable[row.BuffId]
          local name = config and config.Name or tostring(row.BuffId)
          if nil == byName[name] or row.BuffId < byName[name] then
            byName[name] = row.BuffId
          end
          buffKeys[row.BuffId] = name
        end
      end
      for id, name in pairs(buffKeys) do
        buffKeys[id] = "b" .. tostring(byName[name])
      end
    end
    return buffKeys[buffId] or ("b" .. tostring(buffId))
  end

  local catalogs = {}
  local function jobFits(row)
    if nil == row.JobLabel or 0 == #row.JobLabel then
      return true
    end
    for _, v in ipairs(row.JobLabel) do
      if v == RoleInfoModel.playerData.jobData.jobId then
        return true
      end
    end
    return false
  end

  function M.Catalog(slotKey)
    local season = SkyStarModel:GetCurrentSeason()
    local jobId = RoleInfoModel.playerData.jobData.jobId
    local cached = catalogs[slotKey]
    if nil ~= cached and cached.season == season and cached.job == jobId then
      return cached
    end
    local position = assemblyOf(slotKey)
    if 10 == position then
      position = 9
    end
    local groups, byKey = {}, {}
    for _, row in pairs(SkyStarEntryAttributeTableConfig) do
      local fits = false
      if row.Season == season and nil ~= row.PositionPreview and -1 ~= row.PositionPreview[1] then
        for _, p in ipairs(row.PositionPreview) do
          if p == position then
            fits = true
          end
        end
      end
      if fits and CONST.BagTips.ValueType.buff == row.Type and not jobFits(row) then
        fits = false
      end
      if fits then
        local key, label
        if CONST.BagTips.ValueType.attr == row.Type then
          key = "a" .. tostring(row.AttributeId[1])
          label = attrLabel(row.AttributeId[1])
        elseif CONST.BagTips.ValueType.buff == row.Type then
          key = buffKey(row.BuffId)
          local config = BuffConfigTable[row.BuffId]
          label = config and config.Name or key
        end
        if nil ~= key then
          if 0 ~= row.SeasonAttribute then
            label = StringUtil.Format(GameTextConfig.SkyStarText30.Value, row.Season) .. label
          end
          local group = byKey[key]
          if nil == group then
            group = {key = key, label = label, category = row.AttributeTypeId, quality = row.Quality, id = row.Id}
            byKey[key] = group
            groups[#groups + 1] = group
          elseif row.Quality > group.quality then
            group.quality = row.Quality
          end
          if CONST.BagTips.ValueType.buff == row.Type and row.Quality >= group.quality then
            group.buffId = row.BuffId
          end
          if row.Id < group.id then
            group.id = row.Id
          end
        end
      end
    end
    for _, group in ipairs(groups) do
      group.sort = group.id
    end
    for percent, flat in pairs(k_PercentFirst) do
      local a, b = byKey[percent], byKey[flat]
      if nil ~= a and nil ~= b then
        a.sort = b.sort - 0.5
      end
    end
    table.sort(groups, function(a, b)
      local oa, ob = k_CategoryOrder[a.category] or 99, k_CategoryOrder[b.category] or 99
      if oa ~= ob then
        return oa < ob
      end
      return a.sort < b.sort
    end)
    for i, group in ipairs(groups) do
      group.rank = i
    end
    cached = {season = season, job = jobId, groups = groups, byKey = byKey}
    catalogs[slotKey] = cached
    return cached
  end

  function M.SkillDesc(slotKey, key)
    local group = M.Catalog(slotKey).byKey[key]
    local buffId = group and group.buffId
    local quality = group and group.quality
    if nil == buffId then
      local kind, id = string.match(key, "^(%a)(%d+)$")
      if "b" ~= kind then
        return nil
      end
      buffId = tonumber(id)
    end
    local config = BuffConfigTable[buffId]
    if nil == config then
      return nil
    end
    return StringUtil.Format("<color={0}>[{1}]:{2}</color>", k_TextColor[quality] or "#FFFFFF", config.Name, ConfigHelper.GetBuffDesc(config))
  end

  function M.Label(slotKey, key)
    local group = M.Catalog(slotKey).byKey[key]
    if nil ~= group then
      return group.label
    end
    local kind, id = string.match(key, "^(%a)(%d+)$")
    id = tonumber(id)
    if "a" == kind and nil ~= id then
      return attrLabel(id)
    elseif "b" == kind and nil ~= id and nil ~= BuffConfigTable[id] then
      return BuffConfigTable[id].Name
    end
    return key
  end

  function M.Instance(item, entry, pos, owned)
    if nil == entry or nil == entry.shadow_type then
      return {empty = true, pos = pos, owned = owned}
    end
    local config = SkyStarEntryAttributeTableConfig[entry.level]
    if nil == config then
      return {empty = false, pos = pos, owned = owned, quality = 0, value = 0, entry = entry}
    end
    local inst = {pos = pos, owned = owned, entry = entry, config = config, mark = config.SameAttributeMark, quality = config.Quality, value = 0, pct = 1}
    if 1 == entry.shadow_type and nil ~= entry.attr then
      inst.key = "a" .. tostring(entry.attr.attr_type)
      local effective = BagMainModel:GetPbEquipLeftTime(item, entry) or 10000
      inst.pct = effective * 1.0E-4
      inst.value = (entry.attr.attr_value or 0) * inst.pct
    elseif 2 == entry.shadow_type and nil ~= entry.buff then
      inst.key = buffKey(entry.buff.buff_id)
      inst.value = config.Quality
    end
    inst.cost = nil ~= config.AbsorbItem
    local status = BagMainModel:CheckSkyStarAttrActive(item, entry)
    local states = CONST.BagMain.EquipSkillStatus
    inst.dead = status == states.SeasonOutData or status == states.SeasonDeActive or status == states.SpecialSeasonDeActive
    inst.current = config.Season == SkyStarModel:GetCurrentSeason()
    if 2 == entry.shadow_type and not inst.current and not inst.dead then
      local always, left = BagMainModel:SkyStarFxHaveLeftTime(item, entry)
      inst.dead = not always and (left or 0) <= 0
    end
    return inst
  end

  local function isSkill(inst)
    return nil ~= inst.entry and 2 == inst.entry.shadow_type
  end

  local floors = {}
  local function strength(inst)
    local attr = nil ~= inst.entry and inst.entry.attr or nil
    if inst.current or isSkill(inst) or nil == attr then
      return inst.quality
    end
    local season = SkyStarModel:GetCurrentSeason()
    if floors.season ~= season then
      floors = {season = season, byAttr = {}}
      for _, row in pairs(SkyStarEntryAttributeTableConfig) do
        if row.Season == season and CONST.BagTips.ValueType.attr == row.Type then
          local id, low = row.AttributeId[1], row.AttributeId[2]
          local byQuality = floors.byAttr[id] or {}
          floors.byAttr[id] = byQuality
          if nil == byQuality[row.Quality] or low < byQuality[row.Quality] then
            byQuality[row.Quality] = low
          end
        end
      end
    end
    local byQuality = floors.byAttr[attr.attr_type]
    if nil == byQuality then
      return inst.quality
    end
    for i = #k_Qualities, 1, -1 do
      local low = byQuality[k_Qualities[i]]
      if nil ~= low and inst.value >= low then
        return k_Qualities[i]
      end
    end
    return 1
  end

  local function qualityOf(inst)
    return tonumber(inst and inst.quality) or 0
  end

  local function better(a, b)
    local qa, qb = qualityOf(a), qualityOf(b)
    if qa ~= qb then
      return qa > qb
    end
    local va, vb = tonumber(a.value) or 0, tonumber(b.value) or 0
    if va ~= vb then
      return va > vb
    end
    if a.current ~= b.current then
      return a.current
    end
    return a.owned and not b.owned
  end

  -- Pick the best roll for one exact trait key: quality color first
  -- (red > orange > purple > blue > green), then highest power value.
  -- Season/current status only breaks exact ties and never overrides color.
  local function bestOf(insts, ok)
    local best
    for _, inst in ipairs(insts) do
      if ok(inst) and (nil == best or better(inst, best)) then
        best = inst
      end
    end
    return best
  end

  local function rollId(inst)
    local entry = inst.entry
    if nil == entry then
      return nil
    end
    return tostring(inst.key) .. ":" .. tostring(entry.level) .. ":" .. tostring(entry.attr and entry.attr.attr_value)
  end

  local function slotActive(slotId)
    local slotData = SkyStarModel:GetSkyStarSlotDataBySlotId(slotId)
    if nil == slotData or nil == slotData.equipUUID or "" == slotData.equipUUID then
      return false
    end
    local list = BagMainModel.slotItemList
    if nil == list or nil == list[slotId] then
      return false
    end
    return SkyStarHelper.CheckIsActiveSkyStar(slotId)
  end

  function M.StateFrom(slotId, item, entries, basics, slotKey)
    if nil == item or nil == entries or 0 == #entries then
      return nil
    end
    local owned = {}
    for i, entry in ipairs(entries) do
      owned[i] = M.Instance(item, entry, i, true)
    end
    local base = {}
    for _, b in ipairs(basics or {}) do
      if nil ~= b.attr and nil ~= b.attr.attr_type then
        base[b.attr.attr_type] = (base[b.attr.attr_type] or 0) + (b.attr.attr_value or 0)
      end
    end
    return {slot = slotId, owned = owned, cands = M.Candidates(slotId, slotKey), base = base}
  end

  function M.State(slotId)
    if not slotActive(slotId) then
      return nil
    end
    local item = BagMainModel:GetSlotItem(slotId)
    local info = item and item:GetSkyStarInfo()
    if nil == info then
      return nil
    end
    return M.StateFrom(slotId, item, info.entryAttrs, info.basicAttrs)
  end

  function M.Candidates(slotId, slotKey)
    local assembly = assemblyOf(slotKey or M.SlotKey(slotId))
    local cultivate = SkyStarModel:GetCultivateData()
    local cands = {}
    for _, core in ipairs(BagMainModel:GetAllBagItemByItemType(k_StarCoreItemType, true)) do
      local library = cultivate:GetSkyStarLibraryTableByItemID(core.item_id)
      local fits = false
      if nil ~= library and nil ~= library.AssemblyType then
        for _, v in pairs(library.AssemblyType) do
          if v == assembly then
            fits = true
          end
        end
      end
      local sky = fits and core:GetCurSkyInfo() or nil
      if nil ~= sky and nil ~= sky.entryAttrs then
        for j, entry in ipairs(sky.entryAttrs) do
          local inst = M.Instance(core, entry, j, false)
          if nil ~= inst.key and not inst.dead then
            inst.uuid = core.uuid
            cands[#cands + 1] = inst
          end
        end
      end
    end
    return cands
  end

  function M.CouldChange(slotId, list, settings, slotKey)
    local wanted = {}
    for _, e in ipairs(M.Levels(list)) do
      wanted[e.key] = true
    end
    for _, inst in ipairs(M.Candidates(slotId, slotKey)) do
      if wanted[inst.key] and true == settings.q[inst.quality] then
        return true
      end
    end
    return false
  end

  function M.Stellar(set, capacity)
    if #set < capacity then
      return 0, 0
    end
    for i = 5, 1, -1 do
      local suit = SkyStarSuitTableConfig[i]
      if nil ~= suit then
        local count = 0
        for _, inst in ipairs(set) do
          if inst.current and inst.quality >= suit.Quality then
            count = count + 1
          end
        end
        if count >= suit.Num then
          return i, suit.AttributeUp * 1.0E-4
        end
      end
    end
    return 0, 0
  end

  local function seasonStat(inst)
    if nil ~= inst.config and 1 == inst.config.SeasonAttribute and nil ~= inst.entry and nil ~= inst.entry.attr then
      return inst.entry.attr.attr_type
    end
    return nil
  end

  local k_MaxStellarSwaps = 2

  local function raiseStellar(state, chosen, chosenSet, pool, rank, capacity, locked)
    local tier, pct = M.Stellar(chosen, capacity)
    for t = 5, tier + 1, -1 do
      local suit = SkyStarSuitTableConfig[t]
      if nil ~= suit then
        local weak, isWeak = {}, {}
        for i, c in ipairs(chosen) do
          if not c.current or c.quality < suit.Quality then
            weak[#weak + 1] = i
            isWeak[i] = true
          end
        end
        local ok = #weak >= 1 and #weak <= k_MaxStellarSwaps
        for _, i in ipairs(weak) do
          if nil == chosen[i].entry or 2 == chosen[i].entry.shadow_type or (chosen[i].owned and locked[chosen[i].pos]) then
            ok = false
          end
        end
        local picks = {}
        if ok then
          local keys, marks = {}, {}
          for i, c in ipairs(chosen) do
            if not isWeak[i] then
              keys[c.key] = true
              marks[c.mark] = true
            end
          end
          for _, i in ipairs(weak) do
            local best
            for _, y in ipairs(pool) do
              if not chosenSet[y] and y.current and y.quality >= suit.Quality and nil ~= rank[y.key] and not keys[y.key] and not marks[y.mark] then
                if nil == best or rank[y.key] < rank[best.key] or (rank[y.key] == rank[best.key] and better(y, best)) then
                  best = y
                end
              end
            end
            if nil == best then
              ok = false
              break
            end
            picks[i] = best
            keys[best.key] = true
            marks[best.mark] = true
          end
        end
        if ok then
          local net = {}
          for _, i in ipairs(weak) do
            local x, y = chosen[i], picks[i]
            local xs, ys = seasonStat(x), seasonStat(y)
            if nil ~= xs then
              net[xs] = (net[xs] or 0) + x.value
            end
            if nil ~= ys then
              net[ys] = (net[ys] or 0) - y.value
            end
          end
          local gain = suit.AttributeUp * 1.0E-4 - pct
          for stat, lost in pairs(net) do
            if lost > 0 and (state.base and state.base[stat] or 0) * gain <= lost then
              ok = false
            end
          end
        end
        if ok then
          for i, y in pairs(picks) do
            chosenSet[chosen[i]] = nil
            chosen[i] = y
            chosenSet[y] = true
          end
          return
        end
      end
    end
  end

  local function coreSpot(inst)
    return tostring(inst.uuid) .. ":" .. tostring(inst.pos)
  end

  local function markElsewhere(owned, pos, mark)
    for i, inst in ipairs(owned) do
      if i ~= pos and nil ~= mark and inst.mark == mark then
        return true
      end
    end
    return false
  end

  function M.OverrideMove(state, list, settings)
    if nil == state then
      return nil
    end
    local locked = settings.locked or {}
    for pos, old in ipairs(state.owned) do
      local want = list[pos]
      if nil ~= want and not locked[pos] and sameRoll(old, want.from) and not markElsewhere(state.owned, pos, want.to.mark) then
        for _, inst in ipairs(state.cands) do
          if coreSpot(inst) == coreSpot(want.to) and sameRoll(inst, want.to) then
            return {pos = pos, old = old, new = inst, replace = true}
          end
        end
      end
    end
    return nil
  end

  function M.NextMove(state, list, settings)
    if nil ~= list and list.override then
      return M.OverrideMove(state, list, settings)
    end
    if nil == state or nil == list or 0 == #list then
      return nil
    end
    local owned = state.owned
    local pool = {}
    for _, inst in ipairs(owned) do
      if nil ~= inst.key and not inst.dead then
        pool[#pool + 1] = inst
      end
    end
    local given = settings.given or {}
    for _, inst in ipairs(state.cands) do
      local id = rollId(inst)
      if nil ~= inst.key and not inst.dead and true == settings.q[inst.quality] and not (nil ~= id and given[id]) then
        pool[#pool + 1] = inst
      end
    end
    local rank = {}
    local locked = settings.locked or {}
    local chosen, chosenSet, usedMark, usedKey, capacity
    local function take(inst)
      chosen[#chosen + 1] = inst
      chosenSet[inst] = true
      if nil ~= inst.mark then
        usedMark[inst.mark] = true
      end
      if nil ~= inst.key then
        usedKey[inst.key] = true
      end
    end
    local function free(inst)
      return not chosenSet[inst] and not usedKey[inst.key] and (nil == inst.mark or not usedMark[inst.mark])
    end
    local function fixedOrder(inst)
      return not settings.f
        or (nil ~= inst.entry and 2 == inst.entry.shadow_type)
        or nil ~= seasonStat(inst)
    end
    local levels = {}
    for _, e in ipairs(M.Levels(list)) do
      if nil == rank[e.key] then
        rank[e.key] = e.level
        levels[e.level] = levels[e.level] or {}
        table.insert(levels[e.level], e.key)
      end
    end
    local listed = {}
    for key in pairs(rank) do
      listed[#listed + 1] = key
    end
    table.sort(listed)
    local function build(allow)
      chosen, chosenSet, usedMark, usedKey, capacity = {}, {}, {}, {}, #owned
      for _, inst in ipairs(owned) do
        if locked[inst.pos] then
          if inst.empty then
            capacity = capacity - 1
          else
            take(inst)
          end
        end
      end
      local function bestFor(key, fixed)
        return bestOf(pool, function(inst)
          return inst.key == key and allow(inst) and free(inst) and fixed == fixedOrder(inst)
        end)
      end
      for _, keys in ipairs(levels) do
        local bests = {}
        for _, key in ipairs(keys) do
          bests[#bests + 1] = bestFor(key, true)
        end
        table.sort(bests, better)
        for _, best in ipairs(bests) do
          if #chosen < capacity and free(best) then
            take(best)
          end
        end
      end
      if settings.f then
        local rest = {}
        for _, key in ipairs(listed) do
          rest[#rest + 1] = bestFor(key, false)
        end
        table.sort(rest, function(a, b)
          local qa, qb = qualityOf(a), qualityOf(b)
          if qa ~= qb then
            return qa > qb
          end
          if rank[a.key] ~= rank[b.key] then
            return rank[a.key] < rank[b.key]
          end
          return better(a, b)
        end)
        for _, inst in ipairs(rest) do
          local best = #chosen < capacity and bestFor(inst.key, false) or nil
          if nil ~= best then
            take(best)
          end
        end
      end
    end
    build(function()
      return true
    end)
    local holder, reserved = {}, {}
    for _, inst in ipairs(owned) do
      if not inst.empty and not chosenSet[inst] and nil ~= inst.mark then
        holder[inst.mark] = inst
      end
    end
    for _, c in ipairs(chosen) do
      if not c.owned and nil ~= holder[c.mark] then
        reserved[holder[c.mark]] = true
      end
    end
    local function allowed(old, new)
      if locked[old.pos] then
        return false
      end
      if old.empty then
        return not new.cost
      end
      if old.dead or (nil ~= old.key and nil ~= rank[old.key]) then
        return true
      end
      -- The optional quality gate is the only reason not to place a wanted
      -- trait. Stellar Power and season never block a planned trait.
      if not (settings.h or qualityOf(old) <= qualityOf(new)) then
        return false
      end
      return true
    end
    local function order(old)
      if old.empty then
        return 0
      end
      if old.dead then
        return 0.5
      end
      local r = nil ~= old.key and rank[old.key] or nil
      if nil == r then
        return 1 + qualityOf(old) * 0.01
      end
      return 10000 - r
    end
    for _, c in ipairs(chosen) do
      if not c.owned then
        local target
        local h = holder[c.mark]
        if nil ~= h then
          if allowed(h, c) then
            target = h
          end
        else
          for _, inst in ipairs(owned) do
            if not chosenSet[inst] and not reserved[inst] and allowed(inst, c) then
              if nil == target or order(inst) < order(target) then
                target = inst
              end
            end
          end
        end
        if nil ~= target then
          return {pos = target.pos, old = target, new = c, replace = not target.empty}
        end
      end
    end
    return nil
  end

  function M.Apply(state, move)
    local new, old = move.new, move.old
    local placed = {}
    for k, v in pairs(new) do
      placed[k] = v
    end
    placed.owned, placed.pos, placed.uuid = true, move.pos, nil
    state.owned[move.pos] = placed
    for i, inst in ipairs(state.cands) do
      if inst == new then
        if move.replace then
          local back = {}
          for k, v in pairs(old) do
            back[k] = v
          end
          back.owned, back.pos, back.uuid = false, new.pos, new.uuid
          state.cands[i] = back
        else
          table.remove(state.cands, i)
          for _, other in ipairs(state.cands) do
            if other.uuid == new.uuid and other.pos > new.pos then
              other.pos = other.pos - 1
            end
          end
        end
        break
      end
    end
  end

  local function sameMove(a, b)
    return nil ~= a and nil ~= b and a.pos == b.pos and a.replace == b.replace and a.new.uuid == b.new.uuid and a.new.pos == b.new.pos
  end

  local function caseOf(slotId)
    local slotData = SkyStarModel:GetSkyStarSlotDataBySlotId(slotId)
    return slotData and slotData.caseID or 0
  end

  local function slotOrder()
    local list = {}
    local seen = {}
    for _, slotId in ipairs(GameSettings.EquipForgeAssemblyTypeSort or k_SlotOrder) do
      if slotId >= 4 and slotId <= 10 and not seen[slotId] then
        seen[slotId] = true
        list[#list + 1] = slotId
      end
    end
    return list
  end

  local function slotKeyList()
    local keys = {}
    for _, slotId in ipairs(slotOrder()) do
      keys[#keys + 1] = tostring(slotId)
      if 6 == slotId then
        keys[#keys + 1] = "6a"
      end
    end
    return keys
  end

  function M.LoadoutState(slotId, schemeId, slotKey)
    if not slotActive(slotId) then
      return nil
    end
    if caseOf(slotId) == schemeId and slotKey == M.SlotKey(slotId) then
      return M.State(slotId)
    end
    local info = SkyStarModel:GetPlanSlotSkyStarInfo(slotId, schemeId, "6a" == slotKey)
    if nil == info then
      return nil, true
    end
    return M.StateFrom(slotId, BagMainModel:GetSlotItem(slotId), info.entry_attrs, info.basic_attrs, slotKey)
  end

  function M.HasWork(slotId, schemeId, slotKey, settings, over)
    local list
    if nil ~= over then
      list = over[slotKey]
    else
      list = M.Planned(slotKey, schemeId)
    end
    if nil == list or not slotActive(slotId) then
      return false
    end
    local state, unknown = M.LoadoutState(slotId, schemeId, slotKey)
    if unknown then
      return not list.override and M.CouldChange(slotId, list, settings, slotKey)
    end
    return nil ~= state and nil ~= M.NextMove(state, list, settings)
  end

  function M.OverridePlan(schemeId, states)
    local plan = {}
    for _, key in ipairs(slotKeyList()) do
      local state = states[key]
      local list = state and M.OverrideList(state, schemeId, key)
      if nil ~= list then
        local sim = {owned = {}, cands = {}}
        for i, inst in ipairs(state.owned) do
          sim.owned[i] = inst
        end
        for i, inst in ipairs(state.cands) do
          sim.cands[i] = inst
        end
        local slot = {list = list, new = {}, moves = 0}
        for _ = 1, k_MovesPerSlot do
          local move = M.OverrideMove(sim, list, {})
          if nil == move then
            break
          end
          slot.new[move.pos] = move.new
          slot.moves = slot.moves + 1
          M.Apply(sim, move)
        end
        plan[key] = slot
      end
    end
    return plan
  end

  local native = {}
  local events = {slot = 0, uuid = 0, replied = 0, consumed = 0, refresh = 0}
  local session
  local ui
  local pump

  local function popupOpen()
    local active = UIManager.IsActive(Window.PopupView)
    return true == active
  end

  local function viewAlive()
    return nil ~= ui and not ui.closed and not is_nil(ui.component.m_GameObject) and true == ui.component.normalObj.activeSelf
  end

  local function later(ms, fn)
    XHBattleMain:AddTimer(ms, function()
      safe(fn)
    end)
  end

  local dialog
  local function hideDialog()
    if nil ~= dialog then
      dialog.root:SetActive(false)
      dialog.pending = nil
    end
  end

  local function endSession(message)
    session = nil
    hideDialog()
    if nil ~= M.RefreshProgress then
      M.RefreshProgress()
    end
    if nil ~= message then
      AlertController.ShowTips(message)
    end
    if nil ~= ui and nil ~= ui.refreshButtons then
      ui.refreshButtons()
    end
  end

  local function waitFor(check, ms, onTimeout)
    local s = session
    local w = {check = check}
    s.wait = w
    later(ms, function()
      if session == s and s.wait == w then
        s.wait = nil
        if check() then
          pump()
        else
          onTimeout()
        end
      end
    end)
    pump()
  end

  local function allOn(slots, schemeId)
    for _, slotId in ipairs(slots) do
      if caseOf(slotId) ~= schemeId then
        return false
      end
    end
    return true
  end

  local askUser
  local stop

  local function modeName(atk)
    return atk and GameTextConfig.SkyStarText122.Value or GameTextConfig.SkyStarText123.Value
  end

  local function restore(message)
    local s = session
    local changed = {}
    for _, slotId in ipairs(s.slots) do
      local orig = s.orig[slotId]
      if nil ~= orig and 0 ~= orig and caseOf(slotId) ~= orig then
        changed[#changed + 1] = slotId
      end
    end
    local modeChanged = s.modeSwitched and slotActive(6) and attackMode() ~= s.origMode
    if (not s.switched or 0 == #changed) and not modeChanged then
      endSession(message)
      return
    end
    local function finishMode()
      if s.modeSwitched and slotActive(6) and attackMode() ~= s.origMode then
        local target = s.origMode
        native.ReqUseAtkSkyStar(SkyStarController)
        s.after = function()
          endSession(message)
        end
        waitFor(function()
          return attackMode() == target
        end, k_ReplyTimeout, function()
          endSession(TEXT.stopped)
        end)
        return
      end
      endSession(message)
    end
    if not s.switched then
      changed = {}
    end
    local single = s.orig[changed[1]]
    for _, slotId in ipairs(s.slots) do
      if s.orig[slotId] ~= single then
        single = nil
        break
      end
    end
    local lines = {}
    for _, slotId in ipairs(changed) do
      local config = AssemblyTypeConfig[slotId]
      lines[#lines + 1] = StringUtil.Format("{0}: {1}", config and (config.TypeNameOne or config.TypeName) or tostring(slotId), schemeName(s.orig[slotId]))
    end
    if modeChanged then
      lines[#lines + 1] = StringUtil.Format(TEXT.modeLine, modeName(s.origMode))
    end
    local text = StringUtil.Format(TEXT.switchBack, table.concat(lines, "\n"))
    s.restoring = true
    askUser({text = text, ok = function()
      if 0 == #changed then
        finishMode()
        return
      end
      if nil ~= single then
        native.CheckAllCondition(SchemeController, single, 0)
        s.after = finishMode
        waitFor(function()
          return allOn(changed, single)
        end, k_ReplyTimeout, function()
          endSession(TEXT.stopped)
        end)
        return
      end
      local i = 0
      local function nextSlot()
        i = i + 1
        local slotId = changed[i]
        if nil == slotId then
          finishMode()
          return
        end
        native.CheckAllCondition(SchemeController, s.orig[slotId], slotId)
        s.after = nextSlot
        waitFor(function()
          return caseOf(slotId) == s.orig[slotId]
        end, k_ReplyTimeout, function()
          endSession(TEXT.stopped)
        end)
      end
      nextSlot()
    end, cancel = function()
      endSession(message)
    end})
  end

  stop = function(message)
    local s = session
    if nil == s then
      return
    end
    s.wait, s.after = nil, nil
    if s.restoring then
      endSession(message)
      return
    end
    restore(message)
  end

  local function wanted(s, slotKey, schemeId)
    if nil ~= s.over then
      return s.over[slotKey]
    end
    return M.Planned(slotKey, schemeId)
  end

  local function slotsFor(schemeId)
    local list = {}
    for _, slotId in ipairs(session.slots) do
      if nil ~= wanted(session, M.SlotKey(slotId), schemeId) and slotActive(slotId) then
        list[#list + 1] = slotId
      end
    end
    return list
  end

  local function describe(inst)
    if inst.empty or nil == inst.config then
      return GameTextConfig.SkyStarText48.Value
    end
    return SkyStarModel:GetCultivateData():GetStarCharacterDesc(inst.entry, inst.config, false, inst.pct)
  end

  local function planSettings(s, slotId)
    local settings = M.Settings()
    settings.locked = s.locked[M.SlotKey(slotId)]
    settings.given = s.given[M.SlotKey(slotId)]
    return settings
  end

  local function send(s, slotId, list, move)
    local data = SkyStarModel:GetCultivateData()
    local live = M.State(slotId)
    local again = live and M.NextMove(live, list, planSettings(s, slotId)) or nil
    if not sameMove(again, move) or SkyStarModel.currentEditSlotId ~= slotId or data.currentSelectStarCoreUUID ~= move.new.uuid then
      pump()
      return
    end
    data.currentSelectCandidatePos = move.new.pos
    data.currentSelectOwnedPos = move.pos
    s.moves[slotId] = (s.moves[slotId] or 0) + 1
    s.sent = (s.sent or 0) + 1
    local id = move.replace and rollId(move.old) or nil
    if nil ~= id then
      local key = M.SlotKey(slotId)
      s.given[key] = s.given[key] or {}
      s.given[key][id] = true
    end
    local n = events.refresh
    native.ReqSkyStarAffix(SkyStarController, move.replace)
    waitFor(function()
      return events.refresh > n
    end, k_ReplyTimeout, function()
      stop(TEXT.stopped)
    end)
  end

  local function nextScheme(s, done)
    if done then
      s.done = s.schemes[s.index]
    end
    s.index = s.index + 1
    s.slot = 1
    s.moves = {}
    s.locked = {}
    s.given = {}
  end

  local function step()
    local s = session
    local schemeId = s.schemes[s.index]
    if nil == schemeId then
      if nil == s.over and not s.started and not s.skipped and viewAlive() then
        s.started = true
        askUser({text = TEXT.nothing, okLabel = TEXT.override, ok = function()
          M.OpenOverride()
        end, cancel = function()
          endSession(nil)
        end})
        return
      end
      restore((s.sent or 0) > 0 and TEXT.finished or TEXT.nothing)
      return
    end
    if not s.asked[schemeId] then
      s.asked[schemeId] = true
      local need = {}
      local settings = M.Settings()
      for _, slotId in ipairs(slotsFor(schemeId)) do
        if M.HasWork(slotId, schemeId, M.SlotKey(slotId), settings, s.over) then
          need[#need + 1] = slotId
        end
      end
      local otherKey = attackMode() and "6" or "6a"
      local onlyOther = true
      for _, slotId in ipairs(need) do
        if 6 == slotId then
          onlyOther = false
        end
      end
      if onlyOther and M.HasWork(6, schemeId, otherKey, settings, s.over) then
        need[#need + 1] = 6
      end
      if 0 == #need then
        nextScheme(s, false)
        return step()
      end
      local switch = not allOn(need, schemeId)
      local function go()
        if not switch then
          pump()
          return
        end
        s.switched = true
        native.CheckAllCondition(SchemeController, schemeId, 0)
        waitFor(function()
          return allOn(need, schemeId)
        end, k_ReplyTimeout, function()
          stop(TEXT.stopped)
        end)
      end
      local function cancel()
        stop(TEXT.stopped)
      end
      if not s.started then
        s.started = true
        if nil ~= s.over and not switch then
          return go()
        end
        local text = StringUtil.Format(TEXT.startWith, schemeName(schemeId))
        if switch then
          text = text .. "\n" .. StringUtil.Format(TEXT.startSwitch, schemeName(schemeId))
        end
        local opts = {text = text, ask = true, okLabel = TEXT.start, ok = go, cancel = cancel}
        if nil == s.over then
          opts.skip = function()
            s.started, s.skipped = false, true
            nextScheme(s, false)
            pump()
          end
          opts.override = function()
            M.OpenOverride(schemeId)
          end
        end
        askUser(opts)
        return
      end
      local text
      if switch then
        text = StringUtil.Format(TEXT.switchNext, schemeName(s.done), schemeName(schemeId))
      else
        text = StringUtil.Format(TEXT.continueNext, schemeName(s.done), schemeName(schemeId))
      end
      askUser({text = text, ok = go, cancel = cancel, skip = function()
        nextScheme(s, false)
        pump()
      end})
      return
    end
    local slotId = s.order[s.slot]
    if nil == slotId then
      if not s.modeAsked[schemeId] then
        s.modeAsked[schemeId] = true
        local otherKey = attackMode() and "6" or "6a"
        local other = wanted(s, otherKey, schemeId)
        if nil ~= other and slotActive(6) and caseOf(6) == schemeId and M.HasWork(6, schemeId, otherKey, M.Settings(), s.over) then
          local target = not attackMode()
          askUser({text = StringUtil.Format(TEXT.modeSwitch, modeName(not target), modeName(target), schemeName(schemeId)), ok = function()
            s.modeSwitched = true
            native.ReqUseAtkSkyStar(SkyStarController)
            s.after = function()
              for i, id in ipairs(s.order) do
                if 6 == id then
                  s.slot = i
                end
              end
              s.moves[6] = 0
              step()
            end
            waitFor(function()
              return attackMode() == target
            end, k_ReplyTimeout, function()
              stop(TEXT.stopped)
            end)
          end, skip = function()
            pump()
          end, cancel = function()
            stop(TEXT.stopped)
          end})
          return
        end
      end
      nextScheme(s, true)
      return step()
    end
    local list = wanted(s, M.SlotKey(slotId), schemeId)
    local state = nil ~= list and caseOf(slotId) == schemeId and (s.moves[slotId] or 0) < k_MovesPerSlot and M.State(slotId) or nil
    local move = state and M.NextMove(state, list, planSettings(s, slotId)) or nil
    if nil == move then
      s.slot = s.slot + 1
      return step()
    end
    local data = SkyStarModel:GetCultivateData()
    if SkyStarModel.currentEditSlotId ~= slotId then
      local n = events.slot
      native.SetCurrentEditSlotId(SkyStarModel, slotId)
      waitFor(function()
        return events.slot > n
      end, k_ViewTimeout, function()
        stop(TEXT.stopped)
      end)
      return
    end
    if data.currentSelectStarCoreUUID ~= move.new.uuid then
      local n = events.uuid
      data.currentSelectStarCoreUUID = move.new.uuid
      waitFor(function()
        return events.uuid > n
      end, k_ViewTimeout, function()
        stop(TEXT.stopped)
      end)
      return
    end
    data.currentSelectCandidatePos = move.new.pos
    data.currentSelectOwnedPos = move.pos
    if not M.AskEachStep() then
      send(s, slotId, list, move)
      return
    end
    local text = StringUtil.Format("{0} · {1}\n\n{2}\n{3}", M.SlotName(M.SlotKey(slotId)), schemeName(schemeId),
      StringUtil.Format(TEXT.now, describe(move.old)), StringUtil.Format(TEXT.new, describe(move.new)))
    askUser({text = text, dontAsk = true, ok = function()
      send(s, slotId, list, move)
    end, skip = function()
      local key = M.SlotKey(slotId)
      s.locked[key] = s.locked[key] or {}
      s.locked[key][move.pos] = true
      pump()
    end, cancel = function()
      stop(TEXT.stopped)
    end})
  end

  pump = function()
    local s = session
    if nil == s or s.asking then
      return
    end
    if nil ~= s.wait then
      if not s.wait.check() then
        return
      end
      s.wait = nil
    end
    if popupOpen() then
      return
    end
    if nil ~= s.after then
      local after = s.after
      s.after = nil
      after()
      return
    end
    if s.restoring then
      return
    end
    if not viewAlive() then
      stop(TEXT.stopped)
      return
    end
    step()
    if nil ~= M.RefreshProgress then
      M.RefreshProgress()
    end
  end

  local resumeQueued = false
  local function resume()
    if nil == session or resumeQueued then
      return
    end
    resumeQueued = true
    TimerManager.AddLateUpdateFrameTimer(nil, function()
      resumeQueued = false
      if nil ~= session then
        safe(pump)
      end
    end, 1, 1)
  end

  local function begin(schemes, over)
    local slots = slotOrder()
    local orig = {}
    for _, slotId in ipairs(slots) do
      orig[slotId] = caseOf(slotId)
    end
    session = {schemes = schemes, index = 1, slots = slots, order = slots, slot = 1, orig = orig, asked = {}, moves = {}, modeAsked = {}, origMode = attackMode(), loading = {}, locked = {}, given = {}, over = over}
    if not native.bound then
      native.bound = true
      ObservableObject.BindKey(KeyWrapper(SkyStarModel, resume).caseSkyStarInfoChange, M, false)
    end
    if nil ~= ui and nil ~= ui.refreshButtons then
      ui.refreshButtons()
    end
    local s = session
    for _, schemeId in ipairs(schemes) do
      s.loading[schemeId] = true
      native.RequestCaseSkyStarInfo(SkyStarController, schemeId)
    end
    safe(function()
      waitFor(function()
        return nil == next(s.loading)
      end, k_ViewTimeout, function()
        s.loading = {}
        pump()
      end)
    end)
    return true
  end

  function M.Start()
    if nil ~= session then
      local busy = nil ~= session.wait or popupOpen() or (nil ~= dialog and nil ~= dialog.pending)
      if busy then
        AlertController.ShowTips(TEXT.running)
        return false
      end
      session = nil
    end
    local schemes = {}
    local slots = slotOrder()
    for _, data in ipairs(M.OrderedSchemes()) do
      if data:GetUnLockStatus() then
        for _, slotId in ipairs(slots) do
          if nil ~= M.Planned(M.SlotKey(slotId), data.id) then
            schemes[#schemes + 1] = data.id
            break
          end
        end
      end
    end
    if 0 == #schemes then
      AlertController.ShowTips(TEXT.noPlan)
      return false
    end
    return begin(schemes, nil)
  end

  function M.StartOverride(schemeId, over)
    if nil ~= session then
      AlertController.ShowTips(TEXT.running)
      return false
    end
    return begin({schemeId}, over)
  end

  local function loaded(schemeId)
    if nil ~= session and nil ~= schemeId then
      session.loading[schemeId] = nil
      resume()
    end
    if nil ~= M.RefreshOverride then
      M.RefreshOverride(schemeId)
    end
  end

  function M.Session()
    return session
  end

  M.Resume = resume

  function M.UI()
    return ui
  end

  function M.Dialog()
    return dialog
  end

  local C = {}
  local function palette()
    if nil ~= C.white then
      return
    end
    C.clear = Color.New(1, 1, 1, 0)
    C.white = Color.New(1, 1, 1, 1)
    C.soft = Color.New(1, 1, 1, 0.7)
    C.row = Color.New(1, 1, 1, 0.08)
    C.accent = Color.New(0.42, 0.53, 0.87, 1)
    C.grey = Color.New(0.55, 0.6, 0.7, 1)
    C.dim = Color.New(0, 0, 0, 0.55)
    C.navy = Color.New(0.16, 0.2, 0.33, 1)
    C.tie = Color.New(0.42, 0.53, 0.87, 0.3)
  end

  local function kit(owner, font, layer, arrowSprite)
    palette()
    local K = {}
    local Core = SGEngine.Core.ForLuaUtility
    K.rectType = typeof(UnityEngine.RectTransform)
    K.textType = typeof(SGEngine.UI.SGText)
    K.shapeType = typeof(SGEngine.UI.SGRoundedRect)
    K.imageType = typeof(SGEngine.UI.SGImage)

    local helpSprite
    function K.HelpSprite()
      if nil == helpSprite then
        local view = UIManager.GetUI(Window.SkyStarView)
        local bar = view and view.commonFunctionBar
        local node = bar and bar.btnHelp and bar.btnHelp.transform:Find("TweenRoot/ui_comm_0354")
        local image = node and node:GetComponent(K.imageType)
        if nil == image or nil == image.sprite then
          error("native help icon not found")
        end
        helpSprite = image.sprite
      end
      return helpSprite
    end
    K.buttonType = typeof(SGEngine.UI.SGButton)
    K.TextAnchor = UnityEngine.TextAnchor
    K.Core = Core

    function K.node(name, parent)
      local go = UnityEngine.GameObject.New(name)
      go.layer = layer
      local rect = Core.GetOrAddComponent(go, K.rectType)
      CommonUtil.ResetTransform(go.transform, parent)
      return go, rect
    end

    function K.centered(rect, width, height)
      rect.anchorMin = Vector2.New(0.5, 0.5)
      rect.anchorMax = Vector2.New(0.5, 0.5)
      rect.pivot = Vector2.New(0.5, 0.5)
      rect.sizeDelta = Vector2.New(width, height)
      rect.anchoredPosition = Vector2.New(0, 0)
    end

    function K.blocker(go, onClick)
      owner:AddButtonListener(Core.GetOrAddComponent(go, K.buttonType), function()
        if nil ~= onClick then
          safe(onClick)
        end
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
        local go, rect = K.node("BRTNW_ApocAuto_" .. kind, self.parent)
        rect.anchorMin = Vector2.New(0, 1)
        rect.anchorMax = Vector2.New(0, 1)
        rect.pivot = Vector2.New(0, 1)
        local w = {go = go, rect = rect}
        if "box" == kind then
          w.shape = Core.GetOrAddComponent(go, K.shapeType)
          owner:AddButtonListener(Core.GetOrAddComponent(go, K.buttonType), function()
            if nil ~= w.onClick then
              safe(w.onClick)
            end
          end)
        elseif "image" == kind then
          w.image = Core.GetOrAddComponent(go, K.imageType)
          w.image.raycastTarget = false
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

      function L:label(x, y, width, height, str, size, color, align)
        local w = at(self:take("text"), x, y, width, height)
        w.text.text = str or ""
        w.text.fontSize = size
        w.text.color = color or C.white
        w.text.alignment = align or K.TextAnchor.MiddleLeft
        w.text.resizeTextForBestFit = true
        w.text.resizeTextMinSize = math.floor(size * 0.55)
        w.text.resizeTextMaxSize = size
        return w
      end

      function L:arrow(x, y, width, height, turn)
        local w = self:take("image")
        w.rect.sizeDelta = Vector2.New(31, 20)
        w.rect.pivot = Vector2.New(0.5, 0.5)
        w.rect.anchoredPosition = Vector2.New(x + width / 2, -(y + height / 2))
        w.image.sprite = arrowSprite
        w.image.color = C.white
        w.rect:SetLocalRotation(0, 0, true == turn and 180 or (tonumber(turn) or 0))
        return w
      end

      function L:help(x, y, width, height, size, onClick)
        self:box(x, y, width, height, C.clear, onClick)
        local w = self:take("image")
        w.rect.pivot = Vector2.New(0.5, 0.5)
        w.rect.sizeDelta = Vector2.New(size, size)
        w.rect.anchoredPosition = Vector2.New(x + width / 2, -(y + height / 2))
        w.rect:SetLocalRotation(0, 0, 0)
        w.image.sprite = K.HelpSprite()
        w.image.color = C.white
        return w
      end

      function L:button(x, y, width, height, str, color, onClick, size)
        self:box(x, y, width, height, color, onClick)
        return self:label(x, y, width, height, str, size or 32, C.white, K.TextAnchor.MiddleCenter)
      end

      return L
    end

    return K
  end

  local function raise(root)
    local view = UIManager.GetUI(Window.SkyStarView)
    local canvasType = typeof(UnityEngine.Canvas)
    local own = root:GetComponent(canvasType)
    if nil ~= view and nil ~= own then
      own.overrideSorting = true
      own.sortingOrder = view:GetSortingOrder() + k_ViewDepthUnit - 1
    end
  end

  local function fitToCanvas(root, canvasRect, width, height)
    raise(root)
    local size = canvasRect.rect
    if size.width > 0 and size.height > 0 then
      local scale = math.min(1, (size.width - 40) / width, (size.height - 40) / height)
      root.transform:SetLocalScale(scale, scale, scale)
    end
  end

  local function ownCanvas(K, root)
    local raycasterType = System.Type.GetType("SGEngine.UI.SGGraphicRaycaster, Assembly-CSharp")
    if nil == raycasterType then
      error("SGGraphicRaycaster type not found")
    end
    local own = K.Core.GetOrAddComponent(root, typeof(UnityEngine.Canvas))
    own.overrideSorting = true
    K.Core.GetOrAddComponent(root, raycasterType)
  end

  local function buildFrame(K, canvas, name, width, height, onDim)
    local root, rootRect = K.node(name, canvas.transform)
    K.centered(rootRect, 0, 0)
    ownCanvas(K, root)
    local dimGo, dimRect = K.node("Dim", root.transform)
    K.centered(dimRect, 6000, 4000)
    local dim = K.Core.GetOrAddComponent(dimGo, K.shapeType)
    dim.color = C.dim
    dim.raycastTarget = true
    K.blocker(dimGo, onDim)
    local frameGo, frameRect = K.node("Window", root.transform)
    K.centered(frameRect, width, height)
    local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
    frame.color = C.navy
    frame.raycastTarget = true
    K.blocker(frameGo)
    return root, frameGo
  end

  local DIALOG_W, DIALOG_H = 1100, 820

  local progress

  local function buildStop(component)
    local GameObject_Instantiate = UnityEngine.GameObject.Instantiate
    local rectType = typeof(UnityEngine.RectTransform)
    local textType = typeof(SGEngine.UI.SGText)
    local buttonType = typeof(SGEngine.UI.SGButton)
    local source = component.transferBtn.gameObject
    local left = source:GetComponent(rectType)
    local right = component.absorbBtn.gameObject:GetComponent(rectType)
    if nil == source:GetComponent(buttonType) or nil == source:GetComponentInChildren(textType) or nil == right then
      error("transferBtn layout changed")
    end
    local leftEdge = left.anchoredPosition.x + left.sizeDelta.x * (1 - left.pivot.x)
    local rightEdge = right.anchoredPosition.x - right.sizeDelta.x * right.pivot.x
    local width = math.max(120, rightEdge - leftEdge - 16)
    local height = left.sizeDelta.y
    local go = GameObject_Instantiate(source, left.parent)
    go.name = "BRTNWApocAutoStop"
    local rect = go:GetComponent(rectType)
    rect.anchorMin = left.anchorMin
    rect.anchorMax = left.anchorMax
    rect.pivot = Vector2.New(0.5, 0.5)
    rect.sizeDelta = Vector2.New(width, height)
    rect.anchoredPosition = Vector2.New((leftEdge + rightEdge) / 2, left.anchoredPosition.y + height * (0.5 - left.pivot.y))
    local tween = rect:Find("TweenRoot")
    if nil ~= tween then
      for i = 0, tween.childCount - 1 do
        local child = tween:GetChild(i):GetComponent(rectType)
        if nil ~= child then
          if child.sizeDelta.x >= left.sizeDelta.x - 1 then
            child.sizeDelta = Vector2.New(width, height)
          else
            child.sizeDelta = Vector2.New(width - 16, height - 8)
          end
        end
      end
    end
    local text = go:GetComponentInChildren(textType)
    text.localizationKey = 2147483646
    text.alignment = UnityEngine.TextAnchor.MiddleCenter
    text.resizeTextForBestFit = true
    text.resizeTextMinSize = 16
    text.resizeTextMaxSize = 30
    local button = go:GetComponent(buttonType)
    component:AddButtonListener(button, function()
      if F.enabled and nil ~= session and not session.asking and not session.restoring then
        safe(stop, TEXT.stopped)
      end
    end)
    ownCanvas(ui.kit, go)
    go:SetActive(false)
    return {root = go, text = text, button = button}
  end

  function M.RefreshProgress()
    if nil == progress or is_nil(progress.root) then
      return
    end
    local s = session
    if nil == s or s.asking or s.restoring or not F.enabled or (nil ~= ui and ui.closed) then
      progress.root:SetActive(false)
      return
    end
    progress.text.text = TEXT.stop
    progress.root:SetActive(true)
    raise(progress.root)
  end

  function M.Progress()
    return progress
  end

  local function buildDialog()
    local K = ui.kit
    local W, H = DIALOG_W, DIALOG_H
    local d = {}
    local root, frameGo = buildFrame(K, ui.canvas, "BRTNW_ApocAutoDialog", W, H, nil)
    d.root = root
    d.layer = K.layer(frameGo.transform)
    function d.draw()
      local L = d.layer
      local opts = d.opts
      L:begin()
      L:box(0, 0, W, 90, C.accent)
      L:label(0, 0, W, 90, TEXT.title, 38, C.white, K.TextAnchor.MiddleCenter)
      local both = nil ~= opts.skip
      L:label(50, 110, W - 100, both and 470 or 540, opts.text, 34, C.white, K.TextAnchor.MiddleLeft)
      local label = opts.ask and TEXT.askEach or (opts.dontAsk and TEXT.dontAsk or nil)
      local cy = both and 600 or 665
      if nil ~= label then
        local function flip()
          d.check = not d.check
          d.draw()
        end
        L:box(50, cy, 50, 50, d.check and C.accent or C.row, flip)
        L:label(50, cy, 50, 50, d.check and "X" or "", 32, C.white, K.TextAnchor.MiddleCenter)
        L:box(110, cy, 500, 50, C.clear, flip)
        L:label(120, cy, 500, 50, label, 30, C.soft)
      end
      if nil ~= opts.override then
        L:button(50, H - 110, 220, 80, TEXT.override, C.grey, function()
          d.answer("override")
        end)
      end
      if nil ~= opts.skip then
        L:button(W - 770, H - 110, 220, 80, TEXT.cancel, C.grey, function()
          d.answer("cancel")
        end)
        L:button(W - 520, H - 110, 220, 80, TEXT.skipButton, C.grey, function()
          d.answer("skip")
        end)
      else
        L:button(W - 520, H - 110, 220, 80, TEXT.cancel, C.grey, function()
          d.answer("cancel")
        end)
      end
      L:button(W - 270, H - 110, 220, 80, opts.okLabel or TEXT.ok, C.accent, function()
        d.answer("ok")
      end)
      L:finish()
    end
    function d.answer(choice)
      local pending = d.pending
      d.pending = nil
      root:SetActive(false)
      if nil == pending then
        return
      end
      if "ok" == choice then
        if pending.ask then
          M.SetAskEachStep(d.check)
        elseif pending.dontAsk and d.check then
          M.SetAskEachStep(false)
        end
      end
      if nil ~= session then
        session.asking = false
      end
      local fn = pending[choice] or pending.cancel
      fn()
    end
    return d
  end

  askUser = function(opts)
    session.asking = true
    M.RefreshProgress()
    if not viewAlive() then
      local function answer(fn)
        return function()
          if nil ~= session then
            session.asking = false
          end
          safe(fn)
        end
      end
      PopupController:ShowPopup(opts.text, answer(opts.cancel), answer(opts.ok), TEXT.title)
      return
    end
    if nil == dialog then
      dialog = buildDialog()
    end
    dialog.opts = opts
    dialog.check = opts.ask and M.AskEachStep() or false
    dialog.pending = opts
    dialog.root:SetActive(true)
    dialog.root.transform:SetAsLastSibling()
    fitToCanvas(dialog.root, ui.canvasRect, DIALOG_W, DIALOG_H)
    dialog.draw()
  end

  local planner
  local function buildPlanner()
    local K = ui.kit
    local W, H = 1720, 1000
    local p = {mode = "list"}
    local root, frameGo = buildFrame(K, ui.canvas, "BRTNW_ApocAutoPlanner", W, H, function()
      p.close()
    end)
    p.root = root
    p.chrome = K.layer(frameGo.transform)
    local listGo, listRect, _, listScroll = K.scroll(frameGo.transform, 380, 210, 1010, 620)
    p.list = K.layer(listGo.transform)
    p.listRect, p.listScroll = listRect, listScroll

    function p.close()
      root:SetActive(false)
    end

    local function current()
      return M.List(p.slotKey, p.schemeId)
    end

    local function untie(list, i)
      if nil ~= list[i] then
        list[i] = (M.Entry(list[i]))
      end
    end

    local function move(list, i, delta)
      local groups, at, pos = {}, nil, nil
      for n, item in ipairs(list) do
        local key, tied = M.Entry(item)
        if not tied or 0 == #groups then
          groups[#groups + 1] = {}
        end
        local g = groups[#groups]
        g[#g + 1] = key
        if n == i then
          at, pos = #groups, #g
        end
      end
      if nil == at then
        return
      end
      local g = groups[at]
      local other = pos + delta
      if other >= 1 and other <= #g then
        g[pos], g[other] = g[other], g[pos]
      else
        local target = at + delta
        if target < 1 or target > #groups then
          return
        end
        groups[at], groups[target] = groups[target], groups[at]
      end
      local n = 0
      for _, group in ipairs(groups) do
        for k, key in ipairs(group) do
          n = n + 1
          list[n] = 1 == k and key or ("=" .. key)
        end
      end
      M.Save()
      p.draw()
    end

    local function remove(list, i)
      local _, tied = M.Entry(list[i])
      table.remove(list, i)
      if not tied then
        untie(list, i)
      end
      M.Save()
      p.draw()
    end

    local function toggleTie(list, i)
      local key, tied = M.Entry(list[i])
      list[i] = tied and key or ("=" .. key)
      M.Save()
      p.draw()
    end

    local function setMode(mode)
      p.mode = mode
      p.listRect.anchoredPosition = Vector2.New(0, 0)
      p.draw()
    end

    function p.draw()
      local L, R = p.chrome, p.list
      local TA = K.TextAnchor
      L:begin()
      R:begin()
      L:box(0, 0, W, 90, C.accent)
      L:label(0, 0, W, 90, TEXT.title, 40, C.white, TA.MiddleCenter)
      L:help(0, 0, 110, 90, 56, function()
        CommonTipController:ShowCommonTips(TEXT.help .. "\n\n" .. TEXT.seasonHelp)
      end)
      L:button(W - 90, 0, 90, 90, "X", C.clear, function()
        p.close()
      end, 44)
      for i, key in ipairs(slotKeyList()) do
        local picked = key == p.slotKey
        local y = 120 + (i - 1) * 92
        L:button(40, y, 300, 80, M.SlotName(key), picked and C.accent or C.row, function()
          p.slotKey = key
          setMode("list")
        end, 30)
      end
      for i, data in ipairs(M.OrderedSchemes()) do
        local picked = data.id == p.schemeId
        local unlocked = data:GetUnLockStatus()
        local x = 380 + (i - 1) * 170
        local label = L:button(x, 120, 160, 70, data:GetName(), picked and C.accent or C.row, function()
          p.schemeId = data.id
          setMode("list")
        end, 30)
        label.text.color = unlocked and C.white or C.soft
        if picked then
          label.rect.sizeDelta = Vector2.New(96, 70)
          label.rect.anchoredPosition = Vector2.New(x + 32, -120)
          L:box(x, 120, 32, 70, C.clear, function()
            M.MoveScheme(data.id, -1)
            p.draw()
          end)
          L:arrow(x, 120, 32, 70, -90)
          L:box(x + 128, 120, 32, 70, C.clear, function()
            M.MoveScheme(data.id, 1)
            p.draw()
          end)
          L:arrow(x + 128, 120, 32, 70, 90)
        end
      end
      local list = current()
      if "list" == p.mode then
        if 0 == #list then
          R:label(20, 20, 970, 70, TEXT.empty, 32, C.soft)
        end
        local entries = M.Levels(list)
        local first = 1
        while first <= #entries do
          local last = first
          while nil ~= entries[last + 1] and entries[last + 1].tied do
            last = last + 1
          end
          if last > first then
            R:box(0, (first - 1) * 70, 1010, (last - first) * 70 + 62, C.tie)
            R:box(0, (first - 1) * 70, 8, (last - first) * 70 + 62, C.accent)
          else
            R:box(0, (first - 1) * 70, 1010, 62, C.row)
          end
          first = last + 1
        end
        for i, e in ipairs(entries) do
          local key = e.key
          local y = (i - 1) * 70
          R:label(15, y, 60, 62, tostring(e.level), 32, C.soft, TA.MiddleCenter)
          local desc = M.SkillDesc(p.slotKey, key)
          if nil ~= desc then
            R:help(80, y + 6, 70, 50, 44, function()
              CommonTipController:ShowCommonTips(desc)
            end)
          end
          R:label(nil ~= desc and 165 or 85, y, nil ~= desc and 550 or 630, 62, M.Label(p.slotKey, key), 32, C.white)
          if i > 1 then
            R:button(730, y + 6, 60, 50, "=", e.tied and C.accent or C.grey, function()
              toggleTie(list, i)
            end)
          end
          R:box(800, y + 6, 60, 50, C.grey, function()
            move(list, i, -1)
          end)
          R:arrow(800, y + 6, 60, 50, true)
          R:box(870, y + 6, 60, 50, C.grey, function()
            move(list, i, 1)
          end)
          R:arrow(870, y + 6, 60, 50, false)
          R:button(940, y + 6, 60, 50, "X", C.grey, function()
            remove(list, i)
          end)
        end
        for i, e in ipairs(entries) do
          if e.tied then
            R:button(18, (i - 1) * 70 - 23, 54, 30, "=", C.accent, nil, 28)
          end
        end
        p.listRect.sizeDelta = Vector2.New(0, #list * 70)
        L:button(380, 860, 300, 80, TEXT.add, C.accent, function()
          setMode("add")
        end)
        L:button(700, 860, 300, 80, TEXT.copy, C.grey, function()
          setMode("copy")
        end)
        L:button(1020, 860, 200, 80, TEXT.clear, C.grey, function()
          if 0 == #list then
            return
          end
          local text = StringUtil.Format(TEXT.clearAsk, M.SlotName(p.slotKey) .. " · " .. schemeName(p.schemeId))
          PopupController:ShowPopup(text, nil, function()
            safe(function()
              for i = #list, 1, -1 do
                list[i] = nil
              end
              M.Save()
              p.draw()
            end)
          end, TEXT.title)
        end)
      elseif "add" == p.mode then
        local picked = {}
        for _, item in ipairs(list) do
          picked[(M.Entry(item))] = true
        end
        local y, lastCategory = 0, nil
        for _, group in ipairs(M.Catalog(p.slotKey).groups) do
          if group.category ~= lastCategory then
            lastCategory = group.category
            local category = SkyStarAttributeTypeTableConfig[group.category]
            R:label(10, y, 990, 56, category and category.ScreenName or "", 30, C.soft)
            y = y + 60
          end
          local key = group.key
          R:box(0, y, 1010, 58, picked[key] and C.accent or C.row, function()
            if picked[key] then
              for i = #list, 1, -1 do
                local other, tied = M.Entry(list[i])
                if other == key then
                  table.remove(list, i)
                  if not tied then
                    untie(list, i)
                  end
                end
              end
            else
              local byKey = M.Catalog(p.slotKey).byKey
              local at = #list + 1
              for i, other in ipairs(list) do
                local o = byKey[(M.Entry(other))]
                if nil ~= o and o.rank > group.rank then
                  at = i
                  break
                end
              end
              while nil ~= list[at] and select(2, M.Entry(list[at])) do
                at = at + 1
              end
              table.insert(list, at, key)
            end
            M.Save()
            p.draw()
          end)
          local desc = M.SkillDesc(p.slotKey, key)
          if nil ~= desc then
            R:help(10, y + 5, 70, 48, 44, function()
              CommonTipController:ShowCommonTips(desc)
            end)
          end
          R:label(nil ~= desc and 95 or 20, y, nil ~= desc and 895 or 970, 58, group.label, 30, C.white)
          y = y + 64
        end
        p.listRect.sizeDelta = Vector2.New(0, y)
        L:button(380, 860, 300, 80, TEXT.done, C.accent, function()
          setMode("list")
        end)
      else
        R:label(10, 0, 990, 60, TEXT.copyTo, 32, C.soft)
        local function confirm(dests, name, fn)
          local filled = false
          for _, d in ipairs(dests) do
            if #M.List(d.slotKey, d.schemeId) > 0 then
              filled = true
            end
          end
          local text = StringUtil.Format(TEXT.copyAsk, name)
          if filled then
            text = text .. "\n" .. TEXT.overwrite
          end
          PopupController:ShowPopup(text, nil, function()
            safe(fn)
          end, TEXT.title)
        end
        local function write(slotKey, schemeId, items)
          local dest = M.List(slotKey, schemeId)
          for i = #dest, 1, -1 do
            dest[i] = nil
          end
          for i, item in ipairs(items) do
            dest[i] = item
          end
        end
        local targets = {}
        for _, data in ipairs(M.OrderedSchemes()) do
          if data.id ~= p.schemeId then
            targets[#targets + 1] = data
          end
        end
        local slotName = M.SlotName(p.slotKey)
        local all, dests = {}, {}
        local y = 70
        for i, data in ipairs(targets) do
          all[#all + 1] = data.id
          dests[#dests + 1] = {slotKey = p.slotKey, schemeId = data.id}
          local x = ((i - 1) % 3) * 330
          y = 70 + math.floor((i - 1) / 3) * 90
          R:button(x, y, 310, 76, data:GetName(), C.row, function()
            local name = slotName .. " · " .. data:GetName()
            confirm({{slotKey = p.slotKey, schemeId = data.id}}, name, function()
              write(p.slotKey, data.id, list)
              M.Save()
              AlertController.ShowTips(StringUtil.Format(TEXT.copied, name))
              setMode("list")
            end)
          end)
        end
        y = y + 90
        R:button(0, y, 310, 76, TEXT.all, C.row, function()
          local name = slotName .. " · " .. TEXT.all
          confirm(dests, name, function()
            for _, schemeId in ipairs(all) do
              write(p.slotKey, schemeId, list)
            end
            M.Save()
            AlertController.ShowTips(StringUtil.Format(TEXT.copied, name))
            setMode("list")
          end)
        end)
        y = y + 110
        R:label(10, y, 990, 60, TEXT.copyToSlot, 32, C.soft)
        y = y + 70
        local n = 0
        for _, key in ipairs(slotKeyList()) do
          if key ~= p.slotKey then
            n = n + 1
            local x = ((n - 1) % 3) * 330
            local row = y + math.floor((n - 1) / 3) * 90
            R:button(x, row, 310, 76, M.SlotName(key), C.row, function()
              local items = M.FilterFor(list, key)
              local name = M.SlotName(key) .. " · " .. schemeName(p.schemeId)
              confirm({{slotKey = key, schemeId = p.schemeId}}, name, function()
                write(key, p.schemeId, items)
                M.Save()
                AlertController.ShowTips(StringUtil.Format(TEXT.copiedSome, #items, #list, name))
                setMode("list")
              end)
            end, 28)
          end
        end
        p.listRect.sizeDelta = Vector2.New(0, y + math.ceil(n / 3) * 90 + 20)
        L:button(380, 860, 300, 80, TEXT.cancel, C.grey, function()
          setMode("list")
        end)
      end
      local data = M.Store()
      L:label(1430, 120, 260, 60, TEXT.traits, 30, C.soft)
      for i, q in ipairs(k_Qualities) do
        local on = true == data.q[tostring(q)]
        local name = GameTextConfig[BagTypeEnum.QualityTex[q]].Value
        local x = 1430 + ((i - 1) % 2) * 135
        local y = 190 + math.floor((i - 1) / 2) * 70
        L:box(x, y, 125, 60, on and C.accent or C.row, function()
          data.q[tostring(q)] = not on
          M.Save()
          p.draw()
        end)
        L:label(x, y, 125, 60, StringUtil.Format("<color={0}>{1}</color>", on and "#FFFFFF" or k_TextColor[q], name), 26, C.white, TA.MiddleCenter)
      end
      local mechanic = SkyStarAttributeTypeTableConfig[5]
      local mechanicName = mechanic and mechanic.ScreenName or ""
      local function toggle(y, field, text, help)
        L:label(1430, y, 190, 90, text, 27, C.soft)
        L:help(1625, y + 15, 65, 60, 44, function()
          CommonTipController:ShowCommonTips(help)
        end)
        L:button(1430, y + 94, 150, 56, data[field] and TEXT.on or TEXT.off, data[field] and C.accent or C.row, function()
          data[field] = not data[field]
          M.Save()
          p.draw()
        end, 28)
      end
      toggle(420, "f", TEXT.qualityFirst, StringUtil.Format(TEXT.qualityHelp, mechanicName))
      toggle(605, "h", TEXT.replaceHigher, TEXT.replaceHelp)
      toggle(790, "s", TEXT.stellar, StringUtil.Format(TEXT.stellarHelp, mechanicName))
      L:finish()
      R:finish()
    end

    return p
  end

  local function pageSelection()
    local slotKey = M.SlotKey(SkyStarModel.currentEditSlotId)
    if nil == slotIdOf(slotKey) or slotIdOf(slotKey) < 4 then
      slotKey = "4"
    end
    local caseId = caseOf(SkyStarModel.currentEditSlotId)
    return slotKey, 0 ~= caseId and caseId or (M.Schemes()[1] and M.Schemes()[1].id)
  end

  function M.Planner()
    return planner
  end

  function M.OpenPlanner()
    if nil == ui then
      return
    end
    if nil == planner then
      planner = buildPlanner()
    end
    planner.slotKey, planner.schemeId = pageSelection()
    planner.mode = "list"
    planner.root:SetActive(true)
    planner.root.transform:SetAsLastSibling()
    fitToCanvas(planner.root, ui.canvasRect, 1720, 1000)
    planner.listRect.anchoredPosition = Vector2.New(0, 0)
    planner.draw()
  end

  local overrider
  local function buildOverrider()
    local K = ui.kit
    local W, H = 1720, 1000
    local o = {states = {}}
    local root, frameGo = buildFrame(K, ui.canvas, "BRTNW_ApocAutoOverride", W, H, function()
      o.close()
    end)
    o.root = root
    o.chrome = K.layer(frameGo.transform)
    local pickGo, pickRect, pickView = K.scroll(frameGo.transform, 1010, 270, 670, 580)
    o.pick = K.layer(pickGo.transform)

    function o.close()
      root:SetActive(false)
    end

    function o.read()
      o.states = {}
      for _, key in ipairs(slotKeyList()) do
        o.states[key] = M.LoadoutState(slotIdOf(key), o.schemeId, key)
      end
    end

    function o.select(slotKey, pos)
      o.slotKey, o.pos, o.hiding = slotKey, pos, false
      pickRect.anchoredPosition = Vector2.New(0, 0)
      o.draw()
    end

    function o.show(schemeId)
      o.schemeId = schemeId
      o.read()
      o.select(o.slotKey, nil)
      native.RequestCaseSkyStarInfo(SkyStarController, schemeId)
    end

    local function hideKey(key)
      return o.slotKey .. ":" .. key
    end

    local function isHidden(key)
      return true == M.Store().x[hideKey(key)]
    end

    local function setHidden(key, on)
      M.Store().x[hideKey(key)] = on and true or nil
      M.Save()
      o.draw()
    end

    local function drawHidden()
      local R = o.pick
      local y = 0
      for _, group in ipairs(M.Catalog(o.slotKey).groups) do
        if isHidden(group.key) then
          local function bring()
            setHidden(group.key, false)
          end
          R:box(0, y, 560, 58, C.row, bring)
          R:label(20, y, 530, 58, group.label, 28, C.white)
          R:button(570, y, 100, 58, TEXT.show, C.accent, bring, 26)
          y = y + 64
        end
      end
      if 0 == y then
        R:label(10, 0, 650, 58, TEXT.noHidden, 28, C.soft)
        y = 64
      end
      pickRect.sizeDelta = Vector2.New(0, y)
    end

    local function drawPicker(state, pos, plan)
      local R = o.pick
      local current = state.owned[pos]
      local claimed = {}
      for key, slot in pairs(plan) do
        for i in ipairs(o.states[key].owned) do
          if nil ~= slot.list[i] then
            claimed[coreSpot(slot.list[i].to)] = {slotKey = key, pos = i}
          end
        end
      end
      local list = plan[o.slotKey] and plan[o.slotKey].list or {}
      local usedMark = {}
      for i, inst in ipairs(state.owned) do
        local mark = list[i] and list[i].to.mark or inst.mark
        if i ~= pos and nil ~= mark then
          usedMark[mark] = true
        end
      end
      local rolls = {}
      for _, inst in ipairs(state.cands) do
        if not sameRoll(inst, current) then
          rolls[inst.key] = rolls[inst.key] or {}
          table.insert(rolls[inst.key], inst)
        end
      end
      local skipped = false
      local y, lastCategory = 0, nil
      local function row(group, inst, picked)
        if group.category ~= lastCategory then
          lastCategory = group.category
          local category = SkyStarAttributeTypeTableConfig[group.category]
          R:label(10, y, 650, 50, category and category.ScreenName or "", 28, C.soft)
          y = y + 54
        end
        R:box(0, y, 560, 58, picked and C.tie or C.row, function()
          M.SetOverride(o.schemeId, o.slotKey, pos, current, not picked and inst or nil)
          o.draw()
        end)
        if picked then
          R:box(0, y, 8, 58, C.accent)
        end
        local x = 20
        local desc = M.SkillDesc(o.slotKey, group.key)
        if nil ~= desc then
          R:help(14, y + 5, 60, 48, 40, function()
            CommonTipController:ShowCommonTips(desc)
          end)
          x = 80
        end
        R:label(x, y, 550 - x, 58, describe(inst), 28, C.white)
        if not picked then
          R:button(570, y, 100, 58, TEXT.hide, C.grey, function()
            setHidden(group.key, true)
          end, 26)
        end
        y = y + 64
      end
      for _, group in ipairs(M.Catalog(o.slotKey).groups) do
        local own
        local best = bestOf(rolls[group.key] or {}, function(inst)
          local claim = claimed[coreSpot(inst)]
          if nil ~= claim and claim.slotKey == o.slotKey and claim.pos == pos then
            own = inst
          end
          return nil == claim and not usedMark[inst.mark]
        end)
        if nil ~= own then
          row(group, own, true)
        elseif nil ~= best then
          if isHidden(group.key) then
            skipped = true
          else
            row(group, best, false)
          end
        end
      end
      if 0 == y then
        R:label(10, 0, 650, 58, skipped and TEXT.allHidden or TEXT.noCore, 28, C.soft)
        y = 64
      end
      pickRect.sizeDelta = Vector2.New(0, y)
    end

    function o.draw()
      local L = o.chrome
      local TA = K.TextAnchor
      local plan = M.OverridePlan(o.schemeId, o.states)
      L:begin()
      o.pick:begin()
      L:box(0, 0, W, 90, C.accent)
      L:label(0, 0, W, 90, TEXT.title .. " · " .. TEXT.override, 40, C.white, TA.MiddleCenter)
      L:help(0, 0, 110, 90, 56, function()
        CommonTipController:ShowCommonTips(TEXT.overrideHelp)
      end)
      L:button(W - 90, 0, 90, 90, "X", C.clear, function()
        o.close()
      end, 44)
      for i, key in ipairs(slotKeyList()) do
        local y = 120 + (i - 1) * 92
        local label = L:button(40, y, 300, 80, M.SlotName(key), key == o.slotKey and C.accent or C.row, function()
          o.select(key, nil)
        end, 30)
        if nil ~= plan[key] then
          local count = 0
          for pos in ipairs(o.states[key].owned) do
            if nil ~= plan[key].list[pos] then
              count = count + 1
            end
          end
          label.rect.sizeDelta = Vector2.New(240, 80)
          L:button(286, y + 18, 44, 44, tostring(count), key == o.slotKey and C.navy or C.accent, nil, 28)
        end
      end
      local n = 0
      for _, data in ipairs(M.OrderedSchemes()) do
        if data:GetUnLockStatus() then
          L:button(380 + n * 170, 120, 160, 70, data:GetName(), data.id == o.schemeId and C.accent or C.row, function()
            o.show(data.id)
          end, 30)
          n = n + 1
        end
      end
      local state = o.states[o.slotKey]
      local pickPos
      if nil == state then
        L:label(380, 210, 600, 60, TEXT.noTraits, 32, C.soft)
      else
        local slot = plan[o.slotKey]
        local step = math.min(155, math.floor(640 / #state.owned))
        for pos, inst in ipairs(state.owned) do
          local y = 210 + (pos - 1) * step
          local height = step - 12
          local want = slot and slot.list[pos]
          local picked = nil ~= inst.key and pos == o.pos
          local onClick
          if nil ~= inst.key then
            onClick = function()
              if picked then
                o.select(o.slotKey, nil)
              else
                o.select(o.slotKey, pos)
              end
            end
          end
          L:box(380, y, 600, height, picked and C.tie or C.row, onClick)
          if picked then
            pickPos = pos
            L:box(380, y, 8, height, C.accent)
          end
          L:label(405, y, 560, nil ~= want and height / 2 or height, describe(inst), 32, C.white)
          if nil ~= want then
            local new = slot.new[pos]
            L:label(405, y + height / 2, 560, height / 2, new and StringUtil.Format(TEXT.new, describe(new)) or TEXT.sameType, 30, new and C.white or C.soft)
          end
        end
      end
      pickView:SetActive(nil ~= pickPos)
      if nil ~= pickPos then
        L:label(1010, 205, 220, 56, TEXT.swapFor, 30, C.soft)
        local count = 0
        for _, group in ipairs(M.Catalog(o.slotKey).groups) do
          if isHidden(group.key) then
            count = count + 1
          end
        end
        local function tab(x, text, hiding)
          L:button(x, 206, 215, 54, text, o.hiding == hiding and C.accent or C.row, function()
            o.hiding = hiding
            pickRect.anchoredPosition = Vector2.New(0, 0)
            o.draw()
          end, 28)
        end
        tab(1240, TEXT.shownTab, false)
        tab(1465, count > 0 and StringUtil.Format(TEXT.hiddenCount, count) or TEXT.hiddenTab, true)
        if o.hiding then
          drawHidden()
        else
          drawPicker(state, pickPos, plan)
        end
      elseif nil ~= state then
        L:label(1010, 205, 670, 56, TEXT.overrideHint, 30, C.soft)
      end
      local ask = M.AskEachStep()
      local function flip()
        M.SetAskEachStep(not ask)
        o.draw()
      end
      L:box(380, 895, 50, 50, ask and C.accent or C.row, flip)
      L:label(380, 895, 50, 50, ask and "X" or "", 32, C.white, TA.MiddleCenter)
      L:box(440, 895, 440, 50, C.clear, flip)
      L:label(450, 895, 430, 50, TEXT.askEach, 30, C.soft)
      L:button(1010, 880, 220, 80, TEXT.clear, C.grey, function()
        if nil == next(plan) then
          return
        end
        PopupController:ShowPopup(StringUtil.Format(TEXT.clearAsk, TEXT.override .. " · " .. schemeName(o.schemeId)), nil, function()
          safe(function()
            M.ClearOverrides(o.schemeId)
            o.draw()
          end)
        end, TEXT.title)
      end)
      L:button(1400, 880, 280, 80, TEXT.start, C.accent, function()
        local over
        for key, slot in pairs(plan) do
          if slot.moves > 0 then
            over = over or {}
            over[key] = slot.list
          end
        end
        if nil == over then
          AlertController.ShowTips(TEXT.nothing)
          return
        end
        o.close()
        M.StartOverride(o.schemeId, over)
      end)
      L:finish()
      o.pick:finish()
    end

    return o
  end

  function M.Overrider()
    return overrider
  end

  function M.RefreshOverride(schemeId)
    if nil ~= overrider and overrider.schemeId == schemeId and not is_nil(overrider.root) and true == overrider.root.activeSelf then
      overrider.read()
      overrider.draw()
    end
  end

  function M.OpenOverride(schemeId)
    if nil ~= session then
      endSession(nil)
    end
    if nil == ui or ui.closed then
      return
    end
    if nil == overrider then
      overrider = buildOverrider()
    end
    M.ClearOverrides()
    local slotKey, active = pageSelection()
    overrider.slotKey = slotKey
    overrider.root:SetActive(true)
    overrider.root.transform:SetAsLastSibling()
    fitToCanvas(overrider.root, ui.canvasRect, 1720, 1000)
    overrider.show(schemeId or active)
  end

  local function hideOwn()
    if nil ~= planner then
      planner.close()
    end
    if nil ~= overrider then
      overrider.close()
    end
    hideDialog()
    if nil ~= progress then
      progress.root:SetActive(false)
    end
  end

  local function buildButtons(component)
    local GameObject_Instantiate = UnityEngine.GameObject.Instantiate
    local rectType = typeof(UnityEngine.RectTransform)
    local textType = typeof(SGEngine.UI.SGText)
    local buttonType = typeof(SGEngine.UI.SGButton)
    local source = component.selectBtn.gameObject
    local sourceRect = source:GetComponent(rectType)
    if nil == source:GetComponent(buttonType) or nil == source:GetComponentInChildren(textType) then
      error("selectBtn layout changed")
    end
    local width = (sourceRect.sizeDelta.x - 12) / 2
    local height = sourceRect.sizeDelta.y - 8
    local buttons = {}
    local function make(name, label, offset, onClick)
      local go = GameObject_Instantiate(source, sourceRect.parent)
      go.name = name
      local rect = go:GetComponent(rectType)
      rect.anchorMin = sourceRect.anchorMin
      rect.anchorMax = sourceRect.anchorMax
      rect.pivot = sourceRect.pivot
      rect.sizeDelta = Vector2.New(width, height)
      rect.anchoredPosition = Vector2.New(sourceRect.anchoredPosition.x + offset * (width + 12) / 2,
        sourceRect.anchoredPosition.y - (sourceRect.sizeDelta.y + height) / 2 - 4)
      local tween = rect:Find("TweenRoot")
      if nil ~= tween then
        for i = 0, tween.childCount - 1 do
          local child = tween:GetChild(i):GetComponent(rectType)
          if nil ~= child then
            if child.sizeDelta.x >= sourceRect.sizeDelta.x - 1 then
              child.sizeDelta = Vector2.New(width, height)
            else
              child.sizeDelta = Vector2.New(width - 16, math.min(child.sizeDelta.y, height))
            end
          end
        end
      end
      local text = go:GetComponentInChildren(textType)
      text.localizationKey = 2147483646
      text.text = label
      text.alignment = UnityEngine.TextAnchor.MiddleCenter
      component:AddButtonListener(go:GetComponent(buttonType), function()
        if F.enabled then
          safe(onClick)
        end
      end)
      buttons[#buttons + 1] = go
      return go
    end
    make("BRTNWApocAutoPreset", TEXT.preset, -1, function()
      M.OpenPlanner()
    end)
    make("BRTNWApocAutoRun", TEXT.auto, 1, function()
      M.Start()
    end)
    return buttons
  end

  function M.SetupView(component)
    if nil ~= ui and ui.component == component then
      return
    end
    local canvas = component.m_GameObject:GetComponentInParent(typeof(UnityEngine.Canvas))
    local font = component.starPowerText and component.starPowerText.font
    if nil == canvas or nil == font then
      error("SkyStar view layout changed")
    end
    planner, dialog, progress, overrider = nil, nil, nil, nil
    ui = {component = component, canvas = canvas, canvasRect = canvas:GetComponent(typeof(UnityEngine.RectTransform))}
    local arrowNode = component.schemeDropDownComponent.m_GameObject.transform:Find("dropDownClick/TweenRoot/dropDownBg/on")
    local arrowImage = arrowNode and arrowNode:GetComponent(typeof(SGEngine.UI.SGImage))
    if nil == arrowImage or nil == arrowImage.sprite then
      error("preset dropdown arrow not found")
    end
    ui.kit = kit(component, font, canvas.gameObject.layer, arrowImage.sprite)
    ui.buttons = buildButtons(component)
    progress = buildStop(component)
    function ui.refreshButtons()
      for _, go in ipairs(ui.buttons) do
        if not is_nil(go) then
          go:SetActive(F.enabled)
        end
      end
    end
    ui.refreshButtons()
  end

  F:OnModule("MainGame/UI/Module/SkyStar/Model/SkyStarHelper", function(Helper)
    SkyStarHelper = Helper
  end)

  F:OnModule("MainGame/UI/Module/BagMain/Model/BagMainModel", function(Model)
    F:Expect(Model.CheckSkyStarAttrActive, "CheckSkyStarAttrActive")
    F:Expect(Model.SkyStarFxHaveLeftTime, "SkyStarFxHaveLeftTime")
    F:Expect(Model.GetPbEquipLeftTime, "GetPbEquipLeftTime")
  end)

  F:OnModule("MainGame/UI/Module/SkyStar/Controller/SkyStarController", function(Controller)
    F:Expect(Controller.ReqSkyStarAffix, "ReqSkyStarAffix")
    native.ReqSkyStarAffix = Controller.ReqSkyStarAffix
    F:Expect(Controller.ReqUseAtkSkyStar, "ReqUseAtkSkyStar")
    native.ReqUseAtkSkyStar = Controller.ReqUseAtkSkyStar
    F:Expect(Controller.RequestCaseSkyStarInfo, "RequestCaseSkyStarInfo")
    native.RequestCaseSkyStarInfo = Controller.RequestCaseSkyStarInfo
    F:After(Controller, "OnLoadCaseSkyStarInfo", function(results, self, responseData, schemeId)
      loaded(schemeId)
    end)
    F:After(Controller, "OnLoadCaseSkyStarInfoFail", function(results, self, serverCaseId)
      loaded(SkyStarModel:ToSkySchemeId(serverCaseId))
    end)
  end)

  F:OnModule("MainGame/UI/Module/Scheme/Controller/SchemeController", function(Controller)
    F:Expect(Controller.CheckAllCondition, "CheckAllCondition")
    native.CheckAllCondition = Controller.CheckAllCondition
  end)

  F:OnModule("MainGame/UI/Module/SkyStar/Model/SkyStarModel", function(Model)
    F:Expect(Model.SetCurrentEditSlotId, "SetCurrentEditSlotId")
    F:Expect(Model.GetPlanSlotSkyStarInfo, "GetPlanSlotSkyStarInfo")
    native.SetCurrentEditSlotId = Model.SetCurrentEditSlotId
  end)

  F:OnModule("MainGame/UI/Module/Popup/View/PopupView", function(View)
    F:After(View, "OnClose", function()
      if nil ~= session then
        later(150, pump)
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent", function(Component)
    F:After(Component, "OnInit", function(results, self)
      M.SetupView(self)
    end, {always = true})
    F:After(Component, "OnClose", function(results, self)
      if nil ~= ui and ui.component == self then
        ui.closed = true
        hideOwn()
        if nil ~= session then
          session.asking = false
          stop(TEXT.stopped)
        end
      end
    end, {always = true})
    F:After(Component, "OnOpen", function(results, self)
      if nil ~= ui and ui.component == self then
        ui.closed = false
      end
    end, {always = true})
    F:After(Component, "OnCurrentEditSlotIdChange", function()
      events.slot = events.slot + 1
      resume()
    end)
    F:After(Component, "OnCurrentSelectStarCoreUUIDChange", function()
      events.uuid = events.uuid + 1
      resume()
    end)
    F:After(Component, "BeforeStarCharacterChange", function()
      events.replied = events.replied + 1
    end)
    F:After(Component, "OnStarCharacterChange", function()
      if events.replied > events.consumed then
        events.consumed = events.replied
        events.refresh = events.refresh + 1
        resume()
      end
    end)
    F:After(Component, "OnCurrentCaseIdChange", function()
      resume()
    end)
    F:After(Component, "OnAttackStatusChange", function()
      resume()
    end)
  end)

  F:OnToggle(function(enabled)
    if nil ~= ui and nil ~= ui.refreshButtons then
      ui.refreshButtons()
    end
    if not enabled then
      hideOwn()
      if nil ~= session then
        endSession(TEXT.stopped)
      end
    end
  end)
end)