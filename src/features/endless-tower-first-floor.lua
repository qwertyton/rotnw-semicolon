BRTNW.Define("infinity_tower_first_floor", function(F)
  local views = setmetatable({}, {__mode = "k"})

  F:OnModule("MainGame/UI/Module/InfinityTower/View/InfinityTowerView", function(InfinityTowerView)
    local GameObject_Instantiate = UnityEngine.GameObject.Instantiate
    local RectTransformType = typeof(UnityEngine.RectTransform)
    local SGButtonType = typeof(SGEngine.UI.SGButton)
    local SGTextType = typeof(SGEngine.UI.SGText)
    local k_FirstFloor = 1
    local k_BottomMargin = 100
    local k_ArrowOffsetY = 12
    local k_LabelOffsetY = -32

    local function moveToFirstFloor(self)
      if self.loopScrollRect == nil then
        return
      end
      InfinityTowerModel:SetSelectTowerLevel(k_FirstFloor + 1)
      self.loopScrollRect:MovePanelToItemIndex(k_FirstFloor)
    end

    F:After(InfinityTowerView, "OnInit", function(results, self)
      if self.btnAward.gameObject:GetComponent(SGButtonType) == nil then
        error("btnAward has no SGButton")
      end
      local towerRect = self.loopScroll.gameObject:GetComponent(RectTransformType)
      local buttonObject = GameObject_Instantiate(self.btnAward.gameObject, towerRect.parent)
      buttonObject.name = "BRTNWFirstFloorButton"
      local buttonRect = buttonObject:GetComponent(RectTransformType)
      buttonRect.anchorMin = Vector2.New(0.5, 0.5)
      buttonRect.anchorMax = Vector2.New(0.5, 0.5)
      buttonRect.pivot = Vector2.New(0.5, 0.5)
      buttonRect.anchoredPosition = Vector2.New(
        towerRect.anchoredPosition.x - towerRect.sizeDelta.x * 0.5 - buttonRect.sizeDelta.x * 0.5,
        towerRect.anchoredPosition.y - towerRect.sizeDelta.y * 0.5 + k_BottomMargin)
      local arrowRect = buttonRect:Find("TweenRoot"):GetComponent(RectTransformType)
      arrowRect.anchoredPosition = Vector2.New(0, k_ArrowOffsetY)
      arrowRect:SetLocalRotation(0, 0, -90)
      local label = GameObject_Instantiate(self.txtRecord.gameObject, buttonRect):GetComponent(SGTextType)
      label.gameObject.name = "BRTNWFirstFloorLabel"
      local labelRect = label.rectTransform
      labelRect.anchorMin = Vector2.New(0.5, 0.5)
      labelRect.anchorMax = Vector2.New(0.5, 0.5)
      labelRect.pivot = Vector2.New(0.5, 0.5)
      labelRect.anchoredPosition = Vector2.New(0, k_LabelOffsetY)
      label.alignment = UnityEngine.TextAnchor.MiddleCenter
      label.text = StringUtil.Format(GameTextConfig.InfinityTowerText3.Value, k_FirstFloor)
      self.m_BRTNWFirstFloorButton = buttonObject
      self:AddButtonListener(buttonObject:GetComponent(SGButtonType), function()
        if F.enabled then
          moveToFirstFloor(self)
        end
      end)
      buttonObject:SetActive(F.enabled)
      views[self] = true
    end, {always = true})

    F:OnToggle(function(enabled)
      for view in pairs(views) do
        if view.m_BRTNWFirstFloorButton ~= nil then
          view.m_BRTNWFirstFloorButton:SetActive(enabled)
        end
      end
    end)
  end)
end)
