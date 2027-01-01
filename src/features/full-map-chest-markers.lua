BRTNW.Define("full_map_chests", function(F)
  F:OnModule("MainGame/UI/Module/Map/Model/MapData/MapData_InteractiveObj", function(InteractiveObj)
    local MapConst = require("MainGame/UI/Module/Map/Model/MapConst")
    local Base = require("MainGame/UI/Module/Map/Model/MapData/MapBaseData")
    F:Wrap(InteractiveObj, "InitBaseData", function(original)
      return function(self, systemIndex, cfg, ...)
        local staticUnOpenIcon, staticOpenedIcon, fadeWhenOpened, learnedWeatherChest, activeWeatherChest = ...
  self.m_bBRTNWStatic = false
  self.m_bBRTNWActiveWeatherChest = false
  self.m_bBRTNWLearnedWeatherChest = false
  self.m_fBRTNWIconAlpha = 1
  self.m_setLevel = nil
  if nil == systemIndex then
    self.m_bBRTNWStatic = true
    self.m_bBRTNWActiveWeatherChest = activeWeatherChest or false
    self.m_bBRTNWLearnedWeatherChest = learnedWeatherChest or self.m_bBRTNWActiveWeatherChest
    self.m_uID = (self.m_bBRTNWLearnedWeatherChest and "BRTNW_WEATHER_CHEST_" or "BRTNW_CHEST_") .. tostring(cfg.tid)
    self.m_iBindObjectID = cfg.tid
    self.m_iSceneID = cfg.SceneId
    self.m_iMapID = cfg.MapRegion
    self.m_eRootType = MapConst.EMarkRootType.MapMark
    self.m_pBindConfig = cfg
    self.m_bRadar = false
    self.m_setLevel = MapConst.k_MapLevel
    self.m_strEffect = cfg.Effect
    if self.m_bBRTNWActiveWeatherChest then
      self.m_bActive = false ~= MapModel.m_bBRTNWShowChests
      self.m_strIcon = staticUnOpenIcon
    elseif self.m_bBRTNWLearnedWeatherChest then
      self.m_bActive = false ~= MapModel.m_bBRTNWShowChests and MapModel.m_bBRTNWShowCollectedChests
      self.m_strIcon = staticUnOpenIcon
      if fadeWhenOpened then
        self.m_fBRTNWIconAlpha = 0.35
      end
    else
      local isFinished = MapExplorationController:GetInteractiveEventIsFinish(cfg.tid)
      self.m_bActive = false ~= MapModel.m_bBRTNWShowChests and (not isFinished or MapModel.m_bBRTNWShowCollectedChests)
      if isFinished then
        self.m_strIcon = staticOpenedIcon
      else
        self.m_strIcon = staticUnOpenIcon
      end
      if isFinished and fadeWhenOpened then
        self.m_fBRTNWIconAlpha = 0.35
      end
    end
    local x, _, z = cfg.ObjectPos[1] / 10000, cfg.ObjectPos[2] / 10000, cfg.ObjectPos[3] / 10000
    self.m_v2Pos:Set(x, z)
    return
  end
        return original(self, systemIndex, cfg, ...)
      end
    end, {always = true})
    F:Wrap(InteractiveObj, "Destroy", function(original)
      return function(self, ...)
  if self.m_bBRTNWStatic then
    Base.Destroy(self)
    return
  end
        return original(self, ...)
      end
    end, {always = true})
  end)

  local miniMaps = setmetatable({}, {__mode = "k"})

  F:OnModule("MainGame/UI/Module/Map/View/MiniMap/MiniMapBase", function(MiniMapBase)
    F:Wrap(MiniMapBase, "ClearUI", function(original)
      return function(self, ...)
        local results = table.pack(original(self, ...))
        F:Guard("MiniMapBase.ClearUI", function()
  if nil ~= self.m_dicBRTNWChestMapData then
    for _, mapData in pairs(self.m_dicBRTNWChestMapData) do
      mapData:Destroy()
    end
    self.m_dicBRTNWChestMapData = nil
  end
  self.BRTNW_RefreshChestMarkers = nil
        end)
        return table.unpack(results, 1, results.n)
      end
    end, {always = true})
    F:Wrap(MiniMapBase, "RefreshMark", function(original)
      return function(self, refreshFlag, ...)
        miniMaps[self] = true
        if not F.enabled then
          local results = table.pack(original(self, refreshFlag, ...))
          F:Guard("MiniMapBase.RefreshMark", function()
  if nil ~= self.m_dicBRTNWChestMapData then
    for _, mapData in pairs(self.m_dicBRTNWChestMapData) do
      mapData:Destroy()
    end
    self.m_dicBRTNWChestMapData = nil
  end
  self.BRTNW_RefreshChestMarkers = nil
          end)
          return table.unpack(results, 1, results.n)
        end
        local results = table.pack(original(self, false, ...))
        F:Guard("MiniMapBase.RefreshMark", function()
  if nil ~= self.m_dicBRTNWChestMapData then
    for _, mapData in pairs(self.m_dicBRTNWChestMapData) do
      mapData:Destroy()
    end
    self.m_dicBRTNWChestMapData = nil
  end
  self.BRTNW_RefreshChestMarkers = nil
          self.m_dicBRTNWChestMapData = {}
  self.BRTNW_RefreshChestMarkers = function(_, activeRecords)
    if not self:IsValid() or self.m_bRadar then
      return
    end
    local InteractiveObj = require("MainGame/UI/Module/Map/Model/MapData/MapData_InteractiveObj")
    local mapConfig = self.m_pMapConfigData
    local markers = self.m_dicBRTNWChestMapData
    local weatherController = MapExplorationController
    local retained = {}
    local function renderChest(cfg, unOpenIcon, openedIcon, fadeWhenOpened, learned, active)
      if cfg.SceneId ~= mapConfig.m_iSceneID or nil == mapConfig.m_dicAreaRange[cfg.MapRegion] then
        return
      end
      local key = (learned or active) and "weather_" .. tostring(cfg.tid) or "static_" .. tostring(cfg.tid)
      local finished = not (learned or active) and nil ~= weatherController and nil ~= weatherController.GetInteractiveEventIsFinish and weatherController:GetInteractiveEventIsFinish(cfg.tid) or false
      local visible = (nil == cfg.BRTNWSceneMark and false ~= MapModel.m_bBRTNWShowChests or nil ~= cfg.BRTNWSceneMark and nil ~= MapModel.m_tBRTNWSceneMarkShow and false ~= MapModel.m_tBRTNWSceneMarkShow[cfg.BRTNWSceneMark]) and (active or (learned and MapModel.m_bBRTNWShowCollectedChests) or (not learned and (not finished or MapModel.m_bBRTNWShowCollectedChests)))
      local icon = finished and openedIcon or unOpenIcon
      local alpha = fadeWhenOpened and (learned or finished) and 0.35 or 1
      retained[key] = true
      local mapData = markers[key]
      if nil == mapData then
        mapData = InteractiveObj:NewProxy()
        mapData:InitBaseData(nil, cfg, unOpenIcon, openedIcon, fadeWhenOpened, learned, active)
        if nil ~= cfg.BRTNWSceneMark then
          mapData.m_bActive = visible
        end
        markers[key] = mapData
        self:CreateMark(mapData, nil, true)
      else
        local stateChanged = mapData.m_bActive ~= visible or mapData.m_strIcon ~= icon or mapData.m_fBRTNWIconAlpha ~= alpha or mapData.m_bBRTNWLearnedWeatherChest ~= (learned or active) or mapData.m_bBRTNWActiveWeatherChest ~= active
        local alphaChanged = mapData.m_fBRTNWIconAlpha ~= alpha
        mapData.m_bBRTNWLearnedWeatherChest = learned or active
        mapData.m_bBRTNWActiveWeatherChest = active
        mapData.m_pBindConfig = cfg
        mapData.m_bActive = visible
        mapData.m_strIcon = icon
        mapData.m_fBRTNWIconAlpha = alpha
        if stateChanged then
          local ui = self:GetMark(mapData)
          if nil ~= ui then
            if alphaChanged then
              ui:RefreshIcon()
            end
            ui:OnActiveChange()
            ui:OnIconChange()
            ui:Refresh()
          end
        end
      end
    end
    local chestConfigByScene = MapModel.m_BRTNWChestConfigByScene
    if nil == chestConfigByScene then
      chestConfigByScene = {}
      local sceneId2WorldId = {}
      for _, sceneCfg in pairs(SceneConfig) do
        if 0 ~= sceneCfg.LargeSceneId then
          sceneId2WorldId[sceneCfg.Id] = sceneCfg.LargeSceneId
        end
      end
      local contractByType = {}
      local contracts = {
        {id = 1, icon = "icon_map_mark_030"},
        {id = 2, icon = "icon_map_mark_032"},
        {id = 8, icon = "icon_map_mark_045"}
      }
      if nil ~= ExploreEventTableConfig and nil ~= SceneTriggerConfigTable then
        for _, contract in ipairs(contracts) do
          local eventCfg = ExploreEventTableConfig[contract.id]
          if nil ~= eventCfg and eventCfg.Icon == contract.icon and nil ~= eventCfg.EventType and nil ~= eventCfg.EventParameter then
            local typeContracts = contractByType[eventCfg.EventType]
            if nil == typeContracts then
              typeContracts = {}
              contractByType[eventCfg.EventType] = typeContracts
            end
            for _, parameter in ipairs(eventCfg.EventParameter) do
              if type(parameter) == "table" and nil ~= parameter[1] and nil == parameter[2] then
                local existing = typeContracts[parameter[1]]
                if nil == existing then
                  typeContracts[parameter[1]] = contract
                elseif existing.id ~= contract.id then
                  typeContracts[parameter[1]] = false
                end
              end
            end
          end
        end
        for _, cfg in pairs(InteractivePlacingConfig) do
          local triggerCfg = SceneTriggerConfigTable[cfg.TriggerId]
          local pos = cfg.ObjectPos
          local typeContracts = nil ~= triggerCfg and contractByType[triggerCfg.Type] or nil
          local contract = nil ~= typeContracts and typeContracts[triggerCfg.subType] or nil
          local isMonsterChest = nil ~= triggerCfg
            and 7100001 == cfg.TriggerId
            and 100 == triggerCfg.Type
            and 0 == triggerCfg.subType
            and 60008 == triggerCfg.EntityId
            and 60008 == triggerCfg.ModelId
            and 70006 == triggerCfg.InteractId
            and 4 == cfg.Type
            and 1 == cfg.ViewType
          local worldId = sceneId2WorldId[cfg.SceneId]
          if (contract or isMonsterChest) and nil ~= worldId and nil ~= cfg.tid and 0 ~= cfg.SceneId and 0 ~= cfg.MapRegion and nil ~= pos and nil ~= pos[1] and nil ~= pos[2] and nil ~= pos[3] and not (0 == pos[1] and 0 == pos[2] and 0 == pos[3]) then
            local unOpenIcon = isMonsterChest and "icon_map_mark_045" or contract.icon
            local openedIcon = isMonsterChest and "icon_map_mark_045" or (8 == contract.id and contract.icon or cfg.OpenedIcon)
            if nil ~= openedIcon and "" ~= openedIcon then
              local sceneData = chestConfigByScene[cfg.SceneId]
              if nil == sceneData then
                sceneData = {}
                chestConfigByScene[cfg.SceneId] = sceneData
              end
              sceneData[#sceneData + 1] = {
                cfg = cfg,
                unOpenIcon = unOpenIcon,
                openedIcon = openedIcon,
                fadeWhenOpened = isMonsterChest or 8 == contract.id
              }
            end
          end
        end
      end
      MapModel.m_BRTNWChestConfigByScene = chestConfigByScene
    end
    for _, entry in ipairs(chestConfigByScene[mapConfig.m_iSceneID] or {}) do
      renderChest(entry.cfg, entry.unOpenIcon, entry.openedIcon, entry.fadeWhenOpened, false, false)
    end
    local collectedWeatherRecords = nil ~= weatherController and nil ~= weatherController.GetBRTNWWeatherChestRecords and weatherController:GetBRTNWWeatherChestRecords() or {}
    local seenKeys = {}
    local learnedRingColors = {
      sun = Color.New(1, 0.55, 0.05, 1),
      rain = Color.New(0.25, 0.65, 1, 1),
      snow = Color.New(0.9, 0.95, 1, 1),
      butterfly = Color.New(0.1, 0.85, 0.7, 1)
    }
    local function renderWeather(record, active, collected)
      if record.SceneId ~= mapConfig.m_iSceneID or nil == mapConfig.m_dicAreaRange[record.MapRegion] then
        return
      end
      local key = string.format("%d,%.0f,%.0f,%s", record.SceneId, record.PosX, record.PosZ, record.Kind)
      if seenKeys[key] then
        return
      end
      seenKeys[key] = true
      local cfg = {
        tid = key,
        SceneId = record.SceneId,
        MapRegion = record.MapRegion,
        ObjectPos = {record.PosX * 10000, record.PosY * 10000, record.PosZ * 10000},
        Effect = "",
        BRTNWIconScale = 1,
        BRTNWIconRingColor = learnedRingColors[record.Kind]
      }
      renderChest(cfg, "icon_map_mark_045", "icon_map_mark_045", collected, not active, active)
    end
    local currentWeatherRecords = activeRecords
    if nil == currentWeatherRecords and nil ~= weatherController and nil ~= weatherController.GetBRTNWActiveWeatherChestRecords then
      currentWeatherRecords = weatherController:GetBRTNWActiveWeatherChestRecords()
    end
    for _, record in ipairs(currentWeatherRecords or {}) do
      renderWeather(record, true, false)
    end
    if MapModel.m_bBRTNWShowCollectedChests then
      for _, record in ipairs(collectedWeatherRecords) do
        renderWeather(record, false, true)
      end
    end
    local sceneMarkShow = MapModel.m_tBRTNWSceneMarkShow or {}
    local sceneMarkCategoryByIcon = {
      icon_map_mark_kpmw = "card",
      icon_map_mark_cp = "recipe",
      icon_map_mark_rw = "quest",
      icon_map_mark_rw01 = "quest",
      icon_map_mark_jd = "observation"
    }
    local photoConfigByScene = MapModel.m_BRTNWPhotoConfigByScene
    if nil == photoConfigByScene then
      photoConfigByScene = {}
      if nil ~= PhotoTaskConfig then
        for _, cfg in pairs(InteractivePlacingConfig) do
          local photoTaskId = nil ~= cfg.Parameter and cfg.Parameter.PhotoTaskId or nil
          local photoTask = nil ~= photoTaskId and PhotoTaskConfig[photoTaskId] or nil
          local pos = cfg.ObjectPos
          if nil ~= photoTask and nil ~= photoTask.TargetId and 0 ~= photoTask.TargetId and 0 ~= cfg.SceneId and 0 ~= cfg.MapRegion and nil ~= cfg.UnOpenIcon and "" ~= cfg.UnOpenIcon and nil ~= cfg.OpenedIcon and "" ~= cfg.OpenedIcon and nil ~= pos and nil ~= pos[1] and nil ~= pos[2] and nil ~= pos[3] then
            local sceneData = photoConfigByScene[cfg.SceneId]
            if nil == sceneData then
              sceneData = {}
              photoConfigByScene[cfg.SceneId] = sceneData
            end
            sceneData[#sceneData + 1] = {
              cfg = {
                tid = photoTask.TargetId,
                SceneId = cfg.SceneId,
                MapRegion = cfg.MapRegion,
                ObjectPos = pos,
                Effect = cfg.Effect,
                BRTNWSceneMark = "photo"
              },
              unOpenIcon = cfg.UnOpenIcon,
              openedIcon = cfg.OpenedIcon
            }
          end
        end
      end
      MapModel.m_BRTNWPhotoConfigByScene = photoConfigByScene
    end
    for _, entry in ipairs(photoConfigByScene[mapConfig.m_iSceneID] or {}) do
      renderChest(entry.cfg, entry.unOpenIcon, entry.openedIcon, false, false, false)
    end
    local sceneHero = XHObjectManager.GetHero()
    local sceneManager = nil ~= sceneHero and sceneHero.m_InteractiveObjectManagerComponent or nil
    local sceneInfoDict = nil ~= sceneManager and sceneManager.m_InteractiveObjectInfoDict or nil
    if nil ~= sceneInfoDict then
      for _, info in pairs(sceneInfoDict) do
        local placing = nil ~= info and nil ~= info.PlacingId and InteractivePlacingConfig[info.PlacingId] or nil
        local category = nil ~= placing and sceneMarkCategoryByIcon[placing.UnOpenIcon] or nil
        if nil ~= category and false ~= sceneMarkShow[category] and nil ~= info.SystemIndex and nil ~= info.SceneID and nil ~= info.PosX and nil ~= info.PosY and nil ~= info.PosZ then
          local mapRegion = MapController:GetMapIDBySceneID_Box(info.SceneID, info.PosX, info.PosY, info.PosZ)
          if nil ~= mapRegion and 0 ~= mapRegion then
            renderChest({
              tid = "scene_" .. tostring(info.SystemIndex),
              SceneId = info.SceneID,
              MapRegion = mapRegion,
              ObjectPos = {info.PosX * 10000, info.PosY * 10000, info.PosZ * 10000},
              Effect = "",
              BRTNWIconScale = 0.75,
              BRTNWSceneMark = category
            }, placing.UnOpenIcon, placing.UnOpenIcon, false, false, true)
          end
        end
      end
    end
    for key, mapData in pairs(markers) do
      if not retained[key] then
        self:RemoveTips(mapData)
        self:RemoveMark(mapData)
        mapData:Destroy()
        markers[key] = nil
      end
    end
  end
  self:BRTNW_RefreshChestMarkers()
        end)
        if refreshFlag then
          self:UpdateMark()
        end
        return table.unpack(results, 1, results.n)
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/Map/View/Mark/MapMarkBase", function(MarkBase)
    F:Wrap(MarkBase, "RefreshIcon", function(original)
      return function(self, ...)
        local results = table.pack(original(self, ...))
        if self.icon ~= nil then
          F:Guard("MarkBase.RefreshIcon", function()
  local ringColor = nil
  if self.m_pMapData.m_bBRTNWLearnedWeatherChest and nil ~= self.m_pMapData.m_pBindConfig then
    ringColor = self.m_pMapData.m_pBindConfig.BRTNWIconRingColor
  end
  local weatherOutline = self.m_pBRTNWWeatherOutline
  if nil ~= ringColor then
    if nil == weatherOutline then
      local outlineType = typeof(SGEngine.UI.SGOutlineBetter)
      weatherOutline = self.icon.gameObject:GetComponent(outlineType)
      if nil == weatherOutline then
        weatherOutline = SGEngine.Core.ForLuaUtility.GetOrAddComponent(self.icon.gameObject, outlineType)
      end
      self.m_pBRTNWWeatherOutline = weatherOutline
    end
    if nil ~= weatherOutline then
      weatherOutline.effectColor = ringColor
      weatherOutline.effectDistance = Vector2.New(2, 2)
      weatherOutline.useGraphicAlpha = true
      weatherOutline.enabled = true
    end
  elseif nil ~= weatherOutline then
    weatherOutline.enabled = false
  end
  local iconScale = self.m_pMapData.m_bBRTNWLearnedWeatherChest and self.m_pMapData.m_pBindConfig.BRTNWIconScale or nil
  if nil ~= iconScale then
    self.icon.transform:SetLocalScale(iconScale)
    self.m_bBRTNWWeatherIconScaled = 1 ~= iconScale
  elseif self.m_bBRTNWWeatherIconScaled then
    self.icon.transform:SetLocalScale(1)
    self.m_bBRTNWWeatherIconScaled = false
  end
  if self.m_pMapData.m_bBRTNWStatic then
    local alpha = self.m_pMapData.m_fBRTNWIconAlpha or 1
    self.icon.color = Color.New(1, 1, 1, alpha)
    self.m_bBRTNWFadedIcon = alpha < 1
  elseif self.m_bBRTNWFadedIcon then
    self.icon.color = Color.white
    self.m_bBRTNWFadedIcon = false
  end
          end)
        end
        return table.unpack(results, 1, results.n)
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/Map/View/MapView", function(MapView)
    F:Wrap(MapView, "OnInit", function(original)
      return function(self, ...)
        local results = table.pack(original(self, ...))
        F:Guard("MapView.OnInit", function()
  local PlayerPrefsHelper = require("MainGame/Common/Helper/PlayerPrefsHelper")
  local collectedKey = "BRTNW_ShowCollectedChests"
  local showChestsKey = "BRTNW_ShowChests"
  local showCollected = false
  if PlayerPrefsHelper.HasKeyByPlayerId(collectedKey) then
    showCollected = PlayerPrefsHelper.GetBoolByPlayerId(collectedKey)
  end
  local showChests = true
  if PlayerPrefsHelper.HasKeyByPlayerId(showChestsKey) then
    showChests = PlayerPrefsHelper.GetBoolByPlayerId(showChestsKey)
  end
  MapModel.m_bBRTNWShowCollectedChests = showCollected
  MapModel.m_bBRTNWShowChests = showChests
  local customLabelLocalizationKey = 2147483646

  local showChestsObject = UnityEngine.GameObject.Instantiate(self.worldPanel.areaWorldToggle.gameObject, self.worldPanel.areaWorldToggle.transform.parent)
  showChestsObject.name = "BRTNW_ShowChests"
  showChestsObject.transform:SetParent(self.areaPanel.m_Transform, true)
  local showChestsRect = showChestsObject:GetComponent(typeof(UnityEngine.RectTransform))
  if nil ~= showChestsRect then
    local showChestsPosition = showChestsRect.anchoredPosition
    showChestsRect.anchoredPosition = Vector2.New(showChestsPosition.x, showChestsPosition.y + 175.0)
  end
  local showChestsToggle = showChestsObject:GetComponent(typeof(UnityEngine.UI.Toggle))
  showChestsToggle.group = nil
  local showChestsOnLabelTransform = showChestsObject.transform:Find("on/txt")
  if nil ~= showChestsOnLabelTransform then
    self.m_BRTNWShowChestsOnLabel = showChestsOnLabelTransform:GetComponent(typeof(SGEngine.UI.SGText))
    self.m_BRTNWShowChestsOnLabel.localizationKey = customLabelLocalizationKey
  end
  local showChestsOffLabelTransform = showChestsObject.transform:Find("off/txt")
  if nil ~= showChestsOffLabelTransform then
    self.m_BRTNWShowChestsOffLabel = showChestsOffLabelTransform:GetComponent(typeof(SGEngine.UI.SGText))
    self.m_BRTNWShowChestsOffLabel.localizationKey = customLabelLocalizationKey
  end
  showChestsToggle:SetIsOnWithoutNotify(showChests)
  if nil ~= self.m_BRTNWShowChestsOnLabel then
    self.m_BRTNWShowChestsOnLabel.text = "Show Chests"
  end
  if nil ~= self.m_BRTNWShowChestsOffLabel then
    self.m_BRTNWShowChestsOffLabel.text = "Show Chests"
  end
  self.m_BRTNWShowChestsToggle = showChestsToggle

  local collectedObject = UnityEngine.GameObject.Instantiate(self.worldPanel.areaWorldToggle.gameObject, self.worldPanel.areaWorldToggle.transform.parent)
  collectedObject.name = "BRTNW_ShowCollectedChests"
  collectedObject.transform:SetParent(self.areaPanel.m_Transform, true)
  local collectedRect = collectedObject:GetComponent(typeof(UnityEngine.RectTransform))
  if nil ~= collectedRect then
    local collectedPosition = collectedRect.anchoredPosition
    collectedRect.anchoredPosition = Vector2.New(collectedPosition.x, collectedPosition.y + 100.0)
  end
  local collectedToggle = collectedObject:GetComponent(typeof(UnityEngine.UI.Toggle))
  collectedToggle.group = nil
  local collectedOnLabelTransform = collectedObject.transform:Find("on/txt")
  if nil ~= collectedOnLabelTransform then
    self.m_BRTNWShowCollectedOnLabel = collectedOnLabelTransform:GetComponent(typeof(SGEngine.UI.SGText))
    self.m_BRTNWShowCollectedOnLabel.localizationKey = customLabelLocalizationKey
  end
  local collectedOffLabelTransform = collectedObject.transform:Find("off/txt")
  if nil ~= collectedOffLabelTransform then
    self.m_BRTNWShowCollectedOffLabel = collectedOffLabelTransform:GetComponent(typeof(SGEngine.UI.SGText))
    self.m_BRTNWShowCollectedOffLabel.localizationKey = customLabelLocalizationKey
  end
  collectedToggle:SetIsOnWithoutNotify(showCollected)
  if nil ~= self.m_BRTNWShowCollectedOnLabel then
    self.m_BRTNWShowCollectedOnLabel.text = "Collected"
  end
  if nil ~= self.m_BRTNWShowCollectedOffLabel then
    self.m_BRTNWShowCollectedOffLabel.text = "Collected"
  end
  self.m_BRTNWShowCollectedToggle = collectedToggle

  self.m_BRTNWReloadToggleState = function()
    local latestCollected = false
    if PlayerPrefsHelper.HasKeyByPlayerId(collectedKey) then
      latestCollected = PlayerPrefsHelper.GetBoolByPlayerId(collectedKey)
    end
    local latestShowChests = true
    if PlayerPrefsHelper.HasKeyByPlayerId(showChestsKey) then
      latestShowChests = PlayerPrefsHelper.GetBoolByPlayerId(showChestsKey)
    end
    MapModel.m_bBRTNWShowCollectedChests = latestCollected
    MapModel.m_bBRTNWShowChests = latestShowChests
    showChestsToggle:SetIsOnWithoutNotify(latestShowChests)
    collectedToggle:SetIsOnWithoutNotify(latestCollected)
  end

  self:AddValueChangedListener(showChestsToggle, function(isOn)
    MapModel.m_bBRTNWShowChests = isOn
    PlayerPrefsHelper.SetBoolByPlayerId(showChestsKey, isOn)
    if self.m_bArea and self.areaPanel.m_MiniMap:IsValid() and nil ~= self.areaPanel.m_MiniMap.BRTNW_RefreshChestMarkers then
      self.areaPanel.m_MiniMap:BRTNW_RefreshChestMarkers()
    end
  end)
  self:AddValueChangedListener(collectedToggle, function(isOn)
    MapModel.m_bBRTNWShowCollectedChests = isOn
    PlayerPrefsHelper.SetBoolByPlayerId(collectedKey, isOn)
    if self.m_bArea and self.areaPanel.m_MiniMap:IsValid() and nil ~= self.areaPanel.m_MiniMap.BRTNW_RefreshChestMarkers then
      self.areaPanel.m_MiniMap:BRTNW_RefreshChestMarkers()
    end
  end)
  local sceneMarkCategories = {
    {key = "BRTNW_SceneMarkCards", field = "card", icon = "icon_map_mark_kpmw", row = 3},
    {key = "BRTNW_SceneMarkRecipes", field = "recipe", icon = "icon_map_mark_cp", row = 3 + 1},
    {key = "BRTNW_SceneMarkQuests", field = "quest", icon = "icon_map_mark_rw", row = 3 + 2},
    {key = "BRTNW_SceneMarkObservation", field = "observation", icon = "icon_map_mark_jd", row = 3 + 3},
    {key = "BRTNW_SceneMarkPhotos", field = "photo", icon = "icon_map_mark_028", row = 3 + 4}
  }
  local sceneMarkOffColor = Color.New(1, 1, 1, 0.45)
  MapModel.m_tBRTNWSceneMarkShow = {}
  self.m_tBRTNWSceneMarkToggles = {}
  local function LoadSceneMark(category)
    local show = true
    if PlayerPrefsHelper.HasKeyByPlayerId(category.key) then
      show = PlayerPrefsHelper.GetBoolByPlayerId(category.key)
    end
    MapModel.m_tBRTNWSceneMarkShow[category.field] = show
    return show
  end
  local function AnchorRight(rect, rightExtent)
    if nil == rect then
      return
    end
    local position = rect.anchoredPosition
    rect.anchorMin = Vector2.New(1, 0.5)
    rect.anchorMax = Vector2.New(1, 0.5)
    rect.anchoredPosition = Vector2.New(1309.01 - rightExtent, position.y)
  end
  local function CompactIconToggle(markObject, icon, show)
    local markRect = markObject:GetComponent(typeof(UnityEngine.RectTransform))
    if nil ~= markRect then
      markRect.sizeDelta = Vector2.New(253.0, markRect.sizeDelta.y)
      AnchorRight(markRect, 94.88)
    end
    markObject.transform:SetLocalScale(0.75, 0.75, 1)
    for _, childPath in ipairs({"dt_0006", "on", "off"}) do
      local childTransform = markObject.transform:Find(childPath)
      local childRect = nil ~= childTransform and childTransform:GetComponent(typeof(UnityEngine.RectTransform)) or nil
      if nil ~= childRect then
        local childPosition = childRect.anchoredPosition
        if "dt_0006" == childPath then
          childRect.anchoredPosition = Vector2.New(0, childPosition.y)
          childRect.sizeDelta = Vector2.New(253.0, childRect.sizeDelta.y)
        else
          childRect.anchoredPosition = Vector2.New(childPosition.x - -24.65, childPosition.y)
        end
      end
    end
    for _, labelPath in ipairs({"on/txt", "off/txt"}) do
      local labelTransform = markObject.transform:Find(labelPath)
      if nil ~= labelTransform then
        labelTransform.gameObject:SetActive(false)
      end
    end
    local iconObject = UnityEngine.GameObject.New("BRTNW_SceneMarkIcon")
    local iconRect = SGEngine.Core.ForLuaUtility.GetOrAddComponent(iconObject, typeof(UnityEngine.RectTransform))
    CommonUtil.ResetTransform(iconObject.transform, markObject.transform)
    iconRect.anchorMin = Vector2.New(0.5, 0.5)
    iconRect.anchorMax = Vector2.New(0.5, 0.5)
    iconRect.pivot = Vector2.New(0.5, 0.5)
    iconRect.sizeDelta = Vector2.New(96.0, 96.0)
    iconRect.anchoredPosition = Vector2.New(66.5, 0)
    local iconImage = SGEngine.Core.ForLuaUtility.GetOrAddComponent(iconObject, typeof(SGEngine.UI.SGImage))
    iconImage.raycastTarget = false
    self:SetImage(iconImage, icon)
    iconImage.color = show and Color.white or sceneMarkOffColor
    return iconImage
  end
  collectedObject.transform:SetLocalScale(0.75, 0.75, 1)
  AnchorRight(collectedRect, 111.63)
  local showChestsIcon = CompactIconToggle(showChestsObject, "icon_map_mark_030", showChests)
  self:AddValueChangedListener(showChestsToggle, function(isOn)
    showChestsIcon.color = isOn and Color.white or sceneMarkOffColor
  end)
  for _, category in ipairs(sceneMarkCategories) do
    local show = LoadSceneMark(category)
    local markObject = UnityEngine.GameObject.Instantiate(self.worldPanel.areaWorldToggle.gameObject, self.worldPanel.areaWorldToggle.transform.parent)
    markObject.name = "BRTNW_SceneMark_" .. category.field
    markObject.transform:SetParent(self.areaPanel.m_Transform, true)
    local markRect = markObject:GetComponent(typeof(UnityEngine.RectTransform))
    if nil ~= markRect then
      local markPosition = markRect.anchoredPosition
      markRect.anchoredPosition = Vector2.New(markPosition.x, markPosition.y + 100 + (category.row - 1) * 75.0)
    end
    local iconImage = CompactIconToggle(markObject, category.icon, show)
    local markToggle = markObject:GetComponent(typeof(UnityEngine.UI.Toggle))
    markToggle.group = nil
    markToggle:SetIsOnWithoutNotify(show)
    self.m_tBRTNWSceneMarkToggles[category.field] = {toggle = markToggle, image = iconImage, category = category}
    self:AddValueChangedListener(markToggle, function(isOn)
      MapModel.m_tBRTNWSceneMarkShow[category.field] = isOn
      PlayerPrefsHelper.SetBoolByPlayerId(category.key, isOn)
      iconImage.color = isOn and Color.white or sceneMarkOffColor
      if self.m_bArea and self.areaPanel.m_MiniMap:IsValid() and nil ~= self.areaPanel.m_MiniMap.BRTNW_RefreshChestMarkers then
        self.areaPanel.m_MiniMap:BRTNW_RefreshChestMarkers()
      end
    end)
  end
  local sceneMarkBaseReload = self.m_BRTNWReloadToggleState
  self.m_BRTNWReloadToggleState = function()
    sceneMarkBaseReload()
    showChestsIcon.color = false ~= MapModel.m_bBRTNWShowChests and Color.white or sceneMarkOffColor
    for _, entry in pairs(self.m_tBRTNWSceneMarkToggles) do
      local show = LoadSceneMark(entry.category)
      entry.toggle:SetIsOnWithoutNotify(show)
      entry.image.color = show and Color.white or sceneMarkOffColor
    end
  end

local PlayerPrefsHelper = require("MainGame/Common/Helper/PlayerPrefsHelper")
local BRTNWWeatherAlerts = {}
local brtnwAlertKey = "BRTNW_WeatherAlertScenes"

function BRTNWWeatherAlerts.PlayerId()
  return RoleInfoModel and RoleInfoModel.playerData and RoleInfoModel.playerData.playerId
end

function BRTNWWeatherAlerts.State(weather)
  if 1001 == weather or 1009 == weather then
    return 1
  elseif nil ~= weather and 1002 <= weather and weather <= 1005 then
    return 2
  elseif nil ~= weather and 1006 <= weather and weather <= 1008 then
    return 3
  end
  return 0
end

BRTNWWeatherAlerts.baseWeather = {1001, 1003, 1007}
BRTNWWeatherAlerts.specialBase = 100

function BRTNWWeatherAlerts.Entries()
  local byScene = {}
  local function sceneEntry(sceneId)
    local config = SceneConfig[sceneId]
    if nil == config or nil == config.Weather or 0 == config.Weather or GameSettings.WeatherMaintainId == config.Weather then
      return nil
    end
    local entry = byScene[sceneId]
    if nil == entry then
      entry = {scene = sceneId, name = config.SceneName, options = {}, states = {}, count = 0, state = 0}
      byScene[sceneId] = entry
    end
    return entry
  end
  for _, row in pairs(NewExplorePositionTableConfig) do
    if nil ~= row.WeatherId then
      local entry = sceneEntry(row.SceneId)
      if nil ~= entry then
        entry.count = entry.count + 1
        for _, weather in pairs(row.WeatherId) do
          local state = BRTNWWeatherAlerts.State(weather)
          local base = BRTNWWeatherAlerts.baseWeather[state]
          local weatherConfig = base and WeatherEffectConfigTable[base]
          if nil ~= weatherConfig and not entry.states[state] then
            entry.options[#entry.options + 1] = {state = state, icon = weatherConfig.PreIcon}
            entry.states[state] = true
          end
        end
      end
    end
  end
  for i = 1, #SpecialWeatherRefreshConfig do
    local row = SpecialWeatherRefreshConfig[i]
    local special = row and SpecialWeatherEffectConfig[row.SpecialWeatherName]
    local entry = special and sceneEntry(row.SceneId)
    if entry and not string.IsNullOrEmpty(special.SpecialPreIcon) then
      local state = BRTNWWeatherAlerts.specialBase + row.SpecialWeatherName
      if not entry.states[state] then
        entry.options[#entry.options + 1] = {state = state, icon = special.SpecialPreIcon}
        entry.states[state] = true
      end
    end
  end
  if nil ~= BRTNWWeatherAlerts.PlayerId() and PlayerPrefsHelper.HasKeyByPlayerId(brtnwAlertKey) then
    for token in string.gmatch(PlayerPrefsHelper.GetStringByPlayerId(brtnwAlertKey), "[^|]+") do
      local sceneText, stateText = string.match(token, "^(%d+):(%d+)$")
      if nil ~= sceneText then
        local entry = byScene[tonumber(sceneText)]
        local state = tonumber(stateText)
        if nil ~= entry and entry.states[state] then
          entry.state = state
        end
      end
    end
  end
  local entries = {}
  for _, entry in pairs(byScene) do
    if nil ~= entry.name and nil ~= next(entry.options) then
      table.sort(entry.options, function(a, b)
        return a.state < b.state
      end)
      entries[#entries + 1] = entry
    end
  end
  table.sort(entries, function(a, b)
    if a.count == b.count then
      return a.scene < b.scene
    end
    return a.count > b.count
  end)
  return entries
end

function BRTNWWeatherAlerts.Save(entries, ownerId)
  if nil == ownerId or ownerId ~= BRTNWWeatherAlerts.PlayerId() then
    return false
  end
  local parts = {}
  for _, entry in ipairs(entries) do
    if entry.states[entry.state] then
      parts[#parts + 1] = tostring(entry.scene) .. ":" .. tostring(entry.state)
    end
  end
  PlayerPrefsHelper.SetStringByPlayerId(brtnwAlertKey, table.concat(parts, "|"))
  return true
end

function BRTNWWeatherAlerts.Forecast(slot, scene)
  local day = math.floor(slot / 24)
  local hour = slot % 24 + 1
  local dayData = WeatherModel.dayWeatherDic[day]
  local sceneData = dayData and dayData.sceneWeatherDic[scene]
  if nil == sceneData or nil == sceneData.hourWeatherDic[hour] then
    return nil
  end
  return WeatherModel:GetWeather(day, scene, hour)
end

function BRTNWWeatherAlerts.Onset(slot, scene, state)
  local weather, effect = BRTNWWeatherAlerts.Forecast(slot, scene)
  local previous, previousEffect = BRTNWWeatherAlerts.Forecast(slot - 1, scene)
  if nil == weather or nil == previous then
    return nil
  end
  if state > BRTNWWeatherAlerts.specialBase then
    local special = state - BRTNWWeatherAlerts.specialBase
    if effect == special and previousEffect ~= special then
      local config = SpecialWeatherEffectConfig[special]
      return config and config.SpecialWeatherName
    end
  elseif BRTNWWeatherAlerts.State(weather) == state and BRTNWWeatherAlerts.State(previous) ~= state then
    local config = WeatherEffectConfigTable[weather]
    return config and config.WeatherName
  end
  return nil
end

function BRTNWWeatherAlerts.Clock()
  local gameTime, day = WeatherModel:ConvertToGameTime(DateTimeManager.GetServerTimestamp_MS())
  local secondsPerDay = 0
  for i = 1, #WeatherTimeStartConfigTable do
    secondsPerDay = secondsPerDay + WeatherTimeStartConfigTable[i].RealSecond
  end
  if secondsPerDay <= 0 then
    return nil
  end
  local slot = day * 24 + math.max(0, math.ceil(gameTime / 3600000) - 1)
  local delay = (3600000 - gameTime % 3600000) / 86400000 * secondsPerDay + 0.05
  return slot, delay, secondsPerDay / 24
end

BRTNWWeatherAlerts.nearSeconds = 60

function BRTNWWeatherAlerts.SecondsUntil(delay, ahead, hourSeconds)
  if nil == delay or nil == hourSeconds then
    return nil
  end
  return delay + (ahead - 1) * hourSeconds
end

function BRTNWWeatherAlerts.MinutesUntil(delay, ahead, hourSeconds)
  local seconds = BRTNWWeatherAlerts.SecondsUntil(delay, ahead, hourSeconds)
  if nil == seconds then
    return nil
  end
  return math.ceil(seconds / 60)
end

function BRTNWWeatherAlerts.RunLength(slot, scene, state)
  local count = 0
  while count <= 48 do
    local weather = BRTNWWeatherAlerts.Forecast(slot + count, scene)
    if nil == weather then
      return count, false
    end
    if BRTNWWeatherAlerts.State(weather) ~= state then
      return count, true
    end
    count = count + 1
  end
  return count, false
end

BRTNWWeatherAlerts.soundEvent = "SFX_poring_hit_success"

function BRTNWWeatherAlerts.PlayAlert()
  return AudioManager.PlayUISound(BRTNWWeatherAlerts.soundEvent)
end

do
  local panelObject
  local backdropObject
  local cogObject
  local ok = xpcall(function()
    local Core_ForLuaUtility = SGEngine.Core.ForLuaUtility
    local imageType = typeof(SGEngine.UI.SGImage)
    local textType = typeof(SGEngine.UI.SGText)
    local rectType = typeof(UnityEngine.RectTransform)
    local buttonType = typeof(SGEngine.UI.SGButton)
    local scrollRectType = typeof(UnityEngine.UI.ScrollRect)
    local maskType = System.Type.GetType("UnityEngine.UI.RectMask2D, UnityEngine.UI")
    local rowHeight = 56
    local panelWidth = 470
    local panelHeight = 620
    local viewHeight = 470
    local baseFont = self.areaPanel.mapName.font
    local parentTransform = self.areaPanel.m_Transform

    local function makeObject(name, parent, width, height)
      local object = UnityEngine.GameObject.New(name)
      local rect = Core_ForLuaUtility.GetOrAddComponent(object, rectType)
      CommonUtil.ResetTransform(object.transform, parent)
      rect.anchorMin = Vector2.New(0.5, 0.5)
      rect.anchorMax = Vector2.New(0.5, 0.5)
      rect.pivot = Vector2.New(0.5, 0.5)
      rect.sizeDelta = Vector2.New(width, height)
      rect.anchoredPosition = Vector2.New(0, 0)
      return object, rect
    end

    local function makeImage(name, parent, width, height, color)
      local object, rect = makeObject(name, parent, width, height)
      local image = Core_ForLuaUtility.GetOrAddComponent(object, imageType)
      image.color = color
      image.raycastTarget = true
      return object, rect, image
    end

    local function makeText(name, parent, width, height, size, color)
      local object, rect = makeObject(name, parent, width, height)
      local label = Core_ForLuaUtility.GetOrAddComponent(object, textType)
      label.localizationKey = 2147483646
      label.font = baseFont
      label.fontSize = size
      label.color = color
      label.alignment = UnityEngine.TextAnchor.MiddleLeft
      label.raycastTarget = false
      label.text = ""
      return object, rect, label
    end

    local ownerId
    local tracked = {}
    local rows = {}
    local statusText
    local scrollRect
    local contentRect
    local handleRect

    local function closePanel()
      panelObject:SetActive(false)
      backdropObject:SetActive(false)
    end

    local function saveAlerts()
      if BRTNWWeatherAlerts.Save(tracked, ownerId) then
        MapExplorationController:BRTNWRefreshWeatherAlerts()
      else
        closePanel()
      end
    end
    self.m_BRTNWSaveAlertScenes = saveAlerts

    backdropObject = makeImage("BRTNW_WeatherAlertBackdrop", parentTransform, 5000, 3000, Color.New(0, 0, 0, 0))
    local backdropImage = backdropObject:GetComponent(imageType)
    backdropImage.IsEmpty = true
    backdropObject:SetActive(false)
    self:AddButtonListener(Core_ForLuaUtility.GetOrAddComponent(backdropObject, buttonType), closePanel)

    local panelRect
    panelObject, panelRect = makeImage(
      "BRTNW_WeatherAlertPanel",
      parentTransform,
      panelWidth,
      panelHeight,
      Color.New(0.07, 0.08, 0.11, 0.96)
    )
    panelObject:SetActive(false)

    local _, headerRect = makeImage(
      "BRTNW_WeatherAlertHeader",
      panelObject.transform,
      panelWidth,
      56,
      Color.New(0.15, 0.13, 0.09, 1)
    )
    headerRect.anchoredPosition = Vector2.New(0, panelHeight / 2 - 28)

    local _, titleRect, titleText = makeText(
      "BRTNW_WeatherAlertTitle",
      panelObject.transform,
      panelWidth - 40,
      40,
      26,
      Color.New(0.94, 0.86, 0.62, 1)
    )
    titleRect.anchoredPosition = Vector2.New(0, panelHeight / 2 - 28)
    titleText.alignment = UnityEngine.TextAnchor.MiddleCenter
    titleText.text = "Weather Alerts"

    local _, statusRect
    _, statusRect, statusText = makeText(
      "BRTNW_WeatherAlertStatus",
      panelObject.transform,
      panelWidth - 40,
      44,
      17,
      Color.New(0.62, 0.66, 0.72, 1)
    )
    statusRect.anchoredPosition = Vector2.New(0, -panelHeight / 2 + 30)
    statusText.alignment = UnityEngine.TextAnchor.MiddleCenter

    local scrollObject, scrollViewRect = makeObject(
      "BRTNW_WeatherAlertScroll",
      panelObject.transform,
      panelWidth - 24,
      viewHeight
    )
    scrollViewRect.anchoredPosition = Vector2.New(0, -6)
    scrollRect = Core_ForLuaUtility.GetOrAddComponent(scrollObject, scrollRectType)

    local viewportObject, viewportRect = makeObject(
      "Viewport",
      scrollObject.transform,
      panelWidth - 44,
      viewHeight
    )
    viewportRect.anchoredPosition = Vector2.New(-10, 0)
    if nil ~= maskType then
      Core_ForLuaUtility.GetOrAddComponent(viewportObject, maskType)
    end
    local viewportImage = Core_ForLuaUtility.GetOrAddComponent(viewportObject, imageType)
    viewportImage.IsEmpty = true
    viewportImage.raycastTarget = true

    local contentObject
    contentObject, contentRect = makeObject("Content", viewportObject.transform, panelWidth - 44, 0)
    contentRect.anchorMin = Vector2.New(0.5, 1)
    contentRect.anchorMax = Vector2.New(0.5, 1)
    contentRect.pivot = Vector2.New(0.5, 1)
    contentRect.anchoredPosition = Vector2.New(0, 0)

    scrollRect.content = contentRect
    scrollRect.viewport = viewportRect
    scrollRect.horizontal = false
    scrollRect.vertical = true

    local barObject, barRect = makeImage(
      "BRTNW_WeatherAlertScrollbar",
      scrollObject.transform,
      14,
      viewHeight,
      Color.New(0.16, 0.17, 0.2, 1)
    )
    barRect.anchorMin = Vector2.New(1, 0.5)
    barRect.anchorMax = Vector2.New(1, 0.5)
    barRect.anchoredPosition = Vector2.New(-4, 0)

    local handleObject
    handleObject, handleRect = makeImage("Handle", barObject.transform, 14, 60, Color.New(0.55, 0.45, 0.3, 1))
    handleRect.anchorMin = Vector2.New(0.5, 1)
    handleRect.anchorMax = Vector2.New(0.5, 1)
    handleRect.pivot = Vector2.New(0.5, 1)
    handleRect.anchoredPosition = Vector2.New(0, 0)

    local handleTravel = 0
    local syncing = false

    local function syncScrollbar()
      if syncing then
        return
      end
      local contentHeight = contentRect.sizeDelta.y
      local ratio = 1
      if contentHeight > viewHeight then
        ratio = viewHeight / contentHeight
      end
      local height = math.max(40, viewHeight * ratio)
      handleRect.sizeDelta = Vector2.New(14, height)
      handleTravel = viewHeight - height
      barObject:SetActive(ratio < 1)
      local normalized = 1 - scrollRect.verticalNormalizedPosition
      if normalized < 0 then
        normalized = 0
      elseif normalized > 1 then
        normalized = 1
      end
      handleRect.anchoredPosition = Vector2.New(0, -normalized * handleTravel)
    end

    local handleListener = Core_ForLuaUtility.GetOrAddComponent(
      handleObject,
      System.Type.GetType("SGEngine.UI.UIEventTriggerListener")
    )
    function handleListener.onDrag(eventData)
      if handleTravel <= 0 then
        return
      end
      local offset = handleRect.anchoredPosition.y + eventData.delta.y
      if offset > 0 then
        offset = 0
      elseif offset < -handleTravel then
        offset = -handleTravel
      end
      syncing = true
      handleRect.anchoredPosition = Vector2.New(0, offset)
      scrollRect:StopMovement()
      scrollRect.verticalNormalizedPosition = 1 + offset / handleTravel
      syncing = false
    end

    self:AddValueChangedListener(scrollRect, syncScrollbar)

    local function refreshRowIcon(row)
      local entry = row.entry
      local icon
      for _, option in ipairs(entry.options) do
        if option.state == entry.state then
          icon = option.icon
        end
      end
      row.icon.enabled = nil ~= icon
      if nil ~= icon then
        self:SetImage(row.icon, icon)
      end
    end

    local function buildRow(index)
      local object, rect, background = makeImage(
        "BRTNW_WeatherAlertRow",
        contentObject.transform,
        panelWidth - 44,
        rowHeight - 4
      , Color.New(0.13, 0.14, 0.18, 1))
      rect.anchorMin = Vector2.New(0.5, 1)
      rect.anchorMax = Vector2.New(0.5, 1)
      rect.pivot = Vector2.New(0.5, 1)
      rect.anchoredPosition = Vector2.New(0, -(index - 1) * rowHeight)

      local _, nameRect, nameText = makeText(
        "Name",
        object.transform,
        panelWidth - 140,
        rowHeight - 8,
        22,
        Color.New(0.9, 0.91, 0.94, 1)
      )
      nameRect.anchorMin = Vector2.New(0, 0.5)
      nameRect.anchorMax = Vector2.New(0, 0.5)
      nameRect.pivot = Vector2.New(0, 0.5)
      nameRect.anchoredPosition = Vector2.New(16, 0)

      local iconObject, iconRect, iconImage = makeImage(
        "Icon",
        object.transform,
        40,
        40,
        Color.New(1, 1, 1, 1)
      )
      iconRect.anchorMin = Vector2.New(1, 0.5)
      iconRect.anchorMax = Vector2.New(1, 0.5)
      iconRect.pivot = Vector2.New(1, 0.5)
      iconRect.anchoredPosition = Vector2.New(-18, 0)
      iconImage.raycastTarget = false
      iconImage.enabled = false

      local row = {
        object = object,
        background = background,
        label = nameText,
        icon = iconImage,
        entry = nil
      }
      self:AddButtonListener(Core_ForLuaUtility.GetOrAddComponent(object, buttonType), function()
        local entry = row.entry
        if nil == entry then
          return
        end
        local nextState = entry.options[1].state
        for index, option in ipairs(entry.options) do
          if option.state == entry.state then
            local following = entry.options[index + 1]
            nextState = following and following.state or 0
            break
          end
        end
        entry.state = nextState
        refreshRowIcon(row)
        saveAlerts()
      end)
      return row
    end

    local function fillRows()
      for index = 1, #tracked do
        local row = rows[index]
        if nil == row then
          row = buildRow(index)
          rows[index] = row
        end
        row.entry = tracked[index]
        row.label.text = tracked[index].name
        row.object:SetActive(true)
        refreshRowIcon(row)
      end
      for index = #tracked + 1, #rows do
        rows[index].entry = nil
        rows[index].object:SetActive(false)
      end
      contentRect.sizeDelta = Vector2.New(panelWidth - 44, #tracked * rowHeight)
      scrollRect.verticalNormalizedPosition = 1
      syncScrollbar()
    end

    local cogRect
    local cogImage
    cogObject, cogRect, cogImage = makeImage(
      "BRTNW_WeatherAlertButton",
      parentTransform,
      64,
      64,
      Color.New(1, 1, 1, 1)
    )
    cogRect.anchorMin = collectedRect.anchorMin
    cogRect.anchorMax = collectedRect.anchorMax
    cogRect.pivot = collectedRect.pivot
    cogRect.anchoredPosition = Vector2.New(
      collectedRect.anchoredPosition.x + 79.63,
      collectedRect.anchoredPosition.y + 525.0
    )
    self:SetImageSprite(cogImage, "ui_zjmAtlas", "ui_zjm_0088")

    self:AddButtonListener(Core_ForLuaUtility.GetOrAddComponent(cogObject, buttonType), function()
      if panelObject.activeSelf then
        closePanel()
        return
      end
      ownerId = BRTNWWeatherAlerts.PlayerId()
      if nil == ownerId then
        return
      end
      tracked = BRTNWWeatherAlerts.Entries()
      self.m_BRTNWAlertScenes = tracked
      if nil == next(WeatherModel.dayWeatherDic) then
        statusText.text = "No server forecast received"
      else
        statusText.text = "Notifies a few minutes before weather changes"
      end
      fillRows()
      backdropObject:SetActive(true)
      panelObject:SetActive(true)
      panelObject.transform:SetAsLastSibling()
    end)

    local reload = self.m_BRTNWReloadToggleState
    self.m_BRTNWReloadToggleState = function()
      closePanel()
      reload()
    end
    local onClose = self.OnClose
    self.OnClose = function(view)
      closePanel()
      onClose(view)
    end
    self.m_BRTNWWeatherAlertBuild5 = true
  end, xpcall_default_callback)
  if not ok then
    for _, object in pairs({panelObject, backdropObject, cogObject}) do
      object:SetActive(false)
    end
    self.m_BRTNWSaveAlertScenes = nil
  end
end
        end)
        return table.unpack(results, 1, results.n)
      end
    end)
    F:Wrap(MapView, "SwitchPanel", function(original)
      return function(self, ...)
        F:Guard("MapView.SwitchPanel", function()
  if nil ~= self.m_BRTNWReloadToggleState then
    self.m_BRTNWReloadToggleState()
  end
        end)
        return original(self, ...)
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/MapExploration/Controller/MapExplorationController", function(Controller)
    F:Wrap(Controller, "OnRegister", function(original)
      return function(self, ...)
        F:Guard("MapExplorationController.OnRegister", function()
local PlayerPrefsHelper = require("MainGame/Common/Helper/PlayerPrefsHelper")
local BRTNWWeatherAlerts = {}
local brtnwAlertKey = "BRTNW_WeatherAlertScenes"

function BRTNWWeatherAlerts.PlayerId()
  return RoleInfoModel and RoleInfoModel.playerData and RoleInfoModel.playerData.playerId
end

function BRTNWWeatherAlerts.State(weather)
  if 1001 == weather or 1009 == weather then
    return 1
  elseif nil ~= weather and 1002 <= weather and weather <= 1005 then
    return 2
  elseif nil ~= weather and 1006 <= weather and weather <= 1008 then
    return 3
  end
  return 0
end

BRTNWWeatherAlerts.baseWeather = {1001, 1003, 1007}
BRTNWWeatherAlerts.specialBase = 100

function BRTNWWeatherAlerts.Entries()
  local byScene = {}
  local function sceneEntry(sceneId)
    local config = SceneConfig[sceneId]
    if nil == config or nil == config.Weather or 0 == config.Weather or GameSettings.WeatherMaintainId == config.Weather then
      return nil
    end
    local entry = byScene[sceneId]
    if nil == entry then
      entry = {scene = sceneId, name = config.SceneName, options = {}, states = {}, count = 0, state = 0}
      byScene[sceneId] = entry
    end
    return entry
  end
  for _, row in pairs(NewExplorePositionTableConfig) do
    if nil ~= row.WeatherId then
      local entry = sceneEntry(row.SceneId)
      if nil ~= entry then
        entry.count = entry.count + 1
        for _, weather in pairs(row.WeatherId) do
          local state = BRTNWWeatherAlerts.State(weather)
          local base = BRTNWWeatherAlerts.baseWeather[state]
          local weatherConfig = base and WeatherEffectConfigTable[base]
          if nil ~= weatherConfig and not entry.states[state] then
            entry.options[#entry.options + 1] = {state = state, icon = weatherConfig.PreIcon}
            entry.states[state] = true
          end
        end
      end
    end
  end
  for i = 1, #SpecialWeatherRefreshConfig do
    local row = SpecialWeatherRefreshConfig[i]
    local special = row and SpecialWeatherEffectConfig[row.SpecialWeatherName]
    local entry = special and sceneEntry(row.SceneId)
    if entry and not string.IsNullOrEmpty(special.SpecialPreIcon) then
      local state = BRTNWWeatherAlerts.specialBase + row.SpecialWeatherName
      if not entry.states[state] then
        entry.options[#entry.options + 1] = {state = state, icon = special.SpecialPreIcon}
        entry.states[state] = true
      end
    end
  end
  if nil ~= BRTNWWeatherAlerts.PlayerId() and PlayerPrefsHelper.HasKeyByPlayerId(brtnwAlertKey) then
    for token in string.gmatch(PlayerPrefsHelper.GetStringByPlayerId(brtnwAlertKey), "[^|]+") do
      local sceneText, stateText = string.match(token, "^(%d+):(%d+)$")
      if nil ~= sceneText then
        local entry = byScene[tonumber(sceneText)]
        local state = tonumber(stateText)
        if nil ~= entry and entry.states[state] then
          entry.state = state
        end
      end
    end
  end
  local entries = {}
  for _, entry in pairs(byScene) do
    if nil ~= entry.name and nil ~= next(entry.options) then
      table.sort(entry.options, function(a, b)
        return a.state < b.state
      end)
      entries[#entries + 1] = entry
    end
  end
  table.sort(entries, function(a, b)
    if a.count == b.count then
      return a.scene < b.scene
    end
    return a.count > b.count
  end)
  return entries
end

function BRTNWWeatherAlerts.Save(entries, ownerId)
  if nil == ownerId or ownerId ~= BRTNWWeatherAlerts.PlayerId() then
    return false
  end
  local parts = {}
  for _, entry in ipairs(entries) do
    if entry.states[entry.state] then
      parts[#parts + 1] = tostring(entry.scene) .. ":" .. tostring(entry.state)
    end
  end
  PlayerPrefsHelper.SetStringByPlayerId(brtnwAlertKey, table.concat(parts, "|"))
  return true
end

function BRTNWWeatherAlerts.Forecast(slot, scene)
  local day = math.floor(slot / 24)
  local hour = slot % 24 + 1
  local dayData = WeatherModel.dayWeatherDic[day]
  local sceneData = dayData and dayData.sceneWeatherDic[scene]
  if nil == sceneData or nil == sceneData.hourWeatherDic[hour] then
    return nil
  end
  return WeatherModel:GetWeather(day, scene, hour)
end

function BRTNWWeatherAlerts.Onset(slot, scene, state)
  local weather, effect = BRTNWWeatherAlerts.Forecast(slot, scene)
  local previous, previousEffect = BRTNWWeatherAlerts.Forecast(slot - 1, scene)
  if nil == weather or nil == previous then
    return nil
  end
  if state > BRTNWWeatherAlerts.specialBase then
    local special = state - BRTNWWeatherAlerts.specialBase
    if effect == special and previousEffect ~= special then
      local config = SpecialWeatherEffectConfig[special]
      return config and config.SpecialWeatherName
    end
  elseif BRTNWWeatherAlerts.State(weather) == state and BRTNWWeatherAlerts.State(previous) ~= state then
    local config = WeatherEffectConfigTable[weather]
    return config and config.WeatherName
  end
  return nil
end

function BRTNWWeatherAlerts.Clock()
  local gameTime, day = WeatherModel:ConvertToGameTime(DateTimeManager.GetServerTimestamp_MS())
  local secondsPerDay = 0
  for i = 1, #WeatherTimeStartConfigTable do
    secondsPerDay = secondsPerDay + WeatherTimeStartConfigTable[i].RealSecond
  end
  if secondsPerDay <= 0 then
    return nil
  end
  local slot = day * 24 + math.max(0, math.ceil(gameTime / 3600000) - 1)
  local delay = (3600000 - gameTime % 3600000) / 86400000 * secondsPerDay + 0.05
  return slot, delay, secondsPerDay / 24
end

BRTNWWeatherAlerts.nearSeconds = 60

function BRTNWWeatherAlerts.SecondsUntil(delay, ahead, hourSeconds)
  if nil == delay or nil == hourSeconds then
    return nil
  end
  return delay + (ahead - 1) * hourSeconds
end

function BRTNWWeatherAlerts.MinutesUntil(delay, ahead, hourSeconds)
  local seconds = BRTNWWeatherAlerts.SecondsUntil(delay, ahead, hourSeconds)
  if nil == seconds then
    return nil
  end
  return math.ceil(seconds / 60)
end

function BRTNWWeatherAlerts.RunLength(slot, scene, state)
  local count = 0
  while count <= 48 do
    local weather = BRTNWWeatherAlerts.Forecast(slot + count, scene)
    if nil == weather then
      return count, false
    end
    if BRTNWWeatherAlerts.State(weather) ~= state then
      return count, true
    end
    count = count + 1
  end
  return count, false
end

BRTNWWeatherAlerts.soundEvent = "SFX_poring_hit_success"

function BRTNWWeatherAlerts.PlayAlert()
  return AudioManager.PlayUISound(BRTNWWeatherAlerts.soundEvent)
end

self.BRTNWCancelWeatherAlert = function(controller)
  if nil ~= controller.m_BRTNWWeatherAlertTimer then
    TimerManager.RemoveTimer(controller.m_BRTNWWeatherAlertTimer)
    controller.m_BRTNWWeatherAlertTimer = nil
  end
end
self.BRTNWRefreshWeatherAlerts = function(controller)
  controller:BRTNWCancelWeatherAlert()
  local playerId = BRTNWWeatherAlerts.PlayerId()
  if playerId ~= controller.m_BRTNWWeatherAlertPlayerId then
    controller.m_BRTNWWeatherAlertPlayerId = playerId
    controller.m_BRTNWWeatherAlertFired = {}
  end
  if nil == playerId or nil == next(WeatherModel.dayWeatherDic) then
    return
  end
  local slot, delay, hourSeconds = BRTNWWeatherAlerts.Clock()
  if nil == slot then
    return
  end
  local fired = controller.m_BRTNWWeatherAlertFired
  for key, expiry in pairs(fired) do
    if expiry < slot then
      fired[key] = nil
    end
  end
  local enabled = false
  local messages = {}
  local wake = delay
  local imminent = false
  for _, entry in ipairs(BRTNWWeatherAlerts.Entries()) do
    if entry.state > 0 then
      enabled = true
      for ahead = 1, 3 do
        local targetSlot = slot + ahead
        local name = BRTNWWeatherAlerts.Onset(targetSlot, entry.scene, entry.state)
        if nil ~= name then
          local seconds = BRTNWWeatherAlerts.SecondsUntil(delay, ahead, hourSeconds)
          if nil ~= seconds then
            local near = seconds <= BRTNWWeatherAlerts.nearSeconds
            local key = tostring(entry.scene) .. ":" .. tostring(entry.state) .. ":" .. tostring(targetSlot) .. ":" .. (near and "near" or "far")
            if not fired[key] then
              if near then
                imminent = true
                messages[#messages + 1] = string.format("%s in %s in under a minute", name, entry.name)
              else
                messages[#messages + 1] = string.format("%s in %s within %d minutes", name, entry.name, math.ceil(seconds / 60))
              end
              fired[key] = targetSlot
            end
            if not near then
              local nearWake = seconds - BRTNWWeatherAlerts.nearSeconds + 0.05
              if nearWake < wake then
                wake = nearWake
              end
            end
          end
        end
      end
    end
  end
  if #messages > 0 then
    AlertController.ShowTips(table.concat(messages, "\n"), 8, false)
    if imminent then
      BRTNWWeatherAlerts.PlayAlert()
    end
  end
  if enabled then
    controller.m_BRTNWWeatherAlertTimer = TimerManager.AddTimer(controller, controller.BRTNWRefreshWeatherAlerts, math.max(0.1, wake), 1)
  end
end
self.BRTNWQueueWeatherAlert = function(controller)
  controller:BRTNWCancelWeatherAlert()
  controller.m_BRTNWWeatherAlertTimer = TimerManager.AddTimer(controller, controller.BRTNWRefreshWeatherAlerts, 0.1, 1)
end
Dispatcher.AddEventListener(PtcContainer.PtcB2C_PbNotifyMultipleDaysSceneWeather, self.BRTNWQueueWeatherAlert, self)
Dispatcher.AddEventListener(EventDefine.k_SceneChange, self.BRTNWQueueWeatherAlert, self)

  local PlayerPrefsHelper = require("MainGame/Common/Helper/PlayerPrefsHelper")
  local storageKey = "BRTNW_WeatherChestMarkers"
  local chestMatchRadius = 1
  local initialKindByPlacingId = {
    [30002] = "sun",
    [30004] = "monster",
    [30006] = "snow",
    [30008] = "rain",
    [30010] = "butterfly"
  }
  local completionKindByPlacingId = {
    [30003] = "sun",
    [30005] = "monster",
    [30007] = "snow",
    [30008] = "rain",
    [30011] = "butterfly"
  }
  local function GetPlayerId()
    if nil ~= RoleInfoModel and nil ~= RoleInfoModel.playerData then
      return RoleInfoModel.playerData.playerId
    end
    return nil
  end

  local function LoadRecords(controller)
    local playerId = GetPlayerId()
    if nil == playerId then
      return {}
    end
    if controller.m_BRTNWWeatherChestRecordPlayerId == playerId and nil ~= controller.m_BRTNWWeatherChestRecords then
      return controller.m_BRTNWWeatherChestRecords
    end
    local records = {}
    if PlayerPrefsHelper.HasKeyByPlayerId(storageKey) then
      local stored = PlayerPrefsHelper.GetStringByPlayerId(storageKey)
      for value in string.gmatch(stored or "", "[^;]+") do
        local sceneText, regionText, xText, yText, zText, kind = string.match(value, "^([%d%-]+),([%d%-]+),([%d%.%-]+),([%d%.%-]+),([%d%.%-]+),([%a]+)$")
        local sceneId = tonumber(sceneText)
        local mapRegion = tonumber(regionText)
        local x = tonumber(xText)
        local y = tonumber(yText)
        local z = tonumber(zText)
        if nil ~= sceneId and nil ~= mapRegion and nil ~= x and nil ~= y and nil ~= z and ("sun" == kind or "monster" == kind or "snow" == kind or "rain" == kind or "butterfly" == kind) and #records < 1000 then
          records[#records + 1] = {SceneId = sceneId, MapRegion = mapRegion, PosX = x, PosY = y, PosZ = z, Kind = kind}
        end
      end
    end
    controller.m_BRTNWWeatherChestRecordPlayerId = playerId
    controller.m_BRTNWWeatherChestRecords = records
    return records
  end

  local function SaveConfirmedRecord(controller, record)
    if nil == record or record.PlayerId ~= GetPlayerId() then
      return false
    end
    local records = LoadRecords(controller)
    for _, existing in ipairs(records) do
      if existing.SceneId == record.SceneId and existing.Kind == record.Kind and math.abs(existing.PosX - record.PosX) < chestMatchRadius and math.abs(existing.PosZ - record.PosZ) < chestMatchRadius then
        return false
      end
    end
    if #records >= 1000 then
      return false
    end
    records[#records + 1] = record
    local values = {}
    for _, existing in ipairs(records) do
      values[#values + 1] = string.format("%d,%d,%.4f,%.4f,%.4f,%s", existing.SceneId, existing.MapRegion, existing.PosX, existing.PosY, existing.PosZ, existing.Kind)
    end
    PlayerPrefsHelper.SetStringByPlayerId(storageKey, table.concat(values, ";"))
    return true
  end

  local function BuildRecord(systemIndex, kind)
    local info = XHInteractiveObjectManager.GetInteractiveObjectInfoBySystemIndex(systemIndex)
    local playerId = GetPlayerId()
    if nil == info or nil == playerId or nil == info.SceneID or nil == info.PosX or nil == info.PosY or nil == info.PosZ then
      return nil
    end
    local mapRegion = MapController:GetMapIDBySceneID_Box(info.SceneID, info.PosX, info.PosY, info.PosZ)
    if nil == mapRegion or 0 == mapRegion then
      return nil
    end
    return {
      PlayerId = playerId,
      SystemIndex = systemIndex,
      PlacingId = info.PlacingId,
      SceneId = info.SceneID,
      MapRegion = mapRegion,
      PosX = info.PosX,
      PosY = info.PosY,
      PosZ = info.PosZ,
      Kind = kind
    }
  end

  local function GetActiveRecords(controller)
    local hero = XHObjectManager.GetHero()
    local manager = nil ~= hero and hero.m_InteractiveObjectManagerComponent or nil
    local infoDict = nil ~= manager and manager.m_InteractiveObjectInfoDict or nil
    local records = {}
    if nil == infoDict then
      return records
    end
    local playerId = GetPlayerId()
    for _, info in pairs(infoDict) do
      local kind = nil ~= info and initialKindByPlacingId[info.PlacingId] or nil
      if nil ~= kind and nil ~= info.SystemIndex and nil ~= info.SceneID and nil ~= info.PosX and nil ~= info.PosY and nil ~= info.PosZ then
        local mapRegion = MapController:GetMapIDBySceneID_Box(info.SceneID, info.PosX, info.PosY, info.PosZ)
        if nil ~= mapRegion and 0 ~= mapRegion then
          local record = {
            PlayerId = playerId,
            SystemIndex = info.SystemIndex,
            PlacingId = info.PlacingId,
            SceneId = info.SceneID,
            MapRegion = mapRegion,
            PosX = info.PosX,
            PosY = info.PosY,
            PosZ = info.PosZ,
            Kind = kind
          }
          records[#records + 1] = record
        end
      elseif nil ~= info and nil ~= info.SystemIndex and nil ~= info.SceneID and nil ~= info.PosX and nil ~= info.PosY and nil ~= info.PosZ then
        local rewardKind = completionKindByPlacingId[info.PlacingId]
        if nil ~= rewardKind and 30008 ~= info.PlacingId then
          local mapRegion = MapController:GetMapIDBySceneID_Box(info.SceneID, info.PosX, info.PosY, info.PosZ)
          if nil ~= mapRegion and 0 ~= mapRegion then
            records[#records + 1] = {
              PlayerId = playerId,
              SystemIndex = info.SystemIndex,
              PlacingId = info.PlacingId,
              SceneId = info.SceneID,
              MapRegion = mapRegion,
              PosX = info.PosX,
              PosY = info.PosY,
              PosZ = info.PosZ,
              Kind = rewardKind
            }
          end
        end
      end
    end
    return records
  end

  self.GetBRTNWWeatherChestRecords = LoadRecords
  self.GetBRTNWActiveWeatherChestRecords = function()
    return GetActiveRecords(self)
  end
  self.BRTNW_OnWeatherChestSyncComplete = function(controller)
    local records = GetActiveRecords(controller)
    local mapView = UIManager.GetUI(Window.MapView)
    local miniMap = nil ~= mapView and nil ~= mapView.areaPanel and mapView.areaPanel.m_MiniMap or nil
    if nil ~= miniMap and miniMap:IsValid() and nil ~= miniMap.BRTNW_RefreshChestMarkers then
      miniMap:BRTNW_RefreshChestMarkers(records)
    end
  end
  self.BRTNW_OnWeatherChestMove = function(controller, systemIndex)
    local info = XHInteractiveObjectManager.GetInteractiveObjectInfoBySystemIndex(systemIndex)
    if nil ~= info and 30010 == info.PlacingId then
      controller:BRTNW_OnWeatherChestSyncComplete()
    end
  end
  self.BRTNW_OnWeatherChestInteractEnd = function(controller, systemIndex, placingId, objectType)
    local kind = completionKindByPlacingId[placingId]
    if nil == kind then
      return
    end
    local record = BuildRecord(systemIndex, kind)
    if nil == record or record.PlayerId ~= GetPlayerId() then
      return
    end
    SaveConfirmedRecord(controller, record)
    controller:BRTNW_OnWeatherChestSyncComplete()
  end
  self.m_BRTNWWeatherChestEndHandler = function(controller, battleObject, objectType, subType, systemIndex, objectID, result)
    if XHInteractResultType.k_Success ~= result then
      return
    end
    local info = XHInteractiveObjectManager.GetInteractiveObjectInfoBySystemIndex(systemIndex)
    if nil == info then
      return
    end
    controller:BRTNW_OnWeatherChestInteractEnd(systemIndex, info.PlacingId, objectType)
  end
  XHBattleMain:RegisterHeroEvent(XHEventType.K_InteractEnd, self.m_BRTNWWeatherChestEndHandler, self)
          local refreshWeatherAlerts = self.BRTNWRefreshWeatherAlerts
          self.BRTNWRefreshWeatherAlerts = function(controller)
            if F.enabled then
              return refreshWeatherAlerts(controller)
            end
            controller:BRTNWCancelWeatherAlert()
          end
        end)
        return original(self, ...)
      end
    end, {always = true})
    F:Wrap(Controller, "OnRestart", function(original)
      return function(self, ...)
        local results = table.pack(original(self, ...))
        F:Guard("MapExplorationController.OnRestart", function()
  self.m_BRTNWWeatherChestRecordPlayerId = nil
  self.m_BRTNWWeatherChestRecords = nil
  self:BRTNWCancelWeatherAlert()
  self.m_BRTNWWeatherAlertPlayerId = nil
  self.m_BRTNWWeatherAlertFired = nil
        end)
        return table.unpack(results, 1, results.n)
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/BattleLibs/BattleMessage/XHBattleMessageReceiver", function(Receiver)
    local funcList = BRTNW.Upvalue(Receiver.Init, "k_FuncList")
    local directKey = Message.ST_INTERACT_INTERACTIVE_OBJECT_DIRECT_RESULT_SYNC
    local moveKey = Message.ST_INTERACTIVE_OBJECT_MOVE_GUIDE_INTERACT_SYNC
    local originalDirect = funcList[directKey]
    local originalMove = funcList[moveKey]
    if type(originalDirect) ~= "function" or type(originalMove) ~= "function" then
      error("interactive object handlers are missing from k_FuncList")
    end
    F:Expect(originalDirect, "k_FuncList.ST_INTERACT_INTERACTIVE_OBJECT_DIRECT_RESULT_SYNC")
    F:Expect(originalMove, "k_FuncList.ST_INTERACTIVE_OBJECT_MOVE_GUIDE_INTERACT_SYNC")
    local function direct(buffer)
      if F.active then
        local startIndex = buffer.BodyReadStartIndex
        F:Guard("direct interaction", function()
          local isPrivateInteractiveObject = 1 == buffer:ReadByte()
          local interactiveObjectUUID = buffer:ReadInt()
          local interactResultType = buffer:ReadByte()
          if interactResultType == XHInteractResultType.k_Success and nil ~= MapExplorationController and nil ~= MapExplorationController.BRTNW_OnWeatherChestInteractEnd then
            local hero = XHObjectManager.GetHero()
            local interactiveObject = hero and XHInteractiveObjectManager.GetInteractiveObject(hero, isPrivateInteractiveObject, interactiveObjectUUID)
            if interactiveObject then
              MapExplorationController:BRTNW_OnWeatherChestInteractEnd(interactiveObject.m_SystemIndex, interactiveObject.m_PlacingID, interactiveObject.k_Type)
            end
          end
        end)
        buffer:Reuse(startIndex)
      end
      return originalDirect(buffer)
    end
    local function move(buffer)
      local uuid, isPrivate
      if F.active then
        local startIndex = buffer.BodyReadStartIndex
        F:Guard("move guide read", function()
          uuid = buffer:ReadInt()
          isPrivate = 1 == buffer:ReadByte()
        end)
        buffer:Reuse(startIndex)
      end
      local results = table.pack(originalMove(buffer))
      if F.active and nil ~= uuid then
        F:Guard("move guide", function()
          local info = XHInteractiveObjectManager.GetInteractiveObjectInfo(uuid, isPrivate)
          if info and info.InteractiveObjectType == XHInteractiveObjectType.k_MoveGuide and info.SyncData and nil ~= MapExplorationController and nil ~= MapExplorationController.BRTNW_OnWeatherChestMove then
            MapExplorationController:BRTNW_OnWeatherChestMove(info.SystemIndex)
          end
        end)
      end
      return table.unpack(results, 1, results.n)
    end
    funcList[directKey] = direct
    funcList[moveKey] = move
    F.hooks = F.hooks + 2
    local callbacks = NetManager and NetManager.m_CallBackMap
    if type(callbacks) == "table" then
      if callbacks[directKey] == originalDirect then
        callbacks[directKey] = direct
      end
      if callbacks[moveKey] == originalMove then
        callbacks[moveKey] = move
      end
    end
  end)

  local syncDepth = 0
  local syncChanged = false
  local weatherPlacingIds = {
    [30002] = true,
    [30003] = true,
    [30004] = true,
    [30005] = true,
    [30006] = true,
    [30007] = true,
    [30008] = true,
    [30010] = true,
    [30011] = true
  }

  F:OnModule("MainGame/BattleLibs/InteractiveObject/XHInteractiveObjectManager", function(Manager)
    F:After(Manager, "AddInteractiveObjectData", function(results, manager, isOpenFOV, uuid, configID, posX, posY, posZ, angle, systemIndex, placingId)
      if syncDepth > 0 and weatherPlacingIds[placingId] then
        syncChanged = true
      end
    end, {always = true})
    F:After(Manager, "UpdateInteractiveObjectData", function(results, manager, isOpenFOV, uuid)
      if syncDepth > 0 and nil ~= manager and nil ~= manager.m_InteractiveObjectInfoDict then
        local info = manager.m_InteractiveObjectInfoDict[uuid]
        if nil ~= info and weatherPlacingIds[info.PlacingId] then
          syncChanged = true
        end
      end
    end, {always = true})
    F:Before(Manager, "RemoveInteractiveObjectInfo", function(uuid, isPrivate)
      if syncDepth > 0 then
        local info = Manager.GetInteractiveObjectInfo(uuid, isPrivate)
        if nil ~= info and weatherPlacingIds[info.PlacingId] then
          syncChanged = true
        end
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/BattleLibs/Components/XHComponentInteractiveObjectManager", function(Component)
    for _, key in ipairs({"DoDeserializeSyncInit", "DoDeserializeSyncUpdate"}) do
      F:Wrap(Component, key, function(original)
        return function(self, ...)
          local outerChanged = syncChanged
          syncChanged = false
          syncDepth = syncDepth + 1
          local results = table.pack(pcall(original, self, ...))
          syncDepth = syncDepth - 1
          local changed = syncChanged
          syncChanged = outerChanged or changed
          if not results[1] then
            error(results[2], 0)
          end
          if changed and true == results[2] and nil ~= MapExplorationController and nil ~= MapExplorationController.BRTNW_OnWeatherChestSyncComplete then
            F:Guard(key, function()
              MapExplorationController:BRTNW_OnWeatherChestSyncComplete()
            end)
          end
          return table.unpack(results, 2, results.n)
        end
      end, {always = true})
    end
  end)

  F:OnToggle(function(enabled)
    for miniMap in pairs(miniMaps) do
      local ok, err = pcall(miniMap.RefreshMark, miniMap, true)
      if not ok then
        BRTNW.Log("FEATURE_TOGGLE_FAILED full_map_chests minimap refresh " .. tostring(err))
      end
    end
    if enabled and nil ~= MapExplorationController and nil ~= MapExplorationController.BRTNWQueueWeatherAlert then
      MapExplorationController:BRTNWQueueWeatherAlert()
    end
  end)
end)
