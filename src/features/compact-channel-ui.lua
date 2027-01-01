BRTNW.Define("compact_channel_ui", function(F)
  local radars = setmetatable({}, {__mode = "k"})

  F:OnModule("MainGame/UI/Module/UpperRight/View/Radar/RadarView", function(RadarView)
    local GameObject_Instantiate = UnityEngine.GameObject.Instantiate
    local GameObject_Destroy = UnityEngine.GameObject.Destroy
    local RectTransformType = typeof(UnityEngine.RectTransform)
    local SGTextType = typeof(SGEngine.UI.SGText)
    local string_format = string.format

    local function rects(self)
      return {
        text = self.txtName.rectTransform,
        button = self.gamelinebtn.gameObject:GetComponent(RectTransformType),
        name = self.gamelinebtn.transform.parent:GetComponent(RectTransformType),
        icon = self.gameLineIcon.gameObject:GetComponent(RectTransformType),
        arrow = self.gameLineArrow.transform:GetComponent(RectTransformType)
      }
    end

    local function applyLayout(self)
      local r = rects(self)
      local rowHeight = r.text.sizeDelta.y
      local rowOffset = rowHeight * 0.5
      r.button.sizeDelta = Vector2.New(r.button.sizeDelta.x, rowHeight * 2)
      r.name.sizeDelta = Vector2.New(r.name.sizeDelta.x, rowHeight * 2)
      r.text.anchoredPosition = Vector2.New(r.text.anchoredPosition.x, rowOffset)
      self.gameLineText.rectTransform.anchoredPosition = Vector2.New(r.text.anchoredPosition.x, -rowOffset)
      r.icon.anchoredPosition = Vector2.New(r.icon.anchoredPosition.x, -rowOffset)
      r.arrow.anchoredPosition = Vector2.New(r.arrow.anchoredPosition.x, -rowOffset)
    end

    local function restoreLayout(self)
      local saved = self.m_BRTNWNativeLayout
      local r = rects(self)
      r.text.anchoredPosition = saved.text
      r.button.sizeDelta = saved.button
      r.name.sizeDelta = saved.name
      r.icon.anchoredPosition = saved.icon
      r.arrow.anchoredPosition = saved.arrow
      self.gameLineText.gameObject:SetActive(false)
    end

    F:Before(RadarView, "OnInit", function(self)
      self.gameLineText = GameObject_Instantiate(self.txtName.gameObject, self.txtName.transform.parent):GetComponent(SGTextType)
      self.gameLineText.gameObject.name = "gameLineChannelName"
      self.gameLineText:SetLimitData(false, false, 1)
      self.gameLineText:SetIsRoll(false)
      self.gameLineText.gameObject:SetActive(false)
      local r = rects(self)
      self.m_BRTNWNativeLayout = {
        text = r.text.anchoredPosition,
        button = r.button.sizeDelta,
        name = r.name.sizeDelta,
        icon = r.icon.anchoredPosition,
        arrow = r.arrow.anchoredPosition
      }
      radars[self] = true
      if F.enabled then
        applyLayout(self)
      end
    end, {always = true})

    F:After(RadarView, "OnDestroy", function(results, self)
      radars[self] = nil
      if self.gameLineText ~= nil then
        GameObject_Destroy(self.gameLineText.gameObject)
        self.gameLineText = nil
      end
    end, {always = true})

    F:After(RadarView, "RefreshName", function(results, self)
      if self.gameLineText == nil then
        return
      end
      self.txtName.text = MapModel:GetCurMapName()
      if GameLineController:IsNeedShow() then
        self.gameLineText.gameObject:SetActive(true)
        local lineData = GameLineModel:GetCurLineData()
        if lineData.m_eLineType == PlaneType.PlaneType_PrivilegeCard then
          self.gameLineText.text = GameTextConfig.PrivilegeCardMapText8.Value
        else
          self.gameLineText.text = string_format("%d", lineData.m_iLineID)
        end
        local channelRect = self.gameLineText.rectTransform
        local channelWidth = self.gameLineText.preferredWidth
        local iconRect = self.gameLineIcon.gameObject:GetComponent(RectTransformType)
        local arrowRect = self.gameLineArrow.transform:GetComponent(RectTransformType)
        local iconWidth = iconRect.sizeDelta.x
        local arrowWidth = arrowRect.sizeDelta.x
        local groupGap = iconWidth * 0.5
        local groupWidth = iconWidth + groupGap + channelWidth + groupGap + arrowWidth
        local groupLeft = -groupWidth * 0.5
        local channelY = channelRect.anchoredPosition.y
        channelRect.sizeDelta = Vector2.New(channelWidth, channelRect.sizeDelta.y)
        iconRect.anchoredPosition = Vector2.New(groupLeft + iconWidth * 0.5, channelY)
        channelRect.anchoredPosition = Vector2.New(groupLeft + iconWidth + groupGap + channelWidth * channelRect.pivot.x, channelY)
        arrowRect.anchoredPosition = Vector2.New(groupLeft + iconWidth + groupGap + channelWidth + groupGap + arrowWidth * 0.5, channelY)
      else
        self.gameLineText.gameObject:SetActive(false)
      end
    end)

    F:OnToggle(function(enabled)
      for radar in pairs(radars) do
        local ok, err = pcall(function()
          if enabled then
            applyLayout(radar)
          else
            restoreLayout(radar)
          end
          radar:RefreshName()
        end)
        if not ok then
          BRTNW.Log("FEATURE_TOGGLE_FAILED compact_channel_ui " .. tostring(err))
        end
      end
    end)
  end)
end)
