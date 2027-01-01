BRTNW.Define("boss_presets", function(F)
  local k_StoreKey = "BRTNW_BossPresets_"
  local k_TemplateStoreKey = "BRTNW_AbsorbTemplates_"
  local k_MaxAbsorbTemplates = 10
  local k_MaxTemplateNameLen = 32
  local TEXT = {
    title = "Boss Presets",
    popupTitle = "Boss Preset",
    content = "Content",
    boss = "Boss",
    absorb = "Absorb",
    absorbConfigure = "Configure",
    absorbPlan = "Absorb Plan",
    rune = "Rune",
    runeSelect = "Select",
    runeTitle = "Rune Engine Preset",
    runeNotSet = "Not set - keeps current runes",
    runeNone = "None",
    runeMissing = "(not found)",
    runeUnavailable = "Rune Engine presets unavailable",
    runeHelp = "Pick one of the game's Rune Engine presets. Apply switches to it last, after Ammo/Element, Cards, Special Skills and Absorb. If the saved preset no longer exists, your current runes are kept.",
    ammo = "Ammo / Element",
    ammoTitle = "Ammo / Element",
    ammoNotSet = "Not set - keeps current",
    ammoKeep = "Keep current",
    ammoNone = "None",
    ammoEmpty = "No ammo or element option for this job.",
    ammoHint = "Tap the icon to choose arrow, bullet, element item or None.",
    absorbConfigured = "{0} traits configured",
    absorbNotSet = "Not set - uses current scheme's Apocalypse Auto plan",
    absorbPlanHint = "Configure traits to absorb for this Boss Preset. Apply uses the current Sky scheme.",
    absorbUnavailable = "Apocalypse Auto is unavailable",
    absorbEmpty = "Nothing picked yet. Tap + Add.",
    absorbAdd = "+ Add",
    absorbDone = "Done",
    absorbClear = "Clear",
    absorbTraits = "Starcore traits",
    absorbQualityFirst = "Quality before rank",
    absorbReplaceHigher = "Swap unwanted regardless of quality",
    absorbStellar = "Prefer Stellar Power",
    absorbOn = "On",
    absorbOff = "Off",
    absorbQualityHelp = "On: a higher quality trait wins over one ranked above it on your list. Your order decides between traits of the same quality.\nOff: your order always decides, and = links let quality decide inside a group.",
    absorbReplaceHelp = "On: a trait that is not on your list is swapped out for a wanted one, even if the wanted one has lower quality.\nOff: such a trait is kept when the wanted one has lower quality.",
    absorbStellarHelp = "On: Auto may take a higher quality trait from further down your list when that raises the slot's Stellar Power.\nOff: only traits in your list order are taken.",
    absorbHelp = "Pick the traits you want each gear slot to absorb for this Boss Preset, best first. Apply uses the current Sky scheme and does not switch schemes.\n\n= links a trait to the one above: when there is no room for both, the higher quality one is kept, then the higher value.\n\nStarcore traits: only traits of these qualities are taken.\nIf no traits are configured for this Boss Preset, Apocalypse Auto's own plan for the current scheme is used.",
    templates = "Templates",
    templatesTitle = "Absorb Templates",
    templateSave = "Save current as template",
    templateUse = "Use",
    templateCopy = "Copy",
    templateDelete = "Delete",
    templateName = "Template name",
    templateSaveOk = "Save",
    templateCancel = "Cancel",
    templateEmpty = "No templates saved yet.",
    templateFull = "Maximum 10 templates.",
    templateNameRequired = "Please enter a template name.",
    templateNameExists = "That template name already exists.",
    stunts = "Special Skills",
    cards = "Cards",
    auto = "Auto",
    targetAuto = "Auto switch",
    targetAutoOn = "On - switches after first hit on this boss",
    targetAutoOff = "Off - use Apply only",
    targetAutoHelp = "Auto switch: after your first hit lands on this boss, automatically applies this preset once (Ammo/Element, Cards, Special Skills, Absorb and Rune). If the game blocks changing cards in combat, the switch is skipped. When the target does not match, your current setup is kept.",
    noBoss = "No boss selected",
    noGear = "Nothing equipped",
    apply = "Apply",
    applyConfirm = "Are you sure? It applies selected cards and Special Skills.",
    presets = "Presets",
    hotkeysButton = "Hotkeys",
    bossesButton = "Bosses",
    hotkeyTitle = "Hotkey Presets",
    hotkeyHint = "Configure Ammo/Element, Cards, Special Skills, Absorb and Rune for {0}. Press {0} to apply them.",
    hotkeyClear = "Clear",
    hotkeyApplied = "Hotkey Preset applied: {0}",
    hotkeyFailed = "Hotkey Preset stopped at {0}/{1}",
    hotkeyBusy = "Hotkey Preset is still running",
    progress = "Applying preset {0}/{1}",
    applied = "Boss Preset applied: {0}",
    already = "Boss Preset: already set up for {0}",
    failed = "Boss Preset stopped at {0}/{1}",
    running = "Boss Preset is still running",
    battleStarted = "Boss Preset can't be applied once the Guild League battle begins",
    finalMirage = "Final Mirage",
    pvp = "PvP",
    weapon = "Weapon",
    cardRow = "{0} card {1}",
    stuntRow = "{0} Special Skill",
    select = "Select",
    nothingToPick = "No matching card in your bag.",
    nothingSkill = "No Special Skill to choose from.",
    keep = "Keep",
    recommended = "Recommended",
    others = "Others",
    effect = "Effect",
    equipped = "Equipped",
    inBag = "In bag",
    selected = "Selected",
    noneDesc = "This gear has no transferable Special Skill.",
    noStunts = "No gear with an unlocked Special Skill slot",
    forestBoss = "{0} · Stage {1}",
    players = "Players",
    help = "Auto: updates this item whenever a better one is available.\nKeep: no longer updates this item when a better one is available.\nChanging an item while it is on Auto makes that slot Keep. Tap the label under an item to switch it.\nAbsorb: configure traits to absorb for this Boss Preset like Apocalypse Auto. After Apply succeeds, the game stays on the current Sky scheme and transfers those traits; if not configured, Apocalypse Auto's own plan for the current scheme is used.\nAmmo / Element: pick the arrow, bullet or element-switch item for this preset. None switches to the job's default/base item (no element for element jobs). Apply switches it first, before Cards and Special Skills; if the item is missing or the game rejects it, the current item is kept.\nRune: pick a saved Rune Engine preset to switch to after Ammo/Element, Cards, Special Skills and Absorb. If that preset is missing, your current runes are kept.\nAuto switch: after your first hit lands on this boss, applies this preset once automatically (Ammo/Element, Cards, Special Skills, Absorb and Rune). Targets without a match keep your current setup.",
  }
  local CARD_SLOTS = {5, 6, 4, 7, 8, 9, 10, 1, 2, 3, 12}
  local SLOT_ITEM_TYPE = {[1] = 51, [2] = 52, [3] = 53, [4] = 54, [6] = 69, [7] = 55, [8] = 56, [9] = 60, [10] = 60, [12] = 58}
  local AUTO_DEFAULT = {[4] = true, [5] = true, [6] = true, [7] = true}
  local STUNT_SLOTS = {5, 4, 7, 9, 10}
  local ELITE_FAMILY = 3300091
  local PLAYER_FAMILY = 3300111
  local SIZE_FAMILY = {[1] = 3300131, [2] = 3300141, [3] = 3300121}
  local ELEMENT_FAMILY = {[2] = 3300011, [3] = 3300031, [4] = 3300001, [5] = 3300021, [6] = 3300041, [7] = 3300051, [8] = 3300061, [9] = 3300071, [10] = 3300081}
  local BOSS_TYPES = {[3] = true, [4] = true, [5] = true}
  local BUFF_RULES = {
    [2300071] = function(ctx)
      return not ctx.player
    end,
    [2290311] = function(ctx)
      return true == BOSS_TYPES[ctx.monsterType]
    end,
  }
  local ELEMENT_FIELD = {"ElementsNeutral", "ElementsWater", "ElementsEarth", "ElementsFire", "ElementsWind", "ElementsPoison", "ElementsHoly", "ElementsShadow", "ElementsGhost", "ElementsUndead"}
  local CONTENT_ORDER = {"cz", "pz", "tc", "te", "rr", "fm", "bh", "hf", "lv", "et", "mvp", "pvp"}
  local CONTENT_ACTIVITY = {cz = 4900, pz = 3220, tc = 256, te = 258, rr = 259, bh = 255, hf = 2900, lv = 263, et = 94, mvp = 130, pvp = 400}
  local FINAL_MIRAGE_JUMP = 4700
  local ABSORB_SLOTS = {"5", "6", "6a", "4", "7", "8", "9", "10"}
  local ABSORB_QUALITIES = {2, 3, 4, 5, 6}
  local HOTKEY_COUNT = 9

  local function hotkeyKeyOf(id)
    local n = tonumber(id)
    if nil == n or n < 1 or n > HOTKEY_COUNT or n ~= math.floor(n) then
      return nil
    end
    return "hk:" .. tostring(n)
  end

  local function isHotkeyKey(key)
    return "string" == type(key) and nil ~= hotkeyKeyOf(string.match(key, "^hk:(%d+)$"))
  end

  local hotkeyWindowOpen = false

  local M = {}
  BRTNW.BossPresets = M

  local function prefs()
    return UnityEngine.PlayerPrefs
  end

  local store
  local function storeKey()
    return k_StoreKey .. tostring(RoleInfoModel.playerData.playerId)
  end

  function M.Store()
    local key = storeKey()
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
    if "table" ~= type(data.b) then
      data.b = {}
    end
    store = {key = key, data = data}
    return data
  end

  local function defaultCard(key, value)
    local slot = tonumber(string.match(key, "^(%d+):"))
    return value == (AUTO_DEFAULT[slot] and "auto" or "keep")
  end

  local function normalizeRuneName(value)
    if "string" ~= type(value) then
      return nil
    end
    local text = string.gsub(value, "^%s+", "")
    text = string.gsub(text, "%s+$", "")
    if "" == text or #text > 80 then
      return nil
    end
    return text
  end

  local AMMO_NONE = 0

  local function normalizeAmmoItem(value)
    local n = tonumber(value)
    if nil == n or n < AMMO_NONE or n ~= math.floor(n) then
      return nil
    end
    return n
  end

  local function entryOfTrait(item)
    local tied = "=" == string.sub(item, 1, 1)
    return tied and string.sub(item, 2) or item, tied
  end

  local function normalizeAbsorb(value)
    if "table" ~= type(value) then
      return nil
    end
    local plan = {p = {}, q = {}, h = value.h ~= false, s = value.s ~= false, f = value.f ~= false}
    local sourcePlans = "table" == type(value.p) and value.p or {}
    for _, slotKey in ipairs(ABSORB_SLOTS) do
      local list = sourcePlans[slotKey]
      if "table" == type(list) then
        local copy, seen = {}, {}
        for _, item in ipairs(list) do
          if "string" == type(item) and "" ~= item then
            local key, tied = entryOfTrait(item)
            if "" ~= key and not seen[key] then
              seen[key] = true
              copy[#copy + 1] = (#copy > 0 and tied) and ("=" .. key) or key
            end
          end
        end
        if #copy > 0 then
          plan.p[slotKey] = copy
        end
      end
    end
    if "table" == type(value.q) then
      for _, quality in ipairs(ABSORB_QUALITIES) do
        local key = tostring(quality)
        plan.q[key] = value.q[key] == true or value.q[quality] == true
      end
    else
      for _, quality in ipairs(ABSORB_QUALITIES) do
        plan.q[tostring(quality)] = true
      end
    end
    return plan
  end

  local function absorbHasTraits(plan)
    if nil == plan or "table" ~= type(plan.p) then
      return false
    end
    for _, slotKey in ipairs(ABSORB_SLOTS) do
      local list = plan.p[slotKey]
      if "table" == type(list) and #list > 0 then
        return true
      end
    end
    return false
  end

  local function absorbDefaults()
    local plan = normalizeAbsorb({})
    return plan
  end

  local function persisted(data)
    local out = {b = {}}
    for key, preset in pairs(data.b) do
      if "table" ~= type(preset) then
        preset = {}
      end
      local cards, stunts, any = {}, {}, false
      local auto = preset.auto == true
      local hotkey = preset.hk == true or isHotkeyKey(key)
      local rune = normalizeRuneName(preset.r)
      local ammo = normalizeAmmoItem(preset.e)
      local absorb = normalizeAbsorb(preset.a)
      if nil ~= absorb and not absorbHasTraits(absorb) then
        absorb = nil
      end
      for k, v in pairs(preset.c or {}) do
        if "table" == type(v) then
          cards[k], any = {u = v.u}, true
        elseif not defaultCard(k, v) then
          cards[k], any = v, true
        end
      end
      for k, v in pairs(preset.s or {}) do
        if "table" == type(v) then
          stunts[k], any = {t = v.t}, true
        elseif "auto" ~= v then
          stunts[k], any = v, true
        end
      end
      if any or nil ~= absorb or auto or hotkey or nil ~= rune or nil ~= ammo then
        local row = {c = cards, s = stunts}
        if nil ~= absorb then
          row.a = absorb
        end
        if nil ~= rune then
          row.r = rune
        end
        if nil ~= ammo then
          row.e = ammo
        end
        if auto then
          row.auto = true
        end
        if hotkey then
          row.hk = true
        end
        out.b[key] = row
      end
    end
    if "table" == type(data.sel) then
      out.sel = {c = data.sel.c, b = data.sel.b}
    end
    if "string" == type(data.l) then
      out.l = data.l
    end
    return out
  end

  function M.Save()
    if nil == store then
      return
    end
    prefs().SetString(store.key, JsonEncode(persisted(store.data)))
    prefs().Save()
  end

  function M.Preset(key)
    local data = M.Store()
    local preset = data.b[key]
    if "table" ~= type(preset) then
      preset = {}
      data.b[key] = preset
    end
    if "table" ~= type(preset.c) then
      preset.c = {}
    end
    if "table" ~= type(preset.s) then
      preset.s = {}
    end
    if isHotkeyKey(key) then
      preset.hk = true
    end
    return preset
  end

  function M.HotkeyPreset(id)
    local key = hotkeyKeyOf(id)
    if nil == key then
      return nil
    end
    return M.Preset(key)
  end

  function M.HotkeyKey(id)
    return hotkeyKeyOf(id)
  end

  function M.HotkeyLabel(id)
    local n = tonumber(id)
    if nil == n then
      return "Ctrl+?"
    end
    return "Ctrl+" .. tostring(math.floor(n))
  end

  function M.HotkeyConfigured(id)
    local key = hotkeyKeyOf(id)
    if nil == key then
      return false
    end
    local preset = M.Store().b[key]
    if "table" ~= type(preset) then
      return false
    end
    if "table" == type(preset.c) and nil ~= next(preset.c) then
      return true
    end
    if "table" == type(preset.s) and nil ~= next(preset.s) then
      return true
    end
    local plan = normalizeAbsorb(preset.a)
    if absorbHasTraits(plan) then
      return true
    end
    if nil ~= normalizeAmmoItem(preset.e) then
      return true
    end
    return nil ~= normalizeRuneName(preset.r)
  end

  function M.Absorb(key)
    local preset = M.Store().b[key]
    if "table" ~= type(preset) then
      return nil
    end
    local plan = normalizeAbsorb(preset.a)
    if nil == plan or not absorbHasTraits(plan) then
      return nil
    end
    return plan
  end

  function M.AbsorbDraft(key)
    return M.Absorb(key) or absorbDefaults()
  end

  function M.SetAbsorb(key, value)
    local preset = M.Preset(key)
    local plan = normalizeAbsorb(value)
    if nil ~= plan and absorbHasTraits(plan) then
      preset.a = plan
    else
      preset.a = nil
    end
    M.Save()
  end

  function M.Rune(key)
    if nil == key or "" == tostring(key) then
      return nil
    end
    local preset = M.Store().b[tostring(key)]
    if "table" ~= type(preset) then
      return nil
    end
    return normalizeRuneName(preset.r)
  end

  function M.SetRune(key, name)
    if nil == key or "" == tostring(key) then
      return nil
    end
    local preset = M.Preset(tostring(key))
    local value = normalizeRuneName(name)
    preset.r = value
    M.Save()
    return value
  end

  local function configField(row, name, index)
    if "table" ~= type(row) then
      return nil
    end
    local ok, value = pcall(function()
      return row[name]
    end)
    if ok and nil ~= value then
      return value
    end
    return rawget(row, index)
  end

  local function currentJobId()
    local ok, id = pcall(function()
      local role = rawget(_G, "RoleInfoModel")
      local data = role and role.playerData
      local job = data and data.jobData
      return job and (job.jobId or job.JobId or job.id)
        or (data and (data.jobId or data.JobId))
    end)
    if ok then
      return tonumber(id)
    end
    return nil
  end

  local function findAmmoRow(jobId)
    local configs = rawget(_G, "JobSpecialSwitchButtonConfig")
    if "table" ~= type(configs) then
      return nil
    end
    local function find(id)
      for _, row in pairs(configs) do
        if tonumber(configField(row, "JobId", 2)) == id then
          return row
        end
      end
      return nil
    end
    local playerConfig = rawget(_G, "PlayerConfig")
    local job = tonumber(jobId)
    local seen = {}
    while nil ~= job and job > 0 and not seen[job] do
      seen[job] = true
      local row = find(job)
      if nil ~= row then
        return row
      end
      local cfg = "table" == type(playerConfig) and playerConfig[job] or nil
      local parent = cfg and tonumber(configField(cfg, "Parent", 65)) or nil
      if nil == parent or parent <= 0 then
        break
      end
      job = parent
    end
    return find(101)
  end

  local function ammoDefaultId(row)
    local value = configField(row, "DefaultItemId", 5)
    local n = tonumber(value)
    if nil == n or n <= 0 or n ~= math.floor(n) then
      return nil
    end
    return n
  end

  local function ammoInfo(itemId)
    if nil == itemId then
      return nil, nil
    end
    local configs = rawget(_G, "ItemConfig")
    local config = "table" == type(configs) and configs[itemId] or nil
    local icon = config and config.Icon or nil
    local name = config and (config.Name or config.ItemName) or nil
    if nil == name or "" == tostring(name) then
      name = tostring(itemId)
    end
    return icon, name
  end

  function M.AmmoOptions()
    local items, seen = {}, {}
    local row = findAmmoRow(currentJobId())
    local list = row and configField(row, "itemId", 4) or nil
    if "table" == type(list) then
      for _, value in ipairs(list) do
        local itemId = normalizeAmmoItem(value)
        if nil ~= itemId and itemId ~= AMMO_NONE and not seen[itemId] then
          seen[itemId] = true
          local icon, name = ammoInfo(itemId)
          items[#items + 1] = {itemId = itemId, icon = icon, name = name}
        end
      end
    end
    return items
  end

  function M.Ammo(key)
    if nil == key or "" == tostring(key) then
      return nil
    end
    local preset = M.Store().b[tostring(key)]
    if "table" ~= type(preset) then
      return nil
    end
    return normalizeAmmoItem(preset.e)
  end

  function M.SetAmmo(key, itemId)
    if nil == key or "" == tostring(key) then
      return nil
    end
    local preset = M.Preset(tostring(key))
    local value = normalizeAmmoItem(itemId)
    preset.e = value
    M.Save()
    return value
  end

  local templateStore
  local function templateStoreKey()
    return k_TemplateStoreKey .. tostring(RoleInfoModel.playerData.playerId)
  end

  local function normalizeTemplateName(name)
    local text = tostring(name or "")
    text = string.gsub(text, "^%s+", "")
    text = string.gsub(text, "%s+$", "")
    if #text > k_MaxTemplateNameLen then
      text = string.sub(text, 1, k_MaxTemplateNameLen)
    end
    return text
  end

  local function loadTemplateData()
    local key = templateStoreKey()
    if nil ~= templateStore and templateStore.key == key then
      return templateStore.data
    end
    local data
    if prefs().HasKey(key) then
      local ok, value = pcall(JsonDecode, prefs().GetString(key))
      if ok and "table" == type(value) then
        data = value
      end
    end
    data = data or {}
    local list = {}
    for _, item in ipairs(type(data.t) == "table" and data.t or {}) do
      local name = normalizeTemplateName(type(item) == "table" and item.n or "")
      local plan = type(item) == "table" and normalizeAbsorb(item.p) or nil
      if "" ~= name and nil ~= plan and #list < k_MaxAbsorbTemplates then
        list[#list + 1] = {n = name, p = plan}
      end
    end
    data = {t = list}
    templateStore = {key = key, data = data}
    return data
  end

  local function saveTemplateData(data)
    local key = templateStoreKey()
    templateStore = {key = key, data = data}
    prefs().SetString(key, JsonEncode({t = data.t}))
    prefs().Save()
  end

  function M.AbsorbTemplates()
    local data = loadTemplateData()
    local out = {}
    for index, item in ipairs(data.t) do
      out[index] = {name = item.n, plan = normalizeAbsorb(item.p)}
    end
    return out
  end

  function M.AbsorbTemplateAt(index)
    local list = M.AbsorbTemplates()
    local item = list[tonumber(index) or -1]
    if nil == item then
      return nil
    end
    return item
  end

  function M.SaveAbsorbTemplate(name, plan)
    local cleanName = normalizeTemplateName(name)
    if "" == cleanName then
      return nil, "name required"
    end
    local cleanPlan = normalizeAbsorb(plan)
    if nil == cleanPlan then
      return nil, "invalid plan"
    end
    local data = loadTemplateData()
    local at
    for index, item in ipairs(data.t) do
      if item.n == cleanName then
        at = index
        break
      end
    end
    if nil == at then
      if #data.t >= k_MaxAbsorbTemplates then
        return nil, "max templates"
      end
      at = #data.t + 1
      data.t[at] = {n = cleanName}
    end
    data.t[at].n = cleanName
    data.t[at].p = cleanPlan
    saveTemplateData(data)
    return M.AbsorbTemplateAt(at)
  end

  function M.DeleteAbsorbTemplate(index)
    local at = tonumber(index)
    if nil == at then
      return false
    end
    local data = loadTemplateData()
    if nil == data.t[at] then
      return false
    end
    table.remove(data.t, at)
    saveTemplateData(data)
    return true
  end

  function M.CopyAbsorbTemplate(index, newName)
    local at = tonumber(index)
    local data = loadTemplateData()
    local source = at and data.t[at] or nil
    if nil == source then
      return nil, "not found"
    end
    local cleanName = normalizeTemplateName(newName)
    if "" == cleanName then
      return nil, "name required"
    end
    for _, item in ipairs(data.t) do
      if item.n == cleanName then
        return nil, "name exists"
      end
    end
    if #data.t >= k_MaxAbsorbTemplates then
      return nil, "max templates"
    end
    local plan = normalizeAbsorb(source.p)
    data.t[#data.t + 1] = {n = cleanName, p = plan}
    saveTemplateData(data)
    return M.AbsorbTemplateAt(#data.t)
  end

  function M.IsAuto(key)
    if nil == key or "" == tostring(key) then
      return false
    end
    local preset = M.Store().b[tostring(key)]
    return "table" == type(preset) and preset.auto == true
  end

  function M.SetAuto(key, on)
    if nil == key or "" == tostring(key) then
      return false
    end
    local preset = M.Preset(tostring(key))
    if on then
      preset.auto = true
    else
      preset.auto = nil
    end
    M.Save()
    return preset.auto == true
  end

  function M.HasAuto()
    for _, preset in pairs(M.Store().b) do
      if "table" == type(preset) and preset.auto == true then
        return true
      end
    end
    return false
  end

  local catalog
  local function addBoss(content, index, key, label, monsterId, extra)
    local boss = index[key]
    if nil == boss then
      boss = {key = key, label = label, monsterId = monsterId}
      if nil ~= extra then
        for k, v in pairs(extra) do
          boss[k] = v
        end
      end
      index[key] = boss
      content.bosses[#content.bosses + 1] = boss
    end
    return boss
  end

  function M.Catalog()
    if nil ~= catalog then
      local season = DisasterDungeonModel.disasterDungeonIdList
      if catalog.season ~= season then
        catalog.season = season
        local list = {}
        for _, dungeonId in ipairs(season or {}) do
          if nil ~= catalog.calamity[dungeonId] then
            list[#list + 1] = catalog.calamity[dungeonId]
          end
        end
        catalog.byId.cz.bosses = list
      end
      return catalog
    end
    local contents, byId = {}, {}
    for _, id in ipairs(CONTENT_ORDER) do
      local content = {id = id, bosses = {}}
      contents[#contents + 1] = content
      byId[id] = content
    end
    local index = {}
    local calamity = {}
    for _, row in pairs(DisasterDungeonsConfig) do
      local monsterId = row.MonsterId and row.MonsterId[1]
      if nil ~= row.DungeonId and nil ~= monsterId and nil ~= MonsterConfig[monsterId] and nil == calamity[row.DungeonId] then
        local key = "cz:" .. row.DungeonId
        local boss = {key = key, label = MonsterConfig[monsterId].Name, monsterId = monsterId}
        index[key] = boss
        calamity[row.DungeonId] = boss
      end
    end
    local raidRows = {}
    for _, row in pairs(BossRaidTextTable) do
      raidRows[#raidRows + 1] = row
    end
    table.sort(raidRows, function(a, b)
      return a.Id < b.Id
    end)
    for _, row in ipairs(raidRows) do
      local monsterId = row.BossId and row.BossId[1]
      if row.Id < 4 and nil ~= monsterId and nil ~= MonsterConfig[monsterId] then
        addBoss(byId.pz, index, "pz:" .. row.Id, MonsterConfig[monsterId].Name, monsterId)
      end
    end
    local heimRows = {}
    for _, row in pairs(HeimDungeonsConfig) do
      heimRows[#heimRows + 1] = row
    end
    table.sort(heimRows, function(a, b)
      return a.Id < b.Id
    end)
    for _, row in ipairs(heimRows) do
      local contentId = (1 == row.DungeonsType or 2 == row.DungeonsType) and "tc" or (3 == row.DungeonsType and "te" or nil)
      local monsterId = row.FirstMonsterID
      local heim = CONST.HeimDungeons or {}
      local random = row.Id == heim.k_NormalRandomID or row.Id == heim.k_DifficultRandomID
      if nil ~= contentId and not random and 1 == row.Display and nil ~= monsterId and 0 ~= monsterId and nil ~= MonsterConfig[monsterId] then
        local easy = row.EasyIDForHard
        local baseId = (nil ~= easy and 0 ~= easy and nil ~= HeimDungeonsConfig[easy]) and easy or row.Id
        addBoss(byId[contentId], index, "heim:" .. baseId, MonsterConfig[monsterId].Name, monsterId)
      end
    end
    for _, row in pairs(ShadowEquipDungeonsConfig) do
      local monsterId = row.FirstMonsterID
      if nil ~= monsterId and nil ~= MonsterConfig[monsterId] then
        addBoss(byId.fm, index, "fm:" .. row.Id, MonsterConfig[monsterId].Name, monsterId, {rotate = true})
      end
    end
    for _, row in ipairs(BountyChallengeConfig) do
      local monsterId = row.MonsterID
      if nil ~= monsterId and nil ~= MonsterConfig[monsterId] then
        addBoss(byId.bh, index, "bh:" .. tostring(row.MonsterType), MonsterConfig[monsterId].Name, monsterId)
      end
    end
    local function sameProfile(a, b)
      return a.ElementsType == b.ElementsType and a.RaceType == b.RaceType and a.BodyType == b.BodyType and a.MonsterType == b.MonsterType
    end
    local valeKeys, valeIds, valeSeen = {}, {}, {}
    for key in pairs(PvpMapBossRefreshConfig) do
      valeKeys[#valeKeys + 1] = key
    end
    table.sort(valeKeys)
    for _, key in ipairs(valeKeys) do
      for _, monsterId in ipairs(PvpMapBossRefreshConfig[key].MonsterIdList or {}) do
        if not valeSeen[monsterId] and nil ~= MonsterConfig[monsterId] then
          valeSeen[monsterId] = true
          valeIds[#valeIds + 1] = monsterId
        end
      end
    end
    local valeShownId = PvpMapMonsterSettingsConfig.PvpDefaultMvpMonster
    local valeShown = nil ~= valeShownId and MonsterConfig[valeShownId] or nil
    local valeShared = nil ~= valeShown
    for _, monsterId in ipairs(valeIds) do
      if valeShared and not sameProfile(valeShown, MonsterConfig[monsterId]) then
        valeShared = false
      end
    end
    if valeShared then
      addBoss(byId.lv, index, "lv:" .. valeShownId, valeShown.Name, valeShownId)
    else
      for _, monsterId in ipairs(valeIds) do
        addBoss(byId.lv, index, "lv:" .. monsterId, MonsterConfig[monsterId].Name, monsterId)
      end
    end
    local towerFloors = {}
    for floorId, floor in pairs(InfinityTowerTableConfig) do
      if floor.StageType == CONST.Dungeon.k_DifficultyType.boss then
        towerFloors[#towerFloors + 1] = floorId
      end
    end
    table.sort(towerFloors, function(a, b)
      return a > b
    end)
    local towerSame = {}
    for _, floorId in ipairs(towerFloors) do
      local rowIds = {}
      for _, rowId in pairs(InfinityTowerMonsterOfflineFloorIdConfig[floorId] or {}) do
        rowIds[#rowIds + 1] = rowId
      end
      table.sort(rowIds)
      for _, rowId in ipairs(rowIds) do
        local row = InfinityTowerMonsterTableConfig[rowId]
        local monsterId = row and row.MonsterConfigId
        local config = nil ~= monsterId and MonsterConfig[monsterId] or nil
        if nil ~= config and config.MonsterType == XHMonsterType.k_Mini then
          local same = table.concat({tostring(config.ElementsType), tostring(config.RaceType), tostring(config.BodyType)}, "|")
          if not towerSame[same] then
            towerSame[same] = true
            addBoss(byId.et, index, "et:" .. floorId .. ":" .. monsterId, config.Name, monsterId)
          end
        end
      end
    end
    local mvpRows = {}
    for _, row in pairs(MvpConfigTable) do
      if 1 ~= row.PressMonster and nil ~= MonsterConfig[row.MonsterId] then
        mvpRows[#mvpRows + 1] = row
      end
    end
    table.sort(mvpRows, function(a, b)
      if a.Sort ~= b.Sort then
        return a.Sort > b.Sort
      end
      return a.MonsterId > b.MonsterId
    end)
    for _, row in ipairs(mvpRows) do
      addBoss(byId.mvp, index, "mvp:" .. row.MonsterId, MonsterConfig[row.MonsterId].Name, row.MonsterId)
    end
    addBoss(byId.pvp, index, "pvp:gl", TEXT.players, nil, {player = true})
    local forest = CONST.Forest and CONST.Forest.ForestBattleType
    if nil ~= forest then
      local stageRows = {}
      for _, row in pairs(ForestStageDungeonsTableConfig) do
        if row.Type == forest.Monster and row.TakeTurns > 0 then
          stageRows[#stageRows + 1] = row
        end
      end
      table.sort(stageRows, function(a, b)
        if a.TakeTurns ~= b.TakeTurns then
          return a.TakeTurns < b.TakeTurns
        end
        return a.Stage < b.Stage
      end)
      for _, row in ipairs(stageRows) do
        local config = MonsterConfig[row.MonsterId]
        if nil ~= config then
          local element = ElementDisplayConfig[config.ElementsType]
          local label = StringUtil.Format(TEXT.forestBoss, element and element.Name or config.Name, row.Stage)
          addBoss(byId.hf, index, "hf:" .. row.TakeTurns .. ":" .. row.Stage, label, row.MonsterId)
        end
      end
    end
    local riftNames = {}
    for i = 1, #OtherworldInvasionMonsterConfig do
      local row = OtherworldInvasionMonsterConfig[i]
      local monsterId = row.MonsterRefreshID and row.MonsterRefreshID[1]
      if nil ~= monsterId and nil ~= MonsterConfig[monsterId] then
        local key = riftNames[row.MonsterName]
        if nil == key then
          key = "rr:" .. row.Id
          riftNames[row.MonsterName] = key
        end
        addBoss(byId.rr, index, key, row.MonsterName, monsterId)
      end
    end
    for id, activityId in pairs(CONTENT_ACTIVITY) do
      local activity = ActivityConfig[activityId]
      byId[id].icon = activity and activity.Icon or nil
      byId[id].label = activity and activity.ActivityName or nil
    end
    byId.fm.label = TEXT.finalMirage
    byId.pvp.label = TEXT.pvp
    for _, boss in ipairs(byId.pvp.bosses) do
      boss.icon = byId.pvp.icon
    end
    for _, row in pairs(DungeonCompilationConfig) do
      if row.DungeonJumpId == FINAL_MIRAGE_JUMP then
        byId.fm.icon = row.DungeonPicBg
      end
    end
    catalog = {contents = contents, byId = byId, byKey = index, calamity = calamity}
    return M.Catalog()
  end

  function M.AutoMatches(monsterId)
    local out, seen = {}, {}
    if nil == monsterId then
      return out
    end
    local wanted = tonumber(monsterId) or monsterId
    local ok, cat = pcall(M.Catalog)
    if not ok or "table" ~= type(cat) then
      return out
    end
    for _, content in ipairs(cat.contents or {}) do
      for _, boss in ipairs(content.bosses or {}) do
        local id = tonumber(boss.monsterId) or boss.monsterId
        if nil ~= id and id == wanted and not seen[boss.key] and M.IsAuto(boss.key) then
          seen[boss.key] = true
          out[#out + 1] = {key = boss.key, label = boss.label, content = content.id}
        end
      end
    end
    return out
  end

  function M.Selected()
    local cat = M.Catalog()
    local sel = M.Store().sel
    if "table" ~= type(sel) then
      sel = {}
    end
    local contentIndex = 1
    for i, content in ipairs(cat.contents) do
      if content.id == sel.c then
        contentIndex = i
      end
    end
    local content = cat.contents[contentIndex]
    local bossIndex = 1
    for i, boss in ipairs(content.bosses) do
      if boss.key == sel.b then
        bossIndex = i
      end
    end
    return content, content.bosses[bossIndex], contentIndex, bossIndex
  end

  function M.Select(contentIndex, bossIndex)
    local cat = M.Catalog()
    local content = cat.contents[contentIndex] or cat.contents[1]
    local boss = content.bosses[bossIndex or 1]
    M.Store().sel = {c = content.id, b = boss and boss.key or nil}
    M.Save()
  end

  local MonsterTag
  local function rotatedElement(element)
    if nil == MonsterTag then
      MonsterTag = require("MainGame/UI/Module/TargetInfo/View/MonsterTagComponent")
    end
    return MonsterTag.GetRotatedElementType(MonsterTag, element)
  end

  function M.BossIcon(boss)
    if nil == boss then
      return nil
    end
    if nil ~= boss.icon then
      return boss.icon
    end
    local config = MonsterConfig[boss.monsterId]
    return config and config.Portrait or nil
  end

  function M.Context(boss)
    if nil == boss then
      return nil
    end
    if boss.player then
      return {key = boss.key, player = true, element = XHElementsType.k_Neutral,
        race = XHRaceType.k_Human, body = XHBodyType.k_Normal, monsterType = XHMonsterType.k_Player}
    end
    local config = MonsterConfig[boss.monsterId]
    if nil == config then
      return nil
    end
    local element = config.ElementsType
    if boss.rotate then
      element = rotatedElement(element)
    end
    return {key = boss.key, monsterId = boss.monsterId,
      element = element, race = config.RaceType, body = config.BodyType, monsterType = config.MonsterType}
  end

  local DamageConsts
  local function relevantAttrs(ctx)
    if nil == DamageConsts then
      DamageConsts = require("MainGame/BattleLibs/Consts/XHDamageConsts")
    end
    local set = {}
    local function add(map, key)
      local id = map and map[key]
      if nil ~= id then
        set[id] = true
      end
    end
    add(DamageConsts.ElementsDamTargetMap, ctx.element)
    add(DamageConsts.ElementsDamDefMap, ctx.element)
    add(DamageConsts.RaceDamMap, ctx.race)
    add(DamageConsts.RaceDamDefMap, ctx.race)
    add(DamageConsts.BodyDamMap, ctx.body)
    add(DamageConsts.BodyDamDefMap, ctx.body)
    return set
  end

  local function restraint(attacker, defender)
    local row = ElementRestraintConfig[attacker]
    local field = ELEMENT_FIELD[defender]
    if nil == row or nil == field then
      return 1
    end
    return row[field] or 1
  end

  local function cardElement(card)
    local list = card.mainWordEntryList
    if nil == list then
      return nil
    end
    for i = 1, #list do
      local entry = list[i]
      if entry:GetSourceTypeWithoutFusion() == CONST.CardGrowth.CardWordSource.Fixed then
        local config = CardConfig[entry.sourceId]
        local attr = config and config.CardElementsAttribute
        if nil ~= attr and nil ~= attr[1] then
          return attr[1][2]
        end
      end
    end
    return nil
  end

  function M.CardScore(card, ctx, relevant, withElement)
    local score = 0
    local list = card.mainWordEntryList or {}
    for i = 1, #list do
      local entry = list[i]
      local ratio = entry.decayRatio or 1
      for _, attr in ipairs(entry.attrList or {}) do
        if attr.Type == CONST.BagTips.ValueType.attr and relevant[attr.ID] then
          score = score + (attr.Value or 0) * ratio
        elseif attr.Type == CONST.BagTips.ValueType.buff then
          local buff = BuffConfigTable[attr.ID]
          local rule = buff and BUFF_RULES[buff.KindID]
          local args = buff and buff.DescArgs
          if nil ~= rule and rule(ctx) and nil ~= args and nil ~= tonumber(args[1]) then
            score = score + tonumber(args[1]) * 100
          end
        end
      end
    end
    local element = withElement and cardElement(card) or nil
    if nil ~= element then
      score = score + (restraint(ctx.element, 1) - restraint(ctx.element, element)) * 10000
    end
    return score, element
  end

  local function holeTypes(item, hole)
    local config = EquipConfig[item.item_id]
    local types = {}
    if nil == config then
      return types
    end
    for _, t in ipairs(config.HoleType or {}) do
      types[t] = true
    end
    if nil ~= config.HoleCardType then
      for _, v in ipairs(config.HoleCardType) do
        if v[1] == hole then
          for i = 2, #v do
            types[v[i]] = true
          end
        end
      end
    end
    return types
  end

  local function holeUsable(holes, index)
    if true == holes:IsHoleLock(index) then
      return false
    end
    if nil ~= holes:GetEnchantData(index) then
      return false
    end
    local kind = holes:GetEquipHoleType(index)
    return kind == CONST.BagMain.EquipHoleType.card or kind == CONST.BagMain.EquipHoleType.universal
  end

  local function cardFits(item, hole, types, cardId)
    local config = CardConfig[cardId]
    if nil == config or not types[config.CardType] then
      return false
    end
    local current = item.HoleTypeMap and item.HoleTypeMap[hole]
    if nil ~= current and 0 ~= current and current ~= config.CardType then
      return false
    end
    return true
  end

  local function isMvp(cardId)
    local config = CardConfig[cardId]
    return nil ~= config and 1 == config.CardQualityType
  end

  local function wornSlots()
    return BagMainModel:GetSlotInfoWithOutVirtual(CONST.BagMain.GetSlotType.Equip) or {}
  end

  local function collectPool()
    local pool = {}
    for _, item in pairs(BagMainModel:GetBagItems() or {}) do
      local config = ItemConfig[item.item_id]
      if nil ~= config then
        if BagMainModel:IsCardItem(config.ItemType) then
          local card = item:GetItemCardData()
          if nil ~= card and nil ~= card.uuid and nil ~= card.item_id and true == item.itemBind then
            pool[#pool + 1] = {card = card, uuid = card.uuid, id = card.item_id}
          end
        end
      end
    end
    return pool
  end

  function M.SlotName(slot)
    if 5 == slot then
      return TEXT.weapon
    end
    local config = ItemTypeConfig[SLOT_ITEM_TYPE[slot]]
    local name = config and config.ItemTypeName or tostring(slot)
    if 9 == slot or 10 == slot then
      return name .. " " .. tostring(slot - 8)
    end
    return name
  end

  local function holeKey(slot, hole)
    return tostring(slot) .. ":" .. tostring(hole)
  end

  local function knownMode(value)
    return "auto" == value or "keep" == value or "table" == type(value)
  end

  function M.CardMode(preset, slot, hole)
    local value = preset.c[holeKey(slot, hole)]
    if nil == value then
      if preset.hk then
        return "keep"
      end
      return AUTO_DEFAULT[slot] and "auto" or "keep"
    end
    return knownMode(value) and value or "keep"
  end

  local function stuntMode(preset, key)
    local value = preset.s[key]
    if nil == value then
      return preset.hk and "keep" or "auto"
    end
    return knownMode(value) and value or "keep"
  end

  function M.SlotLive(preset, kind, key)
    local mode
    if "c" == kind then
      local slot, hole = string.match(key, "^(%d+):(%d+)$")
      mode = M.CardMode(preset, tonumber(slot), tonumber(hole))
    else
      mode = stuntMode(preset, key)
    end
    return "auto" == mode
  end

  function M.SetSlotLive(ctx, kind, key, live, pick)
    local preset = M.Preset(ctx.key)
    local slot = tonumber(string.match(key, "^(%d+)"))
    local autoDefault = "s" == kind or AUTO_DEFAULT[slot]
    if live then
      preset[kind][key] = not autoDefault and "auto" or nil
    else
      preset[kind][key] = pick
    end
    M.Save()
  end

  function M.PlanCards(ctx, preset)
    local relevant = relevantAttrs(ctx)
    local pool = collectPool()
    local used = {}
    local mvpUsed = {}
    local rows = {}
    local moves = {}
    local slots = wornSlots()
    for slot, item in pairs(slots) do
      local holes = item:GetHolesData()
      if nil ~= holes then
        for h = 1, holes:GetHolesMaxNum() do
          local card = holes:GetHoleCardData(h)
          if nil ~= card and isMvp(card.item_id) then
            mvpUsed[card.item_id] = (mvpUsed[card.item_id] or 0) + 1
          end
        end
      end
    end
    local function available(entry)
      return not used[tostring(entry.uuid)]
    end
    local function take(entry)
      used[tostring(entry.uuid)] = true
    end
    local states = {}
    for _, slot in ipairs(CARD_SLOTS) do
      local item = slots[slot]
      local holes = item and item:GetHolesData()
      if nil ~= holes then
        local slotHoles = {}
        for h = 1, holes:GetHolesMaxNum() do
          if holeUsable(holes, h) then
            local current = holes:GetHoleCardData(h)
            local types = holeTypes(item, h)
            local mode = M.CardMode(preset, slot, h)
            local row = {slot = slot, hole = h, item = item, types = types, current = current, mode = mode}
            row.key = holeKey(slot, h)
            rows[#rows + 1] = row
            slotHoles[#slotHoles + 1] = row
          end
        end
        local state = {slot = slot, item = item, rows = slotHoles, withElement = 4 == slot, elementTaken = false}
        states[#states + 1] = state
        for _, row in ipairs(slotHoles) do
          row.state = state
          row.options = {}
          for _, entry in ipairs(pool) do
            if cardFits(item, row.hole, row.types, entry.id) then
              local score = M.CardScore(entry.card, ctx, relevant, state.withElement)
              row.options[#row.options + 1] = {entry = entry, score = score}
            end
          end
          table.sort(row.options, function(a, b)
            if a.score ~= b.score then
              return a.score > b.score
            end
            return tostring(a.entry.uuid) < tostring(b.entry.uuid)
          end)
          if nil ~= row.current then
            row.currentScore, row.currentElement = M.CardScore(row.current, ctx, relevant, state.withElement)
          end
        end
      end
    end
    for _, row in ipairs(rows) do
      row.elsewhere = {}
      for _, other in ipairs(rows) do
        if other ~= row and nil ~= other.current and cardFits(row.item, row.hole, row.types, other.current.item_id) then
          row.elsewhere[#row.elsewhere + 1] = {card = other.current, from = other,
            score = M.CardScore(other.current, ctx, relevant, row.state.withElement)}
        end
      end
    end
    local held = {}
    for _, row in ipairs(rows) do
      local mode = row.mode
      if "table" == type(mode) and nil ~= row.current and tostring(row.current.uuid) == mode.u then
        row.choice = {keep = true}
        held[mode.u] = true
      end
      if ((nil ~= row.choice and row.choice.keep) or "keep" == mode) and nil ~= row.current and nil ~= row.currentElement then
        row.state.elementTaken = true
      end
    end
    local function findEntry(pin)
      for _, entry in ipairs(pool) do
        if tostring(entry.uuid) == pin.u and available(entry) then
          return entry
        end
      end
      return nil
    end
    local function findInserted(row, pin)
      if held[pin.u] then
        return nil
      end
      for _, other in ipairs(rows) do
        if other ~= row and not other.leaving and nil ~= other.current and tostring(other.current.uuid) == pin.u then
          return other
        end
      end
      return nil
    end
    for _, state in ipairs(states) do
      for _, row in ipairs(state.rows) do
        local mode = row.mode
        if nil == row.choice and "table" == type(mode) then
          local entry = findEntry(mode)
          local source = nil == entry and findInserted(row, mode) or nil
          if nil ~= entry and cardFits(row.item, row.hole, row.types, entry.id) and not (isMvp(entry.id) and (mvpUsed[entry.id] or 0) > 0) then
            take(entry)
            if isMvp(entry.id) then
              mvpUsed[entry.id] = (mvpUsed[entry.id] or 0) + 1
            end
            local score, element = M.CardScore(entry.card, ctx, relevant, state.withElement and not state.elementTaken)
            if nil ~= element then
              state.elementTaken = true
            end
            row.choice = {entry = entry, score = score}
          elseif nil ~= source and cardFits(row.item, row.hole, row.types, source.current.item_id) then
            local card = source.current
            held[mode.u] = true
            source.leaving = true
            local score, element = M.CardScore(card, ctx, relevant, state.withElement and not state.elementTaken)
            if nil ~= element then
              state.elementTaken = true
            end
            row.choice = {entry = {card = card, uuid = card.uuid, id = card.item_id, from = source}, score = score}
          else
            row.choice = {keep = true}
          end
        elseif nil == row.choice and "keep" == mode then
          row.choice = {keep = true}
        end
      end
    end
    local groups, groupOf = {}, {}
    for _, state in ipairs(states) do
      for _, row in ipairs(state.rows) do
        if nil == row.choice then
          local key
          if state.withElement then
            key = "slot" .. state.slot
          else
            local list = {}
            for t in pairs(row.types) do
              list[#list + 1] = t
            end
            table.sort(list)
            key = table.concat(list, ",")
          end
          local group = groupOf[key]
          if nil == group then
            group = {rows = {}, state = state.withElement and state or nil}
            groupOf[key] = group
            groups[#groups + 1] = group
          end
          group.rows[#group.rows + 1] = row
        end
      end
    end
    for _, group in ipairs(groups) do
      local autoRows = group.rows
      local elementState = group.state
      local withElement = nil ~= elementState
      local candidates = {}
      for _, row in ipairs(autoRows) do
        if nil ~= row.current and not row.leaving then
          candidates[#candidates + 1] = {current = row, card = row.current, id = row.current.item_id}
        end
      end
      for _, entry in ipairs(pool) do
        candidates[#candidates + 1] = {entry = entry, card = entry.card, id = entry.id}
      end
      local chosen = {}
      local groupMvp = {}
      for _ = 1, #autoRows do
        local best, bestScore, bestElement
        local elementTaken = withElement and elementState.elementTaken
        for _, cand in ipairs(candidates) do
          if not cand.picked and (nil == cand.entry or available(cand.entry)) then
            local fits = false
            for _, row in ipairs(autoRows) do
              if cardFits(row.item, row.hole, row.types, cand.id) then
                fits = true
                break
              end
            end
            local mvpBlocked = false
            if isMvp(cand.id) then
              local count = (mvpUsed[cand.id] or 0) + (groupMvp[cand.id] or 0)
              if nil ~= cand.current then
                count = count - 1
              end
              mvpBlocked = count > 0
            end
            local secondElement = withElement and elementTaken and nil ~= cardElement(cand.card)
            if fits and not mvpBlocked and not secondElement then
              local score, element = M.CardScore(cand.card, ctx, relevant, withElement and not elementTaken)
              local better = nil == best or score > bestScore or (score == bestScore and nil ~= cand.current and nil == best.current)
              if score > 0 and better then
                best, bestScore, bestElement = cand, score, element
              end
            end
          end
        end
        if nil == best then
          break
        end
        best.picked = true
        best.score = bestScore
        if nil ~= bestElement then
          elementState.elementTaken = true
        end
        if isMvp(best.id) then
          groupMvp[best.id] = (groupMvp[best.id] or 0) + 1
        end
        if nil ~= best.entry then
          take(best.entry)
        end
        chosen[#chosen + 1] = best
      end
      for _, cand in ipairs(chosen) do
        if nil ~= cand.current then
          cand.current.choice = {keep = true}
        end
      end
      local free = {}
      for _, row in ipairs(autoRows) do
        if nil == row.choice then
          free[#free + 1] = row
        end
      end
      for _, cand in ipairs(chosen) do
        if nil == cand.current then
          local target
          for i, row in ipairs(free) do
            if cardFits(row.item, row.hole, row.types, cand.id) and (nil == row.current or row.leaving or (row.currentScore or 0) < cand.score) then
              target = i
              break
            end
          end
          if nil ~= target then
            local row = table.remove(free, target)
            row.choice = {entry = cand.entry, score = cand.score}
          else
            used[tostring(cand.entry.uuid)] = nil
          end
        end
      end
      for _, row in ipairs(free) do
        row.choice = {keep = true}
      end
    end
    for _, state in ipairs(states) do
      for _, row in ipairs(state.rows) do
        local choice = row.choice
        if nil ~= choice and nil ~= choice.entry then
          moves[#moves + 1] = {slot = state.slot, hole = row.hole, item = state.item, entry = choice.entry, current = row.current, score = choice.score, row = row}
        end
      end
    end
    return {rows = rows, moves = moves}
  end

  local function stuntValue(stuntId, families)
    local config = StuntAttributeLibraryConfig[stuntId]
    if nil == config or 1 == config.BanTransfer then
      return 0, nil
    end
    if not families[config.StuntGroup] then
      return 0, config.StuntGroup
    end
    local buff = BuffConfigTable[config.StuntBUFF2]
    local args = buff and buff.DescArgs
    local value = args and tonumber(args[1]) or 0
    return value, config.StuntGroup
  end

  local function itemStunts(item, families)
    local total, ids = 0, {}
    for _, stunt in ipairs(item.skillList or {}) do
      local config = StuntAttributeLibraryConfig[stunt.stunt_id]
      if nil ~= config and 1 ~= config.BanTransfer then
        total = total + stuntValue(stunt.stunt_id, families)
        ids[#ids + 1] = stunt.stunt_id
      end
    end
    return total, ids
  end

  local function stuntGroups(ids)
    local groups = {}
    for _, id in ipairs(ids) do
      local config = StuntAttributeLibraryConfig[id]
      if nil ~= config then
        groups[config.StuntGroup] = true
      end
    end
    return groups
  end

  function M.Families(ctx)
    local families = {}
    if BOSS_TYPES[ctx.monsterType] then
      families[ELITE_FAMILY] = true
    end
    if ctx.player then
      families[PLAYER_FAMILY] = true
    end
    if nil ~= SIZE_FAMILY[ctx.body] then
      families[SIZE_FAMILY[ctx.body]] = true
    end
    if nil ~= ELEMENT_FAMILY[ctx.element] then
      families[ELEMENT_FAMILY[ctx.element]] = true
    end
    return families
  end

  function M.PlanStunts(ctx, preset)
    local families = M.Families(ctx)
    local slots = wornSlots()
    local rows = {}
    local bag = BagMainModel:GetBagItems() or {}
    local function eliteOf(list)
      return (families[ELITE_FAMILY] and stuntGroups(list)[ELITE_FAMILY]) and 1 or 0
    end
    local function sizeOf(list)
      local family = SIZE_FAMILY[ctx.body]
      return (nil ~= family and stuntGroups(list)[family]) and 1 or 0
    end
    for _, slot in ipairs(STUNT_SLOTS) do
      local worn = slots[slot]
      if nil ~= worn and true == worn.itemBind and true == BagRefineModel:IsStuntSlotOpen(slot) then
        local wornConfig = ItemConfig[worn.item_id]
        local value, ids = itemStunts(worn, families)
        local function makeOption(donor, v, list)
          local opt = {
            donor = donor,
            value = v,
            ids = list,
            elite = eliteOf(list),
            size = sizeOf(list),
            groups = stuntGroups(list),
          }
          if nil == donor then
            opt.current = true
          end
          return opt
        end
        local row = {slot = slot, worn = worn, key = tostring(slot), options = {makeOption(nil, value, ids)}}
        if nil ~= wornConfig then
          for _, item in pairs(bag) do
            local config = ItemConfig[item.item_id]
            if nil ~= config and config.ItemType == wornConfig.ItemType and true == item.itemBind
              and item.uuid ~= worn.uuid and "" ~= BagRefineModel:BuildTransferStuntKey(item)
              and true == BagRefineModel:HasTransferStuntDiff(worn, item)
              and true == BagRefineModel:CanStuntExchange(worn, item)
              and nil == EquipSwitchModel:GetSwitchStuntCostBy2CommonItem(
                {itemData = worn}, {itemData = item}) then
              local v, list = itemStunts(item, families)
              row.options[#row.options + 1] = makeOption(item, v, list)
            end
          end
        end
        table.sort(row.options, function(a, b)
          if a.value ~= b.value then
            return a.value > b.value
          end
          if a.elite ~= b.elite then
            return a.elite > b.elite
          end
          if a.size ~= b.size then
            return a.size > b.size
          end
          if a.current ~= b.current then
            return true == a.current
          end
          return tostring(a.donor and a.donor.uuid) < tostring(b.donor and b.donor.uuid)
        end)
        row.mode = stuntMode(preset, row.key)
        rows[#rows + 1] = row
      end
    end

    local function currentOf(row)
      for _, option in ipairs(row.options) do
        if option.current then
          return option
        end
      end
    end

    local function matching(row, id)
      for _, option in ipairs(row.options) do
        for _, optionId in ipairs(option.ids) do
          if optionId == id then
            return option
          end
        end
      end
      return nil
    end

    local autoRows = {}
    for _, row in ipairs(rows) do
      local mode = row.mode
      local current = currentOf(row)
      if "table" == type(mode) then
        row.forced = true
        row.choice = matching(row, mode.t) or current
      elseif "auto" == mode then
        row.forced = false
        -- Options sharing the same StuntGroup signature have identical clashes;
        -- keep only the best one for the Auto search.
        local unique, list = {}, {}
        for _, option in ipairs(row.options) do
          local groups = {}
          for group in pairs(option.groups) do
            groups[#groups + 1] = tostring(group)
          end
          table.sort(groups)
          local key = table.concat(groups, ",")
          local existing = unique[key]
          local replaces = nil == existing or option.value > existing.value
          if not replaces and option.value == existing.value then
            if option.elite ~= existing.elite then
              replaces = option.elite > existing.elite
            elseif option.size ~= existing.size then
              replaces = option.size > existing.size
            elseif option.current ~= existing.current then
              replaces = option.current == true
            end
          end
          if replaces then
            if nil == existing then
              list[#list + 1] = option
            else
              for index, value in ipairs(list) do
                if value == existing then
                  list[index] = option
                  break
                end
              end
            end
            unique[key] = option
          end
        end
        row.autoOptions = list
        row.choice = current
        autoRows[#autoRows + 1] = row
      else
        row.forced = true
        row.choice = current
      end
    end

    -- Reserve groups used by forced rows so Auto rows do not clash with them.
    local usedGroups = {}
    for _, row in ipairs(rows) do
      if row.forced and nil ~= row.choice then
        for group in pairs(row.choice.groups) do
          usedGroups[group] = true
        end
      end
    end

    local currentAutoTotal = 0
    for _, row in ipairs(autoRows) do
      local current = currentOf(row)
      currentAutoTotal = currentAutoTotal + (current and current.value or 0)
    end

    local function better(a, b)
      if nil == b then
        return true
      end
      if a.value ~= b.value then
        return a.value > b.value
      end
      if a.elite ~= b.elite then
        return a.elite > b.elite
      end
      if a.size ~= b.size then
        return a.size > b.size
      end
      return a.stay > b.stay
    end

    if #autoRows > 0 then
      local ordered = {}
      for _, row in ipairs(autoRows) do
        ordered[#ordered + 1] = row
      end
      table.sort(ordered, function(a, b)
        local na, nb = #a.autoOptions, #b.autoOptions
        if na ~= nb then
          return na < nb
        end
        return tostring(a.slot) < tostring(b.slot)
      end)
      local count = #ordered
      local suffixValue, suffixElite, suffixSize, suffixStay = {}, {}, {}, {}
      for i = count, 1, -1 do
        local bestValue, bestElite, bestSize, bestStay = 0, 0, 0, 0
        for _, option in ipairs(ordered[i].autoOptions) do
          if option.value > bestValue then bestValue = option.value end
          if option.elite > bestElite then bestElite = option.elite end
          if option.size > bestSize then bestSize = option.size end
          local stay = option.current and 1 or 0
          if stay > bestStay then bestStay = stay end
        end
        suffixValue[i] = (suffixValue[i + 1] or 0) + bestValue
        suffixElite[i] = (suffixElite[i + 1] or 0) + bestElite
        suffixSize[i] = (suffixSize[i + 1] or 0) + bestSize
        suffixStay[i] = (suffixStay[i + 1] or 0) + bestStay
      end
      local best
      local picked = {}
      local function search(index, total, elite, size, stay)
        if index > count then
          local choices = {}
          for i = 1, count do
            choices[i] = picked[i]
          end
          local candidate = {value = total, elite = elite, size = size, stay = stay, choices = choices}
          if better(candidate, best) then
            best = candidate
          end
          return
        end
        if nil ~= best then
          local maxValue = total + (suffixValue[index] or 0)
          if maxValue < best.value then
            return
          end
          if maxValue == best.value then
            local maxElite = elite + (suffixElite[index] or 0)
            if maxElite < best.elite then
              return
            end
            if maxElite == best.elite then
              local maxSize = size + (suffixSize[index] or 0)
              if maxSize < best.size then
                return
              end
              if maxSize == best.size then
                local maxStay = stay + (suffixStay[index] or 0)
                if maxStay < best.stay then
                  return
                end
              end
            end
          end
        end
        local row = ordered[index]
        for _, option in ipairs(row.autoOptions) do
          local ok = true
          for group in pairs(option.groups) do
            if usedGroups[group] then
              ok = false
              break
            end
          end
          if ok then
            local added = {}
            for group in pairs(option.groups) do
              usedGroups[group] = true
              added[#added + 1] = group
            end
            picked[index] = option
            search(index + 1, total + option.value, elite + option.elite, size + option.size,
              stay + (option.current and 1 or 0))
            picked[index] = nil
            for _, group in ipairs(added) do
              usedGroups[group] = nil
            end
          end
        end
      end
      search(1, 0, 0, 0, 0)
      if nil ~= best and best.value > currentAutoTotal then
        for index, row in ipairs(ordered) do
          row.choice = best.choices[index]
        end
      else
        for _, row in ipairs(autoRows) do
          row.choice = currentOf(row)
        end
      end
    end

    local pairList = {}
    for _, row in ipairs(rows) do
      local current = currentOf(row)
      local choice = row.choice
      local apply = nil ~= choice and nil ~= choice.donor
        and ("table" == type(row.mode) or "auto" == row.mode)
      if apply then
        pairList[#pairList + 1] = {leftItemData = row.worn, rightItemData = choice.donor, row = row}
      else
        row.choice = current
      end
    end
    return {rows = rows, pairs = pairList}
  end

  function M.Plan(ctx)
    local preset = M.Preset(ctx.key)
    return {key = ctx.key, rune = M.Rune(ctx.key), ammo = M.Ammo(ctx.key), stunts = M.PlanStunts(ctx, preset), cards = M.PlanCards(ctx, preset)}
  end

  -- Hotkey presets have no boss/content context. They use explicit card/skill
  -- selections, so a neutral context is enough for the shared plan builders.
  local function hotkeyContext(key)
    return {
      key = key,
      player = false,
      element = XHElementsType.k_Neutral,
      race = XHRaceType.k_Human,
      body = XHBodyType.k_Normal,
      monsterType = XHMonsterType.k_Player,
    }
  end

  function M.HotkeyContext(id)
    local key = hotkeyKeyOf(id)
    if nil == key then
      return nil
    end
    return hotkeyContext(key)
  end

  function M.PlanHotkey(id)
    local key = hotkeyKeyOf(id)
    if nil == key then
      return nil
    end
    local preset = M.Preset(key)
    local ctx = hotkeyContext(key)
    return {
      key = key,
      hotkey = tonumber(id),
      rune = M.Rune(key),
      ammo = M.Ammo(key),
      stunts = M.PlanStunts(ctx, preset),
      cards = M.PlanCards(ctx, preset),
    }
  end

  local native = {}
  F:OnModule("MainGame/UI/Module/BagRefine/Controller/BagRefineController", function(Controller)
    local request = Controller.ReqEquipSwap
    local send = BRTNW.Upvalue(request, "SendEquipSwapDataList")
    local build = BRTNW.Upvalue(request, "BuildEquipSwapData")
    local apply = BRTNW.Upvalue(send, "ApplySwapResult")
    F:Expect(request, "ReqEquipSwap")
    F:Expect(send, "ReqEquipSwap.SendEquipSwapDataList")
    F:Expect(build, "ReqEquipSwap.BuildEquipSwapData")
    F:Expect(apply, "ReqEquipSwap.SendEquipSwapDataList.ApplySwapResult")
    F:Expect(Controller.SendOnUseItem, "SendOnUseItem")
    native.build, native.apply = build, apply
    native.swapRpc = BRTNW.Upvalue(send, "RpcC2B_RoleEquipRefineSwap")
    native.useRpc = BRTNW.Upvalue(Controller.SendOnUseItem, "RpcC2b_OnUseItem")
    F:Expect(Controller.SendEquipRemoveCard, "SendEquipRemoveCard")
    native.removeRpc = BRTNW.Upvalue(Controller.SendEquipRemoveCard, "RpcC2B_OnEquipRemoveCard")
  end)
  F:OnModule("MainGame/UI/Module/BagMain/Model/BagMainModel", function(Model)
    F:Expect(Model.SlotChangeEvent, "SlotChangeEvent")
  end)

  local k_CardSpacingMs = 1000
  local lastInsertAt

  local function failed(name, responseData)
    BRTNW.Log("BOSS_PRESETS_STEP_FAILED " .. name .. " err=" .. tostring(responseData and responseData.err_code))
  end

  local function sendSwap(pairList, done)
    local swapType = EquipSwapType.EquipSwapType_Stunt
    local rpc = native.swapRpc:Create()
    rpc.m_requestData.equip_swap_data = {native.build(swapType, pairList, 0)}
    rpc.OnError = function()
      failed("swap", nil)
      done(false)
    end
    rpc:Send(function(responseData)
      local ok, err = pcall(native.apply, swapType, pairList, responseData)
      if not ok then
        BRTNW.Log("BOSS_PRESETS_STEP_FAILED swap result " .. tostring(err))
      end
      done(ok)
    end, function(responseData)
      failed("swap", responseData)
      done(false)
      return false
    end)
  end

  local function sendInsert(move, done)
    local name = "insert " .. tostring(move.slot) .. ":" .. tostring(move.hole) .. " card=" .. tostring(move.entry.id) .. " uuid=" .. tostring(move.entry.uuid)
    local replied, updated, finished = false, false, false
    local listener
    local function finish(ok)
      if finished then
        return
      end
      if ok and not (replied and updated) then
        return
      end
      finished = true
      Dispatcher.RemoveEventListener(EventDefine.OnSlotEquipChangeItem, listener)
      done(ok)
    end
    listener = function(itemData)
      if nil ~= itemData and itemData.uuid == move.item.uuid then
        updated = true
        finish(true)
      end
    end
    local rpc = native.useRpc:Create()
    rpc.m_requestData.use_items = {{
      uuid = move.entry.uuid,
      count = 1,
      bag_type = 2,
      item_id = move.entry.id,
      equip_uuid = move.item.uuid,
      card_pos_id = move.hole,
      equip_pos = move.slot,
      op_type = 2
    }}
    rpc.OnError = function()
      failed(name, nil)
      finish(false)
    end
    lastInsertAt = DateTimeManager.GetServerTimestamp_MS()
    Dispatcher.AddEventListener(EventDefine.OnSlotEquipChangeItem, listener)
    local sent, err = pcall(rpc.Send, rpc, function(responseData)
      replied = true
      finish(true)
    end, function(responseData)
      failed(name, responseData)
      finish(false)
      return false
    end)
    if not sent then
      BRTNW.Log("BOSS_PRESETS_STEP_FAILED " .. name .. " " .. tostring(err))
      finish(false)
    end
  end

  local function sendRemove(row, done)
    local name = "remove " .. tostring(row.slot) .. ":" .. tostring(row.hole)
    local replied, updated, finished = false, false, false
    local listener
    local function finish(ok)
      if finished then
        return
      end
      if ok and not replied then
        return
      end
      finished = true
      pcall(Dispatcher.RemoveEventListener, EventDefine.OnSlotEquipChangeItem, listener)
      done(ok)
    end
    listener = function(itemData)
      if nil ~= itemData and itemData.uuid == row.item.uuid then
        updated = true
        finish(true)
      end
    end
    local function waitUpdate()
      if updated then
        finish(true)
        return
      end
      -- Some removals may not emit the equip-change event; keep the old
      -- reply-only behaviour after a short settle delay.
      if XHBattleMain ~= nil and type(XHBattleMain.AddTimer) == "function" then
        local scheduled = pcall(XHBattleMain.AddTimer, XHBattleMain, 500, function()
          if not updated then
            finish(true)
          end
        end)
        if scheduled then
          return
        end
      end
      finish(true)
    end
    local rpc = native.removeRpc:Create()
    rpc.m_requestData.equip_uuid = row.item.uuid
    rpc.m_requestData.position = row.hole
    rpc.OnError = function()
      failed(name, nil)
      finish(false)
    end
    lastInsertAt = DateTimeManager.GetServerTimestamp_MS()
    Dispatcher.AddEventListener(EventDefine.OnSlotEquipChangeItem, listener)
    local sent, err = pcall(rpc.Send, rpc, function()
      replied = true
      waitUpdate()
    end, function(responseData)
      failed(name, responseData)
      finish(false)
      return false
    end)
    if not sent then
      BRTNW.Log("BOSS_PRESETS_STEP_FAILED " .. name .. " " .. tostring(err))
      finish(false)
    end
  end

  function M.CardActions(moves)
    local actions, pending, freed = {}, {}, {}
    for _, move in ipairs(moves) do
      pending[#pending + 1] = move
    end
    while #pending > 0 do
      local picked
      for i, move in ipairs(pending) do
        local from = move.entry.from
        if nil == from or freed[from] then
          picked = i
          break
        end
      end
      if nil == picked then
        local from = pending[1].entry.from
        actions[#actions + 1] = {remove = from}
        freed[from] = true
      else
        local move = table.remove(pending, picked)
        actions[#actions + 1] = {move = move}
        freed[move.row] = true
      end
    end
    return actions
  end

  local k_AmmoTimeoutMs = 1500

  local function sendAmmo(plan, done)
    local stored = plan and plan.ammo
    local key = plan and plan.key or "?"
    if nil == stored then
      done(true)
      return
    end
    local isNone = tonumber(stored) == AMMO_NONE
    local itemId = stored
    if isNone then
      itemId = ammoDefaultId(findAmmoRow(currentJobId()))
    end
    local logItem = isNone and ("none(" .. tostring(itemId or "?") .. ")") or tostring(itemId)
    local function log(text)
      BRTNW.Log("BOSS_PRESETS_AMMO " .. tostring(text))
    end
    local function readArrowType()
      local model = BagMainModel
      if type(model) ~= "table" or type(model.GetArrowType) ~= "function" then
        return nil
      end
      local ok, value = pcall(model.GetArrowType, model)
      if ok then
        return value
      end
      return nil
    end
    local function matches()
      local current = readArrowType()
      return nil ~= current and tostring(current) == tostring(itemId)
    end
    local function skip(reason)
      log("skip key=" .. tostring(key) .. " item=" .. logItem .. " reason=" .. tostring(reason))
      done(true)
    end
    if isNone and nil == itemId then
      skip("no-default")
      return
    end
    if matches() then
      log("skip key=" .. tostring(key) .. " item=" .. logItem .. " reason=already")
      done(true)
      return
    end
    local model = BagMainModel
    if not isNone and type(model) == "table" and type(model.GetItemNumByConfigID) == "function" then
      local okCount, count = pcall(model.GetItemNumByConfigID, model, itemId)
      if okCount and nil ~= tonumber(count) and tonumber(count) <= 0 then
        skip("no-item")
        return
      end
    end
    local controller = BagMainController
    if type(controller) ~= "table" or type(controller.SetArrowType) ~= "function" then
      skip("unavailable")
      return
    end
    local finished = false
    local listener, listenerEvent
    local function cleanup()
      if nil ~= listener and nil ~= listenerEvent
        and type(Dispatcher) == "table" and type(Dispatcher.RemoveEventListener) == "function" then
        pcall(Dispatcher.RemoveEventListener, listenerEvent, listener)
      end
      listener, listenerEvent = nil, nil
    end
    local function finish(ok)
      if finished then
        return
      end
      finished = true
      cleanup()
      if ok then
        log("done key=" .. tostring(key) .. " item=" .. logItem)
      end
      done(ok)
    end
    local function finishTimeout()
      if finished then
        return
      end
      finished = true
      cleanup()
      log("skip key=" .. tostring(key) .. " item=" .. logItem .. " reason=timeout")
      done(true)
    end
    local events = EventDefine
    local event = type(events) == "table" and events.OnReceiveArrowTypeData or nil
    if nil ~= event and type(Dispatcher) == "table" and type(Dispatcher.AddEventListener) == "function" then
      listener = function()
        if matches() then
          finish(true)
        end
      end
      listenerEvent = event
      pcall(Dispatcher.AddEventListener, event, listener)
    end
    local called, err = pcall(controller.SetArrowType, controller, itemId)
    if not called then
      cleanup()
      skip("error:" .. tostring(err):gsub("%s+", " "))
      return
    end
    if matches() then
      finish(true)
      return
    end
    if type(XHBattleMain) == "table" and type(XHBattleMain.AddTimer) == "function" then
      pcall(XHBattleMain.AddTimer, XHBattleMain, k_AmmoTimeoutMs, function()
        if finished then
          return
        end
        if matches() then
          finish(true)
        else
          finishTimeout()
        end
      end)
    else
      cleanup()
      if finished then
        return
      end
      finished = true
      log("skip key=" .. tostring(key) .. " item=" .. logItem .. " reason=unconfirmed")
      done(true)
    end
  end

  function M.Steps(plan)
    local steps = {}
    if nil ~= plan.ammo then
      steps[#steps + 1] = function(done)
        sendAmmo(plan, done)
      end
    end
    if #plan.stunts.pairs > 0 then
      local list = {}
      for _, pair in ipairs(plan.stunts.pairs) do
        list[#list + 1] = {leftItemData = pair.leftItemData, rightItemData = pair.rightItemData}
      end
      steps[#steps + 1] = function(done)
        sendSwap(list, done)
      end
    end
    for index, action in ipairs(M.CardActions(plan.cards.moves)) do
      local send, arg = sendInsert, action.move
      if nil ~= action.remove then
        send, arg = sendRemove, action.remove
      end
      if 1 == index then
        steps[#steps + 1] = function(done)
          send(arg, done)
        end
      else
        steps[#steps + 1] = function(done, alive, protect)
          local elapsed = lastInsertAt and (DateTimeManager.GetServerTimestamp_MS() - lastInsertAt) or k_CardSpacingMs
          local wait = math.max(0, k_CardSpacingMs - elapsed)
          XHBattleMain:AddTimer(wait, function()
            if alive() then
              protect(send, arg, done)
            end
          end)
        end
      end
    end
    return steps
  end

  local session
  local progressListeners = setmetatable({}, {__mode = "k"})

  local function notify()
    for refresh in pairs(progressListeners) do
      local ok, err = pcall(refresh)
      if not ok then
        BRTNW.Log("BOSS_PRESETS_PANEL " .. tostring(err))
      end
    end
  end

  function M.Session()
    return session
  end

  function M.Run(plan, options)
    if nil ~= session and session.running then
      return nil
    end
    local s = {steps = M.Steps(plan), index = 0, running = true, options = options or {}}
    session = s
    if 0 == #s.steps then
      s.running = false
      s.ok = true
      s.empty = true
      if s.options.onFinish then
        s.options.onFinish(s)
      end
      return s
    end
    local finish
    local function nextStep()
      if session ~= s or not s.running then
        return
      end
      s.index = s.index + 1
      if s.index > #s.steps then
        finish(true)
        return
      end
      notify()
      local step = s.steps[s.index]
      local called = false
      local function alive()
        return session == s and s.running
      end
      local function protect(fn, ...)
        local ok, err = pcall(fn, ...)
        if not ok then
          BRTNW.Log("BOSS_PRESETS_STEP_FAILED step " .. tostring(s.index) .. " " .. tostring(err))
          finish(false)
        end
      end
      protect(step, function(ok)
        if called or session ~= s or not s.running then
          return
        end
        called = true
        if ok then
          nextStep()
        else
          finish(false)
        end
      end, alive, protect)
    end
    finish = function(ok)
      if not s.running then
        return
      end
      s.running = false
      s.ok = ok
      notify()
      if s.options.onFinish then
        s.options.onFinish(s)
      end
    end
    s.abort = function()
      finish(false)
    end
    nextStep()
    return s
  end

  local function tip(text)
    AlertController.ShowTips(text)
  end

  local function finishTip(s, name)
    if s.ok then
      tip(StringUtil.Format(s.empty and TEXT.already or TEXT.applied, name))
    else
      tip(StringUtil.Format(TEXT.failed, math.max(0, s.index - 1), #s.steps))
    end
  end

  function M.BattleStarted()
    if not DungeonModel.isInDungeon or not GuildLeagueModel:IsGuildLeagueDungeon(DungeonModel.dungeonConfigID) then
      return false
    end
    local stage = GuildLeagueModel:GetBattleFieldStageData()
    if nil == stage or stage.stage ~= GuildLeagueBattleFieldStage.GuildLeagueBattleFieldStage_Prepare then
      return true
    end
    return stage.end_time > 0 and stage.end_time <= DateTimeManager.GetServerTimestamp()
  end

  local lastAppliedSessionKey
  local autoController = {}

  function M.ApplyTo(boss, options)
    options = options or {}
    local ctx = M.Context(boss)
    if nil == ctx then
      if not options.silent then
        tip(TEXT.noBoss)
      end
      return nil
    end
    local function onFinish(s)
      if s ~= nil and s.ok then
        M.Store().l = ctx.key
        M.Save()
        lastAppliedSessionKey = ctx.key
        notify()
      end
      if type(options.onFinish) == "function" then
        local okCallback, errCallback = pcall(options.onFinish, s, ctx)
        if not okCallback then
          BRTNW.Log("BOSS_PRESETS_APPLY callback error: " .. tostring(errCallback))
        end
      end
      if not options.silent then
        if not s.ok and M.BattleStarted() then
          tip(TEXT.battleStarted)
        else
          finishTip(s, boss.label)
        end
      end
    end
    return M.Run(M.Plan(ctx), {auto = options.auto == true, onFinish = onFinish})
  end

  function M.Apply()
    local running = M.Session()
    if nil ~= running and running.running then
      tip(TEXT.running)
      return nil
    end
    if M.BattleStarted() then
      tip(TEXT.battleStarted)
      return nil
    end
    local _, boss = M.Selected()
    local ctx = M.Context(boss)
    if nil == ctx then
      tip(TEXT.noBoss)
      return nil
    end
    if autoController.beforeManualApply then
      autoController.beforeManualApply(ctx.key)
    end
    return M.ApplyTo(boss, {})
  end

  local function hotkeyLog(text)
    BRTNW.Log("HOTKEY_PRESETS " .. tostring(text))
  end

  function M.ApplyHotkey(id, options)
    options = options or {}
    local key = hotkeyKeyOf(id)
    if nil == key then
      return nil
    end
    local label = M.HotkeyLabel(id)
    if F.active == false or F.enabled == false then
      hotkeyLog("skip hotkey=" .. label .. " reason=disabled")
      return nil
    end
    if not M.HotkeyConfigured(id) then
      hotkeyLog("skip hotkey=" .. label .. " reason=not-configured")
      return nil
    end
    if M.Busy() then
      if not options.silent then
        tip(TEXT.hotkeyBusy)
      end
      hotkeyLog("skip hotkey=" .. label .. " reason=busy")
      return nil
    end
    if M.BattleStarted() then
      if not options.silent then
        tip(TEXT.battleStarted)
      end
      hotkeyLog("skip hotkey=" .. label .. " reason=battle-started")
      return nil
    end
    local plan = M.PlanHotkey(id)
    if nil == plan then
      return nil
    end
    if autoController.beforeManualApply then
      autoController.beforeManualApply(key)
    end
    local function onFinish(s)
      if s ~= nil and s.ok then
        hotkeyLog("done hotkey=" .. label .. " key=" .. key
          .. " steps=" .. tostring(#(s.steps or {})))
        if not options.silent then
          tip(StringUtil.Format(TEXT.hotkeyApplied, label))
        end
      else
        hotkeyLog("failed hotkey=" .. label .. " key=" .. key
          .. " step=" .. tostring(s and s.index or "?"))
        if not options.silent then
          tip(StringUtil.Format(TEXT.hotkeyFailed,
            math.max(0, (s and s.index or 1) - 1),
            (s and s.steps and #s.steps) or 0))
        end
      end
      if type(options.onFinish) == "function" then
        local ok, err = pcall(options.onFinish, s, plan)
        if not ok then
          BRTNW.Log("HOTKEY_PRESETS callback error: " .. tostring(err))
        end
      end
    end
    hotkeyLog("apply hotkey=" .. label .. " key=" .. key)
    return M.Run(plan, {hotkey = true, onFinish = onFinish})
  end

  local function hotkeyUiBlocked()
    local ui = rawget(_G, "UIManager")
    local wins = rawget(_G, "Window")
    if "table" ~= type(ui) or "table" ~= type(wins) then
      return false
    end
    for _, name in ipairs({"PopupView", "ChatView", "FriendPrivateChatView"}) do
      local window = wins[name]
      if nil ~= window then
        local ok, active = pcall(ui.IsActive, ui, window)
        if ok and active then
          return true
        end
      end
    end
    return false
  end

  function M.PollHotkeys()
    if F.active == false or F.enabled == false then
      return false
    end
    if hotkeyWindowOpen or hotkeyUiBlocked() then
      return false
    end
    local input = UnityEngine and UnityEngine.Input
    local keyCode = UnityEngine and UnityEngine.KeyCode
    if nil == input or nil == keyCode then
      return false
    end
    local okCtrl, ctrl = pcall(function()
      return input.GetKey(keyCode.LeftControl) or input.GetKey(keyCode.RightControl)
    end)
    if not okCtrl or not ctrl then
      return false
    end
    for i = 1, HOTKEY_COUNT do
      local okDown, down = pcall(function()
        return input.GetKeyDown(keyCode["Alpha" .. tostring(i)])
      end)
      if okDown and down then
        if M.HotkeyConfigured(i) then
          M.ApplyHotkey(i)
          return true
        end
      end
    end
    return false
  end

  local hotkeyLoopOn = false
  local function ensureHotkeyLoop()
    if hotkeyLoopOn then
      return
    end
    local tm = rawget(_G, "TimerManager")
    if nil == tm then
      return
    end
    local add = tm.AddLateUpdateFrameTimer
    if type(add) ~= "function" then
      return
    end
    hotkeyLoopOn = true
    local function tick()
      if not hotkeyLoopOn then
        return
      end
      local ok, err = xpcall(M.PollHotkeys, debug.traceback)
      if not ok then
        hotkeyLog("poll error " .. tostring(err))
        hotkeyLoopOn = false
        return
      end
      if not pcall(add, nil, tick, 1, 1) then
        hotkeyLoopOn = false
      end
    end
    if not pcall(add, nil, tick, 1, 1) then
      hotkeyLoopOn = false
    end
  end

  -- Auto Switch: after the player's first hit lands on a monster, apply the
  -- matching auto-enabled Boss Preset (cards, Special Skills, and Absorb via
  -- the bridge). Targets without a matching preset keep the current setup.
  -- When an Apply or Absorb is still running, only the latest target is queued.
  local k_AutoLogPrefix = "BOSS_PRESETS_AUTO "
  local k_AutoStartDelayMs = 100
  local k_AutoPollMs = 500
  local autoPending, autoHitTarget, autoStatePid
  local autoTimerGen, autoTimerOn = 0, false
  local autoHookErrors, autoProbeCount = 0, 0

  local function autoLog(text)
    BRTNW.Log(k_AutoLogPrefix .. tostring(text))
  end

  local function autoEnabled()
    if F.active == false or F.enabled == false then
      return false
    end
    return M.HasAuto()
  end

  local function autoNowPid()
    local ok, pid = pcall(function()
      return RoleInfoModel.playerData.playerId
    end)
    if ok then
      return pid
    end
    return nil
  end

  local function autoInvalidateTimer()
    autoTimerGen = autoTimerGen + 1
    autoTimerOn = false
  end

  local function autoCheckCharacter()
    local pid = autoNowPid()
    if pid ~= autoStatePid then
      autoStatePid = pid
      lastAppliedSessionKey = nil
      autoPending = nil
      autoHitTarget = nil
      autoInvalidateTimer()
    end
  end

  local function autoSchedule(ms, fn)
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
    local ok = pcall(add, battle, ms, function()
      local okCall, errCall = xpcall(fn, debug.traceback)
      if not okCall then
        autoHookErrors = autoHookErrors + 1
        if autoHookErrors <= 5 then
          autoLog("timer error: " .. tostring(errCall))
        end
      end
    end)
    return ok
  end

  local function autoObject(id)
    local mgr = rawget(_G, "XHObjectManager")
    if nil == mgr or nil == id then
      return nil
    end
    local okFn, fn = pcall(function()
      return mgr.GetObject
    end)
    if not okFn or type(fn) ~= "function" then
      return nil
    end
    local ok, obj = pcall(fn, id)
    if ok then
      return obj
    end
    return nil
  end

  local function autoObjectId(value)
    local kind = type(value)
    if "table" ~= kind and "userdata" ~= kind then
      return nil
    end
    local ok, id = pcall(function()
      return value.m_ObjectID
    end)
    if ok and nil ~= id and 0 ~= id and "" ~= id then
      return id
    end
    return nil
  end

  local function autoAbsorbBusy()
    local fn = M.AbsorbBusy
    if type(fn) ~= "function" then
      return false
    end
    local ok, busy = pcall(fn)
    return ok and busy == true
  end

  function M.Busy()
    local s = session
    if nil ~= s and s.running then
      return true
    end
    return autoAbsorbBusy()
  end

  local function autoTargetAlive(targetId, monsterId)
    local obj = autoObject(targetId)
    if nil == obj then
      return false, "target-gone"
    end
    local mgr = rawget(_G, "XHObjectManager")
    if nil ~= mgr and nil ~= monsterId then
      local okCfg, cfg = pcall(function()
        return mgr.GetConfigID(obj)
      end)
      if okCfg and nil ~= cfg and (tonumber(cfg) or cfg) ~= (tonumber(monsterId) or monsterId) then
        return false, "target-changed"
      end
    end
    local okHp, hp = pcall(function()
      local attr = obj.m_AttrComponent
      if nil ~= attr and type(attr.GetHP) == "function" then
        return attr:GetHP()
      end
      return nil
    end)
    if okHp and "number" == type(hp) and hp <= 0 then
      return false, "target-dead"
    end
    return true
  end

  local autoEnsureTimer
  local function autoProcessPending()
    local p = autoPending
    if nil == p then
      return
    end
    autoCheckCharacter()
    if nil == autoPending then
      return
    end
    p = autoPending
    if not autoEnabled() then
      autoPending = nil
      return
    end
    if M.Busy() then
      return
    end
    local okCat, cat = pcall(M.Catalog)
    local boss = okCat and type(cat) == "table" and type(cat.byKey) == "table" and cat.byKey[p.key] or nil
    if nil == boss then
      autoPending = nil
      autoLog("skip key=" .. tostring(p.key) .. " reason=preset-missing")
      return
    end
    if nil ~= p.targetId then
      local alive, why = autoTargetAlive(p.targetId, p.monsterId)
      if not alive then
        autoPending = nil
        autoLog("drop key=" .. tostring(p.key) .. " target=" .. tostring(p.targetId) .. " reason=" .. tostring(why))
        return
      end
    end
    local okBattle, battle = pcall(M.BattleStarted)
    if okBattle and battle then
      autoPending = nil
      autoLog("skip key=" .. tostring(p.key) .. " reason=battle-started")
      return
    end
    if lastAppliedSessionKey == p.key then
      autoPending = nil
      autoLog("skip key=" .. tostring(p.key) .. " reason=already-active")
      return
    end
    if nil == M.Context(boss) then
      autoPending = nil
      autoLog("skip key=" .. tostring(p.key) .. " reason=no-context")
      return
    end
    -- Claim the pending item before starting so hits during the run queue fresh work.
    autoPending = nil
    local okApply, errApply = pcall(function()
      local started = M.ApplyTo(boss, {
        auto = true,
        silent = true,
        onFinish = function(done)
          if nil ~= done and done.ok then
            autoLog("applied key=" .. tostring(p.key) .. " target=" .. tostring(p.targetId)
              .. " monster=" .. tostring(p.monsterId) .. (done.empty and " empty=1" or ""))
          else
            autoLog("failed key=" .. tostring(p.key) .. " target=" .. tostring(p.targetId)
              .. " step=" .. tostring(done and done.index or "?")
              .. "/" .. tostring(done and done.steps and #done.steps or "?"))
          end
        end,
      })
      if nil == started then
        if nil == autoPending then
          autoPending = p
        end
        autoLog("queued key=" .. tostring(p.key) .. " target=" .. tostring(p.targetId) .. " reason=busy")
        autoEnsureTimer(k_AutoPollMs)
      end
    end)
    if not okApply then
      autoLog("apply error key=" .. tostring(p.key) .. " " .. tostring(errApply))
    end
  end

  autoEnsureTimer = function(delayMs)
    if autoTimerOn or nil == autoPending then
      return
    end
    autoTimerOn = true
    local gen = autoTimerGen
    local function tick()
      if gen ~= autoTimerGen then
        return
      end
      autoTimerOn = false
      if nil == autoPending then
        return
      end
      autoProcessPending()
      if nil ~= autoPending and gen == autoTimerGen then
        autoEnsureTimer(k_AutoPollMs)
      end
    end
    if not autoSchedule(delayMs or 0, tick) then
      autoTimerOn = false
    end
  end

  local function autoMonsterConfig(cfg)
    local configs = rawget(_G, "MonsterConfig")
    if "table" ~= type(configs) or nil == cfg then
      return nil
    end
    return configs[cfg] or configs[tonumber(cfg) or -1]
  end

  local function autoIsHeroRelated(mgr, obj, hero, heroId)
    if nil == obj or nil == hero then
      return false
    end
    if obj == hero then
      return true
    end
    local oid = autoObjectId(obj)
    if nil ~= oid and nil ~= heroId and oid == heroId then
      return true
    end
    for _, name in ipairs({"GetAncestorObject", "GetMasterObject"}) do
      local fn = mgr[name]
      if type(fn) == "function" then
        local ok, rel = pcall(fn, obj)
        if not ok or nil == rel then
          ok, rel = pcall(fn, obj, true)
        end
        if ok and nil ~= rel then
          if rel == hero then
            return true
          end
          local rid = autoObjectId(rel)
          if nil ~= rid and nil ~= heroId and rid == heroId then
            return true
          end
        end
      end
    end
    return false
  end

  local function autoAnalyzeHit(args)
    local mgr = rawget(_G, "XHObjectManager")
    if "table" ~= type(mgr) then
      return nil
    end
    local okHero, hero = pcall(function()
      return mgr.GetHero()
    end)
    if not okHero or nil == hero then
      return nil
    end
    local heroId = autoObjectId(hero)
    local target, targetId, targetPos, targetCfg
    local function consider(value, pos)
      local id = autoObjectId(value)
      if nil == id or autoIsHeroRelated(mgr, value, hero, heroId) then
        return false
      end
      local okCfg, cfg = pcall(function()
        return mgr.GetConfigID(value)
      end)
      if not okCfg or nil == cfg or nil == autoMonsterConfig(cfg) then
        return false
      end
      target, targetId, targetPos, targetCfg = value, id, pos, cfg
      return true
    end
    local count = args.n or 0
    if count >= 3 and consider(args[3], 3) then
      -- Preferred layout: XHDamageShow:Init(..., targetObject, ...).
    elseif count >= 2 and consider(args[2], 2) then
      -- Dot-call layout without self.
    else
      for i = 1, count do
        if consider(args[i], i) then
          break
        end
      end
    end
    if nil == target then
      return nil, nil, true
    end
    local function resolveCaster(value)
      local kind = type(value)
      if "number" == kind or "string" == kind then
        local ok, obj = pcall(function()
          return mgr.GetObject(value)
        end)
        if ok and nil ~= obj then
          return obj
        end
        return nil
      end
      if ("table" == kind or "userdata" == kind) and nil ~= autoObjectId(value) then
        return value
      end
      return nil
    end
    -- XHDamageShow.Init carries the caster UUID two slots after the target
    -- object (R2 target, R4 casterUUID in the game's own call layout).
    local casterPos = targetPos + 2
    local casterObj = resolveCaster(args[casterPos])
    local ours, other, decided = false, false, false
    if nil ~= casterObj then
      decided = true
      if autoIsHeroRelated(mgr, casterObj, hero, heroId) then
        ours = true
      else
        other = true
      end
    end
    if not decided then
      -- Unknown layout: only inspect explicit objects or string UUIDs, never
      -- plain damage numbers that might collide with unrelated object ids.
      for i = 1, count do
        if i ~= targetPos and i ~= casterPos then
          local value = args[i]
          local kind = type(value)
          local candidate
          if "table" == kind or "userdata" == kind then
            if nil ~= autoObjectId(value) then
              candidate = value
            end
          elseif "string" == kind then
            local ok, obj = pcall(function()
              return mgr.GetObject(value)
            end)
            if ok and nil ~= obj then
              candidate = obj
            end
          end
          if nil ~= candidate then
            if autoIsHeroRelated(mgr, candidate, hero, heroId) then
              ours = true
              decided = true
            else
              other = true
            end
          end
        end
      end
    end
    if not ours then
      if other then
        return nil
      end
      -- No caster could be resolved: accept only when this is our locked target.
      local operate = rawget(_G, "OperateModel")
      local operateKind = type(operate)
      if "table" ~= operateKind and "userdata" ~= operateKind then
        return nil
      end
      local okCur, cur = pcall(function()
        return operate.curLockObject
      end)
      if not okCur or nil == cur then
        return nil
      end
      local curId = autoObjectId(cur) or cur
      if curId ~= targetId then
        return nil
      end
    end
    return targetId, targetCfg
  end

  local function autoProbe(args)
    if autoProbeCount >= 2 then
      return
    end
    autoProbeCount = autoProbeCount + 1
    local types = {}
    local count = args.n or 0
    for i = 1, math.min(count, 24) do
      local value = args[i]
      types[#types + 1] = nil ~= autoObjectId(value) and "obj" or type(value)
    end
    autoLog("probe n=" .. tostring(count) .. " args=" .. table.concat(types, ","))
  end

  local function autoOnHit(results, ...)
    if not autoEnabled() then
      return
    end
    autoCheckCharacter()
    local args = table.pack(...)
    local ok, err = pcall(function()
      local targetId, monsterId, probe = autoAnalyzeHit(args)
      if nil == targetId then
        if probe then
          autoProbe(args)
        end
        return
      end
      if targetId == autoHitTarget then
        return
      end
      -- This is our first hit on a new target.
      autoHitTarget = targetId
      local matches = M.AutoMatches(monsterId)
      if 0 == #matches then
        return
      end
      local keys = {}
      for _, match in ipairs(matches) do
        keys[#keys + 1] = match.key
      end
      local picked = matches[1].key
      local conf = autoMonsterConfig(monsterId)
      local detail = "key=" .. tostring(picked)
      if #keys > 1 then
        detail = detail .. " candidates=" .. table.concat(keys, ",")
      end
      autoLog("hit target=" .. tostring(targetId) .. " monster=" .. tostring(monsterId)
        .. " name=" .. tostring(conf and conf.Name or "?") .. " " .. detail)
      if lastAppliedSessionKey == picked then
        autoLog("skip key=" .. tostring(picked) .. " reason=already-active")
        return
      end
      autoPending = {key = picked, targetId = targetId, monsterId = monsterId}
      if M.Busy() then
        autoLog("queued key=" .. tostring(picked) .. " target=" .. tostring(targetId) .. " reason=busy")
        autoEnsureTimer(k_AutoPollMs)
      else
        autoEnsureTimer(k_AutoStartDelayMs)
      end
    end)
    if not ok then
      autoHookErrors = autoHookErrors + 1
      if autoHookErrors <= 5 then
        autoLog("hit error: " .. tostring(err))
      end
    end
  end

  local function autoInstallHook(Display)
    if "table" ~= type(Display) or rawget(Display, "__BRTNW_TARGET_AUTO_HOOK") then
      return
    end
    local original = Display.Init
    if type(original) ~= "function" then
      autoLog("hook unavailable XHDamageShow.Init")
      return
    end
    -- Wrap Init directly instead of F:After: BetterRTNW's fingerprint table does
    -- not include XHDamageShow|Init, so F:After fails with "no fingerprint".
    Display.__BRTNW_TARGET_AUTO_HOOK = true
    Display.Init = function(self, ...)
      local results = table.pack(original(self, ...))
      local ok, err = pcall(autoOnHit, results, self, ...)
      if not ok then
        autoHookErrors = autoHookErrors + 1
        if autoHookErrors <= 5 then
          autoLog("hook error XHDamageShow.Init " .. tostring(err))
        end
      end
      return table.unpack(results, 1, results.n)
    end
    autoLog("hook ready XHDamageShow.Init")
  end

  autoController.beforeManualApply = function()
    autoPending = nil
  end

  if type(F.OnToggle) == "function" then
    F:OnToggle(function(enabled)
      if not enabled then
        autoPending = nil
        autoHitTarget = nil
        autoInvalidateTimer()
      else
        autoPending = nil
        autoHitTarget = nil
        lastAppliedSessionKey = nil
      end
    end)
  end

  F:OnModule("MainGame/BattleLibs/Damage/XHDamageShow", autoInstallHook)

  local C, W, textColors = {}, {}, {}

  local function palette()
    if nil ~= C.white then
      return
    end
    C.clear = Color.New(1, 1, 1, 0)
    C.white = Color.New(1, 1, 1, 1)
    C.soft = Color.New(1, 1, 1, 0.82)
    W.window = Color.New(0.98, 0.97, 0.96, 1)
    W.accent = Color.New(0.42, 0.53, 0.87, 1)
    W.picked = Color.New(0.85, 0.89, 1, 1)
    W.line = Color.New(0.35, 0.41, 0.55, 0.15)
    W.dark = Color.New(0.35, 0.41, 0.55, 1)
    W.grey = Color.New(0.55, 0.6, 0.7, 1)
    W.dim = Color.New(0, 0, 0, 0.55)
    W.panel = Color.New(0.93, 0.94, 0.97, 1)
    W.navy = Color.New(0.16, 0.2, 0.33, 0.97)
    W.bar = Color.New(0, 0, 0, 0.65)
    textColors[1] = Color.New(0.9882352941176471, 0.9764705882352941, 0.9647058823529412, 1)
    textColors[2] = Color.New(0.35294117647058826, 0.40784313725490196, 0.5450980392156862, 1)
  end

  local DRACULA = {}

  local function dracula()
    if nil ~= DRACULA.bg then
      return DRACULA
    end
    DRACULA.bg = Color.New(40 / 255, 42 / 255, 54 / 255, 0.98)
    DRACULA.current = Color.New(68 / 255, 71 / 255, 90 / 255, 1)
    DRACULA.fg = Color.New(248 / 255, 248 / 255, 242 / 255, 1)
    DRACULA.comment = Color.New(98 / 255, 114 / 255, 164 / 255, 1)
    DRACULA.cyan = Color.New(139 / 255, 233 / 255, 253 / 255, 1)
    DRACULA.green = Color.New(80 / 255, 250 / 255, 123 / 255, 1)
    DRACULA.orange = Color.New(255 / 255, 184 / 255, 108 / 255, 1)
    DRACULA.pink = Color.New(255 / 255, 121 / 255, 198 / 255, 1)
    DRACULA.purple = Color.New(189 / 255, 147 / 255, 249 / 255, 1)
    DRACULA.red = Color.New(255 / 255, 85 / 255, 85 / 255, 1)
    DRACULA.yellow = Color.New(241 / 255, 250 / 255, 140 / 255, 1)
    return DRACULA
  end

  local function kit(ui, font)
    palette()
    local K = {}
    local Core = SGEngine.Core.ForLuaUtility
    K.rectType = typeof(UnityEngine.RectTransform)
    K.imageType = typeof(SGEngine.UI.SGImage)
    K.textType = typeof(SGEngine.UI.SGText)
    K.shapeType = typeof(SGEngine.UI.SGRoundedRect)
    K.buttonType = typeof(SGEngine.UI.SGButton)
    K.inputType = typeof(SGEngine.UI.SGInputField)
    K.font = font
    K.outlineType = typeof(SGEngine.UI.SGOutlineBetter)
    K.TextAnchor = UnityEngine.TextAnchor
    K.Core = Core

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
      local viewportImage = Core.GetOrAddComponent(viewportGo, K.imageType)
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

    local tokens = setmetatable({}, {__mode = "k"})
    local shown = setmetatable({}, {__mode = "k"})
    function K.fitImage(image, rect, name, boxSize, x, y, anchoredTop)
      local function place(width, height)
        rect.sizeDelta = Vector2.New(width, height)
        if anchoredTop then
          rect.anchoredPosition = Vector2.New(x + (boxSize - width) / 2, -(y + (boxSize - height) / 2))
        end
      end
      image.gameObject:SetActive(nil ~= name and "" ~= name)
      local last = shown[image]
      if nil ~= last and last.name == name and last.box == boxSize then
        place(last.width, last.height)
        return
      end
      local token = {}
      tokens[image] = token
      shown[image] = nil
      rect.sizeDelta = Vector2.New(boxSize, boxSize)
      if nil == name or "" == name then
        return
      end
      ui:SetImage(image, name, function()
        if tokens[image] ~= token then
          return
        end
        image:SetNativeSize()
        local size = rect.sizeDelta
        local factor = math.min(boxSize / math.max(size.x, 1), boxSize / math.max(size.y, 1))
        local width, height = size.x * factor, size.y * factor
        shown[image] = {name = name, box = boxSize, width = width, height = height}
        place(width, height)
      end)
    end

    function K.layer(parent)
      local L = {parent = parent, pools = {}, used = {}, roles = {}}

      function L:make(kind)
        local go, rect = K.node("BRTNW_Preset_" .. kind, self.parent)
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
        elseif "text" == kind then
          w.text = Core.GetOrAddComponent(go, K.textType)
          w.text.localizationKey = 2147483646
          w.text.font = font
          w.text.supportRichText = true
          w.text.raycastTarget = false
        else
          w.image = Core.GetOrAddComponent(go, K.imageType)
          w.image.raycastTarget = false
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
        self.used, self.roles = {}, {}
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

      function L:box(roleName, x, y, width, height, color, onClick)
        local w = at(self:take("box"), x, y, width, height)
        w.shape.color = color
        w.shape.raycastTarget = nil ~= onClick
        w.onClick = onClick
        if nil ~= roleName then
          self.roles[#self.roles + 1] = {role = roleName, widget = w}
        end
        return w
      end

      function L:label(x, y, width, height, str, size, color, align, fit, outline)
        local w = at(self:take("text"), x, y, width, height)
        if outline and nil == w.outline then
          w.outline = Core.GetOrAddComponent(w.go, K.outlineType)
          w.outline.effectColor = Color.New(0, 0, 0, 1)
          w.outline.effectDistance = Vector2.New(2, 2)
        end
        if nil ~= w.outline then
          w.outline.enabled = true == outline
        end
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

      function L:picture(x, y, boxSize, name)
        local w = at(self:take("image"), x, y, boxSize, boxSize)
        w.image.color = C.white
        K.fitImage(w.image, w.rect, name, boxSize, x, y, true)
        return w
      end

      return L
    end

    return K
  end

  local function cardLines(card)
    local lines = {}
    for _, entry in ipairs(card.mainWordEntryList or {}) do
      local config = CardConfig[entry.sourceId]
      local fixed = entry:GetSourceTypeWithoutFusion() == CONST.CardGrowth.CardWordSource.Fixed
      if fixed and nil ~= config and nil ~= config.Des and "" ~= config.Des then
        lines[#lines + 1] = config.Des
      else
        for _, attr in ipairs(entry.attrList or {}) do
          local path
          if attr.Type == CONST.BagTips.ValueType.attr then
            path = {[attr.Type] = {attr.ID, (attr.Value or 0) * (entry.decayRatio or 1)}}
          else
            path = {[attr.Type] = {attr.ID}}
          end
          local list = CardGrowthModel:GetDesListByPathId(path, card)
          if nil ~= list and nil ~= list[1] then
            lines[#lines + 1] = list[1]
          end
        end
      end
    end
    return table.concat(lines, "\n")
  end

  local function qualityName(name, quality)
    local color = BagTypeEnum.EquipSkillTitleColor[quality] or "#5A688B"
    return StringUtil.Format("<color={0}>{1}</color>", color, name)
  end

  local function sections(entries)
    local good, rest = {}, {}
    for index, entry in ipairs(entries) do
      local list = entry.recommended and good or rest
      entry.order = index
      list[#list + 1] = entry
    end
    table.sort(rest, function(a, b)
      if (a.quality or 0) ~= (b.quality or 0) then
        return (a.quality or 0) > (b.quality or 0)
      end
      return a.order < b.order
    end)
    for _, entry in ipairs(rest) do
      good[#good + 1] = entry
    end
    return good
  end

  function M.CardEntries(row, shownCard, preset, onDone, rows)
    local taken = {}
    for _, other in ipairs(rows or {}) do
      local choice = other.choice
      if other.key ~= row.key and nil ~= choice and nil ~= choice.entry then
        taken[tostring(choice.entry.uuid)] = true
      end
      if other.key ~= row.key and "table" == type(other.mode) and nil ~= other.current and tostring(other.current.uuid) == other.mode.u then
        taken[other.mode.u] = true
      end
    end
    local scores, where = {}, {}
    for _, other in ipairs(row.elsewhere or {}) do
      scores[other.card] = other.score
      where[other.card] = StringUtil.Format(TEXT.cardRow, M.SlotName(other.from.slot), other.from.hole)
    end
    for _, option in ipairs(row.options) do
      scores[option.entry.card] = option.score
    end
    if nil ~= row.current then
      scores[row.current] = row.currentScore or 0
    end
    local entries, seen = {}, {}
    local function add(card)
      if nil == card or seen[card] or taken[tostring(card.uuid)] then
        return
      end
      seen[card] = true
      local item = ItemConfig[card.item_id] or {}
      local config = CardConfig[card.item_id] or {}
      entries[#entries + 1] = {
        card = card, icon = item.Icon, art = config.Painting, title = qualityName(item.Name or tostring(card.item_id), item.Quality),
        note = card == row.current and TEXT.equipped or where[card] or TEXT.inBag, desc = cardLines(card), current = card == shownCard,
        recommended = (scores[card] or 0) > 0, quality = item.Quality,
        onPick = function()
          preset.c[row.key] = {u = tostring(card.uuid)}
          M.Save()
          onDone()
        end}
    end
    add(shownCard)
    add(row.current)
    for _, option in ipairs(row.options) do
      add(option.entry.card)
    end
    for _, other in ipairs(row.elsewhere or {}) do
      add(other.card)
    end
    return sections(entries)
  end

  function M.SkillEntries(row, shownId, preset, onDone, ctx, rows)
    local families = M.Families(ctx)
    local blocked = {}
    for _, other in ipairs(rows or {}) do
      if other.key ~= row.key and "auto" ~= other.mode and nil ~= other.choice then
        for group in pairs(stuntGroups(other.choice.ids)) do
          blocked[group] = true
        end
      end
    end
    local entries, seen = {}, {}
    for _, option in ipairs(row.options) do
      for _, id in ipairs(option.ids) do
        local config = StuntAttributeLibraryConfig[id]
        if not seen[id] and nil ~= config and not blocked[config.StuntGroup] then
          seen[id] = true
          local info = BagMainModel:GetEquipStuntDesByStuntId(id)
          local entry = {
            icon = config.StuntIcon, art = config.StuntIcon,
            title = qualityName(StringUtil.Format("{0} Lv.{1}", config.StuntName, config.StuntLevel), config.StuntColor),
            note = option.current and TEXT.equipped or TEXT.inBag, desc = info and info.des or TEXT.noneDesc, current = id == shownId,
            recommended = stuntValue(id, families) > 0,
            onPick = function()
              preset.s[row.key] = {t = id}
              M.Save()
              onDone()
            end}
          if entry.current then
            table.insert(entries, 1, entry)
          else
            entries[#entries + 1] = entry
          end
        end
      end
    end
    return sections(entries)
  end

  local function buildPage(host)
    local ui, K = host.ui, host.kit
    local pageObject, pageRect = host.object, host.rect
    local List_string = System.Collections.Generic.List_string
    local TextAnchor = K.TextAnchor
    local canvasGroupType = typeof(UnityEngine.CanvasGroup)
    local COLUMN = {0, 810}
    local CENTER = {-397, 397}
    local ROW = 96

    local DropRow = class("BRTNWPresetDropRow", BaseUI)

    local function bestFit(text)
      if nil ~= text then
        text.resizeTextMaxSize = text.fontSize
        text.resizeTextMinSize = math.floor(text.fontSize * 0.55)
        text.resizeTextForBestFit = true
      end
    end

    function DropRow:OnInit()
      self.dropDown:SetTextStateColor(textColors[1], textColors[2])
      self:AddButtonListener(self.dropBtn, function()
        self.dropDown:Show()
      end)
      bestFit(self.dropDown.captionText)
      bestFit(self.dropDown.itemText)
      local go, rect = K.node("BRTNWPresetIcon", self.m_GameObject.transform)
      rect.anchorMin = Vector2.New(0.5, 0.5)
      rect.anchorMax = Vector2.New(0.5, 0.5)
      rect.pivot = Vector2.New(0.5, 0.5)
      rect.anchoredPosition = Vector2.New(-331, 0)
      self.iconRect = rect
      self.icon = K.Core.GetOrAddComponent(go, K.imageType)
      self.icon.raycastTarget = false
      self.textRect = self.text.rectTransform
      self.textHome = self.textRect.anchoredPosition
      self.defaultIconObj:SetActive(false)
      self.tipsBtnObj:SetActive(false)
    end

    function DropRow:Fill(label, iconName, labels, selected, onChange)
      self.text.text = label
      K.fitImage(self.icon, self.iconRect, iconName, 64)
      local shift = (nil ~= iconName and "" ~= iconName) and 44 or 0
      self.textRect.anchoredPosition = Vector2.New(self.textHome.x + shift, self.textHome.y)
      self.dropDown.onValueChanged:RemoveAllListeners()
      self.dropDown:ClearOptions()
      local list = List_string()
      for _, text in ipairs(labels) do
        list:Add(text)
      end
      self.dropDown:AddOptions(list)
      self.dropDown:SetSelectedIndex(math.max(0, (selected or 1) - 1))
      self.dropDown.onValueChanged:AddListener(function(index)
        onChange(index + 1)
      end)
    end

    local natives = {pools = {}, used = {}}
    local prefabs = {drop = {"SettingDropItem", DropRow}, tags = {"MonsterTagComponent"}}

    local function native(kind, centerX, top)
      natives.used[kind] = (natives.used[kind] or 0) + 1
      natives.pools[kind] = natives.pools[kind] or {}
      local made = natives.pools[kind][natives.used[kind]]
      if nil == made then
        local spec = prefabs[kind]
        made = ui:CreateUI(spec[1], pageObject, nil, spec[2])
        if nil == made then
          error(spec[1] .. " prefab is not available")
        end
        natives.pools[kind][natives.used[kind]] = made
      end
      made.m_GameObject:SetActive(true)
      local rect = made.m_GameObject:GetComponent(K.rectType)
      rect.anchorMin = Vector2.New(0.5, 1)
      rect.anchorMax = Vector2.New(0.5, 1)
      rect.pivot = Vector2.New(0.5, 1)
      rect.anchoredPosition = Vector2.New(centerX, -top)
      local group = made.m_GameObject:GetComponent(canvasGroupType)
      if nil ~= group then
        group.alpha = 1
      end
      return made
    end

    local layer = K.layer(pageObject.transform)
    local skillWindow

    local function badge(x, y, boxSize)
      layer:label(x, y, boxSize, boxSize, "+", 72, C.white, TextAnchor.MiddleCenter, false, true)
    end

    local function closeSkillWindow()
      if nil ~= skillWindow then
        skillWindow.root:SetActive(false)
      end
    end

    local function ensureSkillWindow()
      if nil ~= skillWindow then
        return skillWindow
      end
      local win = {}
      local root, rootRect = K.node("BRTNW_PresetSkillWindow", host.root)
      K.centered(rootRect, 0, 0)
      win.root = root
      local dimGo, dimRect = K.node("Dim", root.transform)
      K.centered(dimRect, 6000, 4000)
      local dim = K.Core.GetOrAddComponent(dimGo, K.shapeType)
      dim.color = W.dim
      dim.raycastTarget = true
      K.blocker(dimGo, closeSkillWindow)
      local frameGo, frameRect = K.node("Window", root.transform)
      K.centered(frameRect, 1560, 900)
      local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
      frame.color = W.window
      frame.raycastTarget = true
      K.blocker(frameGo)
      win.body = K.layer(frameGo.transform)
      local contentGo, contentRect = K.scroll(frameGo.transform, 30, 125, 560, 750)
      win.contentRect = contentRect
      win.list = K.layer(contentGo.transform)
      skillWindow = win
      return win
    end

    local drawSkillWindow

    drawSkillWindow = function(win)
      local entries, picked = win.entries, win.picked
      local body = win.body
      body:begin()
      body:box(nil, 0, 0, 1560, 100, W.accent)
      body:label(0, 0, 1560, 100, win.title, 40, C.white, TextAnchor.MiddleCenter)
      body:box("close", 1460, 0, 100, 100, C.clear, closeSkillWindow)
      body:label(1460, 0, 100, 100, "X", 48, C.white, TextAnchor.MiddleCenter)
      body:box(nil, 620, 125, 910, 750, W.panel)
      local entry = entries[picked]
      if nil == entry then
        body:label(660, 165, 830, 80, win.empty, 32, W.grey)
      end
      if nil ~= entry then
        body:picture(650, 160, 300, entry.art or entry.icon)
        body:label(980, 160, 520, 64, entry.title, 44, W.dark, TextAnchor.MiddleLeft, true)
        body:label(980, 226, 520, 44, entry.note, 28, W.grey)
        body:box(nil, 980, 290, 510, 2, W.line)
        body:label(980, 305, 520, 50, TEXT.effect, 32, W.dark)
        body:label(980, 360, 520, 380, entry.desc, 30, W.dark, TextAnchor.UpperLeft)
        local chosen = entry.current
        body:box("select", 1180, 755, 320, 96, chosen and W.grey or W.accent, function()
          closeSkillWindow()
          entry.onPick()
        end)
        body:label(1180, 755, 320, 96, chosen and TEXT.selected or TEXT.select, 38, C.white, TextAnchor.MiddleCenter)
      end
      body:finish()
      local list = win.list
      list:begin()
      local y = 0
      local section
      for index, item in ipairs(entries) do
        if item.recommended ~= section then
          section = item.recommended
          list:label(22, y, 520, 56, section and TEXT.recommended or TEXT.others, 28, W.grey)
          y = y + 56
        end
        local isPicked = index == picked
        list:box("skillOption", 0, y, 560, 120, isPicked and W.picked or C.clear, function()
          win.picked = index
          xpcall(function()
            drawSkillWindow(win)
          end, function(err)
            BRTNW.Log("BOSS_PRESETS_PANEL " .. debug.traceback(err))
          end)
        end)
        if isPicked then
          list:box(nil, 0, y, 8, 120, W.accent)
        end
        list:picture(22, y + 12, 96, item.icon)
        list:label(134, y + 14, 410, 50, item.title, 30, W.dark, TextAnchor.MiddleLeft, true)
        list:label(134, y + 64, 410, 40, item.note, 24, W.grey, TextAnchor.MiddleLeft, true)
        list:box(nil, 14, y + 119, 532, 1, W.line)
        y = y + 120
      end
      list:finish()
      win.contentRect.sizeDelta = Vector2.New(0, y)
    end

    local function openSkillWindow(titleText, entries, emptyText)
      local win = ensureSkillWindow()
      win.title, win.entries, win.empty = titleText, entries, emptyText
      win.picked = 1
      for index, entry in ipairs(entries) do
        if entry.current then
          win.picked = index
        end
      end
      win.root:SetActive(true)
      win.root.transform:SetAsLastSibling()
      win.contentRect.anchoredPosition = Vector2.New(0, 0)
      drawSkillWindow(win)
    end

    local runeWindow
    local function closeRuneWindow()
      if nil ~= runeWindow then
        runeWindow.root:SetActive(false)
      end
    end

    local function ensureRuneWindow()
      if nil ~= runeWindow then
        return runeWindow
      end
      local win = {}
      local root, rootRect = K.node("BRTNW_PresetRuneWindow", host.root)
      K.centered(rootRect, 0, 0)
      win.root = root
      local dimGo, dimRect = K.node("Dim", root.transform)
      K.centered(dimRect, 6000, 4000)
      local dim = K.Core.GetOrAddComponent(dimGo, K.shapeType)
      dim.color = W.dim
      dim.raycastTarget = true
      K.blocker(dimGo, closeRuneWindow)
      local frameGo, frameRect = K.node("Window", root.transform)
      K.centered(frameRect, 1000, 820)
      local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
      frame.color = W.window
      frame.raycastTarget = true
      K.blocker(frameGo)
      win.body = K.layer(frameGo.transform)
      local contentGo, contentRect = K.scroll(frameGo.transform, 30, 125, 940, 650)
      win.contentRect = contentRect
      win.list = K.layer(contentGo.transform)
      runeWindow = win
      return win
    end

    local function drawRuneWindow(win)
      local body, list = win.body, win.list
      body:begin()
      body:box(nil, 0, 0, 1000, 100, W.accent)
      body:label(0, 0, 1000, 100, TEXT.runeTitle, 40, C.white, TextAnchor.MiddleCenter)
      body:box("close", 900, 0, 100, 100, C.clear, closeRuneWindow)
      body:label(900, 0, 100, 100, "X", 48, C.white, TextAnchor.MiddleCenter)
      if 0 == win.liveCount then
        body:label(40, 760, 920, 40, TEXT.runeUnavailable, 24, W.grey, TextAnchor.MiddleLeft, true)
      end
      body:finish()
      list:begin()
      local y = 0
      for _, item in ipairs(win.options or {}) do
        local picked = item.name == win.current
        list:box("runeOption", 0, y, 940, 94, picked and W.picked or C.clear, function()
          M.SetRune(win.key, item.name)
          closeRuneWindow()
          if type(win.onDone) == "function" then
            win.onDone()
          end
        end)
        if picked then
          list:box(nil, 0, y, 8, 94, W.accent)
        end
        local labelText = item.label or item.name
        if item.missing then
          labelText = labelText .. " " .. TEXT.runeMissing
        end
        if nil == item.name then
          labelText = TEXT.runeNone
        end
        list:label(36, y, 860, 94, labelText, 34, picked and W.accent or W.dark,
          TextAnchor.MiddleLeft, true)
        list:box(nil, 14, y + 93, 910, 1, W.line)
        y = y + 94
      end
      list:finish()
      win.contentRect.sizeDelta = Vector2.New(0, math.max(y, 1))
    end

    local function openRuneWindow(key, onDone)
      local win = ensureRuneWindow()
      win.key = key
      win.current = M.Rune(key)
      win.onDone = onDone
      local options, seen = {}, {}
      local liveCount = 0
      local ok, names = pcall(function()
        if type(M.RunePresets) == "function" then
          return M.RunePresets()
        end
        return nil
      end)
      if ok and type(names) == "table" then
        for _, value in ipairs(names) do
          local name = tostring(value or "")
          if "" ~= name and not seen[name] then
            seen[name] = true
            liveCount = liveCount + 1
            options[#options + 1] = {name = name, label = name}
          end
        end
      end
      win.liveCount = liveCount
      local list = {{name = nil}}
      for _, option in ipairs(options) do
        list[#list + 1] = option
      end
      if nil ~= win.current and not seen[win.current] then
        list[#list + 1] = {name = win.current, label = win.current, missing = true}
      end
      win.options = list
      win.root:SetActive(true)
      win.root.transform:SetAsLastSibling()
      win.contentRect.anchoredPosition = Vector2.New(0, 0)
      drawRuneWindow(win)
    end

    local ammoWindow
    local function closeAmmoWindow()
      if nil ~= ammoWindow then
        ammoWindow.root:SetActive(false)
      end
    end

    local function ensureAmmoWindow()
      if nil ~= ammoWindow then
        return ammoWindow
      end
      local win = {}
      local root, rootRect = K.node("BRTNW_PresetAmmoWindow", host.root)
      K.centered(rootRect, 0, 0)
      win.root = root
      local dimGo, dimRect = K.node("Dim", root.transform)
      K.centered(dimRect, 6000, 4000)
      local dim = K.Core.GetOrAddComponent(dimGo, K.shapeType)
      dim.color = W.dim
      dim.raycastTarget = true
      K.blocker(dimGo, closeAmmoWindow)
      local frameGo, frameRect = K.node("Window", root.transform)
      K.centered(frameRect, 1000, 820)
      local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
      frame.color = W.window
      frame.raycastTarget = true
      K.blocker(frameGo)
      win.body = K.layer(frameGo.transform)
      local contentGo, contentRect = K.scroll(frameGo.transform, 30, 125, 940, 650)
      win.contentRect = contentRect
      win.list = K.layer(contentGo.transform)
      ammoWindow = win
      return win
    end

    local function drawAmmoWindow(win)
      local body, list = win.body, win.list
      body:begin()
      body:box(nil, 0, 0, 1000, 100, W.accent)
      body:label(0, 0, 1000, 100, TEXT.ammoTitle, 40, C.white, TextAnchor.MiddleCenter)
      body:box("close", 900, 0, 100, 100, C.clear, closeAmmoWindow)
      body:label(900, 0, 100, 100, "X", 48, C.white, TextAnchor.MiddleCenter)
      body:finish()
      list:begin()
      local items = win.items or {}
      local tiles = {
        {itemId = nil, name = TEXT.ammoKeep, icon = nil},
        {itemId = AMMO_NONE, name = TEXT.ammoNone, icon = nil},
      }
      for _, item in ipairs(items) do
        tiles[#tiles + 1] = item
      end
      local cols = 4
      local cellW, cellH, gapX, gapY = 220, 170, 15, 14
      local startX = 10
      local y = 0
      for index, item in ipairs(tiles) do
        local col = (index - 1) % cols
        local row = math.floor((index - 1) / cols)
        local x = startX + col * (cellW + gapX)
        local ty = row * (cellH + gapY)
        local picked
        if nil == item.itemId then
          picked = nil == win.current
        else
          picked = tostring(item.itemId) == tostring(win.current)
        end
        list:box("ammoOption", x, ty, cellW, cellH, picked and W.picked or W.panel, function()
          M.SetAmmo(win.key, item.itemId)
          closeAmmoWindow()
          if type(win.onDone) == "function" then
            win.onDone()
          end
        end)
        if picked then
          list:box(nil, x, ty, 8, cellH, W.accent)
        end
        if nil ~= item.icon and "" ~= item.icon then
          list:picture(x + 55, ty + 12, 110, item.icon)
          list:label(x + 6, ty + 122, cellW - 12, 40, item.name or tostring(item.itemId),
            22, W.dark, TextAnchor.MiddleCenter, true)
        else
          list:label(x + 6, ty + 12, cellW - 12, cellH - 24, item.name or TEXT.ammoKeep,
            30, W.dark, TextAnchor.MiddleCenter, true)
        end
        y = ty + cellH
      end
      if 0 == #items then
        list:label(20, y + 10, 900, 60, TEXT.ammoEmpty, 30, W.grey, TextAnchor.MiddleLeft, true)
        y = y + 80
      end
      list:finish()
      win.contentRect.sizeDelta = Vector2.New(0, math.max(y, 1))
    end

    local function openAmmoWindow(key, onDone)
      local win = ensureAmmoWindow()
      win.key = key
      win.current = M.Ammo(key)
      win.onDone = onDone
      local ok, items = pcall(M.AmmoOptions)
      win.items = ok and "table" == type(items) and items or {}
      win.root:SetActive(true)
      win.root.transform:SetAsLastSibling()
      win.contentRect.anchoredPosition = Vector2.New(0, 0)
      drawAmmoWindow(win)
    end

    local browse = {c = 1, b = 1}
    local refresh
    local function safeRefresh()
      local ok, err = xpcall(refresh, debug.traceback)
      if not ok then
        BRTNW.Log("BOSS_PRESETS_PANEL " .. tostring(err))
      end
    end

    local function header(cat, content, contentIndex, bossIndex, ctx, y)
      local contentLabels = {}
      for _, c in ipairs(cat.contents) do
        contentLabels[#contentLabels + 1] = c.label
      end
      native("drop", CENTER[1], y):Fill(TEXT.content, content and content.icon, contentLabels, contentIndex, function(index)
        browse = {c = index, b = 1}
        safeRefresh()
      end)
      local bossLabels = {}
      for _, b in ipairs(content and content.bosses or {}) do
        bossLabels[#bossLabels + 1] = b.label
      end
      if 0 == #bossLabels then
        bossLabels[1] = TEXT.noBoss
      end
      native("drop", CENTER[2], y):Fill(TEXT.boss, M.BossIcon(content and content.bosses[bossIndex]), bossLabels, bossIndex, function(index)
        browse.b = index
        safeRefresh()
      end)
      y = y + ROW
      if nil ~= ctx then
        native("tags", CENTER[2], y + 14):SetTagWithTypes(ctx.race, ctx.element, ctx.body)
      end
      return y + ROW
    end

    local function section(text, y)
      layer:label(10, y, 1200, 64, text, 44, C.white)
      return y + 70
    end

    local function absorbQualityName(quality)
      local ok, name = pcall(function()
        local text = BagTypeEnum and BagTypeEnum.QualityTex and BagTypeEnum.QualityTex[quality]
        return text and GameTextConfig and GameTextConfig[text] and GameTextConfig[text].Value or nil
      end)
      if ok and name and "" ~= tostring(name) then
        return tostring(name)
      end
      return "Q" .. tostring(quality)
    end

    local function absorbMoveTrait(list, index, delta)
      local groups, at, pos = {}, nil, nil
      for n, item in ipairs(list) do
        local key, tied = entryOfTrait(item)
        if not tied or 0 == #groups then
          groups[#groups + 1] = {}
        end
        local group = groups[#groups]
        group[#group + 1] = key
        if n == index then
          at, pos = #groups, #group
        end
      end
      if nil == at then
        return
      end
      local group = groups[at]
      local other = pos + delta
      if other >= 1 and other <= #group then
        group[pos], group[other] = group[other], group[pos]
      else
        local target = at + delta
        if target < 1 or target > #groups then
          return
        end
        groups[at], groups[target] = groups[target], groups[at]
      end
      local n = 0
      for _, items in ipairs(groups) do
        for k, key in ipairs(items) do
          n = n + 1
          list[n] = 1 == k and key or ("=" .. key)
        end
      end
    end

    local absorbPlanner
    local drawAbsorbPlanner
    local drawTemplates

    local function uniqueTemplateName(base)
      local used = {}
      for _, item in ipairs(M.AbsorbTemplates()) do
        used[item.name] = true
      end
      local root = tostring(base or "Template")
      local function build(suffix)
        local text = root
        if #text + #suffix > k_MaxTemplateNameLen then
          text = string.sub(text, 1, math.max(1, k_MaxTemplateNameLen - #suffix))
        end
        return text .. suffix
      end
      local name = build(" copy")
      local n = 2
      while used[name] do
        name = build(" copy" .. tostring(n))
        n = n + 1
      end
      return name
    end

    local function closeAbsorbPlanner()
      if nil ~= absorbPlanner then
        absorbPlanner.root:SetActive(false)
      end
    end

    local function ensureAbsorbPlanner()
      if nil ~= absorbPlanner then
        return absorbPlanner
      end
      local p = {slotKey = "4", mode = "list"}
      local root, rootRect = K.node("BRTNW_PresetAbsorbPlanner", host.root)
      K.centered(rootRect, 0, 0)
      p.root = root
      local dimGo, dimRect = K.node("Dim", root.transform)
      K.centered(dimRect, 6000, 4000)
      local dim = K.Core.GetOrAddComponent(dimGo, K.shapeType)
      dim.color = W.dim
      dim.raycastTarget = true
      K.blocker(dimGo, function()
        p.close()
      end)
      local frameGo, frameRect = K.node("Window", root.transform)
      K.centered(frameRect, 1720, 1000)
      local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
      frame.color = dracula().bg
      frame.raycastTarget = true
      K.blocker(frameGo)
      p.chrome = K.layer(frameGo.transform)
      local listGo, listRect, _, listScroll = K.scroll(frameGo.transform, 380, 210, 1010, 620)
      p.list = K.layer(listGo.transform)
      p.listRect, p.listScroll = listRect, listScroll
      local D = dracula()
      local tplRoot, tplRect = K.node("Templates", root.transform)
      K.centered(tplRect, 0, 0)
      p.tplRoot = tplRoot
      local tplDimGo, tplDimRect = K.node("Dim", tplRoot.transform)
      K.centered(tplDimRect, 6000, 4000)
      local tplDim = K.Core.GetOrAddComponent(tplDimGo, K.shapeType)
      tplDim.color = W.dim
      tplDim.raycastTarget = true
      K.blocker(tplDimGo, function()
        p.closeTemplates()
      end)
      local tplFrameGo, tplFrameRect = K.node("Window", tplRoot.transform)
      K.centered(tplFrameRect, 1120, 960)
      local tplFrame = K.Core.GetOrAddComponent(tplFrameGo, K.shapeType)
      tplFrame.color = D.bg
      tplFrame.raycastTarget = true
      K.blocker(tplFrameGo)
      p.tplLayer = K.layer(tplFrameGo.transform)
      local fieldGo, fieldRect = K.node("TemplateNameField", tplFrameGo.transform)
      fieldRect.anchorMin = Vector2.New(0, 1)
      fieldRect.anchorMax = Vector2.New(0, 1)
      fieldRect.pivot = Vector2.New(0, 1)
      fieldRect.sizeDelta = Vector2.New(1000, 72)
      fieldRect.anchoredPosition = Vector2.New(60, -180)
      local fieldBg = K.Core.GetOrAddComponent(fieldGo, K.imageType)
      fieldBg.color = D.current
      fieldBg.raycastTarget = true
      local textGo, textRect = K.node("Text", fieldGo.transform)
      textRect.anchorMin = Vector2.New(0, 0)
      textRect.anchorMax = Vector2.New(1, 1)
      textRect.offsetMin = Vector2.New(18, 6)
      textRect.offsetMax = Vector2.New(-18, -6)
      local text = K.Core.GetOrAddComponent(textGo, K.textType)
      text.localizationKey = 2147483646
      text.font = K.font
      text.fontSize = 30
      text.color = D.fg
      text.alignment = K.TextAnchor.MiddleLeft
      text.supportRichText = false
      text.raycastTarget = false
      text.text = ""
      local phGo, phRect = K.node("Placeholder", fieldGo.transform)
      phRect.anchorMin = Vector2.New(0, 0)
      phRect.anchorMax = Vector2.New(1, 1)
      phRect.offsetMin = Vector2.New(18, 6)
      phRect.offsetMax = Vector2.New(-18, -6)
      local placeholder = K.Core.GetOrAddComponent(phGo, K.textType)
      placeholder.localizationKey = 2147483646
      placeholder.font = K.font
      placeholder.fontSize = 30
      placeholder.color = D.comment
      placeholder.alignment = K.TextAnchor.MiddleLeft
      placeholder.supportRichText = false
      placeholder.raycastTarget = false
      placeholder.text = TEXT.templateName
      local field = K.Core.GetOrAddComponent(fieldGo, K.inputType)
      field.textComponent = text
      field.placeholder = placeholder
      pcall(function()
        field.characterLimit = k_MaxTemplateNameLen
      end)
      field.text = ""
      pcall(function()
        field.onValueChanged:AddListener(function(value)
          if nil ~= p.tplState then
            p.tplState.name = tostring(value or "")
          end
        end)
      end)
      p.tplFieldGo, p.tplFieldRect, p.tplInput = fieldGo, fieldRect, field
      p.tplState = {mode = "list", editIndex = nil, name = "", error = ""}
      p.tplRoot:SetActive(false)
      fieldGo:SetActive(false)
      p.tplRoot.transform:SetAsLastSibling()
      function p.openTemplates()
        p.tplState.mode = "list"
        p.tplState.editIndex = nil
        p.tplState.name = ""
        p.tplState.error = ""
        p.tplFieldGo:SetActive(false)
        p.tplRoot:SetActive(true)
        p.tplRoot.transform:SetAsLastSibling()
        p.drawTemplates()
      end
      function p.closeTemplates()
        p.tplRoot:SetActive(false)
        p.tplFieldGo:SetActive(false)
      end
      p.drawTemplates = function()
        drawTemplates(p)
      end
      function p.close()
        p.closeTemplates()
        closeAbsorbPlanner()
      end
      function p.setMode(mode)
        p.mode = mode
        p.listRect.anchoredPosition = Vector2.New(0, 0)
        pcall(function()
          p.listScroll:StopMovement()
        end)
        p.draw()
      end
      function p.save()
        M.SetAbsorb(p.key, p.draft)
        p.close()
        safeRefresh()
      end
      p.draw = function()
        drawAbsorbPlanner(p)
      end
      absorbPlanner = p
      return p
    end

    drawTemplates = function(p)
      local L = p.tplLayer
      local D = dracula()
      local TA = TextAnchor
      local st = p.tplState
      local function addBtn(roleName, x, y, w, h, label, bg, fg, onClick, size)
        L:box(roleName, x, y, w, h, bg, onClick)
        L:label(x, y, w, h, label, size or 28, fg or D.fg, TA.MiddleCenter, true)
      end
      local function nameError(err)
        if "name required" == err then
          return TEXT.templateNameRequired
        elseif "max templates" == err then
          return TEXT.templateFull
        elseif "name exists" == err then
          return TEXT.templateNameExists
        end
        return tostring(err)
      end
      local function activateField()
        p.tplFieldGo:SetActive(true)
        pcall(function()
          p.tplInput.text = st.name or ""
        end)
        pcall(function()
          p.tplInput:ActivateInputField()
        end)
      end
      L:begin()
      L:box(nil, 0, 0, 1120, 90, D.current)
      L:box(nil, 0, 84, 1120, 6, D.purple)
      L:label(0, 0, 1120, 90, TEXT.templatesTitle, 40, D.pink, TA.MiddleCenter)
      addBtn("templateClose", 1030, 0, 90, 90, "X", C.clear, D.red, function()
        p.closeTemplates()
      end, 44)
      if "list" == st.mode then
        p.tplFieldGo:SetActive(false)
        local items = M.AbsorbTemplates()
        if 0 == #items then
          L:label(40, 150, 1040, 80, TEXT.templateEmpty, 32, D.comment, TA.MiddleCenter)
        else
          for index, item in ipairs(items) do
            local rowY = 110 + (index - 1) * 68
            L:box(nil, 20, rowY, 1080, 60, D.current)
            L:label(40, rowY, 640, 60, tostring(item.name), 28, D.fg, TA.MiddleLeft, true)
            addBtn("templateUse:" .. index, 700, rowY + 5, 160, 50, TEXT.templateUse, D.green, D.bg, function()
              local tpl = M.AbsorbTemplateAt(index)
              if nil == tpl then
                return
              end
              p.draft = normalizeAbsorb(tpl.plan) or absorbDefaults()
              p.mode = "list"
              p.closeTemplates()
              p.draw()
            end, 26)
            addBtn("templateDelete:" .. index, 880, rowY + 5, 200, 50, TEXT.templateDelete, D.red, D.bg, function()
              M.DeleteAbsorbTemplate(index)
              st.error = ""
              p.drawTemplates()
            end, 26)
          end
        end
        local full = #items >= k_MaxAbsorbTemplates
        addBtn("templateSaveCurrent", 40, 815, 360, 70, TEXT.templateSave,
          full and D.comment or D.purple, D.bg, function()
            if full then
              st.error = TEXT.templateFull
              p.drawTemplates()
              return
            end
            st.mode = "save"
            st.editIndex = nil
            st.name = ""
            st.error = ""
            activateField()
            p.drawTemplates()
          end, 28)
        L:label(420, 815, 620, 70, tostring(#items) .. "/" .. tostring(k_MaxAbsorbTemplates),
          26, D.comment, TA.MiddleLeft)
        if "" ~= tostring(st.error or "") then
          L:label(40, 892, 1040, 42, tostring(st.error), 26, D.red, TA.MiddleLeft, true)
        end
      else
        local isCopy = "copy" == st.mode
        L:label(40, 112, 1040, 54, isCopy and "Copy template - enter a new name" or TEXT.templateSave,
          32, D.fg, TA.MiddleLeft, true)
        p.tplFieldGo:SetActive(true)
        if "" ~= tostring(st.error or "") then
          L:label(40, 300, 1040, 44, tostring(st.error), 26, D.red, TA.MiddleLeft, true)
        end
        addBtn("templateNameOk", 320, 360, 220, 70, TEXT.templateSaveOk, D.green, D.bg, function()
          local name = ""
          pcall(function()
            name = p.tplInput.text or ""
          end)
          if "" == name then
            name = st.name or ""
          end
          local result, err
          if isCopy then
            result, err = M.CopyAbsorbTemplate(st.editIndex, name)
          else
            result, err = M.SaveAbsorbTemplate(name, p.draft)
          end
          if nil == result then
            st.error = nameError(err)
            p.drawTemplates()
            return
          end
          st.mode = "list"
          st.editIndex = nil
          st.name = ""
          st.error = ""
          p.tplFieldGo:SetActive(false)
          p.drawTemplates()
        end, 28)
        addBtn("templateNameCancel", 570, 360, 220, 70, TEXT.templateCancel, D.current, D.fg, function()
          st.mode = "list"
          st.editIndex = nil
          st.name = ""
          st.error = ""
          p.tplFieldGo:SetActive(false)
          p.drawTemplates()
        end, 28)
      end
      L:finish()
      if not p.tplFieldGo.activeSelf then
        p.tplFieldGo:SetActive(false)
      else
        p.tplFieldGo.transform:SetAsLastSibling()
      end
    end

    local function currentAbsorbSlotKey()
      local auto = BRTNW.ApocalypseAuto
      local id
      local ok, value = pcall(function()
        return tonumber(SkyStarModel.currentEditSlotId)
      end)
      if ok then
        id = value
      end
      if nil == id or id < 4 or id > 10 then
        id = 4
      end
      if type(auto) == "table" and type(auto.SlotKey) == "function" then
        local okKey, slotKey = pcall(auto.SlotKey, id)
        if okKey and nil ~= slotKey then
          for _, allowed in ipairs(ABSORB_SLOTS) do
            if allowed == tostring(slotKey) then
              return allowed
            end
          end
        end
      end
      return tostring(id)
    end

    local function openAbsorbPlanner(key)
      local p = ensureAbsorbPlanner()
      p.closeTemplates()
      p.key = key
      p.draft = M.AbsorbDraft(key)
      p.slotKey = currentAbsorbSlotKey()
      p.mode = "list"
      p.root:SetActive(true)
      p.root.transform:SetAsLastSibling()
      p.listRect.anchoredPosition = Vector2.New(0, 0)
      pcall(function()
        p.listScroll:StopMovement()
      end)
      p.draw()
    end

    drawAbsorbPlanner = function(p)
      local auto = BRTNW.ApocalypseAuto
      local hasCatalog = type(auto) == "table" and type(auto.Catalog) == "function"
      local L, R = p.chrome, p.list
      local draft = p.draft
      local D = dracula()
      local WIDTH = 1720
      local TA = TextAnchor
      local function addButton(target, roleName, x, y, width, height, label, bg, fg, onClick, size)
        target:box(roleName, x, y, width, height, bg, onClick)
        target:label(x, y, width, height, label, size or 28, fg or D.fg, TA.MiddleCenter, true)
      end
      local function showHelp(text)
        if nil ~= text and "" ~= tostring(text) then
          pcall(CommonTipController.ShowCommonTips, CommonTipController, text)
        end
      end
      L:begin()
      R:begin()
      L:box(nil, 0, 0, WIDTH, 90, D.current)
      L:box(nil, 0, 84, WIDTH, 6, D.purple)
      L:label(0, 0, WIDTH, 90, TEXT.absorbPlan, 40, D.pink, TA.MiddleCenter)
      addButton(L, "absorbPlannerHelp", 0, 0, 110, 90, "?", C.clear, D.cyan, function()
        showHelp(TEXT.absorbHelp)
      end, 38)
      addButton(L, "absorbPlannerClose", WIDTH - 90, 0, 90, 90, "X", C.clear, D.red, function()
        p.close()
      end, 44)
      L:label(380, 128, 1010, 60, hasCatalog and TEXT.absorbPlanHint or TEXT.absorbUnavailable, 27, D.cyan, TA.MiddleLeft, true)

      for index, slotKey in ipairs(ABSORB_SLOTS) do
        local picked = slotKey == p.slotKey
        local name = slotKey
        if type(auto) == "table" and type(auto.SlotName) == "function" then
          local okName, value = pcall(auto.SlotName, slotKey)
          if okName and value and "" ~= tostring(value) then
            name = tostring(value)
          end
        end
        addButton(L, "absorbSlot:" .. slotKey, 40, 120 + (index - 1) * 92, 300, 80, name,
          picked and D.purple or D.current, picked and D.bg or D.fg, function()
            p.slotKey = slotKey
            p.setMode("list")
          end, 30)
      end
      addButton(L, "absorbTemplates", 40, 860, 300, 80, TEXT.templates, D.cyan, D.bg, function()
        xpcall(function()
          p.openTemplates()
        end, function(err)
          BRTNW.Log("BOSS_PRESETS_ABSORB_TEMPLATES " .. debug.traceback(err))
        end)
      end, 30)

      if type(draft.q) ~= "table" then
        draft.q = {}
        for _, quality in ipairs(ABSORB_QUALITIES) do
          draft.q[tostring(quality)] = true
        end
      end
      local qstate = draft.q
      L:label(1430, 120, 260, 60, TEXT.absorbTraits, 30, D.cyan, TA.MiddleLeft, true)
      local function qualityColor(quality)
        if 2 == quality then
          return D.green
        elseif 3 == quality then
          return D.cyan
        elseif 4 == quality then
          return D.purple
        elseif 5 == quality then
          return D.orange
        end
        return D.pink
      end
      for index, quality in ipairs(ABSORB_QUALITIES) do
        local key = tostring(quality)
        local on = qstate[key] == true
        local x = 1430 + ((index - 1) % 2) * 135
        local y = 190 + math.floor((index - 1) / 2) * 70
        addButton(L, "absorbQuality:" .. quality, x, y, 125, 60, absorbQualityName(quality),
          on and D.purple or D.current, on and D.bg or qualityColor(quality), function()
            qstate[key] = not on
            p.draw()
          end, 26)
      end

      local function toggle(y, field, text, help)
        L:label(1430, y, 190, 90, text, 27, D.fg, TA.MiddleLeft, true)
        addButton(L, "absorbToggleHelp:" .. field, 1625, y + 15, 65, 60, "?", D.comment, D.fg, function()
          showHelp(help)
        end, 30)
        local on = draft[field] ~= false
        addButton(L, "absorbToggle:" .. field, 1430, y + 94, 150, 56, on and TEXT.absorbOn or TEXT.absorbOff,
          on and D.green or D.current, on and D.bg or D.fg, function()
            draft[field] = not on
            p.draw()
          end, 28)
      end
      toggle(420, "f", TEXT.absorbQualityFirst, TEXT.absorbQualityHelp)
      toggle(605, "h", TEXT.absorbReplaceHigher, TEXT.absorbReplaceHelp)
      toggle(790, "s", TEXT.absorbStellar, TEXT.absorbStellarHelp)

      local list = draft.p[p.slotKey]
      if "table" ~= type(list) then
        list = {}
        draft.p[p.slotKey] = list
      end
      local contentHeight = 80
      if "list" == p.mode then
        local entries = {}
        if type(auto) == "table" and type(auto.Levels) == "function" then
          local ok, value = pcall(auto.Levels, list)
          if ok and "table" == type(value) then
            entries = value
          end
        end
        if 0 == #entries and #list > 0 then
          local level = 0
          for index, item in ipairs(list) do
            local key, tied = entryOfTrait(item)
            tied = tied and index > 1
            if not tied then
              level = level + 1
            end
            entries[#entries + 1] = {key = key, tied = tied, level = level}
          end
        end
        if 0 == #list then
          R:label(20, 20, 970, 70, TEXT.absorbEmpty, 32, D.fg)
        end
        for index, entry in ipairs(entries) do
          local y = (index - 1) * 70
          R:box(nil, 0, y, 1010, 62, entry.tied and D.comment or D.current)
          if entry.tied then
            R:box(nil, 0, y, 8, 62, D.pink)
          end
          R:label(15, y, 60, 62, tostring(entry.level or index), 30, D.cyan, TA.MiddleCenter)
          local desc
          if type(auto) == "table" and type(auto.SkillDesc) == "function" then
            local okDesc, value = pcall(auto.SkillDesc, p.slotKey, entry.key)
            if okDesc then
              desc = value
            end
          end
          local label = entry.key
          if type(auto) == "table" and type(auto.Label) == "function" then
            local okLabel, value = pcall(auto.Label, p.slotKey, entry.key)
            if okLabel and nil ~= value and "" ~= tostring(value) then
              label = tostring(value)
            end
          end
          local textX = 85
          if nil ~= desc and "" ~= tostring(desc) then
            addButton(R, nil, 80, y + 6, 60, 50, "?", D.bg, D.cyan, function()
              showHelp(desc)
            end, 28)
            textX = 150
          end
          R:label(textX, y, 730 - textX, 62, label, 30, D.fg, TA.MiddleLeft, true)
          if index > 1 then
            local key, tied = entryOfTrait(list[index])
            addButton(R, "absorbTie", 730, y + 6, 60, 50, "=", tied and D.pink or D.bg,
              tied and D.bg or D.fg, function()
                list[index] = tied and key or ("=" .. key)
                p.draw()
              end, 30)
          end
          addButton(R, "absorbUp", 800, y + 6, 60, 50, "^", D.bg, D.fg, function()
            absorbMoveTrait(list, index, -1)
            p.draw()
          end, 30)
          addButton(R, "absorbDown", 870, y + 6, 60, 50, "v", D.bg, D.fg, function()
            absorbMoveTrait(list, index, 1)
            p.draw()
          end, 30)
          addButton(R, "absorbRemove", 940, y + 6, 60, 50, "X", D.red, D.bg, function()
            local _, wasTied = entryOfTrait(list[index])
            table.remove(list, index)
            if not wasTied and nil ~= list[index] then
              list[index] = (entryOfTrait(list[index]))
            end
            p.draw()
          end, 28)
        end
        contentHeight = math.max(#list * 70, 80)
        addButton(L, "absorbAdd", 380, 860, 280, 80, TEXT.absorbAdd, D.purple, D.bg, function()
          p.setMode("add")
        end, 32)
        addButton(L, "absorbClear", 680, 860, 220, 80, TEXT.absorbClear, D.current, D.fg, function()
          for i = #list, 1, -1 do
            list[i] = nil
          end
          p.listRect.anchoredPosition = Vector2.New(0, 0)
          p.draw()
        end, 32)
        addButton(L, "absorbDone", 1080, 860, 280, 80, TEXT.absorbDone, D.green, D.bg, function()
          p.save()
        end, 32)
      else
        local catalog = {}
        if hasCatalog then
          local okCatalog, value = pcall(auto.Catalog, p.slotKey)
          if okCatalog and "table" == type(value) then
            catalog = value
          end
        end
        local groups = catalog.groups or {}
        local byKey = catalog.byKey or {}
        local pickedList = {}
        for _, item in ipairs(list) do
          local key = entryOfTrait(item)
          pickedList[key] = true
        end
        local cols, tileW, tileH, gapX, gapY = 4, 246, 72, 8, 6
        if 0 == #groups then
          R:label(20, 20, 970, 70, TEXT.absorbEmpty, 32, D.fg)
        end
        local function pickGroup(group)
          local key = group.key
          if pickedList[key] then
            for i = #list, 1, -1 do
              local other, tied = entryOfTrait(list[i])
              if other == key then
                table.remove(list, i)
                if not tied and nil ~= list[i] then
                  list[i] = (entryOfTrait(list[i]))
                end
              end
            end
          else
            local at = #list + 1
            local rank = tonumber(group.rank) or 0
            for i, other in ipairs(list) do
              local info = byKey[entryOfTrait(other)]
              if nil ~= info and (tonumber(info.rank) or 0) > rank then
                at = i
                break
              end
            end
            while nil ~= list[at] and select(2, entryOfTrait(list[at])) do
              at = at + 1
            end
            table.insert(list, at, key)
          end
          p.draw()
        end
        local y = 0
        local groupIndex = 1
        while groupIndex <= #groups do
          local category = groups[groupIndex].category
          local section = {}
          while groupIndex <= #groups and groups[groupIndex].category == category do
            section[#section + 1] = groups[groupIndex]
            groupIndex = groupIndex + 1
          end
          local categoryConfig = SkyStarAttributeTypeTableConfig and SkyStarAttributeTypeTableConfig[category]
          R:box(nil, 0, y, 1010, 42, D.current)
          R:box(nil, 0, y, 6, 42, D.pink)
          R:label(16, y, 980, 42, categoryConfig and categoryConfig.ScreenName or "", 28, D.pink, TA.MiddleLeft, true)
          y = y + 48
          for index, group in ipairs(section) do
            local key = group.key
            local col = (index - 1) % cols
            local row = math.floor((index - 1) / cols)
            local x = col * (tileW + gapX)
            local ty = y + row * (tileH + gapY)
            local picked = pickedList[key] == true
            local color = qualityColor(tonumber(group.quality) or 0)
            R:box("absorbPick:" .. key, x, ty, tileW, tileH, picked and D.purple or D.current, function()
              pickGroup(group)
            end)
            if picked then
              R:box(nil, x, ty + tileH - 4, tileW, 4, D.pink)
            end
            R:label(x + 4, ty, tileW - 8, tileH, tostring(group.label or key), 24, picked and D.bg or color,
              TA.MiddleCenter, true)
          end
          local rows = math.ceil(#section / cols)
          y = y + rows * tileH + math.max(0, rows - 1) * gapY + 6
        end
        contentHeight = math.max(y, 80)
        addButton(L, "absorbAddDone", 380, 860, 300, 80, TEXT.absorbDone, D.green, D.bg, function()
          p.setMode("list")
        end, 32)
      end
      p.listRect.sizeDelta = Vector2.New(0, contentHeight)
      L:finish()
      R:finish()
    end

    local function absorbRow(ctx, y)
      local D = dracula()
      local plan = M.Absorb(ctx.key)
      local status = TEXT.absorbNotSet
      if nil ~= plan then
        local count = 0
        for _, list in pairs(plan.p) do
          count = count + #list
        end
        status = StringUtil.Format(TEXT.absorbConfigured, count)
      end
      layer:label(10, y, 260, ROW, TEXT.absorb, 32, C.white, TextAnchor.MiddleLeft, true)
      layer:label(280, y, 880, ROW, status, 28, nil ~= plan and D.green or C.soft, TextAnchor.MiddleLeft, true)
      layer:box("absorbConfigure", 1200, y + 12, 340, ROW - 24, D.purple, function()
        xpcall(function()
          openAbsorbPlanner(ctx.key)
        end, function(err)
          BRTNW.Log("BOSS_PRESETS_ABSORB_PLANNER " .. debug.traceback(err))
        end)
      end)
      layer:label(1200, y + 12, 340, ROW - 24, TEXT.absorbConfigure, 30, D.bg, TextAnchor.MiddleCenter)
      return y + ROW
    end

    local function runeRow(ctx, y)
      local D = dracula()
      local name = M.Rune(ctx.key)
      local status = name or TEXT.runeNotSet
      layer:label(10, y, 260, ROW, TEXT.rune, 32, C.white, TextAnchor.MiddleLeft, true)
      layer:label(280, y, 880, ROW, status, 28, nil ~= name and D.green or C.soft, TextAnchor.MiddleLeft, true)
      layer:box("runeConfigure", 1200, y + 12, 340, ROW - 24, D.purple, function()
        xpcall(function()
          openRuneWindow(ctx.key, safeRefresh)
        end, function(err)
          BRTNW.Log("BOSS_PRESETS_RUNE_PANEL " .. debug.traceback(err))
        end)
      end)
      layer:label(1200, y + 12, 340, ROW - 24, TEXT.runeSelect, 30, D.bg, TextAnchor.MiddleCenter)
      return y + ROW
    end

    local function autoRow(ctx, y)
      local D = dracula()
      local on = M.IsAuto(ctx.key)
      layer:label(10, y, 260, ROW, TEXT.targetAuto, 32, C.white, TextAnchor.MiddleLeft, true)
      layer:label(280, y, 880, ROW, on and TEXT.targetAutoOn or TEXT.targetAutoOff, 28, on and D.green or C.soft, TextAnchor.MiddleLeft, true)
      layer:box("autoSwitch", 1200, y + 12, 340, ROW - 24, on and D.green or D.purple, function()
        M.SetAuto(ctx.key, not on)
        safeRefresh()
      end)
      layer:label(1200, y + 12, 340, ROW - 24, on and TEXT.absorbOn or TEXT.absorbOff, 30, D.bg, TextAnchor.MiddleCenter)
      return y + ROW
    end

    local function ammoSection(ctx, preset, y, hotkey)
      y = section(TEXT.ammo, y)
      local itemId = M.Ammo(ctx.key)
      local icon, name
      if itemId == AMMO_NONE then
        icon, name = nil, TEXT.ammoNone
      else
        icon, name = ammoInfo(itemId)
      end
      local title = nil ~= itemId and (name or tostring(itemId)) or TEXT.ammoNotSet
      layer:label(10, y, 900, 44, title, 32, C.white, TextAnchor.MiddleLeft, true)
      layer:box("ammoSelect", 10, y + 52, 120, 120, C.clear, function()
        xpcall(function()
          openAmmoWindow(ctx.key, safeRefresh)
        end, function(err)
          BRTNW.Log("BOSS_PRESETS_AMMO_PANEL " .. debug.traceback(err))
        end)
      end)
      if nil ~= icon and "" ~= icon then
        layer:picture(15, y + 57, 110, icon)
        badge(10, y + 52, 120)
      elseif itemId == AMMO_NONE then
        layer:label(10, y + 52, 120, 120, TEXT.ammoNone, 28, C.white, TextAnchor.MiddleCenter, true)
      elseif nil ~= itemId then
        layer:label(10, y + 52, 120, 120, "?", 72, C.white, TextAnchor.MiddleCenter, false, true)
      else
        layer:label(10, y + 52, 120, 120, "+", 110, C.white, TextAnchor.MiddleCenter, false, true)
      end
      if hotkey then
        if nil ~= itemId then
          layer:box("hotkeyClearAmmo", 10, y + 180, 120, 40, W.grey, function()
            preset.e = nil
            M.Save()
            safeRefresh()
          end)
          layer:label(10, y + 180, 120, 40, TEXT.hotkeyClear, 26, C.white, TextAnchor.MiddleCenter)
        end
      else
        layer:label(140, y + 88, 600, 48, TEXT.ammoHint, 24, C.soft, TextAnchor.MiddleLeft, true)
      end
      return y + 230
    end

    local function modeLabel(ctx, preset, kind, key, x, y, pick)
      local live = M.SlotLive(preset, kind, key)
      local text = live and TEXT.auto or TEXT.keep
      layer:box("mode:" .. kind .. ":" .. key, x, y, 120, 40, live and W.accent or W.grey, function()
        M.SetSlotLive(ctx, kind, key, not live, pick)
        safeRefresh()
      end)
      layer:label(x, y, 120, 40, text, 26, C.white, TextAnchor.MiddleCenter)
    end

    local function stuntSection(ctx, plan, preset, y, hotkey)
      y = section(TEXT.stunts, y)
      local rows = plan.stunts.rows
      if 0 == #rows then
        layer:label(10, y, 1500, 60, TEXT.noStunts, 30, C.soft)
        return y + 70
      end
      for index, row in ipairs(rows) do
        local x = COLUMN[(index - 1) % 2 + 1]
        local top = y + math.floor((index - 1) / 2) * 230
        local current
        for _, option in ipairs(row.options) do
          if option.current then
            current = option
          end
        end
        local chosen = row.choice or current
        local chosenId = chosen and chosen.ids[1]
        local config = chosenId and StuntAttributeLibraryConfig[chosenId] or nil
        local title = StringUtil.Format(TEXT.stuntRow, M.SlotName(row.slot))
        layer:label(x + 10, top, 400, 44, M.SlotName(row.slot), 32, C.white)
        layer:box("stunt:" .. row.key, x + 10, top + 52, 120, 120, C.clear, function()
          xpcall(function()
            openSkillWindow(title, M.SkillEntries(row, chosenId, preset, safeRefresh, ctx, rows), TEXT.nothingSkill)
          end, function(err)
            BRTNW.Log("BOSS_PRESETS_PANEL " .. debug.traceback(err))
          end)
        end)
        if nil ~= config then
          layer:picture(x + 15, top + 57, 110, config.StuntIcon)
          badge(x + 10, top + 52, 120)
        else
          layer:label(x + 10, top + 52, 120, 120, "+", 110, C.white, TextAnchor.MiddleCenter, false, true)
        end
        if hotkey then
          if "table" == type(preset.s[row.key]) then
            layer:box("hotkeyClearStunt:" .. row.key, x + 10, top + 180, 120, 40, W.grey, function()
              preset.s[row.key] = nil
              M.Save()
              safeRefresh()
            end)
            layer:label(x + 10, top + 180, 120, 40, TEXT.hotkeyClear, 26, C.white, TextAnchor.MiddleCenter)
          end
        else
          modeLabel(ctx, preset, "s", row.key, x + 10, top + 180, chosenId and {t = chosenId} or "keep")
        end
      end
      return y + math.ceil(#rows / 2) * 230
    end

    local function cardSection(ctx, plan, preset, y, hotkey)
      y = section(TEXT.cards, y)
      local bySlot, order = {}, {}
      for _, row in ipairs(plan.cards.rows) do
        if nil == bySlot[row.slot] then
          bySlot[row.slot] = {}
          order[#order + 1] = row.slot
        end
        table.insert(bySlot[row.slot], row)
      end
      if 0 == #order then
        layer:label(10, y, 1500, 60, TEXT.noGear, 30, C.soft)
        return y + 70
      end
      for index, slot in ipairs(order) do
        local x = COLUMN[(index - 1) % 2 + 1]
        local top = y + math.floor((index - 1) / 2) * 230
        local rows = bySlot[slot]
        local item = rows[1].item
        local gearConfig = ItemConfig[item.item_id]
        layer:label(x + 10, top, 400, 44, M.SlotName(slot), 32, C.white)
        layer:picture(x + 10, top + 52, 110, gearConfig and gearConfig.Icon)
        layer:label(x + 128, top + 52, 50, 110, ">", 48, C.soft, TextAnchor.MiddleCenter)
        for h, row in ipairs(rows) do
          local choice = row.choice
          local card
          if nil ~= choice and nil ~= choice.entry then
            card = choice.entry.card
          elseif nil ~= row.current and not row.leaving then
            card = row.current
          end
          local cx = x + 190 + (h - 1) * 140
          local slotName = M.SlotName(slot)
          layer:box("tile:" .. row.key, cx, top + 52, 120, 120, C.clear, function()
            xpcall(function()
              openSkillWindow(StringUtil.Format(TEXT.cardRow, slotName, h), M.CardEntries(row, card, preset, safeRefresh, plan.cards.rows), TEXT.nothingToPick)
            end, function(err)
              BRTNW.Log("BOSS_PRESETS_PANEL " .. debug.traceback(err))
            end)
          end)
          if nil ~= card then
            layer:picture(cx + 5, top + 57, 110, ItemConfig[card.item_id] and ItemConfig[card.item_id].Icon)
            badge(cx, top + 52, 120)
          else
            layer:label(cx, top + 52, 120, 120, "+", 110, C.white, TextAnchor.MiddleCenter, false, true)
          end
          if hotkey then
            if "table" == type(preset.c[row.key]) then
              layer:box("hotkeyClearCard:" .. row.key, cx, top + 180, 120, 40, W.grey, function()
                preset.c[row.key] = nil
                M.Save()
                safeRefresh()
              end)
              layer:label(cx, top + 180, 120, 40, TEXT.hotkeyClear, 26, C.white, TextAnchor.MiddleCenter)
            end
          else
            modeLabel(ctx, preset, "c", row.key, cx, top + 180, "keep")
          end
        end
      end
      return y + math.ceil(#order / 2) * 230
    end

    local pageMode = "boss"
    local hotkeySelected = 1

    local function hotkeyPage(y)
      local id = math.max(1, math.min(HOTKEY_COUNT, tonumber(hotkeySelected) or 1))
      local key = hotkeyKeyOf(id)
      local preset = M.Preset(key)
      local ctx = M.HotkeyContext(id)
      local plan = M.PlanHotkey(id)
      layer:label(10, y, 1500, 64, TEXT.hotkeyTitle, 40, C.white)
      y = y + 70
      for i = 1, HOTKEY_COUNT do
        local bx = (i - 1) * 176
        local picked = i == id
        layer:box("hotkeySelect:" .. i, bx, y, 168, 64, picked and W.accent or W.grey, function()
          hotkeySelected = i
          safeRefresh()
        end)
        layer:label(bx, y, 168, 64, M.HotkeyLabel(i), 28, C.white, TextAnchor.MiddleCenter)
      end
      y = y + 74
      layer:label(10, y, 1500, 54, StringUtil.Format(TEXT.hotkeyHint, M.HotkeyLabel(id)),
        28, C.soft, TextAnchor.MiddleLeft, true)
      y = y + 60
      y = absorbRow({key = key}, y)
      y = runeRow({key = key}, y)
      y = ammoSection({key = key}, preset, y, true)
      y = stuntSection(ctx, plan, preset, y, true)
      y = cardSection(ctx, plan, preset, y, true)
      return y
    end

    refresh = function()
      layer:begin()
      natives.used = {}
      if "hotkey" == pageMode then
        local y = hotkeyPage(8)
        layer:finish()
        for kind, list in pairs(natives.pools) do
          for i = (natives.used[kind] or 0) + 1, #list do
            list[i].m_GameObject:SetActive(false)
          end
        end
        pageRect.sizeDelta = Vector2.New(0, y + 20)
        return
      end
      local cat = M.Catalog()
      local contentIndex = cat.contents[browse.c] and browse.c or 1
      local content = cat.contents[contentIndex]
      local bossIndex = content.bosses[browse.b] and browse.b or 1
      local boss = content.bosses[bossIndex]
      local ctx = M.Context(boss)
      local y = 8
      y = header(cat, content, contentIndex, bossIndex, ctx, y)
      if nil ~= ctx then
        local preset = M.Preset(ctx.key)
        local plan = M.Plan(ctx)
        y = autoRow(ctx, y)
        y = absorbRow(ctx, y)
        y = runeRow(ctx, y)
        y = ammoSection(ctx, preset, y)
        y = stuntSection(ctx, plan, preset, y)
        y = cardSection(ctx, plan, preset, y)
      end
      layer:finish()
      for kind, list in pairs(natives.pools) do
        for i = (natives.used[kind] or 0) + 1, #list do
          list[i].m_GameObject:SetActive(false)
        end
      end
      pageRect.sizeDelta = Vector2.New(0, y + 20)
    end

    return {Show = function()
      pageMode = "boss"
      local _, _, contentIndex, bossIndex = M.Selected()
      browse = {c = contentIndex, b = bossIndex}
      closeSkillWindow()
      closeRuneWindow()
      closeAmmoWindow()
      closeAbsorbPlanner()
      safeRefresh()
    end, ShowHotkeys = function()
      pageMode = "hotkey"
      closeSkillWindow()
      closeRuneWindow()
      closeAmmoWindow()
      closeAbsorbPlanner()
      safeRefresh()
    end, Hide = function()
      closeSkillWindow()
      closeRuneWindow()
      closeAmmoWindow()
      closeAbsorbPlanner()
    end, Roles = function()
      local list = {}
      for _, r in ipairs(layer.roles) do
        list[#list + 1] = r
      end
      if nil ~= skillWindow then
        for _, r in ipairs(skillWindow.body.roles) do
          list[#list + 1] = r
        end
        for _, r in ipairs(skillWindow.list.roles) do
          list[#list + 1] = r
        end
      end
      if nil ~= runeWindow then
        for _, r in ipairs(runeWindow.body.roles) do
          list[#list + 1] = r
        end
        for _, r in ipairs(runeWindow.list.roles) do
          list[#list + 1] = r
        end
      end
      if nil ~= ammoWindow then
        for _, r in ipairs(ammoWindow.body.roles) do
          list[#list + 1] = r
        end
        for _, r in ipairs(ammoWindow.list.roles) do
          list[#list + 1] = r
        end
      end
      if nil ~= absorbPlanner then
        for _, r in ipairs(absorbPlanner.chrome.roles) do
          list[#list + 1] = r
        end
        for _, r in ipairs(absorbPlanner.list.roles) do
          list[#list + 1] = r
        end
        if nil ~= absorbPlanner.tplLayer then
          for _, r in ipairs(absorbPlanner.tplLayer.roles) do
            list[#list + 1] = r
          end
        end
      end
      return list
    end, Natives = function()
      return natives.pools
    end}
  end

  local function buildWindow(h)
    local K = h.kit
    local canvas = h.ui.m_GameObject:GetComponentInParent(typeof(UnityEngine.Canvas))
    if nil == canvas then
      error("HUD canvas not found")
    end
    local win = {canvasRect = canvas:GetComponent(K.rectType)}
    local root, rootRect = K.node("BRTNW_BossPresetWindow", canvas.transform)
    K.centered(rootRect, 0, 0)
    win.root = root
    local function close()
      hotkeyWindowOpen = false
      win.page.Hide()
      root:SetActive(false)
    end
    local dimGo, dimRect = K.node("Dim", root.transform)
    K.centered(dimRect, 6000, 4000)
    local dim = K.Core.GetOrAddComponent(dimGo, K.shapeType)
    dim.color = W.dim
    dim.raycastTarget = true
    K.blocker(dimGo, close)
    local frameGo, frameRect = K.node("Window", root.transform)
    K.centered(frameRect, 1720, 1000)
    local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
    frame.color = W.navy
    frame.raycastTarget = true
    K.blocker(frameGo)
    local chrome = K.layer(frameGo.transform)
    chrome:begin()
    chrome:box(nil, 0, 0, 1720, 90, W.accent)
    chrome:label(0, 0, 1720, 90, TEXT.title, 40, C.white, K.TextAnchor.MiddleCenter)
    chrome:box("windowClose", 1630, 0, 90, 90, C.clear, close)
    chrome:label(1630, 0, 90, 90, "X", 44, C.white, K.TextAnchor.MiddleCenter)
    chrome:box("windowHelp", 0, 0, 110, 90, C.clear, function()
      CommonTipController:ShowCommonTips(TEXT.help)
    end)
    chrome:box("bossPageButton", 1120, 0, 220, 90, C.clear, function()
      if nil ~= win.page and type(win.page.Show) == "function" then
        win.page.Show()
      end
    end)
    chrome:label(1120, 0, 220, 90, TEXT.bossesButton, 32, C.white, K.TextAnchor.MiddleCenter)
    chrome:box("hotkeyPageButton", 1350, 0, 230, 90, C.clear, function()
      if nil ~= win.page and type(win.page.ShowHotkeys) == "function" then
        win.page.ShowHotkeys()
      end
    end)
    chrome:label(1350, 0, 230, 90, TEXT.hotkeysButton, 32, C.white, K.TextAnchor.MiddleCenter)
    chrome:finish()
    local helpGo, helpRect = K.node("Help", frameGo.transform)
    helpRect.anchorMin = Vector2.New(0, 1)
    helpRect.anchorMax = Vector2.New(0, 1)
    helpRect.pivot = Vector2.New(0.5, 0.5)
    helpRect.sizeDelta = Vector2.New(56, 56)
    helpRect.anchoredPosition = Vector2.New(55, -45)
    local helpImage = K.Core.GetOrAddComponent(helpGo, K.imageType)
    helpImage.raycastTarget = false
    h.ui:SetImageSprite(helpImage, "ui_commAtlas", "ui_comm_0354")
    win.roles = chrome.roles
    local contentGo, contentRect, _, scroll = K.scroll(frameGo.transform, 60, 110, 1600, 870)
    win.page = buildPage({ui = h.ui, kit = K, root = root.transform, object = contentGo, rect = contentRect})
    win.contentRect, win.scroll = contentRect, scroll
    win.close = close
    return win
  end

  local function openWindow(h)
    if nil == h.window then
      h.window = buildWindow(h)
    end
    hotkeyWindowOpen = true
    h.window.root:SetActive(true)
    h.window.root.transform:SetAsLastSibling()
    local size = h.window.canvasRect.rect
    if size.width > 0 and size.height > 0 then
      local scale = math.min(1, (size.width - 40) / 1720, (size.height - 40) / 1000)
      h.window.root.transform:SetLocalScale(scale, scale, scale)
    end
    h.window.page.Show()
    h.window.scroll:StopMovement()
    h.window.contentRect.anchoredPosition = Vector2.New(0, 0)
  end

  local POPUP_W, POPUP_H = 480, 440

  local function closePopup(h)
    h.popup:SetActive(false)
  end

  local drawPopup

  local function picker(h, kind)
    h.mode = kind
    drawPopup(h)
  end

  drawPopup = function(h)
    local K, body, list = h.kit, h.body, h.list
    local TextAnchor = K.TextAnchor
    local content, boss, contentIndex, bossIndex = M.Selected()
    body:begin()
    list:begin()
    body:box(nil, 0, 0, POPUP_W, 70, W.accent)
    if "main" == h.mode then
      body:label(0, 0, POPUP_W, 70, TEXT.popupTitle, 32, C.white, TextAnchor.MiddleCenter)
      body:box("pickContent", 55, 95, 170, 170, W.panel, function()
        picker(h, "content")
      end)
      body:picture(65, 105, 150, content and content.icon)
      body:label(55, 95, 170, 170, "+", 72, C.white, TextAnchor.MiddleCenter, false, true)
      body:box("pickBoss", 255, 95, 170, 170, W.panel, function()
        picker(h, "boss")
      end)
      body:picture(265, 105, 150, M.BossIcon(boss))
      body:label(255, 95, 170, 170, "+", 72, C.white, TextAnchor.MiddleCenter, false, true)
      body:box("apply", 250, 310, 200, 96, M.BattleStarted() and W.grey or W.accent, function()
        if M.BattleStarted() then
          tip(TEXT.battleStarted)
          drawPopup(h)
          return
        end
        closePopup(h)
        PopupController:ShowPopup(TEXT.applyConfirm, nil, function()
          M.Apply()
        end)
      end)
      body:label(250, 310, 200, 96, TEXT.apply, 34, C.white, TextAnchor.MiddleCenter)
      body:box("presets", 30, 310, 200, 96, W.grey, function()
        closePopup(h)
        xpcall(function()
          openWindow(h)
        end, function(err)
          BRTNW.Log("BOSS_PRESETS_PANEL " .. debug.traceback(err))
        end)
      end)
      body:label(30, 310, 200, 96, TEXT.presets, 34, C.white, TextAnchor.MiddleCenter)
      h.listRoot:SetActive(false)
    else
      local isContent = "content" == h.mode
      body:label(0, 0, POPUP_W, 70, isContent and TEXT.content or TEXT.boss, 32, C.white, TextAnchor.MiddleCenter)
      body:box("pickBack", 0, 0, 80, 70, C.clear, function()
        picker(h, "main")
      end)
      body:label(0, 0, 80, 70, "<", 40, C.white, TextAnchor.MiddleCenter)
      h.listRoot:SetActive(true)
      local items = {}
      if isContent then
        for i, c in ipairs(M.Catalog().contents) do
          items[#items + 1] = {icon = c.icon, picked = i == contentIndex, pick = function()
            M.Select(i, 1)
          end}
        end
      else
        for i, b in ipairs(content.bosses) do
          items[#items + 1] = {icon = M.BossIcon(b), picked = i == bossIndex, pick = function()
            M.Select(contentIndex, i)
          end}
        end
      end
      local y = 0
      for i, item in ipairs(items) do
        local x = ((i - 1) % 4) * 110
        y = math.floor((i - 1) / 4) * 110
        list:box("pickItem", x, y, 100, 100, item.picked and W.picked or W.panel, function()
          item.pick()
          picker(h, "main")
        end)
        list:picture(x + 5, y + 5, 90, item.icon)
      end
      h.listContent.sizeDelta = Vector2.New(0, #items > 0 and y + 100 or 0)
    end
    body:finish()
    list:finish()
  end

  local function togglePopup(h)
    if h.popup.activeSelf then
      closePopup(h)
      return
    end
    h.mode = "main"
    h.popup:SetActive(true)
    h.listContent.anchoredPosition = Vector2.New(0, 0)
    drawPopup(h)
  end

  local hud = setmetatable({}, {__mode = "k"})

  local function alive(h)
    if is_nil(h.container) then
      hud[h.owner] = nil
      progressListeners[h.refresh] = nil
      return false
    end
    return true
  end

  local function refreshIcon(h)
    if not alive(h) then
      return
    end
    local key = M.Store().l
    local icon = M.BossIcon(key and M.Catalog().byKey[key] or nil)
    h.kit.fitImage(h.bossImage, h.bossRect, icon, 70)
    h.plusOutline.enabled = nil ~= icon
  end

  local function refreshProgress(h)
    if not alive(h) then
      return
    end
    local s = M.Session()
    local running = nil ~= s and s.running and F.enabled
    h.progress:SetActive(running)
    if not running then
      return
    end
    local total = #s.steps
    local done = math.max(0, s.index - 1)
    h.fill.sizeDelta = Vector2.New(312 * done / math.max(total, 1), 40)
    h.progressText.text = StringUtil.Format(TEXT.progress, done, total)
  end

  local function placeHud(h)
    local dock = h.dock
    if nil == dock or is_nil(dock.rect) then
      return
    end
    local x = dock.homeX
    local qi = h.owner.qidanGroup
    if nil ~= qi and not is_nil(qi) and true == qi.activeSelf then
      local r = qi:GetComponent(h.kit.rectType)
      local parent = r and r.parent
      local own = dock.rect.parent
      if nil ~= parent and nil ~= own and parent.name == own.name and r.anchorMin.x == dock.anchorX and r.anchorMax.x == dock.anchorX then
        local right = r.anchoredPosition.x + r.sizeDelta.x * r:GetLocalScale() * (1 - r.pivot.x)
        local shift = right + dock.gap - dock.left
        if shift > 0 then
          x = dock.homeX + shift
        end
      end
    end
    dock.rect.anchoredPosition = Vector2.New(x, dock.y)
  end

  local function buildHud(owner, ui, mobile)
    if nil == ui or nil ~= rawget(owner, "m_BRTNWBossPreset") then
      return
    end
    local font = ui.num and ui.num.font
    local K = kit(ui, font)
    local ringNode = ui.btnSelect and ui.btnSelect.transform:Find("TweenRoot/zjm_0057")
    local ring = ringNode and ringNode:GetComponent(K.imageType)
    if nil == ring or nil == ring.sprite or nil == font then
      error("element settings button layout changed")
    end
    local container, containerRect, anchorGo, anchorRect, dock
    if mobile then
      local chat = owner.m_Transform.parent:Find("ChatMainView/SafeArea/Bottom/BottomCenter")
      if nil == chat then
        error("chat frame not found")
      end
      container, containerRect = K.node("BRTNW_BossPreset", chat)
      containerRect.anchorMin = Vector2.New(0.5, 0)
      containerRect.anchorMax = Vector2.New(0.5, 0)
      containerRect.pivot = Vector2.New(0.5, 0.5)
      containerRect.sizeDelta = Vector2.New(0, 0)
      containerRect.anchoredPosition = Vector2.New(-375, 76)
      anchorGo, anchorRect = K.node("Anchor", container.transform)
      K.centered(anchorRect, 90, 90)
    else
      local nativeRect = ui.m_GameObject:GetComponent(K.rectType)
      local equip = ui.equip
      local rootScale = ui.m_GameObject.transform:GetLocalScale()
      local equipScale = equip.transform:GetLocalScale()
      local selectScale = ui.btnSelect.transform:GetLocalScale()
      local circleWidth = ui.btnSelect:GetComponent(K.rectType).sizeDelta.x * selectScale * equipScale
      container, containerRect = K.node("BRTNW_BossPreset", owner.m_Transform)
      containerRect.anchorMin = nativeRect.anchorMin
      containerRect.anchorMax = nativeRect.anchorMax
      containerRect.pivot = nativeRect.pivot
      containerRect.sizeDelta = nativeRect.sizeDelta
      local homeX = nativeRect.anchoredPosition.x + rootScale * (circleWidth + 20)
      containerRect.anchoredPosition = Vector2.New(homeX, nativeRect.anchoredPosition.y)
      container.transform:SetLocalScale(rootScale, rootScale, rootScale)
      local centerX = homeX + rootScale * ((equip.anchorMin.x - nativeRect.pivot.x) * nativeRect.sizeDelta.x + equip.anchoredPosition.x)
      dock = {rect = containerRect, homeX = homeX, y = nativeRect.anchoredPosition.y, anchorX = nativeRect.anchorMin.x,
        left = centerX - rootScale * circleWidth / 2, gap = rootScale * 20}
      anchorGo, anchorRect = K.node("Anchor", container.transform)
      anchorRect.anchorMin = equip.anchorMin
      anchorRect.anchorMax = equip.anchorMax
      anchorRect.pivot = equip.pivot
      anchorRect.sizeDelta = equip.sizeDelta
      anchorRect.anchoredPosition = equip.anchoredPosition
      anchorGo.transform:SetLocalScale(equipScale, equipScale, equipScale)
    end
    container.transform:SetAsLastSibling()
    local h = {owner = owner, ui = ui, kit = K, container = container, mode = "main", dock = dock}

    local circleGo, circleRect = K.node("Circle", anchorGo.transform)
    K.centered(circleRect, 90, 90)
    local circle = K.Core.GetOrAddComponent(circleGo, K.imageType)
    circle.raycastTarget = true
    if mobile then
      circle.sprite = ring.sprite
      circle.color = C.white
    else
      local select = ui.btnSelect
      local backing = select:GetComponent(K.imageType)
      local selectScale = select.transform:GetLocalScale()
      circleRect.sizeDelta = select:GetComponent(K.rectType).sizeDelta
      circleGo.transform:SetLocalScale(selectScale, selectScale, selectScale)
      if nil ~= backing and nil ~= backing.sprite then
        circle.sprite = backing.sprite
        circle.color = backing.color
      else
        circle.IsEmpty = true
      end
      local ringGo, ringRect = K.node("Ring", circleGo.transform)
      K.centered(ringRect, 90, 90)
      ringRect.sizeDelta = ringNode:GetComponent(K.rectType).sizeDelta
      local tweenScale = ringNode.parent:GetLocalScale()
      local ringScale = ringNode:GetLocalScale() * tweenScale
      ringGo.transform:SetLocalScale(ringScale, ringScale, ringScale)
      local ringImage = K.Core.GetOrAddComponent(ringGo, K.imageType)
      ringImage.sprite = ring.sprite
      ringImage.color = ring.color
      ringImage.raycastTarget = false
    end
    ui:AddButtonListener(K.Core.GetOrAddComponent(circleGo, K.buttonType), function()
      if F.enabled then
        togglePopup(h)
      end
    end)
    local bossGo, bossRect = K.node("Boss", circleGo.transform)
    K.centered(bossRect, 70, 70)
    local bossImage = K.Core.GetOrAddComponent(bossGo, K.imageType)
    bossImage.raycastTarget = false
    h.bossImage, h.bossRect = bossImage, bossRect
    local plusGo, plusRect = K.node("Plus", circleGo.transform)
    K.centered(plusRect, 90, 90)
    local plus = K.Core.GetOrAddComponent(plusGo, K.textType)
    plus.localizationKey = 2147483646
    plus.font = font
    plus.text = "+"
    plus.fontSize = 64
    plus.color = C.white
    plus.alignment = K.TextAnchor.MiddleCenter
    plus.raycastTarget = false
    h.plusOutline = K.Core.GetOrAddComponent(plusGo, K.outlineType)
    h.plusOutline.effectColor = Color.New(0, 0, 0, 1)
    h.plusOutline.effectDistance = Vector2.New(2, 2)

    local progressGo, progressRect = K.node("Progress", anchorGo.transform)
    progressRect.anchorMin = Vector2.New(0.5, 0.5)
    progressRect.anchorMax = Vector2.New(0.5, 0.5)
    progressRect.pivot = Vector2.New(0, 0)
    progressRect.sizeDelta = Vector2.New(320, 48)
    progressRect.anchoredPosition = Vector2.New(mobile and -45 or 45 - 320, 55)
    local barBg = K.Core.GetOrAddComponent(progressGo, K.shapeType)
    barBg.color = W.bar
    barBg.raycastTarget = false
    local fillGo, fillRect = K.node("Fill", progressGo.transform)
    fillRect.anchorMin = Vector2.New(0, 0.5)
    fillRect.anchorMax = Vector2.New(0, 0.5)
    fillRect.pivot = Vector2.New(0, 0.5)
    fillRect.anchoredPosition = Vector2.New(4, 0)
    fillRect.sizeDelta = Vector2.New(0, 40)
    local fill = K.Core.GetOrAddComponent(fillGo, K.shapeType)
    fill.color = W.accent
    fill.raycastTarget = false
    local textGo, textRect = K.node("Text", progressGo.transform)
    K.centered(textRect, 320, 48)
    local progressText = K.Core.GetOrAddComponent(textGo, K.textType)
    progressText.localizationKey = 2147483646
    progressText.font = font
    progressText.fontSize = 26
    progressText.color = C.white
    progressText.alignment = K.TextAnchor.MiddleCenter
    progressText.raycastTarget = false
    h.progress, h.fill, h.progressText = progressGo, fillRect, progressText

    local popupGo = K.node("Popup", anchorGo.transform)
    h.popup = popupGo
    local catcherGo, catcherRect = K.node("ClickBg", popupGo.transform)
    K.centered(catcherRect, 6000, 6000)
    local catcher = K.Core.GetOrAddComponent(catcherGo, K.shapeType)
    catcher.color = C.clear
    catcher.raycastTarget = true
    K.blocker(catcherGo, function()
      closePopup(h)
    end)
    local frameGo, frameRect = K.node("Frame", popupGo.transform)
    frameRect.anchorMin = Vector2.New(0.5, 0.5)
    frameRect.anchorMax = Vector2.New(0.5, 0.5)
    frameRect.pivot = Vector2.New(0, 0)
    frameRect.sizeDelta = Vector2.New(POPUP_W, POPUP_H)
    frameRect.anchoredPosition = Vector2.New(mobile and -45 or 45 - POPUP_W, 115)
    local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
    frame.color = W.window
    frame.raycastTarget = true
    K.blocker(frameGo)
    h.body = K.layer(frameGo.transform)
    local listContent, listRect, listRoot = K.scroll(frameGo.transform, 25, 90, 430, 330)
    h.list = K.layer(listContent.transform)
    h.listContent, h.listRoot = listRect, listRoot
    popupGo:SetActive(false)

    h.refresh = function()
      refreshProgress(h)
      refreshIcon(h)
    end
    progressListeners[h.refresh] = true
    h.refresh()
    container:SetActive(F.enabled)
    owner.m_BRTNWBossPreset = h
    hud[owner] = h
    placeHud(h)
  end

  function M.Hud()
    local list = {}
    for _, h in pairs(hud) do
      if alive(h) then
        list[#list + 1] = h
      end
    end
    return list
  end

  F:OnModule("MainGame/UI/Module/RoleInfo/Model/RoleInfoModel", function()
    ensureHotkeyLoop()
  end)

  F:OnModule("MainGame/UI/Module/Main/View/DwonRightView", function(View)
    F:After(View, "OnInit", function(results, self)
      buildHud(self, self.consumeItemEquipBtn, true)
      ensureHotkeyLoop()
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/Main/PCView/SkillView_PC", function(View)
    F:After(View, "OnInit", function(results, self)
      buildHud(self, self.consumeItemEquipBtn, false)
      ensureHotkeyLoop()
    end, {always = true})
    F:After(View, "RefreshQiDan", function(results, self)
      local h = rawget(self, "m_BRTNWBossPreset")
      if nil ~= h then
        placeHud(h)
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/GuildLeague/Model/GuildLeagueModel", function(Model)
    F:After(Model, "BattleFieldStageDataChangeEvent", function(results, self)
      if M.BattleStarted() and nil ~= session and session.running then
        session.abort()
      end
      for _, h in ipairs(M.Hud()) do
        if h.popup.activeSelf and "main" == h.mode then
          drawPopup(h)
        end
      end
    end)
  end)

  F:OnToggle(function(enabled)
    for _, h in ipairs(M.Hud()) do
      h.container:SetActive(enabled)
      if not enabled then
        closePopup(h)
        if nil ~= h.window then
          h.window.close()
        end
      end
    end
    if not enabled and nil ~= session and session.running then
      session.abort()
    end
  end)
end)
