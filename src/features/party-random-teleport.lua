BRTNW.Define("party_random_teleport", function(F)
  F:OnModule("MainGame/UI/Module/Map/View/MapAreaPanel", function(MapAreaPanel)
local k_table_isNilOrEmpty = table.isNilOrEmpty
local GameObject_Instantiate = UnityEngine.GameObject.Instantiate
local GameObject_Destroy = UnityEngine.GameObject.Destroy
local UnityEngine_RectTransformType = typeof(UnityEngine.RectTransform)
local SGEngine_UI_SGImageType = typeof(SGEngine.UI.SGImage)
local SGEngine_UI_SGButtonType = typeof(SGEngine.UI.SGButton)
local k_BRTNWGiantFlyItemID = 1010017
local k_BRTNWGiantFlyIcon = "icon_item_jdcycb_01"
local k_BRTNWGiantFlyName = "BRTNW_GiantFlyWing"
local k_BRTNWGiantFlyIconChild = "TweenRoot/icon_item_cycb_01"
local k_BRTNWGiantFlyOffsetX = -112

function MapAreaPanel:InitBRTNWGiantFlyButton()
  if nil ~= self.m_BRTNWGiantFlyObject or nil == self.jumpbtn then
    return
  end
  local sourceObject = self.jumpbtn.gameObject
  if nil == sourceObject then
    return
  end
  local buttonObject = GameObject_Instantiate(sourceObject, sourceObject.transform.parent)
  if nil == buttonObject then
    return
  end
  buttonObject.name = k_BRTNWGiantFlyName
  local sourceTransform = sourceObject:GetComponent(UnityEngine_RectTransformType)
  local buttonTransform = buttonObject:GetComponent(UnityEngine_RectTransformType)
  if nil ~= sourceTransform and nil ~= buttonTransform then
    local sourcePosition = sourceTransform.anchoredPosition
    buttonTransform.anchoredPosition = Vector2.New(sourcePosition.x + k_BRTNWGiantFlyOffsetX, sourcePosition.y)
  end
  local iconTransform = buttonObject.transform:Find(k_BRTNWGiantFlyIconChild)
  if nil ~= iconTransform then
    local iconImage = iconTransform:GetComponent(SGEngine_UI_SGImageType)
    if nil ~= iconImage then
      self:SetImage(iconImage, k_BRTNWGiantFlyIcon)
    end
  end
  local button = buttonObject:GetComponent(SGEngine_UI_SGButtonType)
  if nil == button then
    GameObject_Destroy(buttonObject)
    return
  end
  self:AddButtonListener(button, function()
    self:UseBRTNWGiantFlyItem()
  end, 0.5)
  self.m_BRTNWGiantFlyObject = buttonObject
end

function MapAreaPanel:UseBRTNWGiantFlyItem()
  if MapController:IsCopilotRide(true) then
    return
  end
  local hero = XHObjectManager.GetHero()
  if XHMoveManager.IsJumping(hero) then
    AlertController.ShowTipsByConfigID(100039)
    return
  end
  local itemData = BagMainModel:GetFirstItemByConfigID(k_BRTNWGiantFlyItemID)
  if k_table_isNilOrEmpty(itemData) then
    AlertController.ShowTipsByConfigID(20)
    return
  end
  local commonItem = BagTipsModel:GetCommonItemData(CONST.BagTips.BagTipsEnum.QuickUse, itemData.item_id, itemData)
  if nil == commonItem then
    return
  end
  if commonItem.num < 0 then
    AlertController.ShowTipsByConfigID(20)
    return
  end
  if not BagMainModel:HaveEnoughLevel(commonItem.configID) then
    AlertController.ShowTipsByConfigID(100004)
    return
  end
  BagMainController:UseItemByType(commonItem, 0)
end

    local panels = setmetatable({}, {__mode = "k"})

    F:After(MapAreaPanel, "BindUIEvent", function(results, self)
      self:InitBRTNWGiantFlyButton()
      panels[self] = true
    end)

    F:OnToggle(function(enabled)
      for panel in pairs(panels) do
        if nil ~= panel.m_BRTNWGiantFlyObject then
          panel.m_BRTNWGiantFlyObject:SetActive(enabled)
        end
      end
    end)
    F:Before(MapAreaPanel, "OnDestroy", function(self)
  if nil ~= self.m_BRTNWGiantFlyObject then
    GameObject_Destroy(self.m_BRTNWGiantFlyObject)
    self.m_BRTNWGiantFlyObject = nil
  end
    end, {always = true})
  end)
end)
