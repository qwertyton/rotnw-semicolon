BRTNW.Define("nameplate_filter", function(F)
  local ALL, PARTY, SELF, NOBODY = 1, 2, 3, 4
  local OPTIONS = {"All", "Party", "Self", "None"}
  local ELEMENTS = {
    {key = "name", label = "Name"},
    {key = "guild", label = "Guild Icon"},
    {key = "title", label = "Title"},
    {key = "frame", label = "Title Frame"},
    {key = "rank", label = "Rank Badge"},
    {key = "newbie", label = "Newbie Tag"},
    {key = "pet", label = "Pet Name"},
  }
  local TIP = "Party = you and your party. In a raid, only your own team. Pet Name follows the pet's owner."
  local PREFIX = "BRTNW_Nameplate_"
  local modes = {}

  local function prefs()
    return UnityEngine.PlayerPrefs
  end

  local function mode(key)
    local value = modes[key]
    if nil == value then
      value = ALL
      local ok, saved = pcall(function()
        local p = prefs()
        if p.HasKey(PREFIX .. key) then
          return p.GetInt(PREFIX .. key)
        end
        return nil
      end)
      if ok and "number" == type(saved) and saved >= ALL and saved <= NOBODY then
        value = saved
      end
      modes[key] = value
    end
    return value
  end

  local function setMode(key, value)
    modes[key] = value
    pcall(function()
      local p = prefs()
      p.SetInt(PREFIX .. key, value)
      p.Save()
    end)
  end

  local function inMyParty(playerId)
    if TroopController:CheckHasTroop() then
      local mine = TroopModel:GetTroopMainData():GetTroopTeamDataByPlayerId(RoleInfoModel.playerData.playerId)
      return nil ~= mine and true == mine:CheckIsMember(playerId)
    end
    return true == TeamController:CheckIsTeamMember(playerId)
  end

  local function allowedFor(player, key)
    local m = mode(key)
    if ALL == m then
      return true
    end
    if NOBODY == m or nil == player then
      return false
    end
    if player:IsHero() then
      return true
    end
    if SELF == m then
      return false
    end
    return inMyParty(player.m_PlayerId)
  end

  local function usable(self)
    if not self.m_IsInit or nil == self.m_Owner or nil == self.m_Owner.m_PlayerId then
      return false
    end
    return HUDManager.IsMeshHUDProxy(self.txtName)
  end

  local function state(self)
    local st = rawget(self, "BRTNW_NameplateHidden")
    if nil == st then
      st = {}
      rawset(self, "BRTNW_NameplateHidden", st)
    end
    return st
  end

  local HIDE = {
    name = function(self)
      self.txtName:SetActive(false)
      if nil ~= self.nameBg then
        self.nameBg:Enable(false)
      end
    end,
    guild = function(self)
      self.guildLogo:SetActive(false)
    end,
    title = function(self)
      self.titleShowDescText:SetActive(false)
    end,
    frame = function(self)
      self.titleShowImage:SetActive(false)
    end,
    newbie = function(self)
      self.newReturnTag:SetActive(false)
    end,
  }

  local function refreshTitle(self)
    self.m_LastTitleId = nil
    self:UpdateTitleInfo()
  end

  local RESTORE = {
    name = function(self)
      self.txtName:SetActive(true)
      if nil ~= self.nameBg then
        self.nameBg:Enable(true == self.nameBgVisibleStatus)
      end
    end,
    guild = function(self)
      self:UpdateGuildInfo()
    end,
    title = refreshTitle,
    frame = refreshTitle,
    newbie = function(self)
      self:OnNewbieOrReturnTagChange()
    end,
  }

  local function applyRank(self, show)
    local icon = self.m_LabelIcon
    if nil == icon then
      return
    end
    if show then
      if true == rawget(icon, "BRTNW_NameplateHidden") then
        rawset(icon, "BRTNW_NameplateHidden", nil)
        self:UpdateHonorInfo()
      end
    else
      rawset(icon, "BRTNW_NameplateHidden", true)
      icon:SetActive(false)
    end
  end

  local function applyKey(self, key, force)
    local show = allowedFor(self.m_Owner, key)
    if "rank" == key then
      applyRank(self, show)
      return
    end
    local st = state(self)
    if show then
      if st[key] then
        st[key] = nil
        RESTORE[key](self)
      elseif force and "name" == key then
        self.txtName:SetActive(true)
      end
    else
      st[key] = true
      HIDE[key](self)
    end
  end

  local function petUsable(self)
    if not self.m_IsInitUI or nil == self.m_Owner or nil == self.m_Owner.m_PetComponent then
      return false
    end
    return HUDManager.IsMeshHUDProxy(self.name) and HUDManager.IsMeshHUDProxy(self.ownName)
  end

  local function setPetLabels(self, active)
    self.name:SetActive(active)
    self.ownName:SetActive(active)
  end

  local function applyPet(self, force)
    if not petUsable(self) then
      return
    end
    local st = state(self)
    if allowedFor(self.m_Owner.m_PetComponent:GetMaster(), "pet") then
      if st.pet or force then
        st.pet = nil
        setPetLabels(self, true)
      end
    else
      st.pet = true
      setPetLabels(self, false)
    end
  end

  local function restorePet(self)
    if not petUsable(self) then
      return
    end
    local st = state(self)
    if st.pet then
      st.pet = nil
      setPetLabels(self, true)
    end
  end

  local function eachPetOf(player, fn)
    local list = {}
    XHPetManager.GetPetObjectList(player, list)
    for _, pet in ipairs(list) do
      local comp = pet:GetComponent(ComponentDefine.ComponentType.k_ComponentHUDPetFoot)
      if nil ~= comp then
        fn(comp)
      end
    end
  end

  local function apply(self, force)
    if not usable(self) then
      return
    end
    for _, element in ipairs(ELEMENTS) do
      if "pet" ~= element.key then
        applyKey(self, element.key, force)
      end
    end
    eachPetOf(self.m_Owner, function(comp)
      applyPet(comp, false)
    end)
  end

  local function applyOne(self, key)
    if usable(self) then
      applyKey(self, key, false)
    end
  end

  local function restore(self)
    if not usable(self) then
      return
    end
    local st = state(self)
    for _, element in ipairs(ELEMENTS) do
      local key = element.key
      if "rank" == key then
        applyRank(self, true)
      elseif "pet" ~= key and st[key] then
        st[key] = nil
        RESTORE[key](self)
      end
    end
  end

  local function eachHud(onFoot, onPet)
    local map = ObjectManager.GetObjectMap()
    if nil == map then
      return
    end
    local feet, pets = {}, {}
    for _, obj in pairs(map) do
      if XHObjectManager.IsPlayer(obj) then
        feet[#feet + 1] = obj:GetComponent(ComponentDefine.ComponentType.k_ComponentHUDPlayerFoot)
      elseif obj.m_ObjectType == ObjectTypeEnum.Pet then
        pets[#pets + 1] = obj:GetComponent(ComponentDefine.ComponentType.k_ComponentHUDPetFoot)
      end
    end
    for _, group in ipairs({{feet, onFoot}, {pets, onPet}}) do
      for _, comp in ipairs(group[1]) do
        local ok, err = pcall(group[2], comp)
        if not ok then
          BRTNW.Log("NAMEPLATE_FILTER apply failed " .. tostring(err))
        end
      end
    end
  end

  F:OnModule("Engine/Systems/ObjectSystem/Components/HUD/MeshHUDObj/MeshHUDLabelIcon", function(LabelIcon)
    F:After(LabelIcon, "RefreshUIByHonorLv", function(results, self)
      if true == rawget(self, "BRTNW_NameplateHidden") then
        self:SetActive(false)
      end
    end)
  end)

  F:OnModule("Engine/Systems/ObjectSystem/Components/ComponentHUDPlayerFoot", function(Foot)
    F:After(Foot, "InitUI", function(results, self)
      apply(self, true)
    end)
    F:After(Foot, "Reset", function(results, self)
      apply(self, true)
    end)
    F:After(Foot, "UpdateMemberInfo", function(results, self)
      apply(self, false)
    end)
    F:After(Foot, "UpdateGuildInfo", function(results, self)
      applyOne(self, "guild")
    end)
    F:After(Foot, "UpdateTitleInfo", function(results, self)
      applyOne(self, "title")
      applyOne(self, "frame")
    end)
    F:After(Foot, "UpdateHonorInfo", function(results, self)
      applyOne(self, "rank")
    end)
    F:After(Foot, "OnNewbieOrReturnTagChange", function(results, self)
      applyOne(self, "newbie")
    end)
  end)

  local function usesParty()
    for _, element in ipairs(ELEMENTS) do
      if PARTY == mode(element.key) then
        return true
      end
    end
    return false
  end

  F:OnModule("MainGame/BattleLibs/Pet/XHPetManager", function(PetManager)
    F:Expect(PetManager.GetPetObjectList, "GetPetObjectList")
  end)

  F:OnModule("MainGame/UI/Module/Troop/Model/TroopMainData", function(TroopMainData)
    F:Expect(TroopMainData.GetTroopTeamDataByPlayerId, "GetTroopTeamDataByPlayerId")
    F:After(TroopMainData, "ConvertPbTeamFullDataList", function(results, self)
      if usesParty() then
        eachHud(function(comp)
          apply(comp, false)
        end, function(comp)
          applyPet(comp, false)
        end)
      end
    end)
  end)

  F:OnModule("Engine/Systems/ObjectSystem/Components/ComponentHUDPetFoot", function(PetFoot)
    F:After(PetFoot, "InitUI", function(results, self)
      applyPet(self, true)
    end)
  end)

  F:OnToggle(function(enabled)
    if enabled then
      eachHud(function(comp)
        apply(comp, false)
      end, function(comp)
        applyPet(comp, false)
      end)
    else
      eachHud(restore, restorePet)
    end
  end)

  local Row = nil

  local function rowClass()
    if nil == Row then
      Row = class("BRTNWNameplateRow", BaseUI)
      function Row:OnInit()
        self:AddButtonListener(self.tipsBtn, function()
          CommonTipController:ShowCommonTips(TIP)
        end)
      end
    end
    return Row
  end

  local function buildTab(host)
    local rectType = typeof(UnityEngine.RectTransform)
    local rowHeight = 104
    local rows = {}

    local function markSelected(row, value)
      for _, button in ipairs(row.buttons) do
        button:SetSelect(button.index == value)
        button:RefreshLineActive(value)
      end
    end

    local function reapply(key)
      if not F.enabled then
        return
      end
      if "pet" == key then
        eachHud(function()
        end, function(comp)
          applyPet(comp, false)
        end)
      else
        eachHud(function(comp)
          applyOne(comp, key)
        end, function()
        end)
      end
    end

    for index, element in ipairs(ELEMENTS) do
      local row = host.view:CreateUI("SettingSelectItem", host.object, nil, rowClass())
      if nil == row then
        error("SettingSelectItem prefab is not available")
      end
      local rect = row.m_GameObject:GetComponent(rectType)
      rect.anchorMin = Vector2.New(0.5, 1)
      rect.anchorMax = Vector2.New(0.5, 1)
      rect.pivot = Vector2.New(0.5, 1)
      rect.anchoredPosition = Vector2.New(0, -8 - (index - 1) * rowHeight)
      row.text.text = element.label
      row.defaultIconObj:SetActive(false)
      row.tipsBtnObj:SetActive(1 == index)
      row.key = element.key
      row.buttons = {}
      local current = mode(element.key)
      for i, label in ipairs(OPTIONS) do
        local button = row:CreateUI("SettingSelectBtn", row.btnList)
        if nil == button then
          error("SettingSelectBtn prefab is not available")
        end
        button:SetItemData(i, {OptionName = label, Option = {i}}, i == #OPTIONS, current, function(value)
          setMode(row.key, value)
          markSelected(row, value)
          reapply(row.key)
        end)
        button:SetActive(true)
        row.buttons[i] = button
      end
      rows[#rows + 1] = row
    end
    host.rect.sizeDelta = Vector2.New(0, 16 + #ELEMENTS * rowHeight)

    return {Show = function()
      for _, row in ipairs(rows) do
        markSelected(row, mode(row.key))
      end
    end}
  end

  BRTNW.OptionTabs = BRTNW.OptionTabs or {}
  table.insert(BRTNW.OptionTabs, {feature = "nameplate_filter", label = "Nameplates", build = buildTab})
end)
