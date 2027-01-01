BRTNW.Define("compact_legend_cup_button", function(F)
  local buttons = setmetatable({}, {__mode = "k"})

  local function apply(self, functionData)
    local functionConfig = FunctionTableConfig[self.functionData.m_FunctionId]
    self.EffectPlayerPlayGroup = function()
    end
    self:StopAllEffect()
    if functionData.m_FunctionId == FunctionEnum.NewWorldCup or functionConfig.Icon == "icon_zhujiemian_legendcup" then
      self.BRTNWApplyCupScale = function(instance)
        instance:SetLocalScale(0.5, 0.5, 1)
      end
      self.AnimPlayerListResetAll = function(instance)
        BaseUI.AnimPlayerListResetAll(instance)
        instance:BRTNWApplyCupScale()
      end
      self:BRTNWApplyCupScale()
    else
      if self.BRTNWApplyCupScale then
        self:SetLocalScale(1, 1, 1)
      end
      self.AnimPlayerListResetAll = nil
      self.BRTNWApplyCupScale = nil
    end
  end

  local function restore(self)
    if rawget(self, "BRTNWApplyCupScale") then
      self:SetLocalScale(1, 1, 1)
    end
    self.AnimPlayerListResetAll = nil
    self.BRTNWApplyCupScale = nil
    self.EffectPlayerPlayGroup = nil
    self:Refresh()
  end

  F:OnModule("MainGame/UI/Module/UpperRight/View/Function/FunctionBtn", function(FunctionBtn)
    F:After(FunctionBtn, "SetData", function(results, self)
      buttons[self] = true
    end, {always = true})
    F:After(FunctionBtn, "SetData", function(results, self, functionData)
      apply(self, functionData)
    end)
  end)

  F:OnToggle(function(enabled)
    for button in pairs(buttons) do
      local ok, err = pcall(function()
        if enabled then
          apply(button, button.functionData)
        else
          restore(button)
        end
      end)
      if not ok then
        BRTNW.Log("FEATURE_TOGGLE_FAILED compact_legend_cup_button " .. tostring(err))
      end
    end
  end)
end)
