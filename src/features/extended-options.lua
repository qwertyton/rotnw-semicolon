BRTNW.Define("extended_options", function(F)
  local k_PlayerSkillNameSettingId = 9020203
  local k_PetBubbleNoneKey = "BRTNW_PetBubbleNone"
  local k_FloaterModeKey = "BRTNW_FloatingTextMode"
  local k_FloaterOffCtrlKey = "BRTNW_FloatingTextOff"
  local k_FloaterRowsChangedEvent = "BRTNW_FloaterRowsChanged"
  local k_FloaterModeOff = 1
  local k_SizeSettingId = 9020201
  local k_TotalOnlySettingId = 9020204
  local k_TargetListSettingId = 9020206
  local totalsReady = false
  local k_TotalOnlyStyles = {
    [1] = true,
    [3] = true,
    [4] = true
  }
  local k_SizeMin = 25
  local k_SizeMax = 100
  local k_SizeStyles = {
    [1] = true,
    [4] = true
  }
  local k_DefaultNames = {
    "AndroidLowestDefault",
    "AndroidLowDefault",
    "AndroidMidDefault",
    "AndroidHighDefault",
    "AndroidUltraDefault",
    "IOSLowestDefault",
    "IOSLowDefault",
    "IOSMidDefault",
    "IOSHighDefault",
    "IOSUltraDefault",
    "PCLowestDefault",
    "PCLowDefault",
    "PCMidDefault",
    "PCHighDefault",
    "PCUltraDefault"
  }
  local k_FloaterOffOption = {
    Id = "BRTNW_FloatingTextOff",
    OptionName = "Off",
    BRTNWFloaterMode = 1
  }
  k_FloaterOffOption.Option = {k_FloaterOffOption}
  local k_PetBubbleNoneOption = {
    Id = "BRTNW_PetBubbleNone",
    OptionName = "None",
    BRTNWPetBubbleNone = true
  }
  k_PetBubbleNoneOption.Option = {k_PetBubbleNoneOption}

  local function MakeSettingRow(anchorData, id, sort, name, settingType, minValue, maxValue, defaultValue, tips)
    local data = {
      Id = id,
      Tab2 = anchorData.Tab2,
      ClassId = anchorData.ClassId,
      Class = anchorData.Class,
      Sort = sort,
      SettingName = name,
      Type = settingType,
      MobileOption = {minValue, maxValue},
      PCOption = {minValue, maxValue},
      Publisher = "",
      SaveType = 1,
      SaveOpportunity = 1,
      tips = tips or ""
    }
    for _, defaultName in ipairs(k_DefaultNames) do
      data[defaultName] = defaultValue
    end
    return data
  end

  local function FloaterAvailable()
    return nil ~= XHDamageShowManager and nil ~= rawget(XHDamageShowManager, "BRTNWGetFloaterMode")
  end

  local s_TargetListViews = setmetatable({}, {__mode = "k"})

  local function TargetListHidden()
    return F.enabled and nil ~= UserSettingModel.BRTNWIsTargetListHidden and UserSettingModel:BRTNWIsTargetListHidden()
  end

  local function ApplyTargetList(view, hidden)
    if hidden == (true == view.m_BRTNWHidden) then
      return
    end
    view.m_BRTNWHidden = hidden
    if hidden then
      view:StopTargetListTimer()
      view.settingObj:SetActive(false)
      view:SetActive(false)
      return
    end
    view:SetActive(true)
    if view.targetListObj.activeSelf then
      view:RefreshTargetList(true)
      view:StartTargetListTimer()
    end
  end

  local function RefreshTargetLists()
    local hidden = TargetListHidden()
    for view in pairs(s_TargetListViews) do
      ApplyTargetList(view, hidden)
    end
  end

  F:OnModule("MainGame/UI/Module/UserSetting/Model/UserSettingModel", function(Model)
    local Class = Model.__class or Model
    local s_SwitchValues = {}
    local s_SwitchSettingData
    local s_BattleSettingData
    local s_PetBubbleNone

    local function GetSwitch(settingId)
      local value = s_SwitchValues[settingId]
      if nil == value then
        value = 1
        local key = ClientDataConst.GetKey(ClientDataConst.KeyPrefs.Setting, settingId)
        if PlayerPrefsHelper.HasKey(key) and 0 == tonumber(PlayerPrefsHelper.GetString(key)) then
          value = 0
        end
        s_SwitchValues[settingId] = value
      end
      return value
    end

    rawset(Class, "BRTNWIsPlayerSkillNameHidden", function(self)
      return 0 == GetSwitch(k_PlayerSkillNameSettingId)
    end)

    rawset(Class, "BRTNWIsTargetListHidden", function(self)
      return 0 == GetSwitch(k_TargetListSettingId)
    end)

    rawset(Class, "BRTNWIsPetBubbleNone", function(self)
      if nil == s_PetBubbleNone then
        s_PetBubbleNone = 1 == PlayerPrefsHelper.GetInt(k_PetBubbleNoneKey)
      end
      return s_PetBubbleNone
    end)

    rawset(Class, "BRTNWSetPetBubbleNone", function(self, isNone)
      if isNone == self:BRTNWIsPetBubbleNone() then
        return
      end
      s_PetBubbleNone = isNone
      PlayerPrefsHelper.SetInt(k_PetBubbleNoneKey, isNone and 1 or 0)
    end)

    rawset(Class, "BRTNWGetBubbleSettings", function(self, anchorData)
      if nil == s_SwitchSettingData then
        local data = MakeSettingRow(anchorData, k_PlayerSkillNameSettingId, 11.1, "Player Skill Bubble", ConstDefine.SettingFuncType.Switch, 0, 1, 1)
        s_SwitchSettingData = {data}
      end
      return s_SwitchSettingData
    end)

    rawset(Class, "BRTNWGetBattleSettings", function(self, anchorData)
      if nil == s_BattleSettingData then
        local data = MakeSettingRow(anchorData, k_TargetListSettingId, 27.1, "Target List", ConstDefine.SettingFuncType.Switch, 0, 1, 1)
        s_BattleSettingData = {data}
      end
      return s_BattleSettingData
    end)

    F:Before(Model, "SetFuncValue", function(self, funcType, value)
      if funcType == k_PlayerSkillNameSettingId or funcType == k_TargetListSettingId then
        self.settingFuncValueDict[funcType] = value
        s_SwitchValues[funcType] = 0 == tonumber(value) and 0 or 1
        if funcType == k_TargetListSettingId then
          RefreshTargetLists()
        end
        return BRTNW.SKIP
      end
      if FloaterAvailable() and XHDamageShowManager.BRTNWIsFloaterSetting(funcType) then
        self.settingFuncValueDict[funcType] = value
        XHDamageShowManager.BRTNWOnFloaterSetting(funcType, value)
        return BRTNW.SKIP
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/BattleLibs/Damage/XHDamageShowManager", function(Manager)
    local s_FloaterMode
    local s_Applied = false
    local s_MeshOff = false
    local s_Size
    local s_SizeSetting
    local s_NativeFontScale
    local s_AppliedFontScale
    local s_ScaleFailed = false
    local s_TotalOnly
    local s_TotalOnlySetting

    local function GetFloaterMode()
      if nil == s_FloaterMode then
        s_FloaterMode = PlayerPrefsHelper.GetInt(k_FloaterModeKey) or 0
        if s_FloaterMode ~= k_FloaterModeOff then
          s_FloaterMode = 0
        end
      end
      return s_FloaterMode
    end

    local function GetTotalOnly()
      if nil == s_TotalOnly then
        local key = ClientDataConst.GetKey(ClientDataConst.KeyPrefs.Setting, k_TotalOnlySettingId)
        s_TotalOnly = PlayerPrefsHelper.HasKey(key) and 1 == tonumber(PlayerPrefsHelper.GetString(key))
      end
      return s_TotalOnly
    end

    local function GetStyle()
      return UserSettingModel:GetSettingDefaultValue(CONST.UserSetting.FuncType.WordStyle, 1)
    end

    local function ValidSize(value)
      value = tonumber(value)
      if nil == value then
        return 100
      end
      return math.min(math.max(value, k_SizeMin), k_SizeMax)
    end

    local function GetSize()
      if nil == s_Size then
        s_Size = ValidSize(PlayerPrefsHelper.GetString(ClientDataConst.GetKey(ClientDataConst.KeyPrefs.Setting, k_SizeSettingId)))
      end
      return s_Size
    end

    local function ApplyFontScale()
      if s_ScaleFailed then
        return
      end
      local size = GetSize()
      if nil == s_NativeFontScale and 100 == size then
        return
      end
      local ok = pcall(function()
        local manager = SGEngine.UI.DamageTextManager.Instance
        if nil == manager then
          return
        end
        if nil == s_NativeFontScale then
          s_NativeFontScale = manager.FontScale
        end
        manager.FontScale = s_NativeFontScale * size / 100
        s_AppliedFontScale = manager.FontScale
      end)
      if not ok then
        s_ScaleFailed = true
      end
    end

    local function Apply()
      s_Applied = true
      local meshOff = GetFloaterMode() == k_FloaterModeOff
      if meshOff ~= s_MeshOff then
        s_MeshOff = meshOff
        XHDamageShowUtilities:EnableDamageMesh(k_FloaterOffCtrlKey, not meshOff)
      end
      ApplyFontScale()
    end

    local function Ensure()
      if not s_Applied then
        Apply()
        return
      end
      if s_ScaleFailed or nil == s_AppliedFontScale or 100 == GetSize() then
        return
      end
      local manager = SGEngine.UI.DamageTextManager.Instance
      if nil ~= manager and manager.FontScale ~= s_AppliedFontScale then
        s_NativeFontScale = manager.FontScale
        ApplyFontScale()
      end
    end

    rawset(Manager, "BRTNWGetFloaterMode", function()
      return GetFloaterMode()
    end)

    rawset(Manager, "BRTNWIsTotalMode", function()
      return GetFloaterMode() ~= k_FloaterModeOff and GetTotalOnly() and true == k_TotalOnlyStyles[GetStyle()]
    end)

    rawset(Manager, "BRTNWSetFloaterMode", function(mode)
      if mode == GetFloaterMode() then
        return
      end
      s_FloaterMode = mode
      PlayerPrefsHelper.SetInt(k_FloaterModeKey, mode)
      Apply()
      Dispatcher.Dispatch(k_FloaterRowsChangedEvent)
    end)

    rawset(Manager, "BRTNWIsFloaterSetting", function(funcType)
      return funcType == k_SizeSettingId or funcType == k_TotalOnlySettingId
    end)

    rawset(Manager, "BRTNWOnFloaterSetting", function(funcType, value)
      if funcType == k_SizeSettingId then
        s_Size = ValidSize(value)
        if F.enabled then
          ApplyFontScale()
        end
      elseif funcType == k_TotalOnlySettingId then
        s_TotalOnly = 1 == tonumber(value)
      end
    end)

    rawset(Manager, "BRTNWGetFloaterSettings", function(styleData)
      local rows = {}
      if GetFloaterMode() == k_FloaterModeOff then
        return rows
      end
      local style = GetStyle()
      if k_SizeStyles[style] then
        s_SizeSetting = s_SizeSetting or MakeSettingRow(styleData, k_SizeSettingId, 4, "Floating Text Size", ConstDefine.SettingFuncType.Slider, k_SizeMin, k_SizeMax, 100)
        table.insert(rows, s_SizeSetting)
      end
      if k_TotalOnlyStyles[style] and totalsReady then
        s_TotalOnlySetting = s_TotalOnlySetting or MakeSettingRow(styleData, k_TotalOnlySettingId, 5, "Total Only", ConstDefine.SettingFuncType.Switch, 0, 1, 0, "Displays only the total damage for multi-hit skills.")
        table.insert(rows, s_TotalOnlySetting)
      end
      return rows
    end)

    F:Before(Manager, "CheckDamageFloatValid", Ensure)
    F:Before(Manager, "CheckExpFloatValid", Ensure)

    F:OnToggle(function(enabled)
      s_Applied = false
      if enabled then
        return
      end
      if s_MeshOff then
        s_MeshOff = false
        XHDamageShowUtilities:EnableDamageMesh(k_FloaterOffCtrlKey, true)
      end
      local manager = SGEngine.UI.DamageTextManager.Instance
      if nil ~= manager and nil ~= s_NativeFontScale and nil ~= s_AppliedFontScale and manager.FontScale == s_AppliedFontScale then
        manager.FontScale = s_NativeFontScale
      end
      s_AppliedFontScale = nil
    end)
  end)

  F:OnModule("MainGame/BattleLibs/Damage/XHDamageShowUtilities", function(Utilities)
    local showDamageCommon = Utilities.ShowDamageCommon
    local spawn, spawnIndex = BRTNW.Upvalue(showDamageCommon, "SpawnDamageFloater")
    local spawnTotal = BRTNW.Upvalue(showDamageCommon, "SpawnDamageTotalFloater")
    local highFloater = BRTNW.Upvalue(showDamageCommon, "k_AttackHighFloater")
    local floaterTypes = BRTNW.Upvalue(showDamageCommon, "k_DamageResultTypes2FloaterTypes")
    local commonFloater = floaterTypes[XHDamageResultType.k_Common]
    local styleTotal = DamageHitFloatStyleType.k_Total
    local styleEssentialTotal = DamageHitFloatStyleType.k_EssentialTotal

    local function TotalMode()
      local isTotalMode = XHDamageShowManager and rawget(XHDamageShowManager, "BRTNWIsTotalMode")
      return nil ~= isTotalMode and isTotalMode()
    end

    F:Wrap(Utilities, "ShowDamageCommon", function(original)
      return function(self, ...)
        local uuid, casterObject, targetObject, damageValue, damageTotal, floaterStyle, isHideHighLight, floaterIntensity, resultTargetType, castPointX, castPointY, castPointZ, castAngle, sourceType = ...
        if (floaterStyle ~= styleTotal and floaterStyle ~= styleEssentialTotal) or not TotalMode() then
          return original(self, ...)
        end
        local function totalOnlySpawn(floaterType, floaterId, value, caster, target, ...)
          if floaterStyle == styleTotal then
            if floaterType == highFloater then
              return nil
            end
          elseif floaterType == commonFloater and 0 == floaterId and value == damageValue and target == targetObject then
            spawnTotal(uuid, damageTotal, caster, target, sourceType, castPointX, castPointY, castPointZ, castAngle, nil, nil, floaterIntensity, resultTargetType)
            return nil
          end
          return spawn(floaterType, floaterId, value, caster, target, ...)
        end
        debug.setupvalue(showDamageCommon, spawnIndex, totalOnlySpawn)
        local ok, err = pcall(original, self, ...)
        debug.setupvalue(showDamageCommon, spawnIndex, spawn)
        if not ok then
          error(err, 0)
        end
      end
    end)
    totalsReady = true
  end)

  F:OnModule("MainGame/UI/Module/UserSetting/Controller/UserSettingController", function(Controller)
    F:Before(Controller, "HandleSettingFunc", function(self, data, value, isModelSelect)
      if nil == data or isModelSelect then
        return
      end
      local ours = value == k_FloaterOffOption or value == k_PetBubbleNoneOption
      if not ours and not F.enabled then
        return
      end
      if data.Id == CONST.UserSetting.FuncType.WordStyle and FloaterAvailable() then
        XHDamageShowManager.BRTNWSetFloaterMode(value == k_FloaterOffOption and k_FloaterOffOption.BRTNWFloaterMode or 0)
      elseif data.Id == CONST.UserSetting.FuncType.ShowPetBubble and UserSettingModel.BRTNWSetPetBubbleNone then
        UserSettingModel:BRTNWSetPetBubbleNone(value == k_PetBubbleNoneOption)
      end
      if ours then
        return BRTNW.SKIP
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/UserSetting/View/Component/SettingDropItem", function(DropItem)
    local System_Collections_Generic_List_string = System.Collections.Generic.List_string

    F:After(DropItem, "InitFilter", function(results, self)
      if not self.optionList or nil == self.validDropData then
        return
      end
      local option, selected
      if self.data.Id == CONST.UserSetting.FuncType.WordStyle and FloaterAvailable() then
        option = k_FloaterOffOption
        selected = XHDamageShowManager.BRTNWGetFloaterMode() == k_FloaterOffOption.BRTNWFloaterMode
      elseif self.data.Id == CONST.UserSetting.FuncType.ShowPetBubble and UserSettingModel.BRTNWIsPetBubbleNone then
        option = k_PetBubbleNoneOption
        selected = UserSettingModel:BRTNWIsPetBubbleNone()
      else
        return
      end
      local dropData = System_Collections_Generic_List_string()
      dropData:Add(option.OptionName)
      table.insert(self.validDropData, option)
      self.dropDown:AddOptions(dropData)
      if selected then
        self.dropDown:SetValueWithoutNotify(#self.validDropData - 1)
        self.curDropValue = self.dropDown.value
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/UserSetting/View/SettingPanelBase", function(Panel)
    function Panel:BRTNWOnSettingValueChange(funcType)
      if funcType == CONST.UserSetting.FuncType.WordStyle then
        self:BRTNWRefreshFloaterRows()
      end
    end

    function Panel:BRTNWRefreshFloaterRows()
      if self.m_BRTNWRefreshTimer then
        return
      end
      self.m_BRTNWRefreshTimer = TimerManager.AddFrameTimer(nil, function()
        self.m_BRTNWRefreshTimer = nil
        self.panelInfo = nil
        if self.funcLoopListCom and self:IsActive() then
          self:InitFuncPanelList()
        end
      end, 1, 1)
    end

    F:Wrap(Panel, "GetGroupListData", function(original)
      return function(self, ...)
        if self.panelInfo then
          return original(self, ...)
        end
        local getData = UserSettingModel.GetSettingDataByTabId
        local checkShow = UserSettingModel.CheckShowSettingOption
        local nativeInfo
        local anchors = {}
        local shown = {}
        local function withExtraRows(model, tabId, ...)
          nativeInfo = getData(model, tabId, ...)
          if nil == nativeInfo then
            return nativeInfo
          end
          local rows = {}
          for _, info in ipairs(nativeInfo) do
            rows[#rows + 1] = info
            local extra
            if info.Id == CONST.UserSetting.FuncType.WordStyle and FloaterAvailable() then
              extra = XHDamageShowManager.BRTNWGetFloaterSettings(info)
            elseif info.Id == CONST.UserSetting.FuncType.ShowPetBubble and UserSettingModel.BRTNWGetBubbleSettings then
              extra = UserSettingModel:BRTNWGetBubbleSettings(info)
            elseif info.Id == CONST.UserSetting.FuncType.IsOpenLockLineEnemy and UserSettingModel.BRTNWGetBattleSettings then
              extra = UserSettingModel:BRTNWGetBattleSettings(info)
            end
            if nil ~= extra then
              for _, row in ipairs(extra) do
                rows[#rows + 1] = row
                anchors[row] = info
              end
            end
          end
          return rows
        end
        local function showRow(model, data, ...)
          local anchor = anchors[data]
          if nil ~= anchor then
            return true == shown[anchor]
          end
          local visible = checkShow(model, data, ...)
          if visible then
            shown[data] = true
            if data.Id == CONST.UserSetting.FuncType.WordStyle and FloaterAvailable() then
              self.m_BRTNWHasFloaterRows = true
            end
          end
          return visible
        end
        local results = table.pack(BRTNW.With(UserSettingModel, "GetSettingDataByTabId", withExtraRows,
          BRTNW.With, UserSettingModel, "CheckShowSettingOption", showRow, original, self, ...))
        if nil ~= nativeInfo then
          self.panelInfo = nativeInfo
        end
        return table.unpack(results, 1, results.n)
      end
    end)

    F:After(Panel, "InitFuncPanelList", function(results, self)
      if self.m_BRTNWHasFloaterRows then
        self:AddEventListener(EventDefine.K_SettingValueChange, self.BRTNWOnSettingValueChange)
        self:AddEventListener(k_FloaterRowsChangedEvent, self.BRTNWRefreshFloaterRows)
      end
    end)
  end)

  F:OnModule("Engine/Systems/ObjectSystem/SGPet", function(SGPet)
    local function CanShowPetBubble(self)
      if UserSettingModel.BRTNWIsPetBubbleNone and UserSettingModel:BRTNWIsPetBubbleNone() then
        return false
      end
      local showPetBubbleStatus = UserSettingModel:GetSettingDefaultValue(CONST.UserSetting.FuncType.ShowPetBubble, 3)
      if 1 == showPetBubbleStatus then
        return true
      elseif 2 == showPetBubbleStatus then
        local playerID = -1
        local masterObject = XHFollowerManager.GetMaster(self)
        if nil ~= masterObject then
          playerID = XHObjectManager.GetPlayerID(masterObject)
        end
        local isTeamMember = MemberGroupHelper.CheckIsMember(playerID)
        local isFriend = FriendController:IsFriendRelationShip(playerID)
        return isTeamMember or isFriend or XHPetManager.IsHeroPet(self)
      end
      return XHPetManager.IsHeroPet(self)
    end

    F:Before(SGPet, "ShowBubble", function(self)
      if not CanShowPetBubble(self) then
        return BRTNW.SKIP
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/GuildGVG/View/TargetListView", function(View)
    F:After(View, "OnOpen", function(results, self)
      s_TargetListViews[self] = true
      local hidden = TargetListHidden()
      if hidden then
        self.m_BRTNWHidden = false
      end
      ApplyTargetList(self, hidden)
    end, {always = true})

    F:After(View, "OnClose", function(results, self)
      s_TargetListViews[self] = nil
    end, {always = true})

    F:OnToggle(RefreshTargetLists)
  end)

  F:OnModule("MainGame/BattleLibs/UI/XHHUDManager", function(HUDManager)
    F:Before(HUDManager, "ShowSkillName", function(battleObject)
      if UserSettingModel.BRTNWIsPlayerSkillNameHidden and UserSettingModel:BRTNWIsPlayerSkillNameHidden() and battleObject:IsPlayer() then
        return BRTNW.SKIP
      end
    end)
  end)
end)
