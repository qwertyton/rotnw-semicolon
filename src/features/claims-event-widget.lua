BRTNW.Define("claims_event_widget", function(F)
  local k_ClaimsTabType = -480004
  local k_LordChestClaimKey = "BRTNW_GvgLordChestClaim"
  local k_CastleStewardNpcIDs = {13321, 13322}
  local k_CardDeityClaimKey = "BRTNW_CardDeityWorship"
  local k_CardDeityRefreshID = 1001
  local k_CardDeityChooseID = 99040330
  local k_CardDeityNpcIDs = {12450, 12451}
  local k_DanceLimitKey = "BRTNW_GramophoneRewardLimit"
  local k_DanceLimitNotifyID = 200304
  local k_DanceAreaJumpID = 1006

  local function IsClaims(item)
    return nil ~= item.m_ItemData and item.m_ItemData.isBRTNWClaims
  end

  local function InterceptButtons(self, original, handlers, ...)
    local add = self.AddButtonListener
    local function addListener(owner, button, callback, ...)
      for name, handler in pairs(handlers) do
        if button ~= nil and button == owner[name] then
          local native = callback
          callback = function(...)
            return handler(owner, native, ...)
          end
        end
      end
      return add(owner, button, callback, ...)
    end
    return BRTNW.With(self, "AddButtonListener", addListener, original, self, ...)
  end

  local function GetLordChestCycle()
    if nil == GVGParmaTable then
      return nil
    end
    local refreshID = GVGParmaTable.GVGLordRewardBoxRefreshTime
    if nil == refreshID or nil == TimeRefreshConfig then
      return nil
    end
    local refreshConfig = TimeRefreshConfig[refreshID]
    if nil == refreshConfig or nil == refreshConfig.Param then
      return nil
    end
    return DateTimeManager.GetActivityOffsetDateTimeByRefreshId(refreshID)
  end

  local function IsLordChestInteractive(interactiveObject)
    if nil == interactiveObject or interactiveObject.k_Type ~= XHInteractiveObjectType.k_Treasure then
      return false
    end
    if nil == GVGParmaTable then
      return false
    end
    local placingID = GVGParmaTable.GVGLordRewardBoxPlacingID
    if nil == placingID or interactiveObject.m_PlacingID ~= placingID then
      return false
    end
    if nil == InteractivePlacingConfig then
      return false
    end
    local placing = InteractivePlacingConfig[placingID]
    if nil == placing or placing.SceneId ~= GVGParmaTable.GVGLordSceneId then
      return false
    end
    return true
  end

  local function GetCardDeityCycle()
    if nil == TimeRefreshConfig then
      return nil
    end
    local refreshConfig = TimeRefreshConfig[k_CardDeityRefreshID]
    if nil == refreshConfig or nil == refreshConfig.Param then
      return nil
    end
    return DateTimeManager.GetActivityOffsetDateTimeByRefreshId(k_CardDeityRefreshID)
  end

  local function GetDanceCycle()
    if nil == GameSettings or nil == TimeRefreshConfig then
      return nil
    end
    local refreshID = GameSettings.DiscoRefreshTimeId
    if nil == refreshID then
      return nil
    end
    local refreshConfig = TimeRefreshConfig[refreshID]
    if nil == refreshConfig or nil == refreshConfig.Param then
      return nil
    end
    return DateTimeManager.GetActivityOffsetDateTimeByRefreshId(refreshID)
  end

  local function CanGoDance()
    if nil == FunctionEnum or not FunctionModel:CheckFunctionIsOpen(FunctionEnum.PhonographTips) then
      return false
    end
    local jumpTable = JumpTableConfig[k_DanceAreaJumpID]
    return nil ~= jumpTable and jumpTable.Type == JumpTypeEnum.MoveToPoint
  end

  local function GetHomeCardDeityNpcID()
    if nil == MapModel or nil == HomeSettings then
      return nil
    end
    for _, npcID in ipairs(k_CardDeityNpcIDs) do
      local npcData = MapModel:GetNpcData(npcID)
      if nil ~= npcData and npcData.m_iSceneID == HomeSettings.HomeSceneId and npcData.m_iSceneID == SceneManager.GetCurrentSceneID() then
        return npcID
      end
    end
    return nil
  end

  F:OnModule("MainGame/UI/Module/ActivityOverview/Controller/ActivityOverviewController", function(Controller)
    function Controller:IsBRTNWLordChestClaimed()
      local cycle = GetLordChestCycle()
      if nil == cycle or cycle <= 0 then
        return false
      end
      return PlayerPrefsHelper.GetIntByPlayerId(k_LordChestClaimKey) == cycle
    end

    function Controller:MarkBRTNWLordChestClaimed()
      local cycle = GetLordChestCycle()
      if nil == cycle or cycle <= 0 then
        return false
      end
      PlayerPrefsHelper.SetIntByPlayerId(k_LordChestClaimKey, cycle)
      local activityView = UIManager.GetUI(Window.ActivityOverviewView)
      if nil ~= activityView and activityView.isBRTNWClaims then
        activityView:RefreshClaims()
      end
      return true
    end

    function Controller:OnBRTNWLordChestInteractEnd(_, objectType, subType, systemIndex, objectID, result)
      if result ~= XHInteractResultType.k_Success then
        return
      end
      if objectType ~= XHInteractiveObjectType.k_Treasure then
        return
      end
      local interactiveObject = XHInteractiveObjectManager.GetInteractiveObjectBySystemIndex(systemIndex)
      if not IsLordChestInteractive(interactiveObject) then
        return
      end
      self:MarkBRTNWLordChestClaimed()
    end

    function Controller:GoToBRTNWCastleSteward()
      if not FunctionModel:CheckFunctionIsOpen(FunctionEnum.GuildGVG, false) then
        return
      end
      if nil == NpcConfig or nil == MapModel then
        AlertController.ShowTips("Castle Steward is not present on the current map.")
        return
      end
      local npcID
      for _, candidateID in ipairs(k_CastleStewardNpcIDs) do
        local npcConfig = NpcConfig[candidateID]
        if nil ~= npcConfig and nil ~= MapModel:GetNpcData(candidateID) then
          npcID = candidateID
          break
        end
      end
      if nil == npcID then
        AlertController.ShowTips("Castle Steward is not present on the current map.")
        return
      end
      UIManager.FastClose()
      CommandHelper.AddCmd(CommandEnum.PathfindingByNpcID, true, npcID)
      CommandHelper.Execute(CommandCallerType.Jump)
    end

    function Controller:GoToBRTNWCardDeity()
      UIManager.FastClose()
      CommandHelper.AddCmd(CommandEnum.GoHome)
      CommandHelper.Execute(CommandCallerType.Jump, function(isSuccess)
        if not isSuccess then
          return
        end
        local npcID = GetHomeCardDeityNpcID()
        if nil == npcID then
          return
        end
        CommandHelper.AddCmd(CommandEnum.PathfindingByNpcID, true, npcID)
        CommandHelper.Execute(CommandCallerType.Jump)
      end)
    end

    function Controller:IsBRTNWDanceLimitReached()
      local cycle = GetDanceCycle()
      if nil == cycle or cycle <= 0 then
        return false
      end
      return PlayerPrefsHelper.GetIntByPlayerId(k_DanceLimitKey) == cycle
    end

    function Controller:MarkBRTNWDanceLimitReached()
      local cycle = GetDanceCycle()
      if nil == cycle or cycle <= 0 or PlayerPrefsHelper.GetIntByPlayerId(k_DanceLimitKey) == cycle then
        return false
      end
      PlayerPrefsHelper.SetIntByPlayerId(k_DanceLimitKey, cycle)
      Dispatcher.Dispatch(EventDefine.OnReceiveActivityData)
      return true
    end

    function Controller:GetBRTNWDanceClaim()
      if nil == GetDanceCycle() then
        return nil
      end
      return {
        isBRTNWClaims = true,
        activityId = -480006,
        activityName = "Gramophone",
        iconName = "icon_activity_gonghuiliansai",
        iconBg = "",
        claimed = self:IsBRTNWDanceLimitReached(),
        onGo = CanGoDance() and function()
          ActivityOverviewController:GoToBRTNWDance()
        end or nil
      }
    end

    function Controller:GoToBRTNWDance()
      if not CanGoDance() then
        return
      end
      CommonController:Jump(k_DanceAreaJumpID, function()
        CharacterEmoController:PlayPlayerAction(GameSettings.DiscoStartId, true)
      end)
    end

    function Controller:IsBRTNWCardDeityClaimed()
      local cycle = GetCardDeityCycle()
      if nil == cycle or cycle <= 0 then
        return false
      end
      return PlayerPrefsHelper.GetIntByPlayerId(k_CardDeityClaimKey) == cycle
    end

    function Controller:MarkBRTNWCardDeityClaimed()
      local cycle = GetCardDeityCycle()
      if nil == cycle or cycle <= 0 then
        return false
      end
      PlayerPrefsHelper.SetIntByPlayerId(k_CardDeityClaimKey, cycle)
      Dispatcher.Dispatch(EventDefine.OnReceiveActivityData)
      return true
    end

    F:After(Controller, "OnRegister", function(results, self)
      XHBattleMain:RegisterGlobalEvent(XHEventType.K_InteractEnd, self.OnBRTNWLordChestInteractEnd, self)
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/ActivityOverview/View/ActivityOverviewView", function(View)
    local function ShowLimitEmpty(self)
      if nil ~= self.limitEmpty then
        local limitTimeDataList = ActivityOverviewModel:GetActivityDataList(0, ConstDefine.EActivityType1.LimitTime)
        self.limitEmpty.gameObject:SetActive(not self.isBRTNWClaims and table_is_nil_or_empty(limitTimeDataList))
      end
    end

    function View:SetClaimsMode(enabled)
      self.isBRTNWClaims = enabled == true
      if nil ~= self.limitTimeLoopList then
        self.limitTimeLoopList.gameObject:SetActive(not self.isBRTNWClaims)
      end
      ShowLimitEmpty(self)
      if self.isBRTNWClaims then
        self:RefreshClaims()
      end
    end

    function View:RefreshClaims()
      if not self.isBRTNWClaims or nil == self.ActivityList then
        return
      end
      self.claimsData = {
        isBRTNWClaims = true,
        activityId = -480004,
        activityName = "Lord's Chest",
        iconName = "icon_activity_gonghuiliansai",
        iconBg = "",
        claimed = ActivityOverviewController:IsBRTNWLordChestClaimed(),
        onGo = function()
          ActivityOverviewController:GoToBRTNWCastleSteward()
        end
      }
      local rows = {self.claimsData, {
        isBRTNWClaims = true,
        activityId = -480005,
        activityName = "Card Deity",
        iconName = "icon_activity_gonghuiliansai",
        iconBg = "",
        claimed = ActivityOverviewController:IsBRTNWCardDeityClaimed(),
        onGo = function()
          ActivityOverviewController:GoToBRTNWCardDeity()
        end
      }}
      local dance = ActivityOverviewController:GetBRTNWDanceClaim()
      if nil ~= dance then
        table.insert(rows, dance)
      end
      self.ActivityList:SetDataList(rows, true, true)
    end

    local function RefreshInClaims(self)
      if self.isBRTNWClaims then
        self:RefreshClaims()
        return BRTNW.SKIP
      end
    end

    F:Before(View, "OnOpen", function(self)
      self:SetClaimsMode(false)
    end)
    F:After(View, "OnClose", function(results, self)
      self.isBRTNWClaims = false
      self.claimsData = nil
      if nil ~= self.normalLoopList then
        self.normalLoopList.gameObject:SetActive(true)
      end
      if nil ~= self.limitTimeLoopList then
        self.limitTimeLoopList.gameObject:SetActive(true)
      end
      ShowLimitEmpty(self)
    end)
    F:Before(View, "OnActivityTabChanged", function(self, type)
      if type == k_ClaimsTabType then
        ActivityOverviewModel.CurrentTableType = type
        self:SetClaimsMode(true)
        return BRTNW.SKIP
      end
      self:SetClaimsMode(false)
    end)
    F:After(View, "OnActivityTabChanged", function(results, self)
      for _, item in ipairs(self.TabList:GetAllShownItem()) do
        item:OnValueChanged()
      end
    end)
    F:Before(View, "OnReceiveActivityData", RefreshInClaims)
    F:Before(View, "OnReceiveActivityRewardData", RefreshInClaims)
    F:Before(View, "ReFlushUI", RefreshInClaims)
    F:Wrap(View, "ReFlushUI", function(original)
      return function(self, ...)
        local list = self.TabList
        local setDataList = list.SetDataList
        local function withClaimsTab(owner, dataList, ...)
          table.insert(dataList, {
            type = k_ClaimsTabType,
            typeName = "Claims",
            isBRTNWClaims = true
          })
          return setDataList(owner, dataList, ...)
        end
        return BRTNW.With(list, "SetDataList", withClaimsTab, original, self, ...)
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/ActivityOverview/View/ActivityOverviewTabItem", function(TabItem)
    F:Wrap(TabItem, "OnItemInit", function(original)
      return function(self, ...)
        return InterceptButtons(self, original, {
          btnUnselected = function(owner, native, ...)
            if IsClaims(owner) then
              Dispatcher.Dispatch(EventDefine.OnActivityTabChanged, owner.m_ItemData.type)
              return
            end
            return native(...)
          end
        }, ...)
      end
    end)
    F:Before(TabItem, "OnRecycle", function(self)
      if IsClaims(self) then
        return BRTNW.SKIP
      end
    end)
    F:Before(TabItem, "OnSetItemData", function(self)
      if not IsClaims(self) then
        return
      end
      self.m_RectTransform.parent.name = self.m_ItemIndex
      self.selected.gameObject:SetActive(self.m_ItemData.type == ActivityOverviewModel.CurrentTableType)
      self.unSelected.gameObject:SetActive(self.m_ItemData.type ~= ActivityOverviewModel.CurrentTableType)
      local typeName = self.m_ItemData.typeName
      self.text1.text = typeName
      self.text2.text = typeName
      return BRTNW.SKIP
    end)
  end)

  F:OnModule("MainGame/UI/Module/ActivityOverview/View/ActivityOverviewItem", function(Item)
    local UnityEngine_UI_LayoutRebuilder = UnityEngine.UI.LayoutRebuilder

    function Item:OnSetBRTNWClaimsData()
      local claimed = self.m_ItemData.claimed
      self.m_RectTransform.parent.name = self.m_ItemData.activityId
      self:SetImage(self.activityIcon, self.m_ItemData.iconName, function()
        self.activityIcon:SetNativeSize()
      end)
      self.bg.gameObject:SetActive(false)
      self.activityName.text = self.m_ItemData.activityName
      self.lively.gameObject:SetActive(false)
      self.progress.gameObject:SetActive(true)
      self.progress.text = claimed and "1/1" or "0/1"
      self.gray.gameObject:SetActive(claimed)
      self.finished.gameObject:SetActive(claimed)
      self.btnGo.gameObject:SetActive(not claimed and nil ~= self.m_ItemData.onGo)
      self.btnDetails.gameObject:SetActive(false)
      self.tagRoot.gameObject:SetActive(false)
      self.tagRoot2.gameObject:SetActive(false)
      if self.time ~= nil then
        self.time.gameObject:SetActive(false)
      end
      if self.FitTitleRow then
        self:FitTitleRow()
      else
        UnityEngine_UI_LayoutRebuilder.ForceRebuildLayoutImmediate(self.hor)
      end
    end

    F:Wrap(Item, "OnItemInit", function(original)
      return function(self, ...)
        return InterceptButtons(self, original, {
          btnGo = function(owner, native, ...)
            if IsClaims(owner) then
              if owner.m_ItemData.onGo then
                owner.m_ItemData.onGo()
              end
              return
            end
            return native(...)
          end,
          btnDetails = function(owner, native, ...)
            if IsClaims(owner) then
              return
            end
            return native(...)
          end
        }, ...)
      end
    end)
    F:Before(Item, "OnRecycle", function(self)
      if IsClaims(self) then
        return BRTNW.SKIP
      end
    end)
    F:Before(Item, "OnSetItemData", function(self)
      if IsClaims(self) then
        self:OnSetBRTNWClaimsData()
        return BRTNW.SKIP
      end
      self.bg.gameObject:SetActive(true)
      self.btnDetails.gameObject:SetActive(true)
      if self.time ~= nil then
        self.time.gameObject:SetActive(false)
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/Alert/Controller/AlertController", function(Alert)
    F:Before(Alert, "ShowTips", function(content)
      if nil == content or nil == GameNotifyConfig then
        return
      end
      local notify = GameNotifyConfig[k_DanceLimitNotifyID]
      if nil ~= notify and content == notify.Value and nil ~= ActivityOverviewController and nil ~= ActivityOverviewController.MarkBRTNWDanceLimitReached then
        ActivityOverviewController:MarkBRTNWDanceLimitReached()
      end
    end, {observe = true})
  end)

  F:OnModule("MainGame/UI/Module/Dialogue/View/DialogueChooseItem", function(ChooseItem)
    F:Before(ChooseItem, "OnItemClick", function(self)
      if self.chooseData.chooseId == k_CardDeityChooseID then
        ActivityOverviewController:MarkBRTNWCardDeityClaimed()
      end
    end)
  end)
end)
