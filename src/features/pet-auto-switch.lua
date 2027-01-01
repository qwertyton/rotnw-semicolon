local BRTNW_PetAutoSwitch = {}
BRTNW.PetAutoSwitch = BRTNW_PetAutoSwitch

BRTNW.Define("pet_auto_switch", function(F)
  local M = BRTNW_PetAutoSwitch
  local views = setmetatable({}, {__mode = "k"})
  local kTickInterval = 0.2
  local kRequestTimeout = 4
  local kRetryDelay = 2
  local kLastLeftGrace = 2
  local kMinHoldSeconds = 5
  local kPrefPrefix = "BRTNW_PetAutoSwitch_"
  local kLogPrefix = "PET_AUTO_SWITCH "
  local kPositions = {1, 2, 3, 4}

  local timerId = nil
  local timerOwner = {}
  local pending = nil
  local retryNotBefore = -1
  local lastLeft = nil
  local observedCurrent = nil
  local observedAt = nil
  local cachedKey = nil
  local cachedAuto = false
  local lastTickError = nil
  local colors = nil
  local refreshAllViews

  local function log(text)
    BRTNW.Log(kLogPrefix .. text)
  end

  local function aliveObject(obj)
    if obj == nil then
      return false
    end
    local ok, value = pcall(function()
      return is_nil(obj)
    end)
    if ok then
      return not value
    end
    return true
  end

  local function aliveView(view)
    if view == nil then
      return false
    end
    local ok, go = pcall(function()
      return view.m_GameObject
    end)
    if ok and go ~= nil then
      return aliveObject(go)
    end
    return true
  end

  local function currentPlayerId()
    local ok, id = pcall(function()
      local model = rawget(_G, "RoleInfoModel")
      local data = model and model.playerData
      local value = data and data.playerId
      if value ~= nil and value ~= 0 then
        return value
      end
      return 0
    end)
    if ok then
      return id
    end
    return 0
  end

  local function prefsKey()
    return kPrefPrefix .. tostring(currentPlayerId())
  end

  local function isAutoOn()
    local key = prefsKey()
    if key ~= cachedKey then
      cachedKey = key
      cachedAuto = false
      pending = nil
      retryNotBefore = -1
      lastLeft = nil
      observedCurrent = nil
      observedAt = nil
      local ok, value = pcall(function()
        return UnityEngine.PlayerPrefs.GetInt(key, 0)
      end)
      if ok and tonumber(value) == 1 then
        cachedAuto = true
      end
    end
    return cachedAuto
  end

  local function writeAuto(on)
    local key = prefsKey()
    cachedKey = key
    cachedAuto = on and true or false
    pending = nil
    retryNotBefore = -1
    lastLeft = nil
    observedCurrent = nil
    observedAt = nil
    local ok, err = pcall(function()
      local prefs = UnityEngine.PlayerPrefs
      prefs.SetInt(key, cachedAuto and 1 or 0)
      if prefs.Save ~= nil then
        prefs.Save()
      end
    end)
    if not ok then
      log("save failed " .. tostring(err))
    end
    log("toggle player=" .. tostring(currentPlayerId()) .. " on=" .. tostring(cachedAuto))
    if refreshAllViews ~= nil then
      refreshAllViews()
    end
  end

  local function palette()
    if colors == nil then
      colors = {
        on = Color.New(0.36, 0.55, 0.95, 1),
        off = Color.New(0.63, 0.66, 0.73, 1),
        white = Color.New(1, 1, 1, 1),
      }
    end
    return colors
  end

  local function nowSeconds()
    local ok, value = pcall(function()
      return DateTimeManager.GetServerTimestamp()
    end)
    if ok and tonumber(value) ~= nil then
      return tonumber(value)
    end
    return os.time()
  end

  local function switchCooldownSeconds()
    local ok, value = pcall(function()
      local setting = PetGameSettingConfig and PetGameSettingConfig.PetSwitchTime
      if type(setting) == "table" then
        return tonumber(setting.Value)
      end
      return tonumber(setting)
    end)
    if ok and value ~= nil then
      return value / 1000
    end
    return 0
  end

  local function canOperate()
    if not F.enabled or not isAutoOn() then
      return false
    end
    local hero = nil
    pcall(function()
      if XHObjectManager ~= nil and XHObjectManager.GetHero ~= nil then
        hero = XHObjectManager.GetHero()
      end
      if hero == nil and ObjectManager ~= nil then
        if ObjectManager.m_Hero ~= nil then
          hero = ObjectManager.m_Hero
        elseif ObjectManager.GetHero ~= nil then
          hero = ObjectManager.GetHero()
        end
      end
    end)
    if hero == nil then
      return false
    end
    local fighting = false
    local okFight = pcall(function()
      if XHFightStateManager ~= nil and XHFightStateManager.IsFighting ~= nil then
        fighting = true == XHFightStateManager.IsFighting(hero)
      end
    end)
    if not okFight or not fighting then
      return false
    end
    local watching = false
    pcall(function()
      if WatchBattleModel ~= nil and WatchBattleModel.GetIsInWatchBattle ~= nil then
        watching = true == WatchBattleModel:GetIsInWatchBattle()
      end
    end)
    if watching then
      return false
    end
    if XHSGObjectBridge ~= nil then
      local heroId = nil
      if XHSGObjectBridge.GetHeroObjectId ~= nil then
        local ok, value = pcall(XHSGObjectBridge.GetHeroObjectId)
        if ok then
          heroId = value
        end
      end
      if heroId ~= nil then
        if heroId == 0 then
          return false
        end
        if XHSGObjectBridge.IsCanSummon ~= nil then
          local ok, value = pcall(XHSGObjectBridge.IsCanSummon, heroId)
          if ok and value == false then
            return false
          end
        end
        if XHSGObjectBridge.IsClimbing ~= nil then
          local ok, value = pcall(XHSGObjectBridge.IsClimbing, heroId)
          if ok and value == true then
            return false
          end
        end
        if XHSGObjectBridge.GetCurrentRideModelType ~= nil and XHRideModelType ~= nil
            and XHRideModelType.k_FlyRide ~= nil then
          local ok, value = pcall(XHSGObjectBridge.GetCurrentRideModelType, heroId)
          if ok and value == XHRideModelType.k_FlyRide then
            return false
          end
        end
      end
    end
    local dungeonBlocked = false
    pcall(function()
      if DungeonModel ~= nil and DungeonModel.isInDungeon and DungeonController ~= nil
          and ConstDefine ~= nil and ConstDefine.DungeonUIControl ~= nil
          and ConstDefine.DungeonUIControl.PetList ~= nil then
        if not DungeonController:CheckDungeonUIControl(ConstDefine.DungeonUIControl.PetList) then
          dungeonBlocked = true
        end
      end
    end)
    if dungeonBlocked then
      return false
    end
    return true
  end

  local function getSlots()
    local slots = {}
    if PetMainModel == nil or PetMainModel.GetPetInBattlePosByPosId == nil then
      return slots
    end
    for _, pos in ipairs(kPositions) do
      local ok, data = pcall(PetMainModel.GetPetInBattlePosByPosId, PetMainModel, pos)
      if ok and data ~= nil then
        local id = tonumber(data.id)
        if id ~= nil and id > 0 then
          slots[#slots + 1] = {
            pos = pos,
            id = id,
            deadTime = tonumber(data.dead_time) or 0,
          }
        end
      end
    end
    return slots
  end

  local function offData(petId)
    if PetMainModel == nil or PetMainModel.GetBattleSummonOffPetData == nil then
      return nil
    end
    local ok, data = pcall(PetMainModel.GetBattleSummonOffPetData, PetMainModel, petId)
    if ok then
      return data
    end
    return nil
  end

  local function sendSummon(petId)
    if PetMainController == nil or type(PetMainController.RpcC2BSummonPet) ~= "function" then
      return false, "RpcC2BSummonPet unavailable"
    end
    local ok, err = pcall(PetMainController.RpcC2BSummonPet, PetMainController, petId)
    if not ok then
      return false, err
    end
    return true
  end

  local function tick()
    if not F.enabled or not isAutoOn() then
      pending = nil
      observedCurrent = nil
      observedAt = nil
      return
    end
    if not canOperate() then
      pending = nil
      observedCurrent = nil
      observedAt = nil
      return
    end
    local now = nowSeconds()
    local currentId = 0
    local okCurrent, value = pcall(function()
      if PetMainModel ~= nil and PetMainModel.GetBattleSummonPet ~= nil then
        return PetMainModel:GetBattleSummonPet()
      end
      return 0
    end)
    if okCurrent then
      currentId = tonumber(value) or 0
    end
    if currentId ~= observedCurrent then
      observedCurrent = currentId
      observedAt = now
    elseif observedAt == nil then
      observedAt = now
    end

    if pending ~= nil then
      if currentId == pending.petId then
        log("confirmed pet=" .. tostring(pending.petId))
        if pending.baseCurrent ~= 0 and pending.baseCurrent ~= pending.petId then
          lastLeft = {petId = pending.baseCurrent, at = now}
        end
        pending = nil
        return
      elseif currentId ~= pending.baseCurrent then
        log("resync current=" .. tostring(currentId) .. " pending=" .. tostring(pending.petId))
        pending = nil
        return
      elseif now - pending.since >= kRequestTimeout then
        log("timeout pet=" .. tostring(pending.petId))
        pending = nil
        retryNotBefore = now + kRetryDelay
        return
      else
        return
      end
    end
    if now < retryNotBefore then
      return
    end

    local slots = getSlots()
    if #slots == 0 then
      return
    end
    local curIndex = 0
    local currentDead = false
    for index, slot in ipairs(slots) do
      if slot.id == currentId then
        curIndex = index
        currentDead = slot.deadTime > now
        break
      end
    end
    if currentId ~= 0 and not currentDead and observedAt ~= nil
        and now - observedAt < kMinHoldSeconds then
      return
    end
    local cooldown = switchCooldownSeconds()
    local candidate = nil
    for step = 1, #slots do
      local index = ((curIndex + step - 1) % #slots) + 1
      local slot = slots[index]
      if slot.id ~= currentId then
        local dead = slot.deadTime > now
        if not dead then
          local off = offData(slot.id)
          local readyAt = 0
          if off ~= nil then
            readyAt = (tonumber(off.time) or 0) + cooldown
          end
          if readyAt <= now then
            if lastLeft ~= nil and lastLeft.petId == slot.id and off == nil
                and now - lastLeft.at < kLastLeftGrace then
              return
            end
            candidate = slot
            break
          end
        end
      end
    end
    if candidate == nil then
      return
    end

    pending = {petId = candidate.id, since = now, baseCurrent = currentId}
    log("request pet=" .. tostring(candidate.id) .. " pos=" .. tostring(candidate.pos)
      .. " current=" .. tostring(currentId))
    local sent, err = sendSummon(candidate.id)
    if not sent then
      pending = nil
      retryNotBefore = now + kRetryDelay
      log("send failed " .. tostring(err))
    end
  end

  local function safeTick()
    local ok, err = pcall(tick)
    if not ok then
      local text = tostring(err)
      if lastTickError ~= text then
        lastTickError = text
        log("tick error " .. text)
      end
    end
  end

  local function ensureTimer()
    if timerId ~= nil then
      return
    end
    if TimerManager == nil or type(TimerManager.AddTimer) ~= "function" then
      return
    end
    local ok, id = pcall(TimerManager.AddTimer, timerOwner, safeTick, kTickInterval, 0)
    if ok and id ~= nil then
      timerId = id
    end
  end

  local function stopTimer()
    if timerId ~= nil and TimerManager ~= nil and TimerManager.RemoveTimer ~= nil then
      pcall(TimerManager.RemoveTimer, timerId)
    end
    timerId = nil
  end

  local function sourceGameObject(source)
    if source == nil then
      return nil
    end
    local ok, go = pcall(function()
      return source.gameObject
    end)
    if ok and aliveObject(go) then
      return go
    end
    if aliveObject(source) then
      return source
    end
    return nil
  end

  local function updateView(view)
    if not aliveView(view) then
      return
    end
    local root = rawget(view, "m_BRTNWPetAutoButton")
    if root == nil or not aliveObject(root) then
      return
    end
    local show = F.enabled
    if show then
      local pageOk, cur = pcall(function()
        return view.m_curPageType
      end)
      if pageOk and cur ~= nil and PetInBattlePageType ~= nil
          and PetInBattlePageType.PetInBattle ~= nil then
        show = cur == PetInBattlePageType.PetInBattle
      end
    end
    root:SetActive(show)
    if not show then
      return
    end
    local C = palette()
    local on = isAutoOn()
    local bg = rawget(view, "m_BRTNWPetAutoBg")
    if bg ~= nil and aliveObject(bg) then
      bg.color = on and C.on or C.off
    end
    local knobRect = rawget(view, "m_BRTNWPetAutoKnobRect")
    if knobRect ~= nil and aliveObject(knobRect) then
      local travel = rawget(view, "m_BRTNWPetAutoKnobTravel") or 14
      knobRect.anchoredPosition = Vector2.New(on and travel or -travel, 0)
    end
  end

  refreshAllViews = function()
    for view in pairs(views) do
      if aliveView(view) then
        updateView(view)
      else
        views[view] = nil
      end
    end
  end

  local function attachButton(view)
    local existing = rawget(view, "m_BRTNWPetAutoButton")
    if existing ~= nil and aliveObject(existing) then
      updateView(view)
      return
    end
    local sourceGo = sourceGameObject(view.inBattleTipsBtn)
    if sourceGo == nil then
      error("inBattleTipsBtn not found")
    end
    local rectType = typeof(UnityEngine.RectTransform)
    local shapeType = typeof(SGEngine.UI.SGRoundedRect)
    local buttonType = typeof(SGEngine.UI.SGButton)
    local Core = SGEngine.Core.ForLuaUtility
    local sourceRect = sourceGo:GetComponent(rectType)
    if sourceRect == nil then
      error("inBattleTipsBtn has no RectTransform")
    end
    local parent = sourceGo.transform.parent
    if parent == nil then
      error("inBattleTipsBtn has no parent")
    end
    local parentLayer = nil
    pcall(function()
      parentLayer = parent.gameObject.layer
    end)

    local sourceWidth = sourceRect.sizeDelta and sourceRect.sizeDelta.x or 0
    local sourceHeight = sourceRect.sizeDelta and sourceRect.sizeDelta.y or 0
    if sourceWidth < 8 then
      sourceWidth = 48
    end
    if sourceHeight < 8 then
      sourceHeight = 48
    end
    local trackWidth = math.max(50, math.min(66, math.floor(sourceWidth * 0.72)))
    local trackHeight = math.max(26, math.min(34, math.floor(sourceHeight * 0.38)))
    if trackHeight > trackWidth then
      trackHeight = trackWidth
    end
    local knobSize = math.max(18, trackHeight - 6)
    local pad = math.max(2, math.floor((trackHeight - knobSize) / 2))
    local travel = math.max(0, math.floor((trackWidth - knobSize) / 2) - pad)

    local root = UnityEngine.GameObject.New("BRTNW_PetAutoSwitchButton")
    if parentLayer ~= nil then
      root.layer = parentLayer
    end
    local rect = Core.GetOrAddComponent(root, rectType)
    CommonUtil.ResetTransform(root.transform, parent)
    local sourcePivotX = sourceRect.pivot and sourceRect.pivot.x or 0.5
    local sourcePivotY = sourceRect.pivot and sourceRect.pivot.y or 0.5
    local rootPivotX = sourcePivotX
    local rootPivotY = sourcePivotY
    local sourceRight = sourceRect.anchoredPosition.x + (1 - sourcePivotX) * sourceWidth
    local sourceCenterY = sourceRect.anchoredPosition.y + (0.5 - sourcePivotY) * sourceHeight
    local gap = math.max(4, math.floor(trackHeight * 0.15))
    rect.anchorMin = sourceRect.anchorMin
    rect.anchorMax = sourceRect.anchorMax
    rect.pivot = sourceRect.pivot
    rect.sizeDelta = Vector2.New(trackWidth, trackHeight)
    rect.anchoredPosition = Vector2.New(
      sourceRight + gap + rootPivotX * trackWidth,
      sourceCenterY - (0.5 - rootPivotY) * trackHeight)

    local trackGo = UnityEngine.GameObject.New("Track")
    if parentLayer ~= nil then
      trackGo.layer = parentLayer
    end
    local trackRect = Core.GetOrAddComponent(trackGo, rectType)
    CommonUtil.ResetTransform(trackGo.transform, root.transform)
    trackRect.anchorMin = Vector2.New(0, 0)
    trackRect.anchorMax = Vector2.New(1, 1)
    trackRect.offsetMin = Vector2.New(0, 0)
    trackRect.offsetMax = Vector2.New(0, 0)
    local bg = Core.GetOrAddComponent(trackGo, shapeType)
    bg.raycastTarget = true
    local button = Core.GetOrAddComponent(trackGo, buttonType)

    local knobGo = UnityEngine.GameObject.New("Knob")
    if parentLayer ~= nil then
      knobGo.layer = parentLayer
    end
    local knobRect = Core.GetOrAddComponent(knobGo, rectType)
    CommonUtil.ResetTransform(knobGo.transform, trackGo.transform)
    knobRect.anchorMin = Vector2.New(0.5, 0.5)
    knobRect.anchorMax = Vector2.New(0.5, 0.5)
    knobRect.pivot = Vector2.New(0.5, 0.5)
    knobRect.sizeDelta = Vector2.New(knobSize, knobSize)
    knobRect.anchoredPosition = Vector2.New(-travel, 0)
    local knob = Core.GetOrAddComponent(knobGo, shapeType)
    knob.raycastTarget = false
    knob.color = Color.New(1, 1, 1, 1)

    rawset(view, "m_BRTNWPetAutoButton", root)
    rawset(view, "m_BRTNWPetAutoBg", bg)
    rawset(view, "m_BRTNWPetAutoKnob", knob)
    rawset(view, "m_BRTNWPetAutoKnobRect", knobRect)
    rawset(view, "m_BRTNWPetAutoKnobTravel", travel)

    view:AddButtonListener(button, function()
      if not F.enabled then
        return
      end
      writeAuto(not isAutoOn())
    end)
    updateView(view)
  end

  function M.Tick()
    safeTick()
  end

  function M.Refresh()
    refreshAllViews()
  end

  function M.IsOn()
    return isAutoOn()
  end

  function M.SetOn(on)
    writeAuto(on and true or false)
  end

  F:OnModule("MainGame/UI/Module/PetMain/Controller/PetMainController", function(PetMainController)
    F:After(PetMainController, "OnRegister", function(results, self)
      if F.enabled then
        ensureTimer()
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/PetMain/View/PetBattleInfoView", function(PetBattleInfoView)
    F:After(PetBattleInfoView, "OnInit", function(results, self)
      if F.enabled then
        ensureTimer()
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/PetMain/View/PetInBattleView", function(PetInBattleView)
    F:After(PetInBattleView, "OnInit", function(results, self)
      if F.enabled then
        ensureTimer()
      end
      views[self] = true
      local ok, err = pcall(attachButton, self)
      if not ok then
        log("attach failed " .. tostring(err))
      end
      updateView(self)
    end, {always = true})

    F:After(PetInBattleView, "ShowPageInfo", function(results, self)
      if F.enabled then
        ensureTimer()
      end
      updateView(self)
    end, {always = true})

    F:After(PetInBattleView, "OnDestroy", function(results, self)
      local root = rawget(self, "m_BRTNWPetAutoButton")
      if root ~= nil then
        pcall(function()
          if aliveObject(root) then
            UnityEngine.GameObject.Destroy(root)
          end
        end)
        rawset(self, "m_BRTNWPetAutoButton", nil)
        rawset(self, "m_BRTNWPetAutoBg", nil)
        rawset(self, "m_BRTNWPetAutoKnob", nil)
        rawset(self, "m_BRTNWPetAutoKnobRect", nil)
        rawset(self, "m_BRTNWPetAutoKnobTravel", nil)
      end
      views[self] = nil
    end, {always = true})
  end)

  F:OnToggle(function(enabled)
    pending = nil
    retryNotBefore = -1
    if enabled then
      ensureTimer()
    else
      stopTimer()
    end
    refreshAllViews()
  end)

  if F.enabled then
    ensureTimer()
  end
end)
