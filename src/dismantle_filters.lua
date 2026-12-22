BRTNW.Define("dismantle_filters", function(F)
  local k_StoreKey = "BRTNW_DismantleFilters_"
  local k_ViewDepthUnit = 50
  local k_GearTab = 302
  local k_StarTab = 307
  local k_SellGearTab = 202
  local k_BoundOrange = 2
  local k_StarCoreItemType = 130
  local k_DefaultFamilies = {3300091, 3300111, 3300121, 3300131}
  local k_Qualities = {0, 2, 3, 4, 5, 6}
  local k_TopKeep = 2
  local k_TopButtonX = -194
  local k_ToggleRootX, k_ToggleRootY, k_ToggleRootTightY = -180, -372, -358
  local k_StuntRowX, k_StuntRowY, k_StuntRowTightY = -184, -402.75, -417
  local k_ButtonSource = "SafeArea/RightParent/bottom/CleanUp"
  local k_TextColor = {
    [2] = "#75C278",
    [3] = "#79AEF2",
    [4] = "#BD7DEA",
    [5] = "#F99855",
    [6] = "#FA7575"
  }
  local TEXT = {
    filters = "Filters",
    title = "Filters",
    unbound = "Unbound Orange",
    slots = "Skip slots",
    shadow = "Shadow gear",
    skills = "Special Skills",
    other = "Keep my job's",
    families = "Keep best per slot",
    traits = "Keep traits",
    noTraits = "No Starcore traits in bag",
    minQuality = "Minimum quality",
    top = "Top 2",
    topTitle = "Keep Top 2",
    topHelp = "Keep the 2 highest-scoring Starcore for each chosen trait and each gear slot.\nScore sums every trait part (% by its %, flat stats by their number, skill traits by quality).\nA kept Starcore keeps all of its traits.",
    allTraits = "All traits",
    allShort = "All",
    quality = {[0] = "Any", [2] = "Green", [3] = "Blue", [4] = "Purple", [5] = "Orange", [6] = "Gold"}
  }

  local M = {}
  BRTNW.DismantleFilters = M

  local function log(label, err)
    BRTNW.Log("DISMANTLE_FILTERS " .. tostring(label) .. " " .. tostring(err))
  end

  local function safe(label, fn, ...)
    local ok, err = xpcall(fn, debug.traceback, ...)
    if not ok then
      log(label, err)
    end
    return ok
  end

  local store
  function M.Store()
    local key = k_StoreKey .. tostring(RoleInfoModel.playerData.playerId)
    if nil ~= store and store.key == key then
      return store.data
    end
    local prefs = UnityEngine.PlayerPrefs
    local data
    if prefs.HasKey(key) then
      local ok, value = pcall(JsonDecode, prefs.GetString(key))
      if ok and "table" == type(value) then
        data = value
      end
    end
    data = data or {}
    if "table" ~= type(data.slots) then
      data.slots = {}
    end
    if "boolean" ~= type(data.shadow) then
      data.shadow = false
    end
    if "boolean" ~= type(data.other) then
      data.other = false
    end
    if "table" ~= type(data.fam) then
      data.fam = {}
      for _, group in ipairs(k_DefaultFamilies) do
        data.fam[tostring(group)] = true
      end
    end
    if "table" ~= type(data.apo) then
      data.apo = {}
    end
    if "number" ~= type(data.apoQ) then
      data.apoQ = 0
    end
    if "table" ~= type(data.top) then
      data.top = {}
    end
    if "boolean" ~= type(data.topAll) then
      data.topAll = false
    end
    store = {key = key, data = data}
    return data
  end

  local keepers
  local topKeepers
  function M.NewPass()
    keepers = nil
    topKeepers = nil
  end

  function M.Save()
    keepers = nil
    topKeepers = nil
    if nil == store then
      return
    end
    local prefs = UnityEngine.PlayerPrefs
    prefs.SetString(store.key, JsonEncode(store.data))
    prefs.Save()
  end

  local function stuntConfig(skill)
    return skill and StuntAttributeLibraryConfig[skill.stunt_id]
  end

  local function maxStuntColor(itemData)
    local quality = 0
    for _, skill in ipairs(itemData.skillList or {}) do
      local cfg = stuntConfig(skill)
      if nil ~= cfg and quality < cfg.StuntColor then
        quality = cfg.StuntColor
      end
    end
    return quality
  end

  function M.HasOwnJobSkill(itemData)
    local jobId = RoleInfoModel.playerData.jobData.jobId
    for _, skill in ipairs(itemData.skillList or {}) do
      local cfg = stuntConfig(skill)
      if nil == cfg then
        return true
      end
      if nil ~= cfg.JobIdList and 0 ~= cfg.ProfessioType then
        for _, id in ipairs(cfg.JobIdList) do
          if id == jobId then
            return true
          end
        end
      end
    end
    return false
  end

  local function batchSafe(itemData)
    local stunt = itemData.GetStuntData and itemData:GetStuntData()
    if nil ~= stunt and true == stunt:GetIsPlayerProtect() then
      return 2
    end
    if BagMainModel:GetItemNotEnoughCondition(itemData) ~= CONST.BagMain.ItemSellNotEnoughCondition.None then
      return 1
    end
    if itemData:HaveSkyStarInfo() then
      return 1
    end
    if maxStuntColor(itemData) >= QualityType.k_Orange then
      return 1
    end
    return 0
  end

  local function better(a, b)
    if a.rank ~= b.rank then
      return a.rank > b.rank
    end
    if a.safe ~= b.safe then
      return a.safe > b.safe
    end
    if #a.uuid ~= #b.uuid then
      return #a.uuid < #b.uuid
    end
    return a.uuid < b.uuid
  end

  function M.Keepers()
    if nil ~= keepers then
      return keepers
    end
    local fam = M.Store().fam
    local best = {}
    for _, itemData in ipairs(BagMainModel:GetBagItems() or {}) do
      local itemCfg = ItemConfig[itemData.item_id]
      if nil ~= itemCfg and BagMainModel:IsCanEquipItem(itemCfg.ItemType) then
        local safety
        for _, skill in ipairs(itemData.skillList or {}) do
          local cfg = stuntConfig(skill)
          if nil ~= cfg and true == fam[tostring(cfg.StuntGroup)] then
            safety = safety or batchSafe(itemData)
            local key = tostring(itemCfg.ItemType) .. "|" .. tostring(cfg.StuntGroup)
            local candidate = {uuid = tostring(itemData.uuid), rank = cfg.StuntColor * 100 + cfg.StuntLevel, safe = safety}
            if nil == best[key] or better(candidate, best[key]) then
              best[key] = candidate
            end
          end
        end
      end
    end
    keepers = {}
    for _, candidate in pairs(best) do
      if 0 == candidate.safe then
        keepers[candidate.uuid] = true
      end
    end
    return keepers
  end

  function M.SlotTypes(kind)
    local list, seen, hasShadow = {}, {}, false
    local function add(itemType)
      if seen[itemType] then
        return
      end
      seen[itemType] = true
      if ShadowModel:IsShadowEquip(itemType) then
        hasShadow = true
      else
        list[#list + 1] = itemType
      end
    end
    if "sell" == kind then
      local tab = ItemBagTypeConfig[k_SellGearTab]
      local skip = CONST.BagTips.ItemType
      for _, itemType in ipairs(tab and tab.ItemBagTypeContent or {}) do
        if BagMainModel:IsCanEquipItem(itemType) and itemType ~= skip.Head and itemType ~= skip.Face
          and itemType ~= skip.Mouth and itemType ~= skip.Back then
          add(itemType)
        end
      end
    else
      local base = DecomposeTypeConfig[k_BoundOrange]
      for _, itemType in ipairs(base and base.ItemType or {}) do
        add(itemType)
      end
    end
    return list, hasShadow
  end

  function M.GearExcluded(itemData)
    local itemCfg = ItemConfig[itemData.item_id]
    if nil == itemCfg or not BagMainModel:IsCanEquipItem(itemCfg.ItemType) then
      return false
    end
    local data = M.Store()
    if true == data.slots[tostring(itemCfg.ItemType)] then
      return true
    end
    if data.shadow and ShadowModel:IsShadowEquip(itemCfg.ItemType) then
      return true
    end
    if data.other and M.HasOwnJobSkill(itemData) then
      return true
    end
    return true == M.Keepers()[tostring(itemData.uuid)]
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

  local function effectivePct(itemData, entry)
    if nil == BagMainModel then
      return 1
    end
    local ok, effective = pcall(function()
      return BagMainModel:GetPbEquipLeftTime(itemData, entry)
    end)
    effective = ok and tonumber(effective) or nil
    if nil == effective then
      return 1
    end
    return effective * 1.0E-4
  end

  function M.Traits(itemData)
    local out = {}
    local sky = itemData.pbItem and itemData.pbItem.skystar
    local info = sky and sky[1]
    for _, entry in pairs(info and info.entry_attrs or {}) do
      local key, label, isAttr
      if 1 == entry.shadow_type and nil ~= entry.attr then
        key = "a" .. tostring(entry.attr.attr_type)
        label = attrLabel(entry.attr.attr_type)
        isAttr = true
      elseif 2 == entry.shadow_type and nil ~= entry.buff then
        key = buffKey(entry.buff.buff_id)
        local config = BuffConfigTable[entry.buff.buff_id]
        label = config and config.Name or key
      end
      if nil ~= key then
        local config = SkyStarEntryAttributeTableConfig[entry.level]
        local quality = config and config.Quality or 0
        local value = quality
        if isAttr then
          value = (tonumber(entry.attr.attr_value) or 0) * effectivePct(itemData, entry)
        end
        out[#out + 1] = {key = key, label = label, quality = quality, value = value}
      end
    end
    return out
  end

  function M.StarcoreKept(itemData)
    local data = M.Store()
    for _, trait in ipairs(M.Traits(itemData)) do
      if nil ~= data.apo[trait.key] and trait.quality >= data.apoQ then
        return true
      end
    end
    return false
  end

  local function gearKey(itemData)
    local okLibrary, library = pcall(function()
      return SkyStarModel:GetCultivateData():GetSkyStarLibraryTableByItemID(itemData.item_id)
    end)
    if not okLibrary then
      library = nil
    end
    local ids = {}
    local assembly = library and library.AssemblyType
    if "number" == type(assembly) then
      local id = tonumber(assembly)
      if nil ~= id then
        ids[1] = id
      end
    elseif nil ~= assembly then
      pcall(function()
        for _, value in pairs(assembly) do
          local id = tonumber(value)
          if nil ~= id then
            ids[#ids + 1] = id
          end
        end
      end)
    end
    table.sort(ids)
    local unique = {}
    for _, id in ipairs(ids) do
      if unique[#unique] ~= id then
        unique[#unique + 1] = id
      end
    end
    if #unique > 0 then
      return table.concat(unique, ",")
    end
    return "item:" .. tostring(itemData.item_id or "?")
  end

  local function betterTop(a, b)
    if a.score ~= b.score then
      return a.score > b.score
    end
    if a.quality ~= b.quality then
      return a.quality > b.quality
    end
    return a.uuid < b.uuid
  end

  function M.TopKeepSet()
    if nil ~= topKeepers then
      return topKeepers
    end
    local kept = {}
    local data = M.Store()
    local topAll = data.topAll == true
    local selected, count = {}, 0
    for key in pairs(data.top) do
      if nil ~= key then
        selected[key] = true
        count = count + 1
      end
    end
    if 0 == count and not topAll then
      topKeepers = kept
      return kept
    end
    -- Bucket per gear type and per trait: each chosen trait keeps its own
    -- top 2 Starcore per gear type (All traits treats every trait as chosen).
    local buckets = {}
    for _, itemData in ipairs(BagMainModel:GetBagItems() or {}) do
      local itemCfg = ItemConfig[itemData.item_id]
      if nil ~= itemCfg and k_StarCoreItemType == itemCfg.ItemType and nil ~= itemData.uuid then
        local score, quality = 0, 0
        local matched, seen = {}, {}
        for _, trait in ipairs(M.Traits(itemData)) do
          score = score + (tonumber(trait.value) or 0)
          quality = quality + (tonumber(trait.quality) or 0)
          local key = trait.key
          if nil ~= key and not seen[key] and (topAll or selected[key]) then
            seen[key] = true
            matched[#matched + 1] = key
          end
        end
        if #matched > 0 then
          local groupKey = gearKey(itemData)
          local byTrait = buckets[groupKey]
          if nil == byTrait then
            byTrait = {}
            buckets[groupKey] = byTrait
          end
          local candidate = {uuid = tostring(itemData.uuid), score = score, quality = quality}
          for _, key in ipairs(matched) do
            local list = byTrait[key]
            if nil == list then
              list = {}
              byTrait[key] = list
            end
            list[#list + 1] = candidate
          end
        end
      end
    end
    for _, byTrait in pairs(buckets) do
      for _, list in pairs(byTrait) do
        table.sort(list, betterTop)
        for i = 1, math.min(k_TopKeep, #list) do
          kept[list[i].uuid] = true
        end
      end
    end
    topKeepers = kept
    return kept
  end

  function M.TopKept(itemData)
    if nil == itemData or nil == itemData.uuid then
      return false
    end
    return true == M.TopKeepSet()[tostring(itemData.uuid)]
  end

  local function excludedOrFail(label, fn, itemData)
    local ok, excluded = xpcall(fn, debug.traceback, itemData)
    if not ok then
      log(label, excluded)
      return true
    end
    return true == excluded
  end

  local families
  function M.Families()
    if nil ~= families then
      return families
    end
    local config = StuntAttributeLibraryConfig
    local _ = config[0]
    local meta = getmetatable(config)
    local loaded = meta and rawget(meta, "__luaObjectMap")
    local pending = meta and rawget(meta, "__luaStringMap")
    if "table" ~= type(loaded) or "table" ~= type(pending) then
      error("StuntAttributeLibraryConfig is not a lazy map")
    end
    local keys = {}
    for key in next, loaded do
      keys[#keys + 1] = key
    end
    for key in next, pending do
      keys[#keys + 1] = key
    end
    local byGroup = {}
    for _, key in ipairs(keys) do
      local row = config[key]
      if nil ~= row and 0 == row.ProfessioType and nil ~= row.JobIdList and nil == byGroup[row.StuntGroup] then
        byGroup[row.StuntGroup] = row.StuntName
      end
    end
    families = {}
    for group, name in pairs(byGroup) do
      families[#families + 1] = {group = group, name = name}
    end
    table.sort(families, function(a, b)
      return a.group < b.group
    end)
    return families
  end

  function M.TraitCatalog()
    local data = M.Store()
    local seen, list = {}, {}
    for _, itemData in ipairs(BagMainModel:GetBagItems() or {}) do
      local itemCfg = ItemConfig[itemData.item_id]
      if nil ~= itemCfg and k_StarCoreItemType == itemCfg.ItemType then
        for _, trait in ipairs(M.Traits(itemData)) do
          if nil == seen[trait.key] then
            seen[trait.key] = true
            list[#list + 1] = {key = trait.key, label = trait.label}
          end
        end
      end
    end
    for _, saved in ipairs({data.apo, data.top}) do
      for key, label in pairs(saved) do
        if nil == seen[key] then
          seen[key] = true
          list[#list + 1] = {key = key, label = tostring(label)}
        end
      end
    end
    table.sort(list, function(a, b)
      return a.label < b.label
    end)
    return list
  end

  function M.ActiveCount(context)
    local data = M.Store()
    local n = 0
    if "star" == context then
      for _ in pairs(data.apo) do
        n = n + 1
      end
      return n
    end
    if "top" == context then
      if data.topAll then
        for _ in ipairs(M.TraitCatalog()) do
          n = n + 1
        end
        return n
      end
      for _ in pairs(data.top) do
        n = n + 1
      end
      return n
    end
    for _, on in pairs(data.slots) do
      if true == on then
        n = n + 1
      end
    end
    if data.shadow then
      n = n + 1
    end
    if data.other then
      n = n + 1
    end
    for _, on in pairs(data.fam) do
      if true == on then
        n = n + 1
      end
    end
    return n
  end

  local function currentTab()
    local cfg = ItemBagTypeConfig[BagMainModel.MainCurrentTableId]
    return cfg and cfg.Id
  end

  local C = {}
  local function palette()
    if nil ~= C.white then
      return
    end
    C.white = Color.New(1, 1, 1, 1)
    C.soft = Color.New(1, 1, 1, 0.7)
    C.row = Color.New(1, 1, 1, 0.08)
    C.accent = Color.New(0.42, 0.53, 0.87, 1)
    C.dim = Color.New(0, 0, 0, 0.55)
    C.navy = Color.New(0.16, 0.2, 0.33, 1)
  end

  local function kit(owner, font, layer)
    palette()
    local K = {}
    local Core = SGEngine.Core.ForLuaUtility
    K.Core = Core
    K.rectType = typeof(UnityEngine.RectTransform)
    K.textType = typeof(SGEngine.UI.SGText)
    K.shapeType = typeof(SGEngine.UI.SGRoundedRect)
    K.buttonType = typeof(SGEngine.UI.SGButton)
    K.TextAnchor = UnityEngine.TextAnchor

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

    function K.click(go, onClick)
      owner:AddButtonListener(Core.GetOrAddComponent(go, K.buttonType), function()
        if nil ~= onClick then
          safe("click", onClick)
        end
      end)
    end

    function K.text(go, size, align)
      local text = Core.GetOrAddComponent(go, K.textType)
      text.localizationKey = 2147483646
      text.font = font
      text.supportRichText = true
      text.raycastTarget = false
      text.fontSize = size
      text.color = C.white
      text.alignment = align or K.TextAnchor.MiddleLeft
      text.resizeTextForBestFit = true
      text.resizeTextMinSize = math.floor(size * 0.55)
      text.resizeTextMaxSize = size
      return text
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
      return contentGo, contentRect, scroll
    end

    function K.layer(parent)
      local L = {parent = parent, pools = {}, used = {}}

      function L:make(kind)
        local go, rect = K.node("BRTNW_DismantleFilters_" .. kind, self.parent)
        rect.anchorMin = Vector2.New(0, 1)
        rect.anchorMax = Vector2.New(0, 1)
        rect.pivot = Vector2.New(0, 1)
        local w = {go = go, rect = rect}
        if "box" == kind then
          w.shape = Core.GetOrAddComponent(go, K.shapeType)
          K.click(go, function()
            if nil ~= w.onClick then
              w.onClick()
            end
          end)
        else
          w.text = K.text(go, 28)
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
        w.text.resizeTextMinSize = math.floor(size * 0.55)
        w.text.resizeTextMaxSize = size
        return w
      end

      return L
    end

    return K
  end

  local hosts = {}

  local function hidePanels()
    for _, host in pairs(hosts) do
      for _, field in ipairs({"panel", "topPanel"}) do
        local panel = host[field]
        if nil ~= panel and not is_nil(panel.root) then
          panel.root:SetActive(false)
        end
      end
    end
  end

  local function buttonVisible(host)
    if not F.enabled then
      return false
    end
    local tab = currentTab()
    if "sell" == host.kind then
      return k_SellGearTab == tab
    end
    return k_GearTab == tab or k_StarTab == tab
  end

  local function topButtonVisible(host)
    return F.enabled and "decompose" == host.kind and k_StarTab == currentTab()
  end

  local function contextOf(host)
    if "decompose" == host.kind and k_StarTab == currentTab() then
      return "star"
    end
    return "gear"
  end

  function M.RefreshButton(host)
    if nil == host or nil == host.button or is_nil(host.button) then
      return
    end
    local visible = buttonVisible(host)
    host.button:SetActive(visible)
    if visible then
      local n = M.ActiveCount(contextOf(host))
      host.buttonText.text = n > 0 and (TEXT.filters .. " (" .. n .. ")") or TEXT.filters
    end
    if nil ~= host.topButton and not is_nil(host.topButton) then
      local showTop = topButtonVisible(host)
      host.topButton:SetActive(showTop)
      if showTop then
        if M.Store().topAll then
          host.topButtonText.text = TEXT.top .. " (" .. TEXT.allShort .. ")"
        else
          local n = M.ActiveCount("top")
          host.topButtonText.text = n > 0 and (TEXT.top .. " (" .. n .. ")") or TEXT.top
        end
      end
    end
  end

  local function refreshButtons()
    for _, host in pairs(hosts) do
      M.RefreshButton(host)
    end
  end

  local function chips(L, y, width, cols, entries)
    local gap, height = 12, 58
    local w = (width - gap * (cols - 1)) / cols
    for i, entry in ipairs(entries) do
      local col = (i - 1) % cols
      local row = math.floor((i - 1) / cols)
      local x = col * (w + gap)
      local top = y + row * (height + gap)
      L:box(x, top, w, height, entry.on and C.accent or C.row, entry.click)
      L:label(x + 14, top, w - 28, height, entry.text, 28, C.white, entry.align)
    end
    return y + math.ceil(#entries / cols) * (height + gap)
  end

  local function colored(text, quality)
    local color = k_TextColor[quality]
    if nil == color then
      return text
    end
    return "<color=" .. color .. ">" .. text .. "</color>"
  end

  local W, H = 1100, 900
  local function buildPanel(host)
    local K = host.kit
    local p = {}
    local root, rootRect = K.node("BRTNW_DismantleFiltersPanel", host.canvas.transform)
    K.centered(rootRect, 0, 0)
    local raycasterType = System.Type.GetType("SGEngine.UI.SGGraphicRaycaster, Assembly-CSharp")
    if nil == raycasterType then
      error("SGGraphicRaycaster type not found")
    end
    local own = K.Core.GetOrAddComponent(root, typeof(UnityEngine.Canvas))
    own.overrideSorting = true
    K.Core.GetOrAddComponent(root, raycasterType)
    p.canvas = own
    local dimGo, dimRect = K.node("Dim", root.transform)
    K.centered(dimRect, 6000, 4000)
    local dim = K.Core.GetOrAddComponent(dimGo, K.shapeType)
    dim.color = C.dim
    dim.raycastTarget = true
    K.click(dimGo, function()
      p.close()
    end)
    local frameGo, frameRect = K.node("Window", root.transform)
    K.centered(frameRect, W, H)
    local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
    frame.color = C.navy
    frame.raycastTarget = true
    K.click(frameGo)
    p.root = root
    p.chrome = K.layer(frameGo.transform)
    local contentGo, contentRect, scroll = K.scroll(frameGo.transform, 40, 110, W - 80, H - 150)
    p.list = K.layer(contentGo.transform)
    p.contentRect, p.scroll = contentRect, scroll

    function p.close()
      root:SetActive(false)
      refreshButtons()
    end

    local function changed()
      M.Changed()
      p.draw()
    end

    function p.draw()
      local data = M.Store()
      local L, R = p.chrome, p.list
      local TA = K.TextAnchor
      local width = W - 80
      L:begin()
      L:label(40, 24, W - 200, 70, TEXT.title, 40, C.white)
      L:box(W - 110, 24, 70, 70, C.row, function()
        p.close()
      end)
      L:label(W - 110, 24, 70, 70, "X", 36, C.white, TA.MiddleCenter)
      L:finish()
      R:begin()
      local y = 0
      if "star" == p.context then
        R:label(0, y, width, 50, TEXT.traits, 32, C.white)
        y = y + 60
        local entries = {}
        for _, trait in ipairs(M.TraitCatalog()) do
          local key, label = trait.key, trait.label
          entries[#entries + 1] = {text = label, on = nil ~= data.apo[key], click = function()
            if nil ~= data.apo[key] then
              data.apo[key] = nil
            else
              data.apo[key] = label
            end
            changed()
          end}
        end
        if 0 == #entries then
          R:label(0, y, width, 58, TEXT.noTraits, 28, C.soft)
          y = y + 70
        else
          y = chips(R, y, width, 2, entries)
        end
        y = y + 24
        R:label(0, y, width, 50, TEXT.minQuality, 32, C.white)
        y = y + 60
        entries = {}
        for _, q in ipairs(k_Qualities) do
          entries[#entries + 1] = {text = colored(TEXT.quality[q], q), on = data.apoQ == q, align = TA.MiddleCenter, click = function()
            data.apoQ = q
            changed()
          end}
        end
        y = chips(R, y, width, 6, entries)
      else
        R:label(0, y, width, 50, TEXT.slots, 32, C.white)
        y = y + 60
        local entries = {}
        local slotTypes, hasShadow = M.SlotTypes(p.kind)
        for _, t in ipairs(slotTypes) do
          local key = tostring(t)
          local cfg = ItemTypeConfig[t]
          entries[#entries + 1] = {text = cfg and cfg.ItemTypeName or key, on = true == data.slots[key], click = function()
            data.slots[key] = not data.slots[key] or nil
            changed()
          end}
        end
        if hasShadow then
          entries[#entries + 1] = {text = TEXT.shadow, on = data.shadow, click = function()
            data.shadow = not data.shadow
            changed()
          end}
        end
        y = chips(R, y, width, 4, entries)
        y = y + 24
        R:label(0, y, width, 50, TEXT.skills, 32, C.white)
        y = y + 60
        y = chips(R, y, width, 4, {{text = TEXT.other, on = data.other, click = function()
          data.other = not data.other
          changed()
        end}})
        y = y + 24
        R:label(0, y, width, 50, TEXT.families, 32, C.white)
        y = y + 60
        entries = {}
        for _, family in ipairs(M.Families()) do
          local key = tostring(family.group)
          entries[#entries + 1] = {text = family.name, on = true == data.fam[key], click = function()
            data.fam[key] = not data.fam[key] or nil
            changed()
          end}
        end
        y = chips(R, y, width, 3, entries)
      end
      R:finish()
      p.contentRect.sizeDelta = Vector2.New(0, y + 20)
    end

    return p
  end

  local function buildTopPanel(host)
    local K = host.kit
    local p = {}
    local root, rootRect = K.node("BRTNW_DismantleTopPanel", host.canvas.transform)
    K.centered(rootRect, 0, 0)
    local raycasterType = System.Type.GetType("SGEngine.UI.SGGraphicRaycaster, Assembly-CSharp")
    if nil == raycasterType then
      error("SGGraphicRaycaster type not found")
    end
    local own = K.Core.GetOrAddComponent(root, typeof(UnityEngine.Canvas))
    own.overrideSorting = true
    K.Core.GetOrAddComponent(root, raycasterType)
    p.canvas = own
    local dimGo, dimRect = K.node("Dim", root.transform)
    K.centered(dimRect, 6000, 4000)
    local dim = K.Core.GetOrAddComponent(dimGo, K.shapeType)
    dim.color = C.dim
    dim.raycastTarget = true
    K.click(dimGo, function()
      p.close()
    end)
    local frameGo, frameRect = K.node("Window", root.transform)
    K.centered(frameRect, W, H)
    local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
    frame.color = C.navy
    frame.raycastTarget = true
    K.click(frameGo)
    p.root = root
    p.chrome = K.layer(frameGo.transform)
    local contentGo, contentRect, scroll = K.scroll(frameGo.transform, 40, 110, W - 80, H - 150)
    p.list = K.layer(contentGo.transform)
    p.contentRect, p.scroll = contentRect, scroll

    function p.close()
      root:SetActive(false)
      refreshButtons()
    end

    local function changed()
      M.Changed()
      p.draw()
    end

    function p.draw()
      local data = M.Store()
      local L, R = p.chrome, p.list
      local TA = K.TextAnchor
      local width = W - 80
      L:begin()
      L:label(40, 24, W - 200, 70, TEXT.topTitle, 40, C.white)
      L:box(W - 110, 24, 70, 70, C.row, function()
        p.close()
      end)
      L:label(W - 110, 24, 70, 70, "X", 36, C.white, TA.MiddleCenter)
      L:finish()
      R:begin()
      local y = 0
      R:label(0, y, width, 120, TEXT.topHelp, 24, C.soft)
      y = y + 136
      local catalog = M.TraitCatalog()
      y = chips(R, y, width, 1, {{text = TEXT.allTraits, on = data.topAll, align = TA.MiddleCenter, click = function()
        if data.topAll then
          data.topAll = false
        else
          data.topAll = true
        end
        changed()
      end}})
      y = y + 20
      R:label(0, y, width, 50, TEXT.traits, 32, C.white)
      y = y + 60
      local entries = {}
      for _, trait in ipairs(catalog) do
        local key, label = trait.key, trait.label
        entries[#entries + 1] = {text = label, on = data.topAll or nil ~= data.top[key], click = function()
          if data.topAll then
            data.topAll = false
            data.top = {}
            for _, other in ipairs(catalog) do
              if other.key ~= key then
                data.top[other.key] = other.label
              end
            end
          elseif nil ~= data.top[key] then
            data.top[key] = nil
          else
            data.top[key] = label
          end
          changed()
        end}
      end
      if 0 == #entries then
        R:label(0, y, width, 58, TEXT.noTraits, 28, C.soft)
        y = y + 70
      else
        y = chips(R, y, width, 2, entries)
      end
      R:finish()
      p.contentRect.sizeDelta = Vector2.New(0, y + 20)
    end

    return p
  end

  function M.OpenTopPanel(host)
    if nil == host.topPanel then
      host.topPanel = buildTopPanel(host)
    end
    local p = host.topPanel
    M.NewPass()
    p.root:SetActive(true)
    p.root.transform:SetAsLastSibling()
    local view = UIManager.GetUI(Window.BagMainView)
    if nil ~= view then
      p.canvas.overrideSorting = true
      p.canvas.sortingOrder = view:GetSortingOrder() + k_ViewDepthUnit - 1
    end
    local size = host.canvasRect.rect
    if size.width > 0 and size.height > 0 then
      local scale = math.min(1, (size.width - 40) / W, (size.height - 40) / H)
      p.root.transform:SetLocalScale(scale, scale, scale)
    end
    p.scroll:StopMovement()
    p.contentRect.anchoredPosition = Vector2.New(0, 0)
    p.draw()
  end

  function M.OpenPanel(host)
    if nil == host.panel then
      host.panel = buildPanel(host)
    end
    local p = host.panel
    p.context = contextOf(host)
    p.kind = host.kind
    M.NewPass()
    p.root:SetActive(true)
    p.root.transform:SetAsLastSibling()
    local view = UIManager.GetUI(Window.BagMainView)
    if nil ~= view then
      p.canvas.overrideSorting = true
      p.canvas.sortingOrder = view:GetSortingOrder() + k_ViewDepthUnit - 1
    end
    local size = host.canvasRect.rect
    if size.width > 0 and size.height > 0 then
      local scale = math.min(1, (size.width - 40) / W, (size.height - 40) / H)
      p.root.transform:SetLocalScale(scale, scale, scale)
    end
    p.scroll:StopMovement()
    p.contentRect.anchoredPosition = Vector2.New(0, 0)
    p.draw()
  end

  local function attach(kind, component)
    local host = hosts[kind]
    if nil ~= host and host.component == component and not is_nil(host.button) then
      return host
    end
    local rectType = typeof(UnityEngine.RectTransform)
    local textType = typeof(SGEngine.UI.SGText)
    local buttonType = typeof(SGEngine.UI.SGButton)
    local bagView = UIManager.GetUI(Window.BagMainView)
    local source = bagView and bagView.m_GameObject.transform:Find(k_ButtonSource)
    local title = component.m_GameObject.transform:Find("beibao_0113")
    local canvas = component.m_GameObject:GetComponentInParent(typeof(UnityEngine.Canvas))
    if nil == source or nil == title or nil == canvas then
      error(kind .. " panel layout changed")
    end
    if nil == source:GetComponent(buttonType) or nil == source:GetComponentInChildren(textType) then
      error("bag Sort button layout changed")
    end
    local go = UnityEngine.GameObject.Instantiate(source.gameObject, title)
    go.name = "BRTNW_DismantleFiltersButton"
    local rect = go:GetComponent(rectType)
    rect.anchorMin = Vector2.New(1, 0.5)
    rect.anchorMax = Vector2.New(1, 0.5)
    rect.pivot = Vector2.New(1, 0.5)
    rect.sizeDelta = Vector2.New(180, 50)
    rect.anchoredPosition = Vector2.New(-6, 0)
    local text = go:GetComponentInChildren(textType)
    local textRect = text:GetComponent(rectType)
    textRect.sizeDelta = Vector2.New(160, textRect.sizeDelta.y)
    text.localizationKey = 2147483646
    text.alignment = UnityEngine.TextAnchor.MiddleCenter
    local topGo = UnityEngine.GameObject.Instantiate(source.gameObject, title)
    topGo.name = "BRTNW_DismantleTop2Button"
    local topRect = topGo:GetComponent(rectType)
    topRect.anchorMin = Vector2.New(1, 0.5)
    topRect.anchorMax = Vector2.New(1, 0.5)
    topRect.pivot = Vector2.New(1, 0.5)
    topRect.sizeDelta = Vector2.New(180, 50)
    topRect.anchoredPosition = Vector2.New(k_TopButtonX, 0)
    local topText = topGo:GetComponentInChildren(textType)
    local topTextRect = topText:GetComponent(rectType)
    topTextRect.sizeDelta = Vector2.New(160, topTextRect.sizeDelta.y)
    topText.localizationKey = 2147483646
    topText.alignment = UnityEngine.TextAnchor.MiddleCenter
    host = {kind = kind, component = component, canvas = canvas, canvasRect = canvas:GetComponent(rectType),
      button = go, buttonText = text, topButton = topGo, topButtonText = topText}
    host.kit = kit(component, text.font, canvas.gameObject.layer)
    component:AddButtonListener(go:GetComponent(buttonType), function()
      if F.enabled then
        safe("open", M.OpenPanel, host)
      end
    end)
    component:AddButtonListener(topGo:GetComponent(buttonType), function()
      if F.enabled and topButtonVisible(host) then
        safe("open top", M.OpenTopPanel, host)
      end
    end)
    hosts[kind] = host
    return host
  end

  local function unboundToggle()
    local base = DecomposeTypeConfig[k_BoundOrange]
    local types = {}
    for _, v in pairs(base.ItemType) do
      types[v] = v
    end
    local cfg = {Id = 0, Name = TEXT.unbound, Quality = base.Quality, IsUnderAll = base.IsUnderAll, Bind = 0, ItemType = {}}
    return {cfg = cfg, itemTypeDict = {}, isSelect = false, allCount = 0, selectCount = 0,
      brtnwUnbound = true, brtnwNative = {cfg = cfg, itemTypeDict = types}}
  end

  local stuntRowMoved = setmetatable({}, {__mode = "k"})
  function M.PlaceStuntRow(view, tight)
    local row = view.roleEquipStuntFilterUI
    if nil == row or nil == row.m_GameObject then
      return
    end
    if tight then
      row.m_GameObject.transform:SetLocalPosition(k_StuntRowX, k_StuntRowTightY, 0)
      stuntRowMoved[view] = true
    elseif stuntRowMoved[view] then
      row.m_GameObject.transform:SetLocalPosition(k_StuntRowX, k_StuntRowY, 0)
      stuntRowMoved[view] = nil
    end
  end

  function M.AddUnboundToggle(view)
    if k_GearTab ~= currentTab() or nil == view.toggleDataList or nil ~= view.toggleDataList[2] then
      return false
    end
    if nil == view.toggleBtnList or nil == view.toggleBtnList[2] or nil == view.toggleBtnTextList[2] then
      return false
    end
    view.toggleDataList[2] = unboundToggle()
    view.toggleBtnList[2].gameObject:SetActive(true)
    view.toggleBtnTextList[2].text = TEXT.unbound
    view.toggleObjRoot:SetLocalPosition(k_ToggleRootX, k_ToggleRootTightY, 0)
    return true
  end

  function M.RemoveUnboundToggle(view)
    local list = view and view.toggleDataList
    local toggleData = list and list[2]
    if nil == toggleData or true ~= toggleData.brtnwUnbound then
      return
    end
    if toggleData.isSelect and BagMainModel:GetBagMainComponentType() == CONST.BagMain.BagComponentType.Decompose then
      view:ClickToggle(2)
    end
    list[2] = nil
    view.toggleBtnList[2].gameObject:SetActive(false)
    if k_GearTab == currentTab() then
      view.toggleObjRoot:SetLocalPosition(k_ToggleRootX, k_ToggleRootY, 0)
    end
    M.PlaceStuntRow(view, false)
    view:RefreshToggleOnOff()
  end

  local removing = false
  local nativeCanToggle

  local function nativeTakes(view, toggleData, itemData)
    if true == toggleData.brtnwUnbound then
      return not itemData.itemBind and true == nativeCanToggle(view, toggleData.brtnwNative, itemData)
    end
    return true == nativeCanToggle(view, toggleData, itemData)
  end

  local function stuntMeets(view, itemData)
    local ok, meets = pcall(view.roleEquipStuntFilterUI.IsMeetFilter, view.roleEquipStuntFilterUI, itemData)
    return ok and true == meets
  end

  function M.ReapplyDecompose(view)
    if nil == view or nil == nativeCanToggle or BagMainModel:GetBagMainComponentType() ~= CONST.BagMain.BagComponentType.Decompose then
      return
    end
    if k_StarTab == currentTab() then
      local starFilter = view.skyStarFilterUI
      if nil ~= starFilter and #starFilter:GetAttrQualityList() > 0 then
        starFilter:ClickFilter()
      end
      return
    end
    local selected = {}
    for _, toggleData in pairs(view.toggleDataList or {}) do
      if toggleData.isSelect then
        selected[#selected + 1] = toggleData
      end
    end
    if 0 == #selected then
      return
    end
    M.NewPass()
    for _, item in pairs(BagMainModel:GetBagShowList()) do
      local itemData = item.itemData
      local taken, keep = false, false
      for _, toggleData in ipairs(selected) do
        if nativeTakes(view, toggleData, itemData) then
          taken = true
          if not excludedOrFail("reapply", M.GearExcluded, itemData) and (not view.isRoleEquipPage or stuntMeets(view, itemData)) then
            keep = true
          end
        end
      end
      if taken then
        if keep then
          ItemDecomposeModel:AddDecomposeList(item, item.num, true)
        else
          ItemDecomposeModel:RemoveDecomposeList(item, true)
        end
      end
    end
    ItemDecomposeModel:SetBagDecomposeChange()
  end

  function M.ReapplySell(component)
    if nil == component or BagMainModel:GetBagMainComponentType() ~= CONST.BagMain.BagComponentType.Sell then
      return
    end
    if not component.toggleShow.gameObject.activeSelf and not component.toggleShow4.gameObject.activeSelf then
      return
    end
    M.NewPass()
    local quality, fx = component.qualityCheck or {}, component.fxCheck or {}
    local drop = {}
    for uuid, item in pairs(BagMainModel.sellList or {}) do
      local cfg = ItemConfig[item.configID]
      if nil ~= cfg and BagMainModel:IsCanEquipItem(cfg.ItemType) and quality[cfg.Quality] and fx[maxStuntColor(item.itemData)]
        and excludedOrFail("reapply sell", M.GearExcluded, item.itemData) then
        drop[#drop + 1] = uuid
      end
    end
    for _, uuid in ipairs(drop) do
      BagMainModel.sellList[uuid] = nil
    end
    component:SetToggle()
  end

  function M.Reapply()
    if nil ~= hosts.decompose then
      M.ReapplyDecompose(hosts.decompose.component)
    end
    if nil ~= hosts.sell then
      M.ReapplySell(hosts.sell.component)
    end
  end

  function M.Changed()
    M.Save()
    safe("reapply", M.Reapply)
    refreshButtons()
  end

  local decomposeView

  F:OnModule("MainGame/UI/Module/ItemDecompose/View/BagMainDecompose", function(View)
    F:Wrap(View, "ItemIsCanToggle", function(original)
      nativeCanToggle = original
      return function(self, toggleData, itemData, ...)
        if nil ~= toggleData and true == toggleData.brtnwUnbound then
          if nil == itemData or itemData.itemBind then
            return false
          end
          if not original(self, toggleData.brtnwNative, itemData) then
            return false
          end
          if removing then
            return true
          end
          return not excludedOrFail("unbound", M.GearExcluded, itemData)
        end
        local result = original(self, toggleData, itemData, ...)
        if result and F.enabled and not removing then
          return not excludedOrFail("ItemIsCanToggle", M.GearExcluded, itemData)
        end
        return result
      end
    end, {always = true})
    F:Wrap(View, "ClickToggle", function(original)
      return function(self, toggleIndex, ...)
        M.NewPass()
        local toggleData = self.toggleDataList and self.toggleDataList[toggleIndex]
        local previous = removing
        removing = nil ~= toggleData and true == toggleData.isSelect
        local results = table.pack(pcall(original, self, toggleIndex, ...))
        removing = previous
        if not results[1] then
          error(results[2], 0)
        end
        return table.unpack(results, 2, results.n)
      end
    end)
    F:Before(View, "RefreshToggleLogic", function()
      M.NewPass()
    end, {observe = true})
    F:After(View, "RefreshToggleShow", function(results, self)
      decomposeView = self
      M.PlaceStuntRow(self, M.AddUnboundToggle(self))
      safe("attach decompose", function()
        M.RefreshButton(attach("decompose", self))
      end)
    end)
  end)

  F:OnModule("MainGame/UI/Module/BagMain/View/BagMainSellComponent", function(Component)
    F:Before(Component, "SetToggle", function()
      M.NewPass()
    end, {observe = true})
    F:After(Component, "RefreshToggle", function(results, self)
      safe("attach sell", function()
        M.RefreshButton(attach("sell", self))
      end)
    end)
  end)

  F:OnModule("MainGame/UI/Module/BagMain/Model/BagMainModel", function(Model)
    F:After(Model, "ItemSellCondition", function(results, self, item)
      if results[1] and excludedOrFail("ItemSellCondition", M.GearExcluded, item) then
        results[1] = false
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/ItemDecompose/View/DecomposeSkyStarFilterUI", function(FilterUI)
    F:After(FilterUI, "IsMeetFilter", function(results, self, item)
      if results[1] and (excludedOrFail("IsMeetFilter", M.StarcoreKept, item) or excludedOrFail("IsMeetFilter", M.TopKept, item)) then
        results[1] = false
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/BagMain/View/BagMainView", function(View)
    F:After(View, "OnClose", function()
      hidePanels()
    end, {always = true})
    F:After(View, "SetSortingOrder", function(results, self)
      for _, host in pairs(hosts) do
        for _, field in ipairs({"panel", "topPanel"}) do
          local panel = host[field]
          if nil ~= panel and not is_nil(panel.root) then
            panel.canvas.overrideSorting = true
            panel.canvas.sortingOrder = self:GetSortingOrder() + k_ViewDepthUnit - 1
          end
        end
      end
    end, {always = true})
  end)

  F:OnToggle(function(enabled)
    if not enabled then
      hidePanels()
      if nil ~= decomposeView then
        safe("remove unbound", M.RemoveUnboundToggle, decomposeView)
      end
    end
    refreshButtons()
  end)
end)
