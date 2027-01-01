BRTNW.Define("guild_league_battle_export", function(F)
  F:OnModule("MainGame/UI/Module/GuildLeague/View/GuildLeagueBattleResultDetailView", function(GuildLeagueBattleResultDetailView)
    local GuildLeagueEnum = CONST.GuildLeague

function GuildLeagueBattleResultDetailView:BuildBRTNWExportButtons()
  if nil ~= self.m_BRTNWExportMainBtn or nil == self.shareBtn then
    return
  end
  local parent = self.m_SafeArea and self.m_SafeArea or self.m_RectTransform
  if nil == parent then
    return
  end
  self.m_BRTNWExportMainBtn, self.m_BRTNWExportMainLabel = self:CreateBRTNWExportButton("BRTNW_ExportMain", parent, 0)
  self.m_BRTNWExportSubBtn, self.m_BRTNWExportSubLabel = self:CreateBRTNWExportButton("BRTNW_ExportSub", parent, 1)
  if nil ~= self.m_BRTNWExportMainBtn then
    self:AddButtonListener(self.m_BRTNWExportMainBtn, function()
      self:OnBRTNWExportClick(GuildLeagueEnum.BattleType.MainBattle)
    end)
  end
  if nil ~= self.m_BRTNWExportSubBtn then
    self:AddButtonListener(self.m_BRTNWExportSubBtn, function()
      self:OnBRTNWExportClick(GuildLeagueEnum.BattleType.SubBattle)
    end)
  end
  self:RefreshBRTNWExportLabels()
end

function GuildLeagueBattleResultDetailView:CreateBRTNWExportButton(name, parent, slot)
  local sourceRect = self.shareBtn.gameObject:GetComponent(typeof(UnityEngine.RectTransform))
  local width = 190
  local height = 56
  if nil ~= sourceRect then
    if 1 < sourceRect.rect.width then
      width = sourceRect.rect.width
    end
    if 1 < sourceRect.rect.height then
      height = sourceRect.rect.height
    end
  end
  local cloned = UnityEngine.GameObject.Instantiate(self.shareBtn.gameObject)
  cloned.name = name
  cloned.transform:SetParent(parent, false)
  local rect = cloned:GetComponent(typeof(UnityEngine.RectTransform))
  if nil ~= rect then
    rect.anchorMin = Vector2.New(0, 0)
    rect.anchorMax = Vector2.New(0, 0)
    rect.pivot = Vector2.New(0, 0)
    rect.sizeDelta = Vector2.New(width, height)
    rect.anchoredPosition = Vector2.New(40 + slot * (width + 12), 40)
  end
  cloned:SetActive(true)
  local button = cloned:GetComponent(typeof(UnityEngine.UI.Button))
  if nil == button then
    UnityEngine.GameObject.Destroy(cloned)
    return nil, nil
  end
  button.onClick:RemoveAllListeners()
  local label = cloned:GetComponentInChildren(typeof(SGEngine.UI.SGText))
  return button, label
end

function GuildLeagueBattleResultDetailView:RefreshBRTNWExportLabels()
  if nil ~= self.m_BRTNWExportMainBtn then
    self.m_BRTNWExportMainBtn.gameObject:SetActive(true)
  end
  if nil ~= self.m_BRTNWExportSubBtn then
    self.m_BRTNWExportSubBtn.gameObject:SetActive(true)
  end
  if nil ~= self.m_BRTNWExportMainLabel then
    self.m_BRTNWExportMainLabel.text = "Export Main"
  end
  if nil ~= self.m_BRTNWExportSubLabel then
    self.m_BRTNWExportSubLabel.text = "Export Sub"
  end
end

function GuildLeagueBattleResultDetailView:SetBRTNWExportEnabled(enabled)
  if nil ~= self.m_BRTNWExportMainBtn then
    self.m_BRTNWExportMainBtn.interactable = enabled
    self:SetUIGray(self.m_BRTNWExportMainBtn, not enabled, true)
  end
  if nil ~= self.m_BRTNWExportSubBtn then
    self.m_BRTNWExportSubBtn.interactable = enabled
    self:SetUIGray(self.m_BRTNWExportSubBtn, not enabled, true)
  end
end

function GuildLeagueBattleResultDetailView:CancelBRTNWExport(requestId, showError)
  if nil ~= requestId and requestId ~= self.m_BRTNWExportRequestId then
    return false
  end
  self.m_BRTNWExportRequestId = self.m_BRTNWExportRequestId + 1
  self.m_BRTNWExportInProgress = false
  self.m_BRTNWExportBattleType = nil
  self:RemoveTimer(self.OnBRTNWExportTimeout)
  self:SetBRTNWExportEnabled(true)
  if showError then
    AlertController.ShowTips("Export failed. Please try again.")
  end
  return true
end

function GuildLeagueBattleResultDetailView:OnBRTNWExportTimeout(requestId)
  self:CancelBRTNWExport(requestId, true)
end

function GuildLeagueBattleResultDetailView:CollectBRTNWExportRounds(battleType)
  local rounds = {}
  if nil ~= self.m_SelfRoundData then
    table_insert(rounds, self.m_SelfRoundData)
  end
  if nil ~= self.m_EnemyRoundData and self.m_EnemyRoundData ~= self.m_SelfRoundData then
    table_insert(rounds, self.m_EnemyRoundData)
  end
  local collected = {}
  for _, round in ipairs(rounds) do
    local players = nil
    if battleType == GuildLeagueEnum.BattleType.SubBattle then
      players = round.player_sub_data
    else
      players = round.player_main_data
    end
    if nil ~= players then
      table_insert(collected, {round = round, players = players})
    end
  end
  return collected
end

function GuildLeagueBattleResultDetailView:OnBRTNWExportClick(battleType)
  if self.m_BRTNWExportInProgress then
    return
  end
  if nil == self.m_BattleFieldData then
    AlertController.ShowTips("No battle record data to export.")
    return
  end
  local collected = self:CollectBRTNWExportRounds(battleType)
  local playerIds = {}
  for _, group in ipairs(collected) do
    for _, entry in ipairs(group.players) do
      if nil ~= entry.player_id then
        table_insert(playerIds, entry.player_id)
      end
    end
  end
  if 0 == #playerIds then
    AlertController.ShowTips("No battle record data to export.")
    return
  end
  self.m_BRTNWExportInProgress = true
  self.m_BRTNWExportRequestId = self.m_BRTNWExportRequestId + 1
  self.m_BRTNWExportBattleType = battleType
  local requestId = self.m_BRTNWExportRequestId
  self:SetBRTNWExportEnabled(false)
  self:AddTimer(self.OnBRTNWExportTimeout, 10, 1, requestId)
  PlayerModel:MultiGetAndUpdate(playerIds, PlayerDataUsageType.RoleInfo, PlayerDataFreshnessType.Old, self.OnBRTNWExportPlayersReady, self, requestId)
end

function GuildLeagueBattleResultDetailView:OnBRTNWExportPlayersReady(playerIds, requestId)
  if requestId ~= self.m_BRTNWExportRequestId or not self.m_BRTNWExportInProgress then
    return
  end
  local battleType = self.m_BRTNWExportBattleType
  if not self:BuildBRTNWExport(battleType) then
    self:CancelBRTNWExport(requestId, true)
    return
  end
  self:CancelBRTNWExport(requestId, false)
  AlertController.ShowTips("Exported to Clipboard.")
end

function GuildLeagueBattleResultDetailView:BuildBRTNWExport(battleType)
  local collected = self:CollectBRTNWExportRounds(battleType)
  if 0 == #collected then
    return false
  end
  local lines = {table_concat({
  "Guild",
  "Player",
  "Job",
  "Kill",
  "Assist",
  "Player Damage",
  "Building Damage",
  "Heal",
  "Endure",
  "Deaths",
  "Revive",
  "Monster",
  "Flag Repair",
  "Boss Kill",
  "Boss Damage"
}, "\t")}
  local rowCount = 0
  for _, group in ipairs(collected) do
    local guildName = ""
    if nil ~= group.round.guild and nil ~= group.round.guild.name then
      guildName = group.round.guild.name
    end
    for _, entry in ipairs(group.players) do
      local playerData = PlayerModel:GetAndUpdate(entry.player_id, PlayerDataUsageType.RoleInfo, PlayerDataFreshnessType.Old)
      local playerName = ""
      local jobName = ""
      if nil ~= playerData then
        playerName = playerData.name or ""
        if nil ~= playerData.jobData then
          local playerConfig = PlayerConfig[playerData.jobData.jobId or 0]
          jobName = playerConfig and playerConfig.Name or ""
        end
      end
      local damage = entry.damage or {}
      local assist = entry.assist or {}
      local strategy = entry.strategy or {}
      local row = {
        guildName,
        playerName,
        jobName,
        damage.kill or 0,
        damage.assist or 0,
        damage.damage_to_player or 0,
        damage.damage_to_building or 0,
        assist.heal or 0,
        assist.endure or 0,
        assist.dead or 0,
        assist.revive or 0,
        strategy.monster or 0,
        strategy.fix_flags or 0,
        strategy.boss_kill or 0,
        strategy.boss_damage or 0
      }
      for index, value in ipairs(row) do
        row[index] = tostring(value)
      end
      table_insert(lines, table_concat(row, "\t"))
      rowCount = rowCount + 1
    end
  end
  if 0 == rowCount then
    return false
  end
  UnityEngine.GUIUtility.systemCopyBuffer = table_concat(lines, "\n")
  return true
end

    F:After(GuildLeagueBattleResultDetailView, "Ctor", function(results, self)
  self.m_BRTNWExportInProgress = false
  self.m_BRTNWExportRequestId = 0
  self.m_BRTNWExportBattleType = nil
  self.m_BRTNWExportMainBtn = nil
  self.m_BRTNWExportSubBtn = nil
  self.m_BRTNWExportMainLabel = nil
  self.m_BRTNWExportSubLabel = nil
    end, {always = true})
    local views = setmetatable({}, {__mode = "k"})

    F:After(GuildLeagueBattleResultDetailView, "OnInit", function(results, self)
      self:BuildBRTNWExportButtons()
      views[self] = true
    end)

    F:OnToggle(function(enabled)
      for view in pairs(views) do
        for _, field in ipairs({"m_BRTNWExportMainBtn", "m_BRTNWExportSubBtn"}) do
          local button = view[field]
          if nil ~= button then
            button.gameObject:SetActive(enabled)
          end
        end
      end
    end)
    F:After(GuildLeagueBattleResultDetailView, "OnOpen", function(results, self)
  self:RefreshBRTNWExportLabels()
  self:SetBRTNWExportEnabled(not self.m_BRTNWExportInProgress)
    end)
  end)
end)
