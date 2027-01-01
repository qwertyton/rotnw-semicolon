BRTNW.Define("tweaks", function(F)
  local NONE, ALL, ENEMY, NON_PARTY, FRIENDLY = 1, 2, 3, 4, 5
  local DECORATIVE = 2
  local ROWS = {
    {key = "players", label = "Players", options = {"None", "All", "Enemy", "Friendly", "Non-Party"},
      values = {NONE, ALL, ENEMY, FRIENDLY, NON_PARTY}},
    {key = "pets", label = "Pets", options = {"None", "All", "Enemy", "Friendly"}, values = {NONE, ALL, ENEMY, FRIENDLY}},
    {key = "effects", label = "Outfit Effects", options = {"None", "All", "Enemy", "Friendly", "Non-Party"},
      values = {NONE, ALL, ENEMY, FRIENDLY, NON_PARTY}},
    {key = "npcs", label = "NPCs", options = {"None", "Decorative"}},
  }
  local SCENE_ALL, SCENE_GL, SCENE_SIEGE, SCENE_AIRSHIP, SCENE_WORLD = 1, 2, 4, 8, 16
  local SCENES = {
    {bit = SCENE_ALL, label = "All"},
    {bit = SCENE_GL, label = "Guild League"},
    {bit = SCENE_SIEGE, label = "Siege"},
    {bit = SCENE_AIRSHIP, label = "Airship"},
    {bit = SCENE_WORLD, label = "Open World"},
  }
  local MODEL_TITLE = "Model Unloading"
  local MODEL_TIP = "Unloads models of the selected entities in the selected scenes. Your own character and pet always stay. Hidden players keep their name. Friendly = everyone the game counts as your ally, your own party included. Non-Party = everyone outside your own team of 5."
  local BACKGROUND_OFF, BACKGROUND_ALERTS, BACKGROUND_ALL = 1, 2, 3
  local BACKGROUND_OPTIONS = {"Off", "Alerts Only", "All"}
  local BACKGROUND_TIP = "Sound while the game window is not in focus.\nAlerts Only: just the @mention and weather alert sounds.\nAll: everything keeps playing."
  local ANNOUNCE_ALL = 1
  local ANNOUNCEMENTS = {
    {key = "ALL", label = "All", tip = "Hides every on-screen announcement. They still show up in chat."},
    {key = "TOP", label = "Top Banner",
      tip = "Every message in the small top banner: event and MVP reminders, lucky drops, refines and more. The switches below are for the big sliding text."},
    {key = "DROPS", label = "Rare Drops & Upgrades",
      tip = "A player got a rare item, or a lucky refine or Weapon Transmog.",
      codes = {48015, 50001, 101001, 101002, 102001, 130004, 131001, 133001, 300006, 300033, 310005, 310007,
        310009, 400022, 400023, 448001, 450001}},
    {key = "DRAWS", label = "Prize Draws",
      tip = "Someone won from a wish, banner, box or event draw.",
      codes = {60001, 60002, 60003, 60004, 60005, 448003, 600021, 600022, 600039, 600040, 600046, 600047, 600050,
        610004, 950002, 950005}},
    {key = "EVENTS", label = "Event Reminders",
      tip = "War of Kings, Scholar Examination, Rainbow Chest Monster, red packet rain and similar events.",
      codes = {10003, 300031, 300032, 440001, 440002, 440003, 440005, 445001, 445002, 445003, 446001, 446002,
        600028, 600035, 600036, 600037, 600038, 950001, 950004}},
    {key = "GUILDS", label = "Guild Results",
      tip = "Guild League, Siege and Legend Cup results.",
      codes = {40009, 40012, 40013, 48004, 48005, 48006, 48010, 6800001, 6800002, 6800003}},
    {key = "RANKS", label = "Winners & First Clears",
      tip = "Tournament and ranking winners, first kills and first clears.",
      codes = {300013, 300016, 440004, 445004, 446003, 447001, 520001, 600029, 600030, 600044, 600045, 600048,
        600049, 940001}},
    {key = "AUCTION", label = "Rare Auction",
      tip = "Rare items listed, bidding duels and their winners.",
      codes = {400024, 400025, 400026, 400027, 400028}},
    {key = "GIFTS", label = "Gifts & Red Packets",
      codes = {40100, 700001, 700002, 700003, 700004, 700005}},
    {key = "WEDDINGS", label = "Weddings",
      codes = {600019, 600020, 600034}},
    {key = "OUTFITS", label = "Luxury Outfits",
      tip = "The big \"The Gods Descend\" banners for luxury outfits and their skills."},
    {key = "WINGS", label = "Wings",
      tip = "A player refined Four, Six or Chroma Wings."},
    {key = "AIRSHIPS", label = "Airships",
      tip = "Private and champion guild airships: built, hosting a party, or a prize given out.",
      codes = {81007, 81008, 81009, 81010, 81011, 81012, 84009, 84010, 84011, 84012, 84013, 84014, 960008}},
    {key = "MEGAPHONES", label = "Player Megaphones",
      tip = "Messages players send to everyone with an Echo Conch."}
  }
  local ANNOUNCEMENT_TYPES = {[103] = "MEGAPHONES", [104] = "MEGAPHONES", [501] = "OUTFITS", [502] = "OUTFITS", [503] = "AIRSHIPS",
    [701] = "WINGS", [702] = "WINGS"}
  local ANNOUNCEMENT_MASK = (1 << #ANNOUNCEMENTS) - 1
  local announcementCodes, announcementBits = {}, {}
  for i, group in ipairs(ANNOUNCEMENTS) do
    group.bit = 1 << (i - 1)
    announcementBits[group.key] = group.bit
    for _, code in ipairs(group.codes or {}) do
      announcementCodes[code] = group.bit
    end
  end
  local OLD_ANNOUNCEMENT_SWITCH = "BRTNW_Feature_hide-screen-announcements"
  local PREFIX = "BRTNW_Tweaks_"
  local values = {}
  local stallObjects = setmetatable({}, {__mode = "k"})
  local npcCandidates = setmetatable({}, {__mode = "k"})
  local heroEffectsCleared = setmetatable({}, {__mode = "k"})
  local stallBypass = false
  local Effects = nil
  local MarqueeViewClass = nil
  local nativeSuspend = nil
  local backgroundMuted = false
  local focusListener = false

  local function readPref(key, default, low, high)
    local value = values[key]
    if nil == value then
      value = default
      local ok, saved = pcall(function()
        local p = UnityEngine.PlayerPrefs
        if p.HasKey(PREFIX .. key) then
          return p.GetInt(PREFIX .. key)
        end
        return nil
      end)
      if ok and "number" == type(saved) and saved >= low and saved <= high then
        value = saved
      end
      values[key] = value
    end
    return value
  end

  local function writePref(key, value)
    values[key] = value
    pcall(function()
      local p = UnityEngine.PlayerPrefs
      p.SetInt(PREFIX .. key, value)
      p.Save()
    end)
  end

  local function mode(key)
    for _, row in ipairs(ROWS) do
      if row.key == key then
        return readPref(key, NONE, NONE, row.values and FRIENDLY or #row.options)
      end
    end
    return NONE
  end

  local function sceneMask()
    return readPref("scenes", SCENE_ALL, 0, SCENE_ALL | SCENE_GL | SCENE_SIEGE | SCENE_AIRSHIP | SCENE_WORLD)
  end

  local function sceneActive()
    local mask = sceneMask()
    if 0 ~= mask & SCENE_ALL then
      return true
    end
    if 0 ~= mask & (SCENE_GL | SCENE_SIEGE) then
      local dungeonType = DungeonModel:GetDungeonType()
      local types = CONST.Dungeon.k_DungeonType
      if 0 ~= mask & SCENE_GL and (dungeonType == types.guildLeagueMain or dungeonType == types.guildLeagueSub) then
        return true
      end
      if 0 ~= mask & SCENE_SIEGE and dungeonType == types.guildGVG then
        return true
      end
    end
    if 0 ~= mask & SCENE_AIRSHIP and AirshipModel:IsInAirShipMap() then
      return true
    end
    if 0 ~= mask & SCENE_WORLD and XHStageType.IsBigWorld(SceneManager.GetCurrentSceneType()) then
      return true
    end
    return false
  end

  local function inMyParty(playerId)
    if TroopController:CheckHasTroop() then
      local mine = TroopModel:GetTroopMainData():GetTroopTeamDataByPlayerId(RoleInfoModel.playerData.playerId)
      return nil ~= mine and true == mine:CheckIsMember(playerId)
    end
    return true == TeamController:CheckIsTeamMember(playerId)
  end

  local function relationHero()
    return HUDManager.IsSpecialScene() and ObjectManager.GetHeroAgent() or XHObjectManager.GetHero()
  end

  local function isEnemy(obj)
    local hero = relationHero()
    return nil ~= hero and true == XHFightTarget.IsEnemy(hero, obj)
  end

  local function isFriend(obj)
    local hero = relationHero()
    return nil ~= hero and true == XHFightTarget.IsFriend(hero, obj)
  end

  local function relationHides(m, obj)
    if ALL == m then
      return true
    end
    if ENEMY == m then
      return isEnemy(obj)
    end
    if FRIENDLY == m then
      return isFriend(obj)
    end
    return nil ~= obj.m_PlayerId and not inMyParty(obj.m_PlayerId)
  end

  local function isOtherPlayer(obj)
    return obj.m_ObjectType == ObjectTypeEnum.Player and not obj:IsHero()
  end

  local function hidesPlayer(obj)
    local m = mode("players")
    return NONE ~= m and isOtherPlayer(obj) and sceneActive() and relationHides(m, obj)
  end

  local function hidesPet(obj)
    local m = mode("pets")
    if NONE == m or obj.m_ObjectType ~= ObjectTypeEnum.Pet then
      return false
    end
    local id, master = XHObjectManager.GetMasterObjectExtra(obj, true)
    if nil == id or 0 == id then
      return false
    end
    if nil ~= master then
      if master:IsHero() then
        return false
      end
    elseif id == XHObjectManager.GetHeroObjectID() then
      return false
    end
    return sceneActive() and relationHides(m, obj)
  end

  local function hidesStall(obj)
    local record = stallObjects[obj]
    if nil == record or obj.m_ObjectType ~= ObjectTypeEnum.Stall or record.id ~= obj:GetObjectID() then
      return false
    end
    local m = mode("players")
    if NONE == m or ENEMY == m or FRIENDLY == m or not sceneActive() then
      return false
    end
    return ALL == m or not inMyParty(record.role)
  end

  local function skipsOutfitEffects(owner)
    local m = mode("effects")
    if NONE == m or nil == owner or owner:IsPlayer() ~= true then
      return false
    end
    if true == owner:IsHero() then
      return ALL == m and sceneActive()
    end
    return sceneActive() and relationHides(m, owner)
  end

  local function isDecorative(data)
    local cfg = data.m_NpcConfig
    if not cfg or true ~= data.m_IsInit or true ~= data.m_IsOfflineNpc or false ~= data.m_IsDynamic or
        data.m_NpcType ~= XHSceneNpcType.k_Static or cfg.Type ~= ConstDefine.ENpc.Normal or
        type(data.m_VisibleLevel) ~= "number" or data.m_VisibleLevel >= ConstDefine.GameSettingQuality.Max or
        type(cfg.DisappearLevel) ~= "number" or cfg.DisappearLevel <= 0 or
        data.m_VisibleLevel ~= cfg.DisappearLevel - 1 then
      return false
    end
    local function empty(value)
      return value == nil or type(value) == "table" and next(value) == nil
    end
    return false == cfg.MustAuto and false == cfg.MustManual and false == cfg.CanInteract and
        false == cfg.BlockClickPathDialogue and false == cfg.VideoNpc and false == cfg.isServerNPC and
        false == cfg.isAInpc and 0 == cfg.AI and 0 == cfg.SoundId and 0 == cfg.Dialogue and
        0 == cfg.NpcInteractionID and 0 == cfg.MountsId and "" == cfg.FunctionIcon and
        "" == cfg.Name and "" == cfg.Title and
        false == cfg.RadarMap and false == cfg.MapMessageYorN and empty(cfg.InteractiveId) and
        empty(cfg.ShowCondition) and empty(cfg.HidCondition)
  end

  local function anyRowOn()
    for _, row in ipairs(ROWS) do
      if NONE ~= mode(row.key) then
        return true
      end
    end
    return false
  end

  local function friendlyRowOn()
    return FRIENDLY == mode("players") or FRIENDLY == mode("pets") or FRIENDLY == mode("effects")
  end

  local function reapplyList(list)
    for _, obj in ipairs(list) do
      local ok, err = pcall(obj.ApplyResolvedRenderState, obj)
      if not ok then
        BRTNW.Log("TWEAKS reapply failed " .. tostring(err))
      end
    end
  end

  local function reapplyModels()
    local list = {}
    for objectId, obj in pairs(ObjectManager.GetObjectMap() or {}) do
      if isOtherPlayer(obj) or obj.m_ObjectType == ObjectTypeEnum.Pet or
          (nil ~= stallObjects[obj] and stallObjects[obj].id == objectId) then
        list[#list + 1] = obj
      end
    end
    reapplyList(list)
  end

  local function refreshOwnerEffects(owner)
    local avatar = owner.m_AvatarComponent
    if nil ~= avatar and owner.m_ObjectType == ObjectTypeEnum.Player then
      if owner:IsHero() then
        if F.enabled and skipsOutfitEffects(owner) then
          avatar:ClearFashionEffects()
          heroEffectsCleared[avatar] = true
        elseif heroEffectsCleared[avatar] then
          heroEffectsCleared[avatar] = nil
          if owner:IsModelLoadFinish() and Effects.ShouldCreateFashionEffect(owner) then
            avatar:ApplyFashionEffectEnabled(true)
          end
        end
      elseif F.enabled and skipsOutfitEffects(owner) then
        avatar:ClearFashionEffects()
      elseif owner:IsModelLoadFinish() then
        Effects.TryEnqueueOtherPlayerFashionRestore(owner)
      end
    end
  end

  local function refreshOutfitEffects()
    if nil == Effects then
      return
    end
    for _, owner in pairs(ObjectManager.GetObjectMap() or {}) do
      refreshOwnerEffects(owner)
    end
  end

  local function refreshNpcs()
    local list = {}
    for data, uuid in pairs(npcCandidates) do
      if data.m_IsInit and data.m_UUID == uuid then
        list[#list + 1] = data
      end
    end
    for _, data in ipairs(list) do
      if data.m_IsInit and XHSceneNpcManager.GetNpcDataByUUID(data.m_UUID) == data then
        local ok, err = pcall(data.UpdateFovBySceneDetailQuality, data)
        if not ok then
          BRTNW.Log("TWEAKS npc refresh failed " .. tostring(err))
        end
      end
    end
  end

  local function refreshAll()
    reapplyModels()
    F:Try("refresh outfit effects", refreshOutfitEffects)
    refreshNpcs()
  end

  local function refreshRelation(obj)
    if obj.m_ObjectType == ObjectTypeEnum.Pet then
      if FRIENDLY == mode("pets") then
        reapplyList({obj})
      end
      return
    end
    if obj.m_ObjectType ~= ObjectTypeEnum.Player then
      return
    end
    if obj:IsHero() then
      refreshAll()
      return
    end
    local list = {}
    if FRIENDLY == mode("players") then
      list[1] = obj
    end
    if FRIENDLY == mode("pets") then
      local playerObjectId = obj:GetObjectID()
      for _, pet in pairs(ObjectManager.GetObjectMap() or {}) do
        if pet.m_ObjectType == ObjectTypeEnum.Pet and playerObjectId == XHObjectManager.GetMasterObjectExtra(pet, true) then
          list[#list + 1] = pet
        end
      end
    end
    reapplyList(list)
    if FRIENDLY == mode("effects") and nil ~= Effects then
      refreshOwnerEffects(obj)
    end
  end

  local function onRelationChange(obj)
    if F.enabled and nil ~= obj and friendlyRowOn() and sceneActive() then
      F:Try("relation refresh", refreshRelation, obj)
    end
  end

  local function onCreateHero()
    if F.enabled and friendlyRowOn() then
      F:Try("hero refresh", refreshAll)
    end
  end

  local listenedDic = nil
  local function listen()
    local dic = Dispatcher.m_EventDic
    if nil == dic or listenedDic == dic then
      return
    end
    listenedDic = dic
    local function onSceneState()
      if F.enabled and anyRowOn() then
        F:Try("scene refresh", refreshAll)
      end
    end
    local function onParty()
      if F.enabled and (NON_PARTY == mode("players") or NON_PARTY == mode("effects") or friendlyRowOn()) then
        F:Try("party refresh", refreshAll)
      end
    end
    Dispatcher.AddEventListener(EventDefine.k_SceneChange, onSceneState)
    Dispatcher.AddEventListener(EventDefine.k_EnterDungeon, onSceneState)
    Dispatcher.AddEventListener(EventDefine.k_TeamMemberGroupChanged, onParty)
    Dispatcher.AddEventListener(EventDefine.k_TroopMemberGroupChanged, onParty)
  end

  F:OnModule("Engine/Systems/ObjectSystem/SGObject", function(SGObjectClass)
    local render = XHRenderTargetType or require("MainGame/BattleLibs/AOI/XHRenderTargetType")
    F:After(SGObjectClass, "GetBudgetRenderCeiling", function(results, self)
      if hidesPlayer(self) then
        results[1] = render.k_EmptyModel
      end
    end)
    F:After(SGObjectClass, "ResolveDesiredRenderState", function(results, self)
      if results[1] == render.k_RealModel and (hidesPet(self) or hidesStall(self)) then
        results[1] = render.k_EmptyModel
      end
    end)
  end)

  F:OnModule("Engine/UI/Event/Dispatcher", function(DispatcherModule)
    F:After(DispatcherModule, "Init", function()
      listen()
    end, {always = true})
  end)

  F:OnModule("Engine/Systems/ObjectSystem/SGPlayer", function(SGPlayerClass)
    F:After(SGPlayerClass, "IsExceedsMaxNum", function(results, self)
      if not stallBypass and true ~= results[1] and hidesPlayer(self) then
        results[1] = true
      end
    end)
  end)

  F:OnModule("Engine/Systems/ObjectSystem/SGPet", function(SGPetClass)
    F:After(SGPetClass, "IsLogicEmptyModel", function(results, self)
      if true ~= results[1] and hidesPet(self) then
        results[1] = true
      end
    end)
  end)

  F:OnModule("Engine/Systems/ObjectSystem/Components/ComponentBase", function(Component)
    F:After(Component, "IsOwnerExceedsMaxNum", function(results, self)
      local owner = self.m_Owner
      if true ~= results[1] and nil ~= owner and owner.m_AvatarComponent == self and hidesStall(owner) then
        results[1] = true
      end
    end)
  end)

  F:OnModule("MainGame/BattleLibs/ObjectModelQuality/XHModelQualityManager", function(Manager)
    F:Wrap(Manager, "GetStallRuntimeMaxLimit", function(original)
      return function(...)
        stallBypass = true
        local results = table.pack(pcall(original, ...))
        stallBypass = false
        if not results[1] then
          error(results[2], 0)
        end
        return table.unpack(results, 2, results.n)
      end
    end)
  end)

  F:OnModule("MainGame/BattleLibs/Bridge/XHSGObjectBridge", function(bridge)
    F:Wrap(bridge, "CreateClientObject", function(original)
      return function(objType, modelId, x, y, z, angle, scale, loaded, before, after, data, visibility, loadType)
        if objType == ObjectTypeEnum.Stall and type(data) == "table" and data.role_id then
          local own = RoleInfoModel and RoleInfoModel.playerData
          local stalls = StallObjController and StallObjController.stallDataDict
          if own and own.playerId and own.playerId ~= 0 and data.role_id ~= own.playerId and
              stalls and stalls[data.role_id] == data then
            local nativeAfter = after
            local role = data.role_id
            after = function(stallData, objectId)
              local obj = ObjectManager.GetObject(objectId)
              if obj then
                stallObjects[obj] = {id = objectId, role = role}
              end
              if nativeAfter then
                nativeAfter(stallData, objectId)
              end
            end
          end
        end
        return original(objType, modelId, x, y, z, angle, scale, loaded, before, after, data, visibility, loadType)
      end
    end)
  end)

  F:OnModule("MainGame/BattleLibs/Effects/XHEffectManager", function(EffectManager)
    Effects = EffectManager
    F:Expect(EffectManager.TryEnqueueOtherPlayerFashionRestore, "TryEnqueueOtherPlayerFashionRestore")
    F:Before(EffectManager, "ShouldCreateFashionEffect", function(owner)
      if skipsOutfitEffects(owner) then
        return BRTNW.SKIP, false
      end
    end)
    F:After(EffectManager, "Start", function()
      XHBattleMain:RegisterGlobalEvent(XHEventType.k_CreateHero, onCreateHero)
      XHBattleMain:RegisterGlobalEvent(XHEventType.k_CampChange, onRelationChange)
      XHBattleMain:RegisterGlobalEvent(XHEventType.k_FriendEnemyRelationChange, onRelationChange)
      XHBattleMain:RegisterGlobalEvent(XHEventType.k_IsCanPkChange, onRelationChange)
    end, {always = true})
    F:After(EffectManager, "End", function()
      XHBattleMain:UnregisterGlobalEvent(XHEventType.k_CreateHero, onCreateHero)
      XHBattleMain:UnregisterGlobalEvent(XHEventType.k_CampChange, onRelationChange)
      XHBattleMain:UnregisterGlobalEvent(XHEventType.k_FriendEnemyRelationChange, onRelationChange)
      XHBattleMain:UnregisterGlobalEvent(XHEventType.k_IsCanPkChange, onRelationChange)
    end, {always = true})
  end)

  F:OnModule("MainGame/BattleLibs/SceneNpc/Data/XHNpcDataBase", function(NpcData)
    F:After(NpcData, "Init", function(results, self)
      npcCandidates[self] = results[1] and isDecorative(self) and self.m_UUID or nil
    end, {always = true})
    F:Wrap(NpcData, "UpdateFovBySceneDetailQuality", function(original)
      return function(self, quality)
        if DECORATIVE == mode("npcs") and isDecorative(self) and sceneActive() then
          local current = quality or XHBattleGlobal.SceneDetailQuality()
          if type(current) == "number" and current > self.m_VisibleLevel and MapModel and
              nil == MapModel:GetNpcTaskCurIcon(self.m_NpcConfigID) then
            return original(self, self.m_VisibleLevel)
          end
        end
        return original(self, quality)
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/Troop/Model/TroopMainData", function(TroopMainData)
    F:Expect(TroopMainData.GetTroopTeamDataByPlayerId, "GetTroopTeamDataByPlayerId")
    F:After(TroopMainData, "ConvertPbTeamFullDataList", function(results, self)
      if NON_PARTY == mode("players") or NON_PARTY == mode("effects") then
        refreshAll()
      end
    end)
  end)

  local function clickMuted()
    return 1 == readPref("muteClick", 0, 0, 1)
  end

  local function announcementMask()
    if nil == values.announcementTypes then
      local prefs = UnityEngine.PlayerPrefs
      local wasOff = prefs.HasKey(OLD_ANNOUNCEMENT_SWITCH) and 0 == prefs.GetInt(OLD_ANNOUNCEMENT_SWITCH)
      return readPref("announcementTypes", wasOff and 0 or ANNOUNCE_ALL, 0, ANNOUNCEMENT_MASK)
    end
    return values.announcementTypes
  end

  local function announcementGroup(code)
    local conf = MessageCodesConfig[code]
    local show = conf and conf.Type and MessageCodeShowConfig[conf.Type]
    local kind = show and show.ShowTpye
    if kind == MarqueeType.Top then
      return announcementBits.TOP, false
    end
    if kind == MarqueeType.Horizontal or kind == MarqueeType.Vertical then
      return announcementCodes[code] or announcementBits[ANNOUNCEMENT_TYPES[conf.Type]] or 0, true
    end
    return nil
  end

  local function toChatOnly(model, msg)
    local mask = announcementMask()
    if 0 == mask then
      return false
    end
    local code = msg.default_msg.cfg_id
    local group, sliding = announcementGroup(code)
    if nil == group or 0 == mask & (ANNOUNCE_ALL | group) then
      return false
    end
    local content = model:SendToChatChannel(msg)
    if sliding then
      if nil == MarqueeViewClass then
        require("MainGame/UI/Module/Marquee/View/MarqueeView")
      end
      MarqueeViewClass.SetEndTime(nil, MessageCodesConfig[code].CodeId, content)
    end
    return true
  end

  local function dropQueuedAnnouncements()
    for _, list in ipairs({MarqueeModel.rollNotifyList, MarqueeModel.topNotifyList}) do
      local index = 1
      while index <= #list do
        local msg = list[index]
        table.remove(list, index)
        if not toChatOnly(MarqueeModel, msg) then
          table.insert(list, index, msg)
          index = index + 1
        end
      end
    end
  end

  local function isMobile()
    return true == UnityEngine.Application.isMobilePlatform
  end

  local function backgroundMode()
    return readPref("backgroundSound", BACKGROUND_OFF, BACKGROUND_OFF, BACKGROUND_ALL)
  end

  local function setFocusSuspend(value)
    require("tolua.reflection")
    local settingsType = System.Type.GetType("AkWwiseInitializationSettings, AK.Wwise.Unity.API")
    if nil == settingsType then
      error("Wwise settings type not found")
    end
    local settings = tolua.getproperty(settingsType, "Instance"):Get(nil, nil)
    local advanced = settings and tolua.getfield(settings:GetType(), "AdvancedSettings"):Get(settings)
    if nil == advanced then
      error("Wwise settings not found")
    end
    local field = tolua.getfield(advanced:GetType(), "m_SuspendAudioDuringFocusLoss")
    local before = field:Get(advanced)
    if "boolean" ~= type(before) then
      error("focus setting reads as " .. type(before))
    end
    if nil == nativeSuspend then
      nativeSuspend = before
    end
    if nil == value then
      value = nativeSuspend
    end
    field:Set(advanced, value)
    if field:Get(advanced) ~= value then
      error("focus setting did not change")
    end
  end

  local function applyBackgroundSound()
    local keep = F.enabled and BACKGROUND_OFF ~= backgroundMode()
    if isMobile() or not keep and nil == nativeSuspend then
      return true
    end
    local value = nil
    if keep then
      value = false
    end
    local ok, err = pcall(setFocusSuspend, value)
    if not ok then
      BRTNW.Log("TWEAKS background sound failed " .. tostring(err))
    end
    return ok
  end

  local function muteAllButMaster(value)
    if backgroundMuted == value then
      return
    end
    backgroundMuted = value
    for _, soundType in ipairs({SoundType.Music, SoundType.UI, SoundType.Voice}) do
      AudioManager.RefreshVolumeByType(soundType)
    end
  end

  local function onFocus(_, focused)
    F:Guard("focus change", function()
      muteAllButMaster(false == focused and F.enabled and BACKGROUND_ALERTS == backgroundMode())
    end)
  end

  F:OnModule("Engine/Audio/AudioManager", function(Manager)
    F:Before(Manager, "PlayUISound", function(soundName)
      if soundName == AudioConst.k_UISoundTypeMap.CommonClick and clickMuted() then
        return BRTNW.SKIP, 0
      end
    end)
    F:After(Manager, "OnInitComplete", function()
      applyBackgroundSound()
    end, {always = true})
    F:Wrap(Manager, "SetSoundVolume", function(original)
      return function(soundType, volume)
        if backgroundMuted and soundType ~= SoundType.Total then
          volume = 0
        end
        return original(soundType, volume)
      end
    end)
  end)

  F:OnModule("Engine/Game/Managers/CoreCallbackManager", function(Manager)
    F:After(Manager, "Init", function()
      if not focusListener and not isMobile() then
        focusListener = true
        XHBattleMain:RegisterGlobalEventById(XHEventType.k_ApplicationFocus, onFocus)
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/Marquee/View/MarqueeView", function(View)
    F:Expect(View.SetEndTime, "SetEndTime")
    MarqueeViewClass = View
  end)

  F:OnModule("MainGame/UI/Module/Marquee/Model/MarqueeModel", function(Model)
    F:Before(Model, "AddMsgRoll", function(self, msg)
      if not MassChampPkModel:IsInGamePlay() and toChatOnly(self, msg) then
        return BRTNW.SKIP
      end
    end)
  end)

  F:OnToggle(function(enabled)
    refreshAll()
    applyBackgroundSound()
    if enabled then
      F:Try("announcement queue", dropQueuedAnnouncements)
    end
  end)

  local Row = nil
  local Title = nil
  local Switch = nil

  local function rowClass()
    if nil == Row then
      Row = class("BRTNWTweaksRow", BaseUI)
    end
    return Row
  end

  local function titleClass()
    if nil == Title then
      Title = class("BRTNWTweaksTitle", BaseUI)
    end
    return Title
  end

  local function switchClass()
    if nil == Switch then
      Switch = class("BRTNWTweaksSwitch", BaseUI)
      function Switch:OnInit()
        self:AddButtonListener(self.btn, function()
          self.onToggle()
        end)
        self:AddButtonListener(self.tipsBtn, function()
          CommonTipController:ShowCommonTips(self.tip)
        end)
      end
    end
    return Switch
  end

  local function buildTab(host)
    local rectType = typeof(UnityEngine.RectTransform)
    local rowHeight = 104
    local titleHeight = 58
    local buttonX = 350
    local buttonTextWidth = 232
    local rows = {}
    local titles = {}
    local switches = {}
    local y = -8

    local function addTitle(text, tip)
      local title = host.view:CreateUI("SettingFuncTitleItem", host.object, nil, titleClass())
      if nil == title then
        error("SettingFuncTitleItem prefab is not available")
      end
      local titleRect = title.m_GameObject:GetComponent(rectType)
      titleRect.anchorMin = Vector2.New(0.5, 1)
      titleRect.anchorMax = Vector2.New(0.5, 1)
      titleRect.pivot = Vector2.New(0.5, 1)
      titleRect.anchoredPosition = Vector2.New(0, y)
      title.txtTitleName.text = text
      title.tip = tip
      titles[#titles + 1] = title
      y = y - titleHeight
    end

    local function settingChanged()
      if F.enabled then
        refreshAll()
      end
    end

    local function positionOf(options, value)
      for i, optionValue in ipairs(options or {}) do
        if optionValue == value then
          return i
        end
      end
      return value
    end

    local function markSingle(row)
      local value = positionOf(row.values, row.read(row.key))
      for _, button in ipairs(row.buttons) do
        button:SetSelect(button.index == value)
        button:RefreshLineActive(value)
      end
    end

    local function markScenes(row)
      local mask = sceneMask()
      for i, button in ipairs(row.buttons) do
        button:SetSelect(0 ~= mask & SCENES[i].bit)
      end
      for i, button in ipairs(row.buttons) do
        local nextButton = row.buttons[i + 1]
        button.line:SetActive(not button.isEnd and not button.isSelect and not (nextButton and nextButton.isSelect))
      end
    end

    local function addRow(label)
      local row = host.view:CreateUI("SettingSelectItem", host.object, nil, rowClass())
      if nil == row then
        error("SettingSelectItem prefab is not available")
      end
      local rect = row.m_GameObject:GetComponent(rectType)
      rect.anchorMin = Vector2.New(0.5, 1)
      rect.anchorMax = Vector2.New(0.5, 1)
      rect.pivot = Vector2.New(0.5, 1)
      rect.anchoredPosition = Vector2.New(0, y)
      y = y - rowHeight
      row.text.text = label
      row.defaultIconObj:SetActive(false)
      row.tipsBtnObj:SetActive(false)
      local list = row.btnList
      list.anchorMin = Vector2.New(0, 0.5)
      list.anchorMax = Vector2.New(0, 0.5)
      list.pivot = Vector2.New(0, 0.5)
      list.anchoredPosition = Vector2.New(buttonX, 0)
      row.buttons = {}
      rows[#rows + 1] = row
      return row
    end

    local function addButton(row, i, label, isEnd, selected, callback)
      local button = row:CreateUI("SettingSelectBtn", row.btnList)
      if nil == button then
        error("SettingSelectBtn prefab is not available")
      end
      button:SetItemData(i, {OptionName = label, Option = {i}}, isEnd, selected, callback)
      local labelRect = button.selectTextObj:GetComponent(rectType)
      labelRect.sizeDelta = Vector2.New(buttonTextWidth, labelRect.sizeDelta.y)
      button:SetActive(true)
      row.buttons[i] = button
    end

    local function addSingleRows(list, read, changed)
      for _, info in ipairs(list) do
        local row = addRow(info.label)
        row.key = info.key
        row.values = info.values
        row.read = read
        row.mark = markSingle
        local current = positionOf(info.values, read(info.key))
        for i, label in ipairs(info.options) do
          addButton(row, i, label, i == #info.options, current, function(value)
            writePref(row.key, info.values and info.values[value] or value)
            markSingle(row)
            changed()
          end)
        end
      end
    end

    local function markSwitches()
      for _, switch in ipairs(switches) do
        local on = switch.isOn()
        switch.close:SetActive(not on)
        switch.open:SetActive(on)
      end
    end

    local function addSwitch(slot, label, tip, isOn, toggle)
      local switch = host.view:CreateUI("SettingSwitchItem", host.object, nil, switchClass())
      if nil == switch then
        error("SettingSwitchItem prefab is not available")
      end
      local rect = switch.m_GameObject:GetComponent(rectType)
      rect.anchorMin = Vector2.New(0.5, 1)
      rect.anchorMax = Vector2.New(0.5, 1)
      rect.pivot = Vector2.New(0.5, 1)
      rect.anchoredPosition = Vector2.New(1 == slot % 2 and -397 or 397, y - (slot - 1) // 2 * 96)
      local group = switch.m_GameObject:GetComponent(typeof(UnityEngine.CanvasGroup))
      if nil ~= group then
        group.alpha = 1
      end
      switch.text.text = label
      switch.tip = tip
      switch.isOn = isOn
      switch.defaultIconObj:SetActive(false)
      switch.tipsBtnObj:SetActive(nil ~= tip)
      function switch.onToggle()
        toggle()
        markSwitches()
      end
      switches[#switches + 1] = switch
    end

    addTitle(MODEL_TITLE, MODEL_TIP)
    addSingleRows(ROWS, mode, settingChanged)
    local sceneRow = addRow("Scenes")
    sceneRow.mark = markScenes
    for i, scene in ipairs(SCENES) do
      addButton(sceneRow, i, scene.label, i == #SCENES, 0, function(value)
        local bit = SCENES[value].bit
        local mask = sceneMask()
        if SCENE_ALL == bit then
          mask = (0 ~= mask & SCENE_ALL) and 0 or SCENE_ALL
        else
          mask = (mask & ~SCENE_ALL) ~ bit
        end
        writePref("scenes", mask)
        markScenes(sceneRow)
        settingChanged()
      end)
    end
    markScenes(sceneRow)

    if not isMobile() then
      addTitle("Sound")
      local backgroundRow = addRow("In Background")
      backgroundRow.read = backgroundMode
      backgroundRow.mark = markSingle
      backgroundRow.tipsBtnObj:SetActive(true)
      backgroundRow:AddButtonListener(backgroundRow.tipsBtnObj:GetComponent(typeof(SGEngine.UI.SGButton)), function()
        CommonTipController:ShowCommonTips(BACKGROUND_TIP)
      end)
      for i, label in ipairs(BACKGROUND_OPTIONS) do
        addButton(backgroundRow, i, label, i == #BACKGROUND_OPTIONS, backgroundMode(), function(value)
          writePref("backgroundSound", value)
          if not applyBackgroundSound() then
            writePref("backgroundSound", BACKGROUND_OFF)
          end
          markSingle(backgroundRow)
        end)
      end
    end

    addTitle("Suppress Sounds")
    addSwitch(1, "Button Clicks", nil, clickMuted, function()
      writePref("muteClick", clickMuted() and 0 or 1)
    end)
    y = y - 96

    addTitle("Suppress Announcements")
    for i, info in ipairs(ANNOUNCEMENTS) do
      addSwitch(i, info.label, info.tip, function()
        return 0 ~= announcementMask() & info.bit
      end, function()
        local mask = announcementMask()
        if ANNOUNCE_ALL == info.bit then
          mask = 0 ~= mask & ANNOUNCE_ALL and 0 or ANNOUNCE_ALL
        else
          mask = (mask & ~ANNOUNCE_ALL) ~ info.bit
        end
        writePref("announcementTypes", mask)
        if F.enabled then
          F:Try("announcement queue", dropQueuedAnnouncements)
        end
      end)
    end
    y = y - (#ANNOUNCEMENTS + 1) // 2 * 96
    markSwitches()

    for _, title in ipairs(titles) do
      if nil ~= title.tip then
        local tipObject = UnityEngine.GameObject.Instantiate(rows[1].tipsBtnObj, title.m_GameObject.transform)
        tipObject:SetActive(true)
        local tipRect = tipObject:GetComponent(rectType)
        local titleTextRect = title.txtTitleName.gameObject:GetComponent(rectType)
        local titleTextPos = titleTextRect.anchoredPosition
        tipRect.anchoredPosition = Vector2.New(titleTextPos.x + 20, titleTextPos.y)
        titleTextRect.anchoredPosition = Vector2.New(titleTextPos.x + 47, titleTextPos.y)
        local tip = title.tip
        title:AddButtonListener(tipObject:GetComponent(typeof(SGEngine.UI.SGButton)), function()
          CommonTipController:ShowCommonTips(tip)
        end)
      end
    end

    host.rect.sizeDelta = Vector2.New(0, 8 - y)

    return {Show = function()
      for _, row in ipairs(rows) do
        row.mark(row)
      end
      markSwitches()
    end}
  end

  BRTNW.OptionTabs = BRTNW.OptionTabs or {}
  table.insert(BRTNW.OptionTabs, {feature = "tweaks", label = "Tweaks", build = buildTab})
end)
