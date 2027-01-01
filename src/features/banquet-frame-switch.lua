BRTNW.Define("banquet_frame_switch", function(F)
  local showDefault = false
  local frames = setmetatable({}, {__mode = "k"})
  local panels = setmetatable({}, {__mode = "k"})

  local function rectOf(go)
    return go:GetComponent(typeof(UnityEngine.RectTransform))
  end

  local function alive(view)
    return nil ~= view and not is_nil(view.m_GameObject)
  end

  local function openFrame()
    for frame, isOpen in pairs(frames) do
      if not alive(frame) then
        frames[frame] = nil
      elseif isOpen then
        return frame
      end
    end
    return nil
  end

  local function livePanel()
    for panel in pairs(panels) do
      if alive(panel) then
        return panel
      end
      panels[panel] = nil
    end
    return nil
  end

  local function glyphHeight(frame)
    local glyph = frame.btnSwitch.transform:Find("TweenRoot/zjm_0022")
    if nil == glyph then
      error("collapse button layout changed")
    end
    return rectOf(glyph.gameObject).sizeDelta.y
  end

  local function panelSpot(panel, size)
    local parent = panel.txtSubCountDown.transform.parent
    local boxes = panel.txtExpTitle.transform.parent
    local outer = boxes.parent
    if outer.parent ~= parent then
      error("banquet panel layout changed")
    end
    local right, bottom
    for i = 1, boxes.childCount do
      local r = rectOf(boxes:GetChild(i - 1).gameObject)
      local edge = r.anchoredPosition.x + r.sizeDelta.x / 2
      local low = r.anchoredPosition.y - r.sizeDelta.y / 2
      right = math.max(right or edge, edge)
      bottom = math.min(bottom or low, low)
    end
    if nil == right then
      error("banquet panel layout changed")
    end
    local boxesRect, outerRect = rectOf(boxes.gameObject), rectOf(outer.gameObject)
    local offsetX = boxesRect.anchoredPosition.x + outerRect.anchoredPosition.x
    local offsetY = boxesRect.anchoredPosition.y + outerRect.anchoredPosition.y
    return parent, offsetX + right + 8 + size.x / 2, offsetY + bottom + size.y / 2
  end

  local function panelButtonWorld(panel, go)
    local rect = panel.m_RectTransform
    local home = rawget(panel, "m_BRTNWBanquetHome")
    if nil ~= home then
      rect:SetAnchorPosition(home.x, home.y)
    end
    local x, y, z = SGEngine.Core.ForLuaUtility.GetPosition(go.transform, nil, nil, nil)
    if nil ~= home then
      rect:SetAnchorPosition(-10000, -10000)
    end
    return x, y, z
  end

  local function cloneButton(frame, parent, onClick)
    local go = UnityEngine.GameObject.Instantiate(frame.btnSwitch.gameObject)
    go.name = "BRTNW_BanquetSwitch"
    go.transform:SetParent(parent, false)
    local button = go:GetComponent(typeof(UnityEngine.UI.Button))
    local tweenRoot = go.transform:Find("TweenRoot")
    local arrow = go.transform:Find("TweenRoot/zjm_0022")
    if nil == button or nil == tweenRoot or nil == arrow then
      UnityEngine.GameObject.Destroy(go)
      error("collapse button layout changed")
    end
    button.onClick:RemoveAllListeners()
    arrow.gameObject:SetActive(false)
    button.onClick:AddListener(function()
      onClick()
      AudioManager.PlayUISound(AudioConst.k_UISoundTypeMap.CommonClick)
    end)
    return go, tweenRoot
  end

  local function addIcon(source, tweenRoot)
    local icon = UnityEngine.GameObject.Instantiate(source.gameObject)
    icon.transform:SetParent(tweenRoot, false)
    icon:SetActive(true)
    local rect = rectOf(icon)
    rect.anchorMin = Vector2.New(0.5, 0.5)
    rect.anchorMax = Vector2.New(0.5, 0.5)
    rect.anchoredPosition = Vector2.New(0, 0)
    return icon, rect
  end

  local function fitEmblem(icon, rect, height)
    local minX, minY, maxX, maxY
    local t = icon.transform
    for i = 1, t.childCount do
      local child = rectOf(t:GetChild(i - 1).gameObject)
      local p, s = child.anchoredPosition, child.sizeDelta
      minX = math.min(minX or math.huge, p.x - s.x / 2)
      maxX = math.max(maxX or -math.huge, p.x + s.x / 2)
      minY = math.min(minY or math.huge, p.y - s.y / 2)
      maxY = math.max(maxY or -math.huge, p.y + s.y / 2)
    end
    if nil == minX or maxX <= minX or maxY <= minY then
      error("banquet emblem layout changed")
    end
    local scale = height / math.max(maxX - minX, maxY - minY)
    t:SetLocalScale(scale, scale, scale)
    rect.anchoredPosition = Vector2.New(-(minX + maxX) / 2 * scale, -(minY + maxY) / 2 * scale)
  end

  local function dropFrameButton(frame)
    local go = rawget(frame, "m_BRTNWBanquetSwitch")
    frame.m_BRTNWBanquetSwitch = nil
    if nil ~= go and not is_nil(go) then
      UnityEngine.GameObject.Destroy(go)
    end
  end

  local refresh

  local function buildFrameButton(frame)
    local go = rawget(frame, "m_BRTNWBanquetSwitch")
    if nil ~= go and not is_nil(go) then
      return true
    end
    local panel = livePanel()
    local source = panel and rawget(panel, "m_BRTNWBanquetSwitch")
    if nil == source or is_nil(source) then
      return false
    end
    local emblem = panel.txtTopic.transform.parent:Find("整体缩小80%")
    if nil == emblem then
      error("banquet emblem not found")
    end
    local x, y, z = panelButtonWorld(panel, source)
    local tweenRoot
    go, tweenRoot = cloneButton(frame, frame.m_Transform, function()
      F:Guard("switch to banquet", function()
        if showDefault then
          showDefault = false
          local guild = CONST.Operate.k_LeftFunctionVisibleType.Guild
          if true == OperateModel.leftFunctionVisibleDic[guild] then
            OperateModel:SetLeftFunctionVisible(guild, false)
          end
          refresh()
        end
      end)
    end)
    local rect = frame.m_RectTransform
    local shown = rect.anchoredPosition
    rect:SetAnchorPosition(0, 0)
    SGEngine.Core.ForLuaUtility.SetPosition(go, x, y, z)
    rect:SetAnchorPosition(shown.x, shown.y)
    local icon, iconRect = addIcon(emblem, tweenRoot)
    fitEmblem(icon, iconRect, glyphHeight(frame))
    go:SetActive(true)
    frame.m_BRTNWBanquetSwitch = go
    return true
  end

  local function showFrame()
    local guild = CONST.Operate.k_LeftFunctionVisibleType.Guild
    local frame = openFrame()
    if showDefault or nil == frame or false ~= OperateModel.leftFunctionVisibleDic[guild] then
      return
    end
    local ok, built = F:Try("frame button", buildFrameButton, frame)
    if not ok or not built then
      return
    end
    showDefault = true
    OperateModel:SetLeftFunctionVisible(guild, true)
    refresh()
  end

  local function buildPanelButton(panel, frame)
    local container = frame.btnSwitch.transform.parent
    local flag = container:Find("CommonTabGroup/Team/selfBtn/TweenRoot/zjm_0024") or container:Find("CommonTabGroup/Team/selfBtn/TweenRoot/Off/zjm_0024")
    if nil == flag then
      error("party tab icon not found")
    end
    local size = rectOf(frame.btnSwitch.gameObject).sizeDelta
    local parent, x, y = panelSpot(panel, size)
    local go, tweenRoot = cloneButton(frame, parent, function()
      F:Guard("switch to frame", showFrame)
    end)
    local rect = rectOf(go)
    rect.anchorMin = Vector2.New(0.5, 0.5)
    rect.anchorMax = Vector2.New(0.5, 0.5)
    rect.pivot = Vector2.New(0.5, 0.5)
    rect.anchoredPosition = Vector2.New(x, y)
    addIcon(flag, tweenRoot)
    panel.m_BRTNWBanquetSwitch = go
    return go
  end

  local function panelButton(panel)
    local go = rawget(panel, "m_BRTNWBanquetSwitch")
    if nil ~= go and is_nil(go) then
      go = nil
      panel.m_BRTNWBanquetSwitch = nil
    end
    local frame = openFrame()
    if nil == go and F.enabled and nil ~= frame then
      go = buildPanelButton(panel, frame)
    end
    if nil ~= go then
      go:SetActive(F.enabled and nil ~= frame)
    end
  end

  local function place(panel)
    local rect = panel.m_RectTransform
    local home = rawget(panel, "m_BRTNWBanquetHome")
    if showDefault and F.enabled then
      if nil == home then
        local p = rect.anchoredPosition
        panel.m_BRTNWBanquetHome = {x = p.x, y = p.y}
        rect:SetAnchorPosition(-10000, -10000)
      end
    elseif nil ~= home then
      panel.m_BRTNWBanquetHome = nil
      rect:SetAnchorPosition(home.x, home.y)
    end
  end

  refresh = function()
    for panel in pairs(panels) do
      if alive(panel) then
        place(panel)
        F:Try("panel button", panelButton, panel)
      else
        panels[panel] = nil
      end
    end
    for frame, isOpen in pairs(frames) do
      if not alive(frame) then
        frames[frame] = nil
      elseif showDefault and F.enabled and isOpen then
        F:Try("frame button", buildFrameButton, frame)
      elseif not showDefault then
        dropFrameButton(frame)
      end
    end
  end

  F:OnModule("MainGame/UI/Module/LeftLayout/View/LeftFunctionView", function(View)
    F:After(View, "OnOpen", function(results, self)
      frames[self] = true
      refresh()
    end, {always = true})
    F:After(View, "OnClose", function(results, self)
      frames[self] = false
      refresh()
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/GuildBanquet/View/Component/BanquetProgressComponent", function(Panel)
    F:After(Panel, "OnOpen", function(results, self)
      panels[self] = true
      self.m_BRTNWBanquetHome = nil
      refresh()
    end, {always = true})
    F:After(Panel, "OnClose", function(results, self)
      panels[self] = nil
      local home = rawget(self, "m_BRTNWBanquetHome")
      if nil ~= home then
        self.m_BRTNWBanquetHome = nil
        self.m_RectTransform:SetAnchorPosition(home.x, home.y)
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/GuildBanquet/Controller/GuildBanquetController", function(Controller)
    F:After(Controller, "CloseGuildBanquetView", function(results, self)
      if showDefault then
        showDefault = false
        refresh()
      end
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/Main/View/MainView_PC", function(View)
    F:Expect(View.GetStateUIUrlList, "GetStateUIUrlList")
    F:Wrap(View, "ChangeCurState", function(original)
      local urls = BRTNW.Upvalue(View.GetStateUIUrlList, "StateUIUrl")
      if type(urls) ~= "table" or type(urls[MainViewState.Banquet]) ~= "table" then
        error("MainView_PC state table changed")
      end
      local function banquetList()
        local native = urls[MainViewState.Banquet]
        if MainModel.curState ~= MainViewState.Banquet or table.contains(native, "LeftFunctionView_PC") then
          return nil
        end
        local list = {}
        for _, url in ipairs(native) do
          list[#list + 1] = url
          if "BarRoot_PC" == url then
            list[#list + 1] = "LeftFunctionView_PC"
          end
        end
        if #list == #native then
          return nil
        end
        return list
      end
      return function(self, ...)
        local ok, list = F:Try("banquet state list", banquetList)
        if not ok or nil == list then
          return original(self, ...)
        end
        return BRTNW.With(urls, MainViewState.Banquet, list, original, self, ...)
      end
    end)
  end)

  F:OnToggle(function(enabled)
    if not enabled and showDefault then
      showDefault = false
      local guild = CONST.Operate.k_LeftFunctionVisibleType.Guild
      if true == OperateModel.leftFunctionVisibleDic[guild] then
        OperateModel:SetLeftFunctionVisible(guild, false)
      end
    end
    refresh()
  end)
end)
