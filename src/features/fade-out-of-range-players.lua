BRTNW.Define("fade_out_of_range_players", function(F)
  local k_SettingKey = "BRTNW_HealGrayOutOfRange"
  local k_SettingFields = {
    BRTNW_HealGrayOutOfRange = "brtnwFadeOutOfHealRange"
  }

  local function GetHealGraySetting()
    local enabled = UserSettingModel.brtnwFadeOutOfHealRange
    if nil == enabled then
      enabled = PlayerPrefsHelper.GetBoolByPlayerId(k_SettingKey)
      UserSettingModel.brtnwFadeOutOfHealRange = enabled
    end
    return enabled
  end

  local function ShowInRange(item)
    if item.m_IsOutOfHealRange ~= false then
      item.m_IsOutOfHealRange = false
      item.healRangeCanvasGroup.alpha = 1
    end
  end

  local function ApplyHealRange(item, isOutOfHealRange)
    local targetAlpha = isOutOfHealRange and 0.3 or 1
    if item.m_IsOutOfHealRange ~= isOutOfHealRange or math.abs(item.healRangeCanvasGroup.alpha - targetAlpha) > 0.01 then
      item.m_IsOutOfHealRange = isOutOfHealRange
      item.healRangeCanvasGroup.alpha = targetAlpha
    end
  end

  local function ResetHealRange(item)
    item.m_IsOutOfHealRange = nil
    if item.healRangeCanvasGroup then
      item.healRangeCanvasGroup.alpha = 1
    end
  end

  F:OnModule("MainGame/UI/Module/SkillUp/View/SkillSettingModuleComponent", function(Component)
    F:After(Component, "SetData", function(results, self, kindId)
      if kindId == 150103 and self.skillModuleData ~= nil then
        local toggle = self:GetToggle()
        toggle:SetLocalData("Fade Out-of-Range", k_SettingKey)
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/SkillUp/View/SkillSettingToggleModule", function(Toggle)
    F:After(Toggle, "OnInit", function(results, self)
      self:AddValueChangedListener(self.tog_toggle, function(isOn)
        if self.playerPrefsKey ~= nil then
          PlayerPrefsHelper.SetBoolByPlayerId(self.playerPrefsKey, isOn)
          local settingField = k_SettingFields[self.playerPrefsKey]
          if nil ~= settingField then
            UserSettingModel[settingField] = isOn
          end
        end
      end)
    end, {always = true})
    F:Before(Toggle, "SetData", function(self)
      self.playerPrefsKey = nil
    end, {always = true})
    function Toggle:SetLocalData(settingName, playerPrefsKey)
      self.config = nil
      self.playerPrefsKey = playerPrefsKey
      self.txt_toggle.text = settingName
      local isOn = PlayerPrefsHelper.GetBoolByPlayerId(playerPrefsKey)
      self.tog_toggle:SetIsOnWithoutNotify(isOn)
      local settingField = k_SettingFields[playerPrefsKey]
      if nil ~= settingField then
        UserSettingModel[settingField] = isOn
      end
    end
  end)

  F:OnModule("MainGame/UI/Module/LeftLayout/View/Team/TeamMainMemberItem", function(Item)
    local raidItems = setmetatable({}, {__mode = "k"})
    local UnityEngine_CanvasGroup = typeof(UnityEngine.CanvasGroup)
    local ForLuaUtility = SGEngine.Core.ForLuaUtility

    function Item:OnBRTNWHealGraySettingChanged()
      self.m_BRTNWFadeOutOfHealRange = GetHealGraySetting()
    end

    F:Before(Item, "OnItemInit", function(self)
      self.healRangeCanvasGroup = ForLuaUtility.GetOrAddComponent(self.m_GameObject, UnityEngine_CanvasGroup)
      raidItems[self] = true
    end, {always = true})
    F:Before(Item, "OnRecycle", function(self)
      ResetHealRange(self)
    end, {always = true})
    F:After(Item, "OnSetItemData", function(results, self)
      if 1 == self.m_ItemData.status then
        self:BindKey(KeyWrapper(UserSettingModel, self.OnBRTNWHealGraySettingChanged).brtnwFadeOutOfHealRange)
      end
    end, {always = true})
    F:After(Item, "OnUpdate", function(results, self)
      if nil == self.healRangeCanvasGroup then
        return
      end
      local member = self.m_ItemData.member
      if member.online == false or member.playerData.playerId == RoleInfoModel.playerData.playerId then
        ShowInRange(self)
        return
      end
      local hero = ObjectManager.GetHero()
      if nil == hero then
        ShowInRange(self)
        return
      end
      if not self.m_BRTNWFadeOutOfHealRange then
        ApplyHealRange(self, false)
        return
      end
      local memberPosition = member.playerData.worldData.pos
      local memberPosX, memberPosY, memberPosZ
      local memberObject = ObjectManager.GetPlayer(member.playerData.playerId)
      if nil ~= memberObject then
        memberPosX, memberPosY, memberPosZ = XHBattleBridge.GetPositionXYZ(memberObject)
      elseif memberPosition then
        memberPosX, memberPosY, memberPosZ = memberPosition.x, memberPosition.y, memberPosition.z
      end
      local heroPosX, heroPosY, heroPosZ = XHBattleBridge.GetPositionXYZ(hero)
      local distance
      if not (memberPosX and memberPosY and memberPosZ and heroPosX and heroPosY) or not heroPosZ then
        distance = 16
      else
        distance = XHMath.Distance(memberPosX, memberPosY, memberPosZ, heroPosX, heroPosY, heroPosZ)
      end
      local selfInfo = TeamModel:GetTeamMainData():GetMemberInfo(RoleInfoModel.playerData.playerId)
      local isSameMap = selfInfo.member.playerData.worldData:CheckSameMap(member.playerData.worldData)
      ApplyHealRange(self, not isSameMap or distance > 10)
    end)
    F:OnToggle(function(enabled)
      if enabled then
        return
      end
      for item in pairs(raidItems) do
        if nil ~= item.healRangeCanvasGroup then
          ShowInRange(item)
        end
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/Troop/View/TroopMemberItem", function(Item)
    local GameObject_Instantiate = UnityEngine.GameObject.Instantiate
    local GameObject_Destroy = UnityEngine.GameObject.Destroy
    local UnityEngine_CanvasGroup = typeof(UnityEngine.CanvasGroup)
    local UnityEngine_RectTransformType = typeof(UnityEngine.RectTransform)
    local SGEngine_UI_SGImage = typeof(SGEngine.UI.SGImage)
    local ForLuaUtility = SGEngine.Core.ForLuaUtility

    local m_HealRangeItems = {}
    local m_HealRangeCount = 0
    local m_HealRangeTimerId = nil
    local m_HealRangeOwner = {}

    local function HealRangeTick()
      local hero = ObjectManager.GetHero()
      local heroPosX, heroPosY, heroPosZ
      if nil ~= hero then
        heroPosX, heroPosY, heroPosZ = XHBattleBridge.GetPositionXYZ(hero)
      end
      local hasHero = nil ~= hero
      for item in pairs(m_HealRangeItems) do
        item:UpdateBRTNWHealRange(hasHero, heroPosX, heroPosY, heroPosZ)
      end
    end

    local function AddHealRangeItem(item)
      if m_HealRangeItems[item] then
        return
      end
      m_HealRangeItems[item] = true
      m_HealRangeCount = m_HealRangeCount + 1
      if nil == m_HealRangeTimerId then
        m_HealRangeTimerId = TimerManager.AddTimer(m_HealRangeOwner, HealRangeTick, 0.1, 0)
      end
    end

    local function RemoveHealRangeItem(item)
      if not m_HealRangeItems[item] then
        return
      end
      m_HealRangeItems[item] = nil
      m_HealRangeCount = m_HealRangeCount - 1
      if 0 >= m_HealRangeCount then
        m_HealRangeCount = 0
        if nil ~= m_HealRangeTimerId then
          TimerManager.RemoveTimer(m_HealRangeTimerId)
          m_HealRangeTimerId = nil
        end
      end
    end

    local k_TimeEchoesDungeonType = 3
    local k_TimeEchoesIconSprite = "icon_dialogue_exit_01"
    local k_TimeEchoesIconAnchor = Vector2.New(0.5, 0.5)
    local k_TimeEchoesIconPosition = Vector2.New(79.52, -19.1)
    local k_TimeEchoesIconSize = Vector2.New(25, 25)
    local timeEchoesSceneSet

    local function CheckIsTimeEchoesConfig(heimConfig)
      return nil ~= heimConfig and heimConfig.DungeonsType == k_TimeEchoesDungeonType
    end

    local function GetTimeEchoesSceneSet()
      if nil == timeEchoesSceneSet then
        timeEchoesSceneSet = {}
        for _, heimConfig in pairs(HeimDungeonsConfig) do
          if CheckIsTimeEchoesConfig(heimConfig) then
            local dungeonConfig = DungeonsConfig[heimConfig.DungeonId]
            if nil ~= dungeonConfig and nil ~= dungeonConfig.SceneId then
              timeEchoesSceneSet[dungeonConfig.SceneId] = true
            end
          end
        end
      end
      return timeEchoesSceneSet
    end

    local function CheckIsTimeEchoesScene(sceneId)
      if nil == sceneId or 0 >= sceneId then
        return false
      end
      return true == GetTimeEchoesSceneSet()[sceneId]
    end

    local function UnbindInstanceState(item)
      local list = item.m_BRTNWBindList
      if nil == list then
        return
      end
      local unbound = {}
      for _, v in pairs(list) do
        if nil ~= v and not unbound[v] then
          unbound[v] = true
          item:UnbindKey(v)
        end
      end
      item.m_BRTNWBindList = nil
    end

    function Item:OnBRTNWHealGraySettingChanged()
      self.m_BRTNWFadeOutOfHealRange = GetHealGraySetting()
    end

    function Item:InitInstanceStateIcon()
      if nil ~= self.instanceStateIconObject or nil == self.guildFlag then
        return
      end
      local iconObject = GameObject_Instantiate(self.guildFlag.gameObject, self.guildFlag.transform.parent)
      if nil == iconObject then
        return
      end
      iconObject.name = "BRTNW_TimeEchoesState"
      iconObject:SetActive(false)
      local iconTransform = iconObject:GetComponent(UnityEngine_RectTransformType)
      if nil ~= iconTransform then
        iconTransform.anchorMin = k_TimeEchoesIconAnchor
        iconTransform.anchorMax = k_TimeEchoesIconAnchor
        iconTransform.pivot = k_TimeEchoesIconAnchor
        iconTransform.anchoredPosition = k_TimeEchoesIconPosition
        iconTransform.sizeDelta = k_TimeEchoesIconSize
      end
      local iconImage = iconObject:GetComponent(SGEngine_UI_SGImage)
      if nil ~= iconImage then
        iconImage.raycastTarget = false
        self:SetImage(iconImage, k_TimeEchoesIconSprite)
      end
      self.instanceStateIconObject = iconObject
      self.instanceStateIcon = iconImage
      self:RefreshInstanceStateIcon()
    end

    function Item:RefreshInstanceStateIcon()
      if nil == self.instanceStateIconObject then
        return
      end
      local showIcon = false
      if F.enabled and self.m_CustomData == false and nil ~= self.m_ItemData and self.m_ItemData.troopMemberType == CONST.Troop.k_TroopMemberType.Member and nil ~= self.m_ItemData.playerData and self.m_ItemData.online ~= false then
        local playerData = self.m_ItemData.playerData
        if playerData.playerId ~= RoleInfoModel.playerData.playerId then
          local memberWorldData = playerData.worldData
          local selfWorldData = RoleInfoModel.playerData.worldData
          if nil ~= memberWorldData and nil ~= selfWorldData then
            local memberInTimeEchoes = CheckIsTimeEchoesScene(memberWorldData.mapId)
            local selfDungeonUUID = DungeonModel.dungeonUUID or 0
            local selfInTimeEchoes = CheckIsTimeEchoesScene(selfWorldData.mapId)
            if not selfInTimeEchoes and 0 < selfDungeonUUID then
              selfInTimeEchoes = CheckIsTimeEchoesConfig(DungeonModel:GetHeimDungeonConfig())
            end
            if not selfInTimeEchoes then
              showIcon = memberInTimeEchoes
            elseif not memberInTimeEchoes then
              showIcon = true
            else
              local memberDungeonUUID = memberWorldData.dungeonUUID or 0
              if 0 < memberDungeonUUID and 0 < selfDungeonUUID then
                showIcon = memberDungeonUUID ~= selfDungeonUUID
              else
                showIcon = not selfWorldData:CheckSameMap(memberWorldData)
              end
            end
          end
        end
      end
      self.instanceStateIconObject:SetActive(showIcon)
    end

    function Item:UpdateBRTNWHealRange(hasHero, heroPosX, heroPosY, heroPosZ)
      if self.m_CustomData ~= false or nil == self.m_ItemData or self.m_ItemData.troopMemberType ~= CONST.Troop.k_TroopMemberType.Member or nil == self.m_ItemData.playerData or nil == self.healRangeCanvasGroup then
        return
      end
      if not F.enabled or not self.m_BRTNWFadeOutOfHealRange then
        ShowInRange(self)
        return
      end
      local playerData = self.m_ItemData.playerData
      local playerId = playerData.playerId
      local isOutOfHealRange = false
      if hasHero and playerId ~= RoleInfoModel.playerData.playerId and self.m_ItemData.online ~= false then
        local memberPosition = playerData.worldData.pos
        local memberPosX, memberPosY, memberPosZ
        local memberObject = ObjectManager.GetPlayer(playerId)
        if nil ~= memberObject then
          memberPosX, memberPosY, memberPosZ = XHBattleBridge.GetPositionXYZ(memberObject)
        elseif memberPosition then
          memberPosX, memberPosY, memberPosZ = memberPosition.x, memberPosition.y, memberPosition.z
        end
        local distance
        if not (memberPosX and memberPosY and memberPosZ and heroPosX and heroPosY) or not heroPosZ then
          distance = 16
        else
          distance = XHMath.Distance(memberPosX, memberPosY, memberPosZ, heroPosX, heroPosY, heroPosZ)
        end
        local isSameMap = RoleInfoModel.playerData.worldData:CheckSameMap(playerData.worldData)
        isOutOfHealRange = not isSameMap or distance > 10
      end
      ApplyHealRange(self, isOutOfHealRange)
    end

    F:Before(Item, "OnItemInit", function(self)
      self.healRangeCanvasGroup = ForLuaUtility.GetOrAddComponent(self.m_GameObject, UnityEngine_CanvasGroup)
    end, {always = true})
    F:Before(Item, "OnRecycle", function(self)
      RemoveHealRangeItem(self)
      self.m_BRTNWBindList = nil
      if nil ~= self.instanceStateIconObject then
        self.instanceStateIconObject:SetActive(false)
      end
      ResetHealRange(self)
    end, {always = true})
    F:Before(Item, "OnItemDestroy", function(self)
      RemoveHealRangeItem(self)
      if nil ~= self.instanceStateIconObject then
        GameObject_Destroy(self.instanceStateIconObject)
        self.instanceStateIconObject = nil
        self.instanceStateIcon = nil
      end
    end, {always = true})
    F:After(Item, "OnSetItemData", function(results, self)
      self:BindKey(KeyWrapper(UserSettingModel, self.OnBRTNWHealGraySettingChanged).brtnwFadeOutOfHealRange)
      if self.m_CustomData == false then
        AddHealRangeItem(self)
        self:InitInstanceStateIcon()
      end
    end, {always = true})
    F:Before(Item, "OnTroopMemberTypeValueChanged", function(self)
      ResetHealRange(self)
      UnbindInstanceState(self)
    end, {always = true})
    F:After(Item, "OnTroopMemberTypeValueChanged", function(results, self)
      if self.m_ItemData.troopMemberType == CONST.Troop.k_TroopMemberType.Member then
        if self.m_CustomData == false then
          local worldData = self.m_ItemData.playerData.worldData
          local selfWorldData = RoleInfoModel.playerData.worldData
          self.m_BRTNWBindList = {
            self:BindKey(KeyWrapper(worldData, self.RefreshInstanceStateIcon).mapId, false),
            self:BindKey(KeyWrapper(worldData, self.RefreshInstanceStateIcon).planeId, false),
            self:BindKey(KeyWrapper(worldData, self.RefreshInstanceStateIcon).dungeonUUID, false),
            self:BindKey(KeyWrapper(selfWorldData, self.RefreshInstanceStateIcon).mapId, false),
            self:BindKey(KeyWrapper(selfWorldData, self.RefreshInstanceStateIcon).planeId, false),
            self:BindKey(KeyWrapper(DungeonModel, self.RefreshInstanceStateIcon).dungeonUUID, false),
            self:BindKey(KeyWrapper(DungeonModel, self.RefreshInstanceStateIcon).dungeonConfigID, false)
          }
        end
        self:RefreshInstanceStateIcon()
      elseif nil ~= self.instanceStateIconObject then
        self.instanceStateIconObject:SetActive(false)
      end
    end, {always = true})
    F:Before(Item, "OnOnlineValueChanged", function(self)
      ResetHealRange(self)
    end, {always = true})
    F:After(Item, "OnOnlineValueChanged", function(results, self)
      self:RefreshInstanceStateIcon()
    end, {always = true})
    F:OnToggle(function()
      for item in pairs(m_HealRangeItems) do
        item:RefreshInstanceStateIcon()
      end
    end)
  end)
end)
