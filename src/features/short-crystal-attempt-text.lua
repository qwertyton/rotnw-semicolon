BRTNW.Define("short_crystal_attempt_text", function(F)
  local function guaranteeTexts()
    return GameTextConfig.EngineText24.Value, GameTextConfig.EngineText27.Value
  end

  F:OnModule("MainGame/UI/Module/TalentNew/View/TalentNewCompoundView", function(View)
    F:Wrap(View, "RefreshCompoundOneItem", function(original)
      return function(self, ...)
        local ok, guarantee, superGuarantee = F:Try("RefreshCompoundOneItem", guaranteeTexts)
        if not ok then
          return original(self, ...)
        end
        local format = StringUtil.Format
        local function shortFormat(text, ...)
          if text == guarantee or text == superGuarantee then
            text = "Guarantee: {0} attempts"
          end
          return format(text, ...)
        end
        return BRTNW.With(StringUtil, "Format", shortFormat, original, self, ...)
      end
    end)
  end)
end)
