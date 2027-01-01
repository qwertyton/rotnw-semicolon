BRTNW.Define("suppress_raid_popup_in_combat", function(F)
  local function heroFighting()
    local hero = ObjectManager.m_Hero
    return nil ~= hero and XHFightStateManager.IsFighting(hero)
  end

  F:OnModule("MainGame/UI/Module/Troop/Controller/TroopController", function(TroopController)
    F:Wrap(TroopController, "OpenShotCutView", function(original)
      return function(self, ...)
        local ok, fighting = F:Try("OpenShotCutView", heroFighting)
        if not ok or not fighting then
          return original(self, ...)
        end
        local isActive = UIManager.IsActive
        local function shotCutAlreadyOpen(assetKey, ...)
          if assetKey == Window.TeamShotCutView then
            return true
          end
          return isActive(assetKey, ...)
        end
        return BRTNW.With(UIManager, "IsActive", shotCutAlreadyOpen, original, self, ...)
      end
    end)
  end)
end)
