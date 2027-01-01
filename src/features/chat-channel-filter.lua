BRTNW.Define("chat_channel_filter", function(F)
  local CHANNELS = {"Guild", "Team", "Troop", "Private"}
  local PHONE_LABEL_W = 52
  local DM_LABEL = "DM"
  local DM_COLOR = "#FF8AD8"
  local GUILD_COLOR = "#FF9F43"
  local NO_TARGET = "Select"
  local LIST_ROWS = 6
  local GAP = 4
  local DIM = 0.45
  local NO_LOCALIZATION = 2147483646
  local INPUT_LOCK = "BRTNW_ChatInput"
  local LAYOUT_KEY = "BRTNW_ChatHudPC"
  local EXPAND_KEY = "BRTNW_ChatExpanded"
  local PUSHED = {"FriendBtn", "btnVoice", "btnEmoji", "VoiceListView", "ButtonView/ButtonGrid", "RedPacketTip"}
  local LIMITS = {dh = {0, 300}, font = {-4, 12}}
  local FONT_STEP = 2
  local MENTION_PULSE = "BRTNW_ChatMentionPulse"
  local MENTION_HIDE = "BRTNW_ChatHideMentionPopup"
  local MENTION_SOUND = "BRTNW_ChatMentionSound"
  local MENTION_DEFAULTS = {[MENTION_PULSE] = 1, [MENTION_HIDE] = 0, [MENTION_SOUND] = 0}
  local MENTION_SOUND_EVENT = "SFX_poring_countdown_warn"
  local MENTION_SOUND_GAP_MS = 1000
  local PULSE_TICK = 0.2
  local PULSE_FADE = 0.7
  local PULSE_LOW = 0.2
  local FULL_CHAT_TAB = 1
  local EMOTE_SCALE = 1.7
  local STICKER_SCALE = 3.5
  local FONT_W = 24
  local GUTTER = FONT_W + GAP
  local HANDLE_LONG = 40
  local HANDLE_THIN = 5
  local HANDLE_HIT = 14
  local SPECS = {
    phone = {list = "mainMessageList", parent = "bottomCenter", vertical = false, openGuard = true},
    pc = {list = "messageList", vertical = true, openGuard = false}
  }
  local selected = nil
  local target = nil
  local nudge = false
  local whisperOwner = {}
  local views = setmetatable({}, {__mode = "k"})
  local mentionOptions = {}
  local pulses = {}
  local pulseTimer = nil
  local lastMentionSound = 0
  local popupDropped = false
  local K = nil

  local function kit()
    if nil == K then
      K = {
        Core = SGEngine.Core.ForLuaUtility,
        rectType = typeof(UnityEngine.RectTransform),
        textType = typeof(SGEngine.UI.SGText),
        imageType = typeof(SGEngine.UI.SGImage),
        buttonType = typeof(SGEngine.UI.SGButton),
        groupType = typeof(UnityEngine.CanvasGroup),
        shapeType = typeof(SGEngine.UI.SGRoundedRect),
        inputType = typeof(SGEngine.UI.SGInputField),
        listenerType = System.Type.GetType("SGEngine.UI.UIEventTriggerListener"),
        rowLayoutType = typeof(UnityEngine.UI.VerticalLayoutGroup),
        layoutElementType = typeof(UnityEngine.UI.LayoutElement),
        TextAnchor = UnityEngine.TextAnchor
      }
      if nil == K.listenerType then
        error("UIEventTriggerListener type not found")
      end
    end
    return K
  end

  local function hexColor(hex)
    local color = Color.New(1, 1, 1, 1)
    CommonUtil.HexToColorWithColor(hex, color)
    return color
  end

  local function alive(view)
    return nil ~= view and not is_nil(view.m_GameObject)
  end

  local function parentOf(view, spec)
    if nil ~= spec.parent then
      return view[spec.parent]
    end
    return view.m_RectTransform
  end

  local function highlight(view)
    local ui = rawget(view, "m_BRTNWChatFilter")
    if nil == ui then
      return
    end
    for _, chip in ipairs(ui.chips) do
      if nil == pulses[chip.channel] then
        chip.group.alpha = chip.channel == selected and 1 or DIM
      end
    end
  end

  local layout = nil

  local function clamp(value, range)
    return math.max(range[1], math.min(range[2], value))
  end

  local function readLayout()
    if nil == layout then
      layout = {dh = 0, font = 0}
      local text = UnityEngine.PlayerPrefs.GetString(LAYOUT_KEY, "")
      local dh, font = string.match(text, "^(%-?%d+):(%-?%d+)$")
      if nil ~= dh then
        layout.dh = clamp(tonumber(dh), LIMITS.dh)
        layout.font = clamp(tonumber(font), LIMITS.font)
      end
    end
    return layout
  end

  local function saveLayout()
    local l = readLayout()
    local prefs = UnityEngine.PlayerPrefs
    prefs.SetString(LAYOUT_KEY, string.format("%d:%d", l.dh, l.font))
    prefs.Save()
  end

  local function applyBox(view, dh)
    local box = rawget(view, "m_BRTNWChatBox")
    if nil == box then
      return
    end
    local ddh = dh - box.dh
    if 0 == ddh then
      return
    end
    local rect = view.m_RectTransform
    local _, sy = rect:GetLocalScale()
    local size, pos, pivot = rect.sizeDelta, rect.anchoredPosition, rect.pivot
    rect.sizeDelta = Vector2.New(size.x, size.y + ddh)
    rect.anchoredPosition = Vector2.New(pos.x, pos.y + ddh * pivot.y * sy)
    for _, node in ipairs(box.pushed) do
      local p = node.anchoredPosition
      node.anchoredPosition = Vector2.New(p.x, p.y + ddh * sy)
    end
    box.dh = dh
  end

  local function styleRow(item, font, gutter)
    local home = rawget(item, "m_BRTNWRowHome")
    if nil == home then
      local rowLayout = item.m_RectTransform.gameObject:GetComponent(kit().rowLayoutType)
      if nil == rowLayout then
        error("chat row has no layout group")
      end
      home = {cw = item.m_ContentRect.sizeDelta.x, font = item.txtContent.fontSize,
        layout = rowLayout, pad = rowLayout.padding.left, tagW = item.channel.sizeDelta.x}
      item.m_BRTNWRowHome = home
    end
    local scale = (home.font + font) / home.font
    item.channel:SetLocalScale(scale, scale, scale)
    local pad = math.floor(home.pad - home.tagW + home.tagW * scale + 0.5)
    home.layout.padding.left = pad
    local c = item.m_ContentRect.sizeDelta
    item.m_ContentRect.sizeDelta = Vector2.New(home.cw - gutter - (pad - home.pad), c.y)
    item.txtContent.fontSize = home.font + font
  end

  local function restyleRows(view, font, gutter)
    local list = view.m_MessageList
    for _, item in pairs(list.m_CsToLuaItemMap) do
      styleRow(item, font, gutter)
    end
    list:RefreshAllShownItem()
    view.m_BRTNWChatFeed = nil
    view:OnChatUpdate()
  end

  local function applyLayout(view, on)
    if nil == rawget(view, "m_BRTNWChatBox") then
      return
    end
    local l = readLayout()
    if on then
      applyBox(view, l.dh)
      restyleRows(view, l.font, GUTTER)
    else
      applyBox(view, 0)
      restyleRows(view, 0, 0)
    end
  end

  local function pcRow(item)
    for view, spec in pairs(views) do
      if spec == SPECS.pc and alive(view) and item.m_LoopList == rawget(view, "m_MessageList") then
        return true
      end
    end
    return false
  end

  local function isWhisper(recent)
    return recent.m_Type == ChatModelEnum.Private or recent.m_Type == ChatModelEnum.CrossPrivate
  end

  local function lastTime(recent)
    local rows = ChatModel:GetPrivateChatDatas(recent.m_Id)
    local last = rows[#rows]
    return last and last.timeStamp or 0
  end

  local function conversations()
    local list, times = {}, {}
    for _, recent in ipairs(ChatModel:GetRecentDataList()) do
      if isWhisper(recent) then
        list[#list + 1] = recent
        times[recent] = lastTime(recent)
      end
    end
    table.sort(list, function(a, b)
      return times[a] > times[b]
    end)
    return list
  end

  local function targetEntry()
    if nil == target then
      return nil
    end
    for _, recent in ipairs(ChatModel:GetRecentDataList()) do
      if recent.m_Type == target.type and recent.m_Id == target.id then
        return recent
      end
    end
    return nil
  end

  local function partnerName(recent)
    local playerId = ChatModel:GetPrivatePlayerId(recent.m_Id)
    local data = playerId and PlayerModel:GetOrCreateData(playerId)
    return data and data.name or "?"
  end

  local function unreadKey(recent)
    return string.format(RedPointDefine.Friend_NearTab_Player, recent.m_Id)
  end

  local function whisperFeed()
    local feed, order, owner = {}, {}, {}
    for _, recent in ipairs(ChatModel:GetRecentDataList()) do
      if isWhisper(recent) then
        for _, data in ipairs(ChatModel:GetPrivateChatDatas(recent.m_Id)) do
          if not (data.chatType == ChatConst.ChatType_Msg and nil == data.playerId) then
            feed[#feed + 1] = data
            order[data] = #feed
            owner[data] = recent
          end
        end
      end
    end
    table.sort(feed, function(a, b)
      local ta, tb = a.timeStamp or 0, b.timeStamp or 0
      if ta ~= tb then
        return ta < tb
      end
      return order[a] < order[b]
    end)
    whisperOwner = owner
    return feed
  end

  local function lastMentioner(channel)
    local me = RoleInfoModel.playerData.playerId
    local everyone = "<a u=1 color=#69e885 ucolor=#69e885>@.+</a>\194\160"
    local mine = string.format("<a u=1 color=#69e885 href=player_%d ucolor=#69e885>@.+</a>\194\160", me)
    local rows = ChatModel:GetChatDatas(channel)
    for i = #rows, 1, -1 do
      local data = rows[i]
      local content = data.content
      local ext = data.extendData
      local contentType = ext and ext[1] and ext[1].param_int or ChatContentType.Text
      if data.chatType == ChatConst.ChatType_Msg and data.playerId and data.playerId > 0 and data.playerId ~= me
        and contentType ~= ChatContentType.PetText and contentType ~= ChatContentType.NpcText
        and nil ~= content and (string.match(content, everyone) or string.match(content, mine)) then
        local player = PlayerModel:GetOrCreateData(data.playerId)
        if player and not string.IsNullOrEmpty(player.name) then
          return player
        end
      end
    end
    return nil
  end

  local function atMembers(channel)
    local list = {}
    local me = RoleInfoModel.playerData.playerId
    if channel == ChatChannelEnum.Team then
      for _, v in ipairs(TeamModel:GetTeamMainData():GetRawMemberList()) do
        if v.member.playerId ~= me then
          table.insert(list, {playerId = v.member.playerId, text = v.member.playerData.name})
        end
      end
    elseif channel == ChatChannelEnum.Troop then
      local troop = {}
      TroopModel:GetTroopMainData():GetMemberListValid(troop)
      for _, v in ipairs(troop) do
        if v.playerId ~= me then
          table.insert(list, {playerId = v.playerId, text = v.playerData.name})
        end
      end
    else
      return list
    end
    if not table.isEmpty(list) and MemberGroupHelper.CheckIsLeader() then
      table.insert(list, 1, {playerId = 0, text = GameTextConfig.ChatText19.Value})
    end
    return list
  end

  local function setFieldText(field, text)
    field:SetTextWithoutNotify(text)
    local count = 0
    for _, code in utf8.codes(text) do
      count = count + (code > 0xFFFF and 2 or 1)
    end
    field.caretPosition = count
  end

  local function lastWhisperer()
    local me = RoleInfoModel.playerData.playerId
    local best, bestTime = nil, nil
    for _, recent in ipairs(ChatModel:GetRecentDataList()) do
      if isWhisper(recent) then
        local rows = ChatModel:GetPrivateChatDatas(recent.m_Id)
        for i = #rows, 1, -1 do
          local data = rows[i]
          if data.chatType == ChatConst.ChatType_Msg and data.playerId and data.playerId > 0 and data.playerId ~= me then
            local time = data.timeStamp or 0
            if nil == bestTime or time > bestTime then
              best, bestTime = recent, time
            end
            break
          end
        end
      end
    end
    return best
  end

  local function lock(input)
    if not input.locked then
      input.locked = true
      InputManager.EnableInput(false, INPUT_LOCK)
    end
  end

  local function unlock(input)
    if input.locked then
      input.locked = false
      InputManager.EnableInput(true, INPUT_LOCK)
    end
  end

  local function clearDraft(input)
    input.data:Clear()
    input.field:SetTextWithoutNotify(input.data:GetInputData())
  end

  local function showChips(view)
    local ui = rawget(view, "m_BRTNWChatFilter")
    if nil == ui or is_nil(ui.root) then
      return
    end
    local on = F.enabled and not MainModel:IsMassChampLikeGamePlay()
    ui.root:SetActive(on)
    if nil ~= ui.pc then
      ui.pc.fonts:SetActive(on)
      ui.pc.top:SetActive(on)
    end
    local input = ui.input
    if nil == input or is_nil(input.root) then
      return
    end
    local show = on and nil ~= selected
    if not F.enabled then
      clearDraft(input)
    end
    input.root:SetActive(show)
    if not show then
      unlock(input)
    end
    input.listRect.offsetMin = Vector2.New(input.home.x, input.home.y + (show and input.height or 0))
    if show then
      input.placeholder.text = selected == ChatChannelEnum.Private and DM_LABEL or CommunicationConfig[selected].Name
    end
    local whisper = show and selected == ChatChannelEnum.Private
    input.targetGo:SetActive(whisper)
    input.fieldRect.offsetMin = Vector2.New(whisper and input.targetW + GAP or 0, input.fieldRect.offsetMin.y)
    if whisper then
      local recent = targetEntry()
      input.targetText.text = recent and partnerName(recent) or NO_TARGET
      input.targetText.color = nudge and Color.New(1, 0.4, 0.4, 1) or Color.New(1, 1, 1, 1)
    elseif input.listOpen then
      input.closeList()
    end
  end

  local function send(view)
    local ui = rawget(view, "m_BRTNWChatFilter")
    local input = ui and ui.input
    local channel = selected
    if nil == input or nil == channel or not F.enabled then
      return
    end
    local message, params = input.data:GetSendData()
    message = message and string.gsub(message, "^%s*(.-)%s*$", "%1")
    if string.IsNullOrEmpty(message) then
      return
    end
    if channel == ChatChannelEnum.Private then
      local recent = targetEntry()
      if nil == recent then
        target = nil
        nudge = true
        showChips(view)
        input.openList()
        return
      end
      if ChatController.SendPrivateChatReq(message, recent.m_Id, params, recent.m_Type) then
        clearDraft(input)
      end
      return
    end
    if ChatController:SendChatMessage(message, channel, params) then
      clearDraft(input)
    end
  end

  local function hudLabels(channel, fn)
    local found = false
    for view in pairs(views) do
      local ui = alive(view) and rawget(view, "m_BRTNWChatFilter")
      if ui and not is_nil(ui.root) then
        for _, chip in ipairs(ui.chips) do
          if chip.channel == channel then
            found = true
            if nil ~= fn then
              fn(chip)
            end
          end
        end
      end
    end
    return found
  end

  local function mentionOption(pref)
    if nil == mentionOptions[pref] then
      mentionOptions[pref] = 1 == UnityEngine.PlayerPrefs.GetInt(pref, MENTION_DEFAULTS[pref])
    end
    return mentionOptions[pref]
  end

  local function readingChannel(channel)
    if selected == channel then
      return true
    end
    if not ChatModel.isOpen or ChatModel.channel ~= channel or not UIManager.IsActive(Window.ChatView) then
      return false
    end
    local chat = UIManager.GetUI(Window.ChatView)
    return nil ~= chat and chat.m_LastTabIndex == FULL_CHAT_TAB
  end

  local function readingWhisper(groupId)
    if not UIManager.IsActive(Window.FriendPrivateChatView) then
      return false
    end
    local view = UIManager.GetUI(Window.FriendPrivateChatView)
    local recent = view and view.curRecentData
    return nil ~= recent and recent.m_Id == groupId
  end

  local function breathe(group)
    local Tweening = DG.Tweening
    local fade, ease = Tweening.DOTweenModuleUI.DOFade, Tweening.Ease.InOutSine
    group.alpha = 1
    local sequence = Tweening.DOTween.Sequence()
    sequence:SetRecyclable(false)
    sequence:Append(fade(group, PULSE_LOW, PULSE_FADE):SetEase(ease))
    sequence:Append(fade(group, 1, PULSE_FADE):SetEase(ease))
    sequence:SetLoops(-1)
    return sequence
  end

  local function animatePulse(channel)
    local tweens = pulses[channel].tweens
    hudLabels(channel, function(chip)
      if nil == tweens[chip] then
        tweens[chip] = breathe(chip.group)
      end
    end)
  end

  local function endPulse(channel)
    local tweens = pulses[channel].tweens
    pulses[channel] = nil
    for _, tween in pairs(tweens) do
      tween:Kill(false)
    end
    hudLabels(channel, function(chip)
      chip.group.alpha = channel == selected and 1 or DIM
    end)
  end

  local function pulseDone(channel, pulse)
    if readingChannel(channel) then
      return true
    end
    if nil ~= pulse.list then
      return 0 == #pulse.list or ChatModel:GetChatDatas(channel) ~= pulse.list
    end
    for groupId in pairs(pulse.groups) do
      if RedPointModel:GetOrCreateData(string.format(RedPointDefine.Friend_NearTab_Player, groupId)).value <= 0 then
        pulse.groups[groupId] = nil
      end
    end
    return nil == next(pulse.groups)
  end

  local function updatePulses()
    local on = F.active and F.enabled and mentionOption(MENTION_PULSE)
    for channel, pulse in pairs(pulses) do
      if not on or pulseDone(channel, pulse) then
        endPulse(channel)
      else
        animatePulse(channel)
      end
    end
    if nil == next(pulses) and nil ~= pulseTimer then
      TimerManager.RemoveTimer(pulseTimer)
      pulseTimer = nil
    end
  end

  local function onPulseTimer()
    if not F:Guard("mention pulse", updatePulses) then
      pcall(updatePulses)
      if nil ~= pulseTimer then
        TimerManager.RemoveTimer(pulseTimer)
        pulseTimer = nil
      end
    end
  end

  local function startPulse(channel, groupId)
    if nil == pulses[channel] then
      pulses[channel] = {tweens = {}, list = nil == groupId and ChatModel:GetChatDatas(channel) or nil, groups = {}}
      animatePulse(channel)
    end
    if nil ~= groupId then
      pulses[channel].groups[groupId] = true
    end
    if nil == pulseTimer then
      pulseTimer = TimerManager.AddTimer(nil, onPulseTimer, PULSE_TICK, 0)
    end
  end

  local function hasHudLabel(channel)
    return not MainModel:IsMassChampLikeGamePlay() and hudLabels(channel)
  end

  local function onMention(channel, groupId)
    if readingChannel(channel) or nil ~= groupId and readingWhisper(groupId) then
      return
    end
    if mentionOption(MENTION_PULSE) then
      startPulse(channel, groupId)
    end
    if mentionOption(MENTION_SOUND) then
      local now = DateTimeManager.GetServerTimestamp_MS()
      if math.abs(now - lastMentionSound) >= MENTION_SOUND_GAP_MS then
        lastMentionSound = now
        AudioManager.PlayUISound(MENTION_SOUND_EVENT)
      end
    end
  end

  local function refreshAll()
    updatePulses()
    for view in pairs(views) do
      if alive(view) then
        highlight(view)
        showChips(view)
        F:Try("refresh chat", view.OnChatUpdate, view)
      else
        views[view] = nil
      end
    end
  end

  local function pick(channel)
    if selected == channel then
      selected = nil
    else
      selected = channel
    end
    nudge = false
    refreshAll()
  end

  local function pickTarget(recent)
    target = {id = recent.m_Id, type = recent.m_Type}
    nudge = false
    if not recent.m_IsPull then
      ChatController.ChatGetPrivateHistoryRpc(recent.m_Type, recent.m_Id)
      recent:UpdatePullState(true)
    end
    RedPointModel:UpdateSelfValue(unreadKey(recent), 0)
    for view in pairs(views) do
      local ui = alive(view) and rawget(view, "m_BRTNWChatFilter")
      if ui and ui.input and ui.input.listOpen then
        ui.input.closeList()
      end
    end
    refreshAll()
  end

  local function stretch(rect, left, bottom, right, top)
    rect.anchorMin = Vector2.New(0, 0)
    rect.anchorMax = Vector2.New(1, 1)
    rect.pivot = Vector2.New(0.5, 0.5)
    rect.offsetMin = Vector2.New(left, bottom)
    rect.offsetMax = Vector2.New(right, top)
  end

  local function node(name, parent)
    local k = kit()
    local go = UnityEngine.GameObject.New(name)
    go.layer = parent.gameObject.layer
    local rect = k.Core.GetOrAddComponent(go, k.rectType)
    CommonUtil.ResetTransform(go.transform, parent)
    return go, rect
  end

  local function tagCopy(tag, parent, label, color, w, flat)
    local k = kit()
    local copy = UnityEngine.GameObject.Instantiate(tag.gameObject, parent)
    copy:SetActive(true)
    local copyRect = copy:GetComponent(k.rectType)
    copyRect.anchorMin = Vector2.New(0.5, 0.5)
    copyRect.anchorMax = Vector2.New(0.5, 0.5)
    copyRect.pivot = Vector2.New(0.5, 0.5)
    copyRect.anchoredPosition = Vector2.New(0, 0)
    if nil ~= w then
      copyRect.sizeDelta = Vector2.New(w, copyRect.sizeDelta.y)
    end
    local text = copy:GetComponentInChildren(k.textType)
    if nil == text then
      error("chat channel tag has no text")
    end
    if nil ~= w then
      local textRect = text.rectTransform
      textRect.sizeDelta = Vector2.New(w - 2, textRect.sizeDelta.y)
    end
    text.localizationKey = NO_LOCALIZATION
    text.text = label
    text.color = color
    if flat then
      local bg = copy:GetComponent(k.imageType)
      if nil ~= bg then
        bg.enabled = false
      end
    end
    return text
  end

  local function fieldText(parent, name, source)
    local k = kit()
    local go, rect = node(name, parent)
    stretch(rect, 2 * GAP, 0, -2 * GAP, 0)
    local text = k.Core.GetOrAddComponent(go, k.textType)
    text.localizationKey = NO_LOCALIZATION
    text.font = source.font
    text.fontSize = source.fontSize
    text.alignment = k.TextAnchor.MiddleLeft
    text.supportRichText = false
    text.raycastTarget = false
    text.text = ""
    return text
  end

  local function buildInput(view, spec, ui, tag, source, w, h)
    local k = kit()
    if nil == source.font then
      error("chat tag text has no font")
    end
    local list = view[spec.list]
    local listRect = list.gameObject:GetComponent(k.rectType)
    local home = listRect.offsetMin
    local height = h + 2 * GAP
    local root, rect = node("BRTNW_ChatChannelInput", listRect.parent)
    ui.input = {root = root, locked = false}
    root:SetActive(false)
    rect.anchorMin = Vector2.New(listRect.anchorMin.x, listRect.anchorMin.y)
    rect.anchorMax = Vector2.New(listRect.anchorMax.x, listRect.anchorMin.y)
    rect.pivot = Vector2.New(0.5, 0)
    rect.offsetMin = Vector2.New(home.x, home.y)
    rect.offsetMax = Vector2.New(listRect.offsetMax.x, home.y + height - GAP)
    local fieldGo, fieldRect = node("Field", root.transform)
    stretch(fieldRect, 0, 0, -(w + GAP), 0)
    ui.input.fieldRect = fieldRect
    local bg = k.Core.GetOrAddComponent(fieldGo, k.imageType)
    bg.color = Color.New(0, 0, 0, 0.35)
    bg.raycastTarget = true
    local text = fieldText(fieldGo.transform, "Text", source)
    text.color = Color.New(1, 1, 1, 1)
    local placeholder = fieldText(fieldGo.transform, "Placeholder", source)
    placeholder.color = Color.New(1, 1, 1, 0.45)
    local field = k.Core.GetOrAddComponent(fieldGo, k.inputType)
    field.textComponent = text
    field.placeholder = placeholder
    local sendGo, sendRect = node("Send", root.transform)
    sendRect.anchorMin = Vector2.New(1, 0)
    sendRect.anchorMax = Vector2.New(1, 1)
    sendRect.pivot = Vector2.New(1, 0.5)
    sendRect.sizeDelta = Vector2.New(w, 0)
    sendRect.anchoredPosition = Vector2.New(0, 0)
    local hit = k.Core.GetOrAddComponent(sendGo, k.imageType)
    hit.IsEmpty = false
    hit.color = Color.New(0, 0, 0, 0.35)
    hit.raycastTarget = true
    tagCopy(tag, sendGo.transform, GameTextConfig.ChatInputComponent2.Value, Color.New(1, 1, 1, 1), nil, true)
    local data = require("MainGame/UI/Module/Chat/Model/ChatInputData").New()
    local input = {root = root, field = field, data = data, placeholder = placeholder, listRect = listRect,
      home = Vector2.New(home.x, home.y), height = height, locked = false, fieldRect = fieldRect}
    ui.input = input
    local listener = k.Core.GetOrAddComponent(fieldGo, k.listenerType)
    function listener.onClick(eventData)
      if eventData.pointerId >= -1 then
        lock(input)
      end
    end
    view:AddValueChangedListener(field, function(value)
      if field.isFocused then
        lock(input)
      end
      local channel = selected
      if channel == ChatChannelEnum.Private and "/r " == string.lower(value) then
        local recent = lastWhisperer()
        if nil ~= recent then
          data:Clear()
          setFieldText(field, data:GetInputData())
          pickTarget(recent)
          return
        end
      elseif nil ~= channel and "/r " == string.lower(value) then
        local player = lastMentioner(channel)
        if nil ~= player then
          data:Clear()
          data:AddPlayer(player)
          setFieldText(field, data:GetInputData())
          return
        end
      end
      data:SetInputValue(value, field.caretPosition)
      field:SetTextWithoutNotify(data:GetInputData())
      local function mention(window, playerId)
        UIManager.CloseUI(window)
        input.atOpen = false
        local content = data.m_InputContent
        if StringUtil.EndsWith(content, "@") then
          data.m_InputContent = content:sub(1, #content - #"@")
        end
        if 0 == playerId then
          data:AddAllPlayer()
        else
          data:AddPlayer(PlayerModel:GetOrCreateData(playerId))
        end
        setFieldText(field, data:GetInputData())
        if input.reopenKeyboard then
          input.reopenKeyboard = false
          if F.enabled and field.isActiveAndEnabled and field:IsInteractable() then
            lock(input)
            field:ActivateInputField()
            field:Select()
          end
        end
      end
      local function hideKeyboard()
        if field.touchScreenKeyboard then
          field.touchScreenKeyboard.active = false
          input.reopenKeyboard = true
        end
      end
      local at = channel and channel ~= ChatChannelEnum.Private and StringUtil.EndsWith(value, "@")
      local members = at and channel ~= ChatChannelEnum.Guild and atMembers(channel)
      if at and channel == ChatChannelEnum.Guild then
        input.atOpen = true
        hideKeyboard()
        UIManager.OpenUI(Window.ChatFindAtView, nil, function(playerId)
          F:Guard("mention", mention, Window.ChatFindAtView, playerId)
        end)
      elseif members and not table.isEmpty(members) then
        input.atOpen = true
        hideKeyboard()
        UIManager.OpenUI(Window.ChatAtView, nil, members, function(index)
          F:Guard("mention", mention, Window.ChatAtView, members[index].playerId)
        end, input.fieldRect)
      elseif input.atOpen then
        input.atOpen = false
        UIManager.CloseUI(Window.ChatAtView)
        UIManager.CloseUI(Window.ChatFindAtView)
      end
    end)
    field.onEndEdit:AddListener(function()
      local Input, KeyCode = UnityEngine.Input, UnityEngine.KeyCode
      if Input.GetKeyDown(KeyCode.Return) or Input.GetKeyDown(KeyCode.KeypadEnter) then
        F:Guard("send chat", send, view)
      end
      local held = Input.GetKey(KeyCode.Return) or Input.GetKey(KeyCode.KeypadEnter)
      if held and F.enabled and field.isActiveAndEnabled and field:IsInteractable() then
        field:ActivateInputField()
      else
        unlock(input)
      end
    end)
    view:AddButtonListener(k.Core.GetOrAddComponent(sendGo, k.buttonType), function()
      F:Guard("send chat", send, view)
    end)
  end

  local function chip(view, tag, parent, name, label, x, y, w, h, onClick, flat)
    local k = kit()
    local go, rect = node(name, parent)
    rect.anchorMin = Vector2.New(0, 1)
    rect.anchorMax = Vector2.New(0, 1)
    rect.pivot = Vector2.New(0, 1)
    rect.sizeDelta = Vector2.New(w, h)
    rect.anchoredPosition = Vector2.New(x, y)
    local hit = k.Core.GetOrAddComponent(go, k.imageType)
    hit.IsEmpty = not flat
    if flat then
      hit.color = Color.New(0, 0, 0, 0.35)
    end
    hit.raycastTarget = true
    local text = tagCopy(tag, go.transform, label, Color.New(1, 1, 1, 1), w, flat)
    view:AddButtonListener(k.Core.GetOrAddComponent(go, k.buttonType), onClick)
    return go, text
  end

  local function buildTargets(view, spec, ui, tag, w, h)
    local k = kit()
    local input = ui.input
    local targetW = 3 * w
    local targetGo, targetText = chip(view, tag, input.root.transform, "Target", NO_TARGET, 0, 0, targetW, h, function()
      F:Guard("whisper target", function()
        if input.listOpen then
          input.closeList()
        else
          input.openList()
        end
      end)
    end, true)
    targetText.fontSize = math.floor(targetText.fontSize * 0.8)
    local targetRect = targetGo:GetComponent(k.rectType)
    targetRect.anchorMin = Vector2.New(0, 0)
    targetRect.anchorMax = Vector2.New(0, 1)
    targetRect.pivot = Vector2.New(0, 0.5)
    targetRect.sizeDelta = Vector2.New(targetW, 0)
    targetRect.anchoredPosition = Vector2.New(0, 0)
    targetGo:SetActive(false)
    input.targetGo, input.targetText, input.targetW = targetGo, targetText, targetW
    local listW = 3 * w + 2 * GAP
    local listGo, listRect = node("BRTNW_WhisperTargets", parentOf(view, spec))
    listRect.anchorMin = Vector2.New(0, 1)
    listRect.anchorMax = Vector2.New(0, 1)
    listRect.pivot = Vector2.New(0, 0)
    local above = spec.vertical and GAP or h + 2 * GAP
    listRect.anchoredPosition = Vector2.New(0, above)
    local bg = k.Core.GetOrAddComponent(listGo, k.shapeType)
    bg.color = Color.New(0, 0, 0, 0.75)
    bg.raycastTarget = true
    local rows = {}
    for i = 1, LIST_ROWS do
      local row = {}
      row.go, row.text = chip(view, tag, listGo.transform, "Entry" .. i, "", GAP, 0, listW - 2 * GAP, h, function()
        F:Guard("whisper target", function()
          if nil ~= row.recent then
            pickTarget(row.recent)
          else
            input.closeList()
          end
        end)
      end, true)
      rows[i] = row
    end
    listGo:SetActive(false)
    input.listGo = listGo
    input.listOpen = false
    function input.closeList()
      input.listOpen = false
      if not is_nil(listGo) then
        listGo:SetActive(false)
      end
      view:RemovePressOutsideEvent(input.closeList)
    end
    function input.openList()
      local list = conversations()
      local count = math.max(1, math.min(#list, LIST_ROWS))
      for i, row in ipairs(rows) do
        local recent = list[i]
        row.recent = recent
        row.go:SetActive(i <= count)
        if i <= count then
          row.go:GetComponent(k.rectType).anchoredPosition = Vector2.New(GAP, -GAP - (i - 1) * (h + GAP))
          if nil == recent then
            row.text.text = "-"
            row.text.color = Color.New(1, 1, 1, 0.5)
          else
            row.text.text = partnerName(recent)
            local unread = RedPointModel:GetOrCreateData(unreadKey(recent)).value > 0
            row.text.color = unread and Color.New(1, 0.78, 0.25, 1) or Color.New(1, 1, 1, 1)
          end
        end
      end
      listRect.sizeDelta = Vector2.New(listW, count * (h + GAP) + GAP)
      listGo:SetActive(true)
      listGo.transform:SetAsLastSibling()
      input.listOpen = true
      view:AddPressOutsideEvent(input.closeList, listGo, targetGo)
    end
  end

  local function changeFont(view, step)
    local l = readLayout()
    local font = clamp(l.font + step, LIMITS.font)
    if font == l.font or not F.enabled then
      return
    end
    l.font = font
    saveLayout()
    restyleRows(view, l.font, GUTTER)
  end

  local function findPushed(view)
    local k = kit()
    local parent = view.m_Transform.parent
    local pushed = {}
    for _, path in ipairs(PUSHED) do
      local found = parent:Find(path)
      if nil == found then
        error("HUD node not found: " .. path)
      end
      pushed[#pushed + 1] = found.gameObject:GetComponent(k.rectType)
    end
    return pushed
  end

  local function handle(view, parent, name)
    local k = kit()
    local go, rect = node(name, view.m_Transform)
    rect.anchorMin = Vector2.New(0.5, 1)
    rect.anchorMax = Vector2.New(0.5, 1)
    rect.sizeDelta = Vector2.New(HANDLE_LONG + HANDLE_HIT, HANDLE_HIT)
    rect.pivot = Vector2.New(0.5, 0.5)
    rect.anchoredPosition = Vector2.New(0, 0)
    local hit = k.Core.GetOrAddComponent(go, k.imageType)
    hit.IsEmpty = true
    hit.raycastTarget = true
    local pill, pillRect = node("Pill", go.transform)
    pillRect.anchorMin = Vector2.New(0.5, 0.5)
    pillRect.anchorMax = Vector2.New(0.5, 0.5)
    pillRect.pivot = Vector2.New(0.5, 0.5)
    pillRect.anchoredPosition = Vector2.New(0, 0)
    pillRect.sizeDelta = Vector2.New(HANDLE_LONG, HANDLE_THIN)
    local shape = k.Core.GetOrAddComponent(pill, k.shapeType)
    shape.raycastTarget = false
    local idle, lit = Color.New(1, 1, 1, 0.35), Color.New(1, 1, 1, 0.85)
    shape.color = idle
    local listener = k.Core.GetOrAddComponent(go, k.listenerType)
    local drag, hover = nil, false
    local function paint()
      shape.color = (hover or nil ~= drag) and lit or idle
    end
    local function point(eventData)
      local ok, p = UnityEngine.RectTransformUtility.ScreenPointToLocalPointInRectangle(parent, eventData.position, UIManager.m_UICamera, nil)
      if ok then
        return p
      end
      return nil
    end
    function listener.onEnter()
      hover = true
      paint()
    end
    function listener.onExit()
      hover = false
      paint()
    end
    function listener.onBeginDrag(eventData)
      F:Guard("resize chat", function()
        local p = point(eventData)
        drag = p and {y = p.y, dh = readLayout().dh} or nil
        paint()
      end)
    end
    function listener.onDrag(eventData)
      F:Guard("resize chat", function()
        local p = drag and F.enabled and point(eventData)
        if nil == p then
          return
        end
        local _, sy = view.m_RectTransform:GetLocalScale()
        local l = readLayout()
        l.dh = clamp(math.floor(drag.dh + (p.y - drag.y) / sy + 0.5), LIMITS.dh)
        applyBox(view, l.dh)
      end)
    end
    function listener.onEndDrag()
      F:Guard("resize chat", function()
        if nil == drag then
          return
        end
        drag = nil
        paint()
        if not F.enabled then
          return
        end
        local l = readLayout()
        saveLayout()
        restyleRows(view, l.font, GUTTER)
      end)
    end
    return go
  end

  local function buildPcControls(view, ui, tag, w, h, pushed)
    local box = {dh = 0, pushed = pushed}
    local parent = view.m_Transform.parent
    local fonts, fontsRect = node("BRTNW_ChatFontSize", view.m_Transform)
    fontsRect.anchorMin = Vector2.New(1, 1)
    fontsRect.anchorMax = Vector2.New(1, 1)
    fontsRect.pivot = Vector2.New(1, 1)
    fontsRect.sizeDelta = Vector2.New(FONT_W, 2 * h + GAP)
    fontsRect.anchoredPosition = Vector2.New(-GAP, -GAP)
    chip(view, tag, fonts.transform, "Bigger", "+", 0, 0, FONT_W, h, function()
      F:Guard("font size", changeFont, view, FONT_STEP)
    end)
    chip(view, tag, fonts.transform, "Smaller", "-", 0, -(h + GAP), FONT_W, h, function()
      F:Guard("font size", changeFont, view, -FONT_STEP)
    end)
    local top = handle(view, parent, "BRTNW_ChatResizeHeight")
    view.m_BRTNWChatBox = box
    ui.pc = {fonts = fonts, top = top}
  end

  local function build(view, spec)
    local k = kit()
    local pushed = spec == SPECS.pc and findPushed(view) or nil
    local list = view[spec.list]
    if nil == list or list.ItemPrefabCount < 1 then
      error("chat list has no row prefab")
    end
    local prefab = list:GetItemPrefab(0)
    local texts = prefab:GetComponentsInChildren(k.textType, true)
    local tag, source = nil, nil
    for i = 0, texts.Length - 1 do
      local parent = texts[i].transform.parent
      if nil ~= parent and "channel" == parent.name then
        tag, source = parent, texts[i]
        break
      end
    end
    if nil == tag then
      error("chat row layout changed: " .. tostring(prefab.name) .. " texts=" .. tostring(texts.Length))
    end
    local tagRect = tag.gameObject:GetComponent(k.rectType)
    local w, h = tagRect.sizeDelta.x, tagRect.sizeDelta.y
    local labelW = spec.vertical and w or math.min(w, PHONE_LABEL_W)
    local parent = parentOf(view, spec)
    local layer = parent.gameObject.layer
    local root = UnityEngine.GameObject.New("BRTNW_ChatChannelFilter")
    root.layer = layer
    local rootRect = k.Core.GetOrAddComponent(root, k.rectType)
    CommonUtil.ResetTransform(root.transform, parent)
    if spec.vertical then
      rootRect.anchorMin = Vector2.New(1, 1)
      rootRect.anchorMax = Vector2.New(1, 1)
      rootRect.pivot = Vector2.New(0, 1)
      rootRect.sizeDelta = Vector2.New(w, #CHANNELS * (h + GAP) - GAP)
      rootRect.anchoredPosition = Vector2.New(GAP, 0)
    else
      rootRect.anchorMin = Vector2.New(0, 1)
      rootRect.anchorMax = Vector2.New(0, 1)
      rootRect.pivot = Vector2.New(0, 0)
      rootRect.sizeDelta = Vector2.New(#CHANNELS * (labelW + GAP) - GAP, h)
      rootRect.anchoredPosition = Vector2.New(0, GAP)
    end
    local ui = {root = root, chips = {}}
    for i, key in ipairs(CHANNELS) do
      local channel = ChatChannelEnum[key]
      local conf = channel and CommunicationConfig[channel]
      if nil == conf then
        error("no channel config for " .. key)
      end
      local go = UnityEngine.GameObject.New("BRTNW_ChatChannel_" .. key)
      go.layer = layer
      local rect = k.Core.GetOrAddComponent(go, k.rectType)
      CommonUtil.ResetTransform(go.transform, root.transform)
      rect.anchorMin = Vector2.New(0, 1)
      rect.anchorMax = Vector2.New(0, 1)
      rect.pivot = Vector2.New(0, 1)
      rect.sizeDelta = Vector2.New(labelW, h)
      if spec.vertical then
        rect.anchoredPosition = Vector2.New(0, -(i - 1) * (h + GAP))
      else
        rect.anchoredPosition = Vector2.New((i - 1) * (labelW + GAP), 0)
      end
      local hit = k.Core.GetOrAddComponent(go, k.imageType)
      hit.IsEmpty = true
      hit.raycastTarget = true
      local dm = channel == ChatChannelEnum.Private
      local color = Color.New(1, 1, 1, 1)
      CommonUtil.HexToColorWithColor(dm and DM_COLOR or channel == ChatChannelEnum.Guild and GUILD_COLOR or conf.MainChannelColor, color)
      tagCopy(tag, go.transform, dm and DM_LABEL or conf.Name, color, labelW)
      local chip = {channel = channel, group = k.Core.GetOrAddComponent(go, k.groupType)}
      view:AddButtonListener(k.Core.GetOrAddComponent(go, k.buttonType), function()
        F:Guard("pick channel", pick, channel)
      end)
      ui.chips[i] = chip
    end
    view.m_BRTNWChatFilter = ui
    local ok, err = pcall(function()
      buildInput(view, spec, ui, tag, source, w, h)
      buildTargets(view, spec, ui, tag, w, h)
    end)
    if not ok then
      if nil ~= ui.input then
        unlock(ui.input)
      end
      if nil ~= ui.input and not is_nil(ui.input.root) then
        UnityEngine.GameObject.Destroy(ui.input.root)
      end
      if nil ~= ui.input and nil ~= ui.input.listGo and not is_nil(ui.input.listGo) then
        UnityEngine.GameObject.Destroy(ui.input.listGo)
      end
      ui.input = nil
      BRTNW.Log("CHAT_INPUT_FAILED " .. tostring(err))
    end
    if spec == SPECS.pc then
      buildPcControls(view, ui, tag, w, h, pushed)
      applyLayout(view, true)
    end
  end

  local function smallEmotes(text, fontSize)
    if nil == text or nil == string.find(text, "<quad id=", 1, true) then
      return text
    end
    local size = math.floor(fontSize * EMOTE_SCALE + 0.5)
    return (string.gsub(text, "<quad id=(%d+) size=%d+ [^>]-/>", function(id)
      local conf = EmojiConfig[tonumber(id)]
      if nil == conf or size >= conf.Size then
        return nil
      end
      if 0 == conf.Gif then
        return StringUtil.Format("<quad id={2} size={1} sprite={0}/>", conf.EmojiName, size, id)
      end
      local meme = CharacterMemeConfig[tonumber(conf.EmojiName)]
      if nil == meme then
        return nil
      end
      local width, x, y = CharacterEmoController:GetEmoSize(size, meme)
      return StringUtil.Format("<quad id={0} size={1} emoAtlas={2} emoSpeed={3} emoWH={4} emoX={5} emoY={6}/>", id, size, meme.Picture, meme.Speed, width, x, y)
    end))
  end

  local function smallSticker(item)
    local data = item.m_ItemData
    local ext = data.extendData
    if nil == ext or nil == ext[1] or ext[1].param_int ~= ChatContentType.Texture or nil == ext[2]
      or true ~= item.emojiItem.gameObject.activeSelf then
      return false
    end
    local conf = EmojiConfig[ext[2].param_int]
    local size = math.floor(item.txtContent.fontSize * STICKER_SCALE + 0.5)
    if nil == conf or size >= conf.Size then
      return false
    end
    kit().Core.SetRectTransformSizeDelta(item.emojiItem, size, size)
    return true
  end

  local function recruitLine(item)
    local line = rawget(item, "m_BRTNWRecruit")
    if nil ~= line then
      return line
    end
    local k = kit()
    local size = item.channel.sizeDelta.y
    local go, rect = node("BRTNW_Recruit", item.m_RectTransform)
    rect.anchorMin = Vector2.New(0, 1)
    rect.anchorMax = Vector2.New(0, 1)
    rect.pivot = Vector2.New(0, 1)
    local element = k.Core.GetOrAddComponent(go, k.layoutElementType)
    element.preferredHeight = size
    line = {go = go, rect = rect, icons = {}, size = size}
    local joinGo, joinRect = node("Join", go.transform)
    joinRect.anchorMin = Vector2.New(0, 0.5)
    joinRect.anchorMax = Vector2.New(0, 0.5)
    joinRect.pivot = Vector2.New(0, 0.5)
    joinRect.sizeDelta = Vector2.New(item.channel.sizeDelta.x, size)
    local hit = k.Core.GetOrAddComponent(joinGo, k.imageType)
    hit.IsEmpty = true
    hit.raycastTarget = true
    local copy = UnityEngine.GameObject.Instantiate(item.channel.gameObject, joinGo.transform)
    copy:SetActive(true)
    copy.transform:SetLocalScale(1, 1, 1)
    local copyRect = copy:GetComponent(k.rectType)
    copyRect.anchorMin = Vector2.New(0.5, 0.5)
    copyRect.anchorMax = Vector2.New(0.5, 0.5)
    copyRect.pivot = Vector2.New(0.5, 0.5)
    copyRect.anchoredPosition = Vector2.New(0, 0)
    local text = copy:GetComponentInChildren(k.textType)
    if nil == text then
      error("chat row tag has no text")
    end
    text.localizationKey = NO_LOCALIZATION
    text.text = "Join"
    text.color = Color.New(1, 1, 1, 1)
    item:AddButtonListener(k.Core.GetOrAddComponent(joinGo, k.buttonType), function()
      F:Guard("join recruit", function()
        local data = line.data
        local ext = data and data.extendData
        if nil == ext or nil == ext[2] then
          return
        end
        local union = ext[1].param_int == ChatContentType.TroopRecruit
        MemberGroupHelper.ClickEasyApplyBtn(ext[2].param_int, data.playerId,
          union and TeamSimpleInfoType.TeamSimpleInfoType_Union or TeamSimpleInfoType.TeamSimpleInfoType_Team)
      end)
    end)
    line.join, line.joinRect = joinGo, joinRect
    item.m_BRTNWRecruit = line
    return line
  end

  local function applyRecruit(item)
    local data = item.m_ItemData
    local ext = data and data.extendData
    local contentType = ext and ext[1] and ext[1].param_int
    local player = data and (data.chatType == ChatConst.ChatType_Msg or data.chatType == ChatConst.ChatType_MsgMe)
    local recruit = player and (contentType == ChatContentType.Recruit or contentType == ChatContentType.TroopRecruit)
      and nil ~= ext[2] and nil ~= ext[2].param_int
    local line = rawget(item, "m_BRTNWRecruit")
    if not recruit then
      if nil ~= line then
        line.go:SetActive(false)
      end
      return
    end
    local k = kit()
    line = recruitLine(item)
    line.data = data
    local members = {}
    for i = 3, #ext do
      local players = ext[i] and ext[i].param_players
      if nil ~= players then
        for _, v in ipairs(players) do
          members[#members + 1] = v
        end
      end
    end
    for i, v in ipairs(members) do
      if not PlayerModel:HasPlayer(v.player_id) then
        PlayerModel:GetOrCreateData(v.player_id):UpdatePb({player_id = v.player_id, role_avatar = v})
      end
      local icon = line.icons[i]
      if nil == icon then
        local go, rect = node("Job" .. i, line.go.transform)
        rect.anchorMin = Vector2.New(0, 0.5)
        rect.anchorMax = Vector2.New(0, 0.5)
        rect.pivot = Vector2.New(0, 0.5)
        rect.sizeDelta = Vector2.New(line.size, line.size)
        rect.anchoredPosition = Vector2.New((i - 1) * (line.size + 2), 0)
        icon = k.Core.GetOrAddComponent(go, k.imageType)
        icon.raycastTarget = false
        line.icons[i] = icon
      end
      icon.gameObject:SetActive(false)
      local playerData = PlayerModel:GetOrCreateData(v.player_id)
      local jobData = playerData and playerData.jobData
      local conf = jobData and PlayerConfig[jobData.jobId]
      if nil ~= conf then
        item:SetImage(icon, conf.JobIcon, function()
          icon.gameObject:SetActive(true)
        end)
      end
    end
    for i = #members + 1, #line.icons do
      line.icons[i].gameObject:SetActive(false)
    end
    local rowLayout = item.m_RectTransform.gameObject:GetComponent(k.rowLayoutType)
    local tagScale = item.channel:GetLocalScale()
    line.join.transform:SetLocalScale(tagScale, tagScale, tagScale)
    line.joinRect.anchoredPosition = Vector2.New(-rowLayout.padding.left, 0)
    line.join:SetActive(data.chatType ~= ChatConst.ChatType_MsgMe)
    line.rect.sizeDelta = Vector2.New(item.m_ContentRect.sizeDelta.x, line.size)
    line.go:SetActive(true)
    line.go.transform:SetAsLastSibling()
  end

  local function hideRecruitLines(view)
    local list = view.m_MessageList
    if nil == list or nil == list.m_CsToLuaItemMap then
      return
    end
    for _, item in pairs(list.m_CsToLuaItemMap) do
      local line = rawget(item, "m_BRTNWRecruit")
      if nil ~= line then
        line.go:SetActive(false)
      end
      if rawget(item, "m_BRTNWLinks") then
        item.txtContent.raycastTarget = false
      end
    end
    list:RefreshAllShownItem()
  end

  local function wireLinks(item)
    if not rawget(item, "m_BRTNWLinks") then
      item.m_BRTNWLinks = true
      item:AddLinkTextListener(item.txtContent, function(link)
        F:Guard("chat link", function()
          local data = item.m_ItemData
          CommonUtil.ClickLink(link, data and data.extendData)
        end)
      end, true)
      item:AddLinkTextListener(item.txtContent, function()
        F:Guard("open chat", function()
          ChatController.OpenView(nil, FunctionEnum.Chat)
        end)
      end)
    end
    item.txtContent.raycastTarget = true
  end

  local NAME_SKIP = nil

  local function nameText(data)
    if data.chatType ~= ChatConst.ChatType_Msg or nil == data.playerId or data.playerId <= 0
      or data.playerId == RoleInfoModel.playerData.playerId then
      return nil
    end
    if nil == NAME_SKIP then
      NAME_SKIP = {[ChatContentType.GuildQuestion] = true, [ChatContentType.RedPacket] = true,
        [ChatContentType.PetText] = true, [ChatContentType.NpcText] = true, [ChatContentType.Texture] = true}
    end
    local ext = data.extendData
    local contentType = ext and ext[1] and ext[1].param_int
    if nil ~= contentType and NAME_SKIP[contentType] then
      return nil
    end
    local player = PlayerModel:GetOrCreateData(data.playerId)
    local name = player and player.name
    if string.IsNullOrEmpty(name) or nil == data.content then
      return nil
    end
    local body = data.content
    if contentType == ChatContentType.Voice then
      body = "<quad prefabName=VoiceIcon size=26/>" .. body
    end
    return string.format("<a color=#FFC740 href=player_%d>[%s]</a>%s", data.playerId, name, body)
  end

  local function onPrivate(view)
    if not F.enabled or selected ~= ChatChannelEnum.Private or not alive(view) then
      return
    end
    F:Try("refresh chat", view.OnChatUpdate, view)
    local ui = rawget(view, "m_BRTNWChatFilter")
    if ui and ui.input and ui.input.listOpen then
      F:Try("whisper targets", ui.input.openList)
    end
  end

  local function onAccept(view)
    if not F.enabled or nil == selected or selected == ChatChannelEnum.Private or not alive(view) then
      return
    end
    local datas = ChatModel:GetChatDatas(selected)
    local seen = rawget(view, "m_BRTNWChatFilterSeen")
    if nil ~= seen and seen.channel == selected and seen.count == #datas and seen.last == datas[#datas] then
      return
    end
    F:Try("refresh chat", view.OnChatUpdate, view)
  end

  local function hook(View, spec)
    F:After(View, "OnOpen", function(results, self)
      views[self] = spec
      local ui = rawget(self, "m_BRTNWChatFilter")
      if nil ~= ui and is_nil(ui.root) then
        self.m_BRTNWChatFilter = nil
        ui = nil
      end
      if nil == ui and F.enabled then
        F:Try("build chips", build, self, spec)
      end
      highlight(self)
      showChips(self)
      self:BindKey(KeyWrapper(ChatModel, onAccept).isAcceptMessage, false)
      self:BindKey(KeyWrapper(ChatModel, onPrivate).newPrivateChatCount, false)
    end, {always = true})
    F:Before(View, "OnDestroy", function(self)
      local ui = rawget(self, "m_BRTNWChatFilter")
      for _, chip in ipairs(ui and ui.chips or {}) do
        local pulse = pulses[chip.channel]
        local tween = pulse and pulse.tweens[chip]
        if nil ~= tween then
          pulse.tweens[chip] = nil
          tween:Kill(false)
        end
      end
      views[self] = nil
    end, {always = true})
    F:Wrap(View, "OnChatUpdate", function(original)
      return function(self, ...)
        showChips(self)
        local channel = selected
        local list = self[spec.list]
        local scroll = list.ScrollRect
        local feed = channel or 0
        local scrolled = rawget(self, "m_BRTNWChatFeed") == feed and scroll.verticalNormalizedPosition > 0.001
          and scroll.content.sizeDelta.y > list.ViewPortHeight
        self.m_BRTNWChatFeed = feed
        if nil == channel or nil == views[self] or MainModel:IsMassChampLikeGamePlay() then
          self.m_BRTNWChatFilterSeen = nil
          if not scrolled then
            return original(self, ...)
          end
          local messages = self.m_MessageList
          local setCount = messages.SetItemCount
          local args = table.pack(...)
          return BRTNW.With(self, spec.list, {ScrollRect = {}}, function()
            return BRTNW.With(messages, "SetItemCount", function(loop, count)
              return setCount(loop, count, false, false)
            end, original, self, table.unpack(args, 1, args.n))
          end)
        end
        if spec.openGuard and ChatModel.isOpen then
          return
        end
        local datas
        if channel == ChatChannelEnum.Private then
          datas = whisperFeed()
          local recent = targetEntry()
          if nil ~= recent then
            RedPointModel:UpdateSelfValue(unreadKey(recent), 0)
          end
        else
          datas = ChatModel:GetChatDatas(channel)
        end
        self.m_BRTNWChatFilterSeen = {channel = channel, count = #datas, last = datas[#datas]}
        self.m_MessageList.m_DataList = datas
        self.m_MessageList:SetItemCount(#datas, false, not scrolled)
        if not scrolled then
          scroll.verticalNormalizedPosition = 0
        end
      end
    end)
  end

  F:OnModule("MainGame/UI/Module/Chat/View/ChatMainView", function(View)
    hook(View, SPECS.phone)
    F:After(View, "OnInit", function(results, self)
      if 1 == UnityEngine.PlayerPrefs.GetInt(EXPAND_KEY, 0) and not self.m_ContentActive then
        self:SetContentActive()
      end
    end)
    F:After(View, "SetContentActive", function(results, self)
      local prefs = UnityEngine.PlayerPrefs
      prefs.SetInt(EXPAND_KEY, self.m_ContentActive and 1 or 0)
      prefs.Save()
    end)
  end)

  F:OnModule("MainGame/UI/Module/Chat/View/MainChatItem", function(Item)
    F:Wrap(Item, "OnPlayerDataChange", function(original)
      return function(self)
        local data = self.m_ItemData
        local content = data and data.content
        local ok, small = F:Try("emote size", smallEmotes, content, self.txtContent.fontSize)
        if not ok or small == content then
          return original(self)
        end
        return BRTNW.With(data, "content", small, original, self)
      end
    end)
    F:Before(Item, "OnPlayerDataChange", function(self)
      if pcRow(self) then
        local l = readLayout()
        styleRow(self, l.font, GUTTER)
      end
      applyRecruit(self)
      wireLinks(self)
    end)
    F:After(Item, "OnPlayerDataChange", function(results, self)
      local data = self.m_ItemData
      if nil == data then
        return
      end
      if data.channel == ChatChannelEnum.Guild then
        self.txtChannel.color = hexColor(GUILD_COLOR)
      elseif data.channel == ChatChannelEnum.Private then
        self.txtChannel.text = DM_LABEL
        self.txtChannel.color = hexColor(DM_COLOR)
      end
      local text = nil
      local recent = data.channel == ChatChannelEnum.Private and whisperOwner[data]
      if recent and data.chatType == ChatConst.ChatType_MsgMe then
        local ext = data.extendData
        local contentType = ext and ext[1] and ext[1].param_int or ChatContentType.Text
        if contentType == ChatContentType.Text then
          text = string.format("<color=#FFC740>[To %s]</color>%s", partnerName(recent), data.content)
        end
      else
        text = nameText(data)
      end
      if nil ~= text then
        self.txtContent:SetText(smallEmotes(text, self.txtContent.fontSize))
      end
      if smallSticker(self) or nil ~= text then
        UnityEngine.UI.LayoutRebuilder.ForceRebuildLayoutImmediate(self.m_RectTransform)
      end
    end)
  end)


  F:OnModule("MainGame/UI/Module/Chat/ChatController", function(Controller)
    F:Wrap(Controller, "OpenView", function(original)
      return function(callback, functionId, sub, extendData)
        local channel = selected
        if nil ~= channel and nil == sub and nil == extendData and functionId == FunctionEnum.Chat
          and not MainModel:IsMassChampLikeGamePlay() then
          if channel == ChatChannelEnum.Private then
            local recent = targetEntry()
            if nil ~= recent then
              return FriendController.OpenPrivateChatByGroupId(recent.m_Id, recent.m_Type)
            end
            return original(callback, FunctionEnum.Friend)
          end
          return original(callback, functionId, channel, extendData)
        end
        return original(callback, functionId, sub, extendData)
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/Main/Component/ChatCollectionView", function(View)
    hook(View, SPECS.pc)
  end)

  F:OnModule("MainGame/UI/Module/CommonInvitation/Model/CommonInvitationModel", function(Model)
    F:Before(Model, "ConvertAtInvitation", function(self, data)
      popupDropped = false
      local channel = data.channel
      if not hasHudLabel(channel) then
        return
      end
      onMention(channel)
      if mentionOption(MENTION_HIDE) then
        popupDropped = true
        return BRTNW.SKIP
      end
    end)
    F:Before(Model, "ConvertPrivateChat", function(self, data, msgType)
      if msgType ~= ChatPrivateType.ChatPrivateTypePrivate and msgType ~= ChatPrivateType.ChatPrivateTypeCrossPrivate then
        return
      end
      local playerId = data.playerId
      if playerId == RoleInfoModel.playerData.playerId or FriendController:IsBlackRelationShip(playerId)
        or FriendController:CheckMute(playerId) then
        return
      end
      local groupId = ChatModel:GetPrivateGroupId(playerId)
      if nil == groupId or not hasHudLabel(ChatChannelEnum.Private) then
        return
      end
      onMention(ChatChannelEnum.Private, groupId)
      if mentionOption(MENTION_HIDE) then
        return BRTNW.SKIP
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/CommonInvitation/Controller/CommonInvitationController", function(Controller)
    F:Before(Controller, "OpenCommonInvitationView", function()
      if not popupDropped then
        return
      end
      popupDropped = false
      if 0 == #CommonInvitationModel.invitationList then
        return BRTNW.SKIP
      end
    end)
  end)

  F:OnToggle(function(enabled)
    if not enabled then
      selected = nil
      target = nil
      nudge = false
    end
    F:Try("mention pulse", updatePulses)
    for view, spec in pairs(views) do
      if alive(view) then
        if enabled and nil == rawget(view, "m_BRTNWChatFilter") then
          F:Try("build chips", build, view, spec)
        end
        highlight(view)
        showChips(view)
        view.m_BRTNWChatFilterSeen = nil
        if not enabled then
          F:Try("recruit lines", hideRecruitLines, view)
        end
        F:Try("chat layout", applyLayout, view, enabled)
        F:Try("refresh chat", view.OnChatUpdate, view)
      else
        views[view] = nil
      end
    end
  end)

  local MENTION_ROWS = {
    {pref = MENTION_PULSE, label = "Pulse Chat On @Mention",
      tip = "When someone tags you or everyone, or sends you a DM, that channel's label on the HUD chat pulses until you read it. Needs HUD Chat Channels."},
    {pref = MENTION_HIDE, label = "Hide @Mention Popup",
      tip = "Hides the game's popup for tags and DMs in channels that have a label on the HUD chat. Other channels keep the popup. Needs HUD Chat Channels."},
    {pref = MENTION_SOUND, label = "Play Sound @Mention",
      tip = "Plays a short sound when someone tags you or everyone, or sends you a DM, in a channel that has a label on the HUD chat and is not open. Needs HUD Chat Channels."}
  }
  local MentionRow = nil

  local function mentionRowClass()
    if nil == MentionRow then
      MentionRow = class("BRTNWChatMentionRow", BaseUI)
      function MentionRow:OnInit()
        self:AddButtonListener(self.btn, function()
          self.onToggle()
        end)
        self:AddButtonListener(self.tipsBtn, function()
          CommonTipController:ShowCommonTips(self.tip)
        end)
      end
    end
    return MentionRow
  end

  local function buildTab(host)
    local rows = {}

    local function mark()
      for _, row in ipairs(rows) do
        local on = mentionOption(row.pref)
        row.close:SetActive(not on)
        row.open:SetActive(on)
      end
    end

    for i, info in ipairs(MENTION_ROWS) do
      local row = host.view:CreateUI("SettingSwitchItem", host.object, nil, mentionRowClass())
      if nil == row then
        error("SettingSwitchItem prefab is not available")
      end
      local rect = row.m_GameObject:GetComponent(kit().rectType)
      rect.anchorMin = Vector2.New(0.5, 1)
      rect.anchorMax = Vector2.New(0.5, 1)
      rect.pivot = Vector2.New(0.5, 1)
      rect.anchoredPosition = Vector2.New(1 == i % 2 and -397 or 397, -8 - (i - 1) // 2 * 96)
      local group = row.m_GameObject:GetComponent(kit().groupType)
      if nil ~= group then
        group.alpha = 1
      end
      row.text.text = info.label
      row.tip = info.tip
      row.pref = info.pref
      row.defaultIconObj:SetActive(false)
      row.tipsBtnObj:SetActive(true)
      function row.onToggle()
        local on = not mentionOption(info.pref)
        mentionOptions[info.pref] = on
        local prefs = UnityEngine.PlayerPrefs
        prefs.SetInt(info.pref, on and 1 or 0)
        prefs.Save()
        mark()
        F:Try("mention pulse", updatePulses)
      end
      rows[i] = row
    end
    mark()
    host.rect.sizeDelta = Vector2.New(0, 16 + (#MENTION_ROWS + 1) // 2 * 96)
    return {Show = mark}
  end

  BRTNW.OptionTabs = BRTNW.OptionTabs or {}
  table.insert(BRTNW.OptionTabs, {feature = "chat_channel_filter", label = "Chat", build = buildTab})
end, {mobileDefaultOff = true})
