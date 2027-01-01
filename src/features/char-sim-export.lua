BRTNW.Define("char_sim_export", function(F)
  F:OnModule("MainGame/UI/Module/RoleInfo/View/RoleInfoInformationView", function(RoleInfoInformationView)
    local UnityEngine_GUIUtility = UnityEngine.GUIUtility

    local views = setmetatable({}, {__mode = "k"})

    local function exportButton(view)
      local copyButton = view.copyIDBtn
      return copyButton and copyButton.transform.parent:Find("btnBRTNWExport")
    end

    F:After(RoleInfoInformationView, "OnInit", function(results, self)
  local function brtnwExport(relicRequest, attributeSources)
  local exportOk, exportJson, exportSummary = pcall(function()
    local budget = 400000
    local skippedObjects = 0
    local function plain(value, depth, seen)
      local valueType = type(value)
      if "number" == valueType then
        if "integer" == math.type(value) then
          if value >= 100000000000000 or value <= -100000000000000 then
            return tostring(value)
          end
          return value
        end
        if value ~= value or value == math.huge or value == -math.huge then
          return tostring(value)
        end
        return value
      elseif "string" == valueType or "boolean" == valueType then
        return value
      elseif "table" ~= valueType then
        return nil
      end
      if nil ~= getmetatable(value) then
        skippedObjects = skippedObjects + 1
        return "<object>"
      end
      if seen[value] then
        return "<cycle>"
      end
      if depth > 24 then
        return "<depth>"
      end
      budget = budget - 1
      if budget < 0 then
        return "<budget>"
      end
      seen[value] = true
      local count = 0
      local maxIndex = 0
      local isArray = true
      for key in pairs(value) do
        count = count + 1
        if "integer" == math.type(key) and key > 0 then
          if key > maxIndex then
            maxIndex = key
          end
        else
          isArray = false
        end
      end
      local result = {}
      if isArray and maxIndex == count then
        for index = 1, count do
          result[index] = plain(value[index], depth + 1, seen)
        end
      else
        for key, item in pairs(value) do
          result[tostring(key)] = plain(item, depth + 1, seen)
        end
      end
      seen[value] = nil
      return result
    end
    local function copy(value)
      return plain(value, 0, {})
    end
    local function id64(value)
      if nil == value then
        return nil
      end
      return tostring(value)
    end
    local function byField(field)
      return function(left, right)
        return (left[field] or 0) < (right[field] or 0)
      end
    end
    local payload = {
      marker = "__BRTNW_CHARACTER_EXPORT_V1__",
      schemaVersion = 8,
      client = ("TW" == GameSettings.RegionTag) and "HMT" or GameSettings.RegionTag,
      capturedAt = os.time(),
      relicPageRequest = relicRequest,
      sections = {}
    }
    local hero = XHObjectManager.GetHero()
    local function run(name, builder)
      local ok, result = pcall(builder)
      if ok then
        payload[name] = result
        payload.sections[#payload.sections + 1] = {name = name, status = "ok"}
      else
        payload.sections[#payload.sections + 1] = {name = name, status = "error", error = tostring(result)}
      end
    end
    run("character", function()
      local playerData = RoleInfoModel.playerData
      return {
        jobId = playerData.jobData.jobId,
        gender = playerData.gender,
        baseLevel = playerData.baseExpData.currentLevel,
        jobLevel = playerData.jobExpData.currentLevel,
        honor = playerData.honor,
        schoolId = RoleInfoModel.schoolID,
        unspentQualityPoints = RoleInfoModel.serverPoint
      }
    end)
    run("context", function()
      if nil == hero or nil == hero.m_AttrComponent then
        return {heroReady = false}
      end
      local attr = hero.m_AttrComponent
      local function weaponSize(weaponType)
        local row = BodyRestraintConfig[weaponType]
        if nil == row then
          return nil
        end
        return {small = row.BodySmall, medium = row.BodyNormal, large = row.BodyBig}
      end
      return {
        heroReady = true,
        jobType = attr:GetJobType(true),
        jobTypeCurrent = attr:GetJobType(),
        weaponId = attr:GetWeaponID(true),
        weaponType = attr:GetWeaponType(true),
        weaponTypeCurrent = attr:GetWeaponType(),
        weaponSize = weaponSize(attr:GetWeaponType(true)),
        weaponSizeCurrent = weaponSize(attr:GetWeaponType()),
        offHandWeaponId = attr:GetOffHandWeaponID(true),
        offHandWeaponType = attr:GetOffHandWeaponType(true),
        offHandWeaponTypeCurrent = attr:GetOffHandWeaponType(),
        attackElement = attr:GetAttackElementsType(),
        defenseElement = attr:GetDefenseElementsType(),
        sceneId = XHBattleBridge.GetCurrentSceneID(),
        sceneBattleType = XHSceneTableManager:GetSceneBattleType(),
        serverExpLevel = ServerLevelModel.m_ExpLevel,
        serverLimitLevel = ServerLevelModel.m_LimitLevel,
        battleTime = XHBattleMain:GetTime()
      }
    end)
    run("attributes", function()
      if nil == hero or nil == hero.m_AttrComponent then
        return nil
      end
      local names = {}
      for name, attrId in pairs(XHAttrType) do
        if "integer" == math.type(attrId) then
          names[attrId] = name
        end
      end
      local list = {}
      for attrId, value in pairs(hero.m_AttrComponent:GetAttrDict()) do
        list[#list + 1] = {id = attrId, name = names[attrId], value = copy(value)}
      end
      table.sort(list, byField("id"))
      return list
    end)
    run("combatPower", function()
      return {
        total = FightSystemModel:GetTotalCombatPower(),
        historyTop = FightSystemModel:GetHistoryHighestCombatPower(),
        modules = copy(FightSystemModel._fightSystemDict),
        equipParts = copy(FightSystemModel._equipCombatPower)
      }
    end)
    run("buffs", function()
      if nil == hero or nil == hero.m_BuffComponent then
        return nil
      end
      local list = {}
      for _, buff in pairs(hero.m_BuffComponent:GetBuffDict()) do
        local config = buff:GetConfig()
        local caster = buff:GetCasterUUID()
        list[#list + 1] = {
          id = buff:GetID(),
          kindId = config and config.KindID,
          level = buff:GetLevel(),
          stacks = buff:GetStackCount(),
          startTime = buff:GetStartTime(),
          duration = buff:GetDuration(),
          enabled = buff:IsEnable(),
          casterIsSelf = nil ~= caster and XHObjectManager.IsHeroUUID(caster) or false
        }
      end
      table.sort(list, byField("id"))
      return list
    end)
    run("skillCores", function()
      if nil == hero or nil == hero.m_XHSkillComponent then
        return nil
      end
      local component = hero.m_XHSkillComponent
      local function describe(kindId, core)
        local entry = {
          kindId = kindId,
          sourceType = core:GetSourceType(),
          originId = core:GetOriginID(),
          replaceId = core:GetReplaceID(),
          replaceType = core.m_ReplaceType,
          isCharge = core.m_IsChargeSkill,
          chargeTotalCount = core.m_ChargeTotalCount,
          chargeTotalTime = core.m_ChargeTotalTime,
          kindCdExtraRatio = core.m_KindCDExtraRatio,
          kindCdExtraValue = core.m_KindCDExtraValue,
          groupCdExtraRatio = core.m_GroupCDExtraRatio,
          groupCdExtraValue = core.m_GroupCDExtraValue,
          chantFixedExtraTime = core.m_ChantFixedExtraTime,
          chantFixedExtraRatio = core.m_ChantFixedExtraRatio,
          chantFloatExtraTime = core.m_ChantFloatExtraTime,
          chantFloatExtraRatio = core.m_ChantFloatExtraRatio,
          castSpeedExtraRatio = core.m_ExtraCastSpeedRatio,
          manaCostExtraRatio = core.m_ExtraManaCostRatio,
          manaCostExtraValue = core.m_ExtraManaCostValue,
          castRangeMaxExtraRatio = core.m_ExtraCastRangeMaxRatio,
          castRangeMaxExtraValue = core.m_ExtraCastRangeMaxValue,
          segmentActionExtraCount = core.m_ExtraSegmentActionCount,
          castDisperseTags = copy(core.m_ExtraCastDisperseTagList),
          specialCostExtraValue = copy(core.m_SpecialCostExtraValueDict),
          specialCostExtraRatio = copy(core.m_SpecialCostExtraRatioDict)
        }
        local config = core:GetCurrentConfig()
        if nil ~= config then
          entry.currentId = config.ID
          local cdOk, kindCd, groupCd = pcall(component.GetSkillCoreKindAndGroupCD, component, core:GetSourceType(), kindId, config)
          if cdOk then
            entry.computedKindCd = kindCd
            entry.computedGroupCd = groupCd
          end
          local chantOk, fixedChant, floatChant = pcall(XHSkillManager.GetSkillChantTime, hero, config, kindId)
          if chantOk then
            entry.computedChantFixed = fixedChant
            entry.computedChantFloat = floatChant
          end
        end
        return entry
      end
      local function collect(dict)
        local list = {}
        for kindId, core in pairs(dict or {}) do
          list[#list + 1] = describe(kindId, core)
        end
        table.sort(list, byField("kindId"))
        return list
      end
      local function describeAttack(core)
        if nil == core then
          return nil
        end
        return {
          sourceType = core:GetSourceType(),
          originId = core:GetOriginID(),
          replaceId = core:GetReplaceID(),
          castRangeMaxExtraRatio = core.m_ExtraCastRangeMaxRatio,
          castRangeMaxExtraValue = core.m_ExtraCastRangeMaxValue
        }
      end
      return {
        normal = collect(component.m_SkillCoreDict),
        transfigure = collect(component.m_TransfigureSkillCoreDict),
        temporary = collect(component.m_TemporarySkillCoreDict),
        attack = describeAttack(component.m_AttackCore),
        transfigureAttack = describeAttack(component.m_TransfigureAttackCore),
        isDisableOrigin = component.m_IsDisableOrigin
      }
    end)
    run("skills", function()
      local info = SkillUpModel:GetSkillUpInfo()
      local pages = {}
      for pageIndex, data in pairs(info.serverSkillMaps) do
        pages[#pages + 1] = {
          page = pageIndex,
          attackId = data.attackId,
          commonSkills = copy(data.commonSkillList),
          levelCommonSkills = copy(data.commonLevelSkillList),
          skillMap = copy(data.skillMap),
          extensions = copy(data.skillBuffList),
          cardSkills = copy(data.cardSkillList)
        }
      end
      table.sort(pages, byField("page"))
      local setting = SkillUpModel.skillSettingInfo
      local autoOk, autoOrder = pcall(setting.GetAutoSkillList, setting)
      return {
        currentPage = info.curPage,
        pages = pages,
        slotPages = copy(setting.settingsSkillList),
        autoPages = copy(setting.autoSkills),
        autoOrder = autoOk and copy(autoOrder) or nil,
        uniqueSkills = copy(UniqueSkillModel.uniqueSkillServerMap)
      }
    end)
    run("equipment", function()
      local slots = {}
      for slotId, itemData in pairs(BagMainModel:GetSlotInfo()) do
        local virtualOk, isVirtual = pcall(BagMainModel.IsVirtualEquip, BagMainModel, slotId, itemData)
        local entry = {
          slot = slotId,
          uuid = id64(itemData.uuid),
          itemId = itemData.item_id,
          virtual = virtualOk and isVirtual or nil
        }
        if not (virtualOk and isVirtual) then
          entry.item = copy(itemData.pbItem)
        end
        slots[#slots + 1] = entry
      end
      table.sort(slots, byField("slot"))
      local slotState = {}
      for slotId, slotData in pairs(BagMainModel.slotItemList) do
        local entry = {
          slot = slotId,
          level = slotData.level,
          failCount = slotData.failCount,
          attrs = copy(slotData.attrInfos)
        }
        local skyStar = slotData.newSkyStarData
        if nil ~= skyStar then
          entry.skyStar = copy(skyStar.baseData)
          entry.skyStarFight = skyStar.fight
        end
        slotState[#slotState + 1] = entry
      end
      table.sort(slotState, byField("slot"))
      local refine = BagRefineModel:GetBagResonanceServerData()
      return {
        slots = slots,
        slotState = slotState,
        strengthResonance = BagMainModel:GetStrengthResonance(),
        refineResonance = refine and refine.level,
        destroyStatus = copy(BagMainModel.slotDestroyInfo),
        extraDestroyStatus = copy(BagMainModel.slotExtraDestroyInfo),
        affixCounts = copy(BagMainModel.slotAffixesCountInfo),
        arrowType = copy(BagMainModel:GetArrowType()),
        arrowSlots = copy(BagMainModel.arrow_type_slots)
      }
    end)
    run("engine", function()
      local list = {}
      for slotIndex = 1, 5 do
        local itemData = TalentNewModel.TalentList[slotIndex]
        if nil ~= itemData then
          list[#list + 1] = {
            slot = slotIndex,
            uuid = id64(itemData.uuid),
            itemId = itemData.item_id,
            item = copy(itemData.pbItem)
          }
        end
      end
      return {slots = list, size = TalentNewModel.TalentListSize}
    end)
    run("relics", function()
      local result = {}
      local list = {}
      local group = AmuletModel.curSlotGroupData
      local bag = BagMainModel.pbBagContent
      if nil ~= group then
        result.source = "model"
        for _, amuletData in pairs(group.slotAmuletDataList) do
          local itemData = amuletData.itemData
          list[#list + 1] = {
            slot = amuletData.amuletCfg and amuletData.amuletCfg.AssemblyType,
            uuid = id64(itemData.uuid),
            itemId = itemData.item_id,
            item = copy(itemData.pbItem)
          }
        end
        result.pageAttributes = copy(group.suitAttrAttrData)
      elseif nil ~= bag then
        result.source = "loginBag"
        for _, pbItem in ipairs(bag.amulet_equips or {}) do
          list[#list + 1] = {uuid = id64(pbItem.uuid), itemId = pbItem.item_id, item = copy(pbItem)}
        end
      else
        result.source = "notLoaded"
      end
      table.sort(list, byField("slot"))
      result.items = list
      result.selectedPage = AmuletModel.curUseSlotGroupIndex
      if nil ~= bag then
        result.loginPage = bag.amulet_type
      end
      result.hasPageDict = nil ~= AmuletModel.slotGroupDataDict and nil ~= next(AmuletModel.slotGroupDataDict)
      local pages = {}
      for page, record in pairs(AmuletModel.slotGroupDataDict or {}) do
        local pageItems = {}
        for _, pbItem in ipairs(record.item_list or {}) do
          pageItems[#pageItems + 1] = {uuid = id64(pbItem.uuid), itemId = pbItem.item_id}
        end
        pages[#pages + 1] = {page = page, items = pageItems, pageAttributes = copy(record.pageAttributes)}
      end
      table.sort(pages, byField("page"))
      result.pages = pages
      return result
    end)
    run("ymirRelics", function()
      local list = {}
      for _, slot in ipairs(CONST.RelicsEquip.SlotIdList) do
        local itemData = RelicsEquipModel:GetSlotEquip(slot)
        if nil ~= itemData then
          list[#list + 1] = {
            slot = slot,
            uuid = id64(itemData.uuid),
            itemId = itemData.item_id,
            item = copy(itemData.pbItem)
          }
        end
      end
      return {
        items = list,
        spriteId = RelicsEquipModel:GetRelicsSpriteId(),
        wearSprite = RelicsEquipModel:IsWearSprite()
      }
    end)
    run("pets", function()
      local function slots(dict)
        local list = {}
        for pos, data in pairs(dict or {}) do
          list[#list + 1] = {pos = pos, data = copy(data)}
        end
        table.sort(list, byField("pos"))
        return list
      end
      local owned = {}
      for petId, info in pairs(PetMainModel.m_OwnPetInfoDataList or {}) do
        owned[#owned + 1] = {id = petId, data = copy(info.m_PetData)}
      end
      table.sort(owned, byField("id"))
      local handbook = HandBookPetModel.petHandbookInfo
      return {
        battle = slots(PetMainModel.m_PetInBattlePosList),
        assist = slots(PetMainModel.m_PetHelpBattlePosList),
        summonedPetId = PetMainModel.m_BattleSummonPet,
        ownedCount = #owned,
        owned = owned,
        handbookLoaded = nil ~= handbook and nil ~= next(handbook),
        handbook = copy(handbook)
      }
    end)
    run("collection", function()
      local items = {}
      local sets = {}
      for _, v in pairs(HomeCollectionModel.selfItemData or {}) do
        items[#items + 1] = copy(v)
      end
      for _, v in pairs(HomeCollectionModel.selfSetItemData or {}) do
        sets[#sets + 1] = copy(v)
      end
      return {loaded = #items > 0 or #sets > 0, items = items, sets = sets}
    end)
    run("guildTraining", function()
      local list = {}
      local info = SkillUpModel:GetGuildSkillInfo()
      for groupType, groups in pairs(info.skillList or {}) do
        for _, item in ipairs(groups) do
          if (item.level or 0) > 0 or (item.levelProgress or 0) > 0 then
            list[#list + 1] = {
              type = groupType,
              groupId = item.groupId,
              level = item.level,
              progress = item.levelProgress,
              addTarget = item.levelConfig and item.levelConfig.AddTarget
            }
          end
        end
      end
      table.sort(list, byField("groupId"))
      return {loaded = #list > 0, groups = list}
    end)
    run("mount", function()
      return {statMountId = CarrierModel.curApplyAttrCarrierId}
    end)
    run("wedding", function()
      return {level = WeddingAfterModel.weddingAfterData:GetWeddingLv()}
    end)
    run("luckyTreasure", function()
      local info = LuckyTreasureModel.m_luckyTreasureInfo
      if nil == info then
        return {loaded = false}
      end
      return {
        loaded = true,
        curPlanId = info.cur_plan_id,
        activePlan = copy(LuckyTreasureModel:GetLuckyTreasurePlanInfo()),
        planOne = copy(info.plan_one_info),
        planTwo = copy(info.plan_two_info),
        wish = copy(info.wish_info)
      }
    end)
    run("skyStarChase", function()
      local trace = SkyStarModel:GetTraceData()
      return {
        loaded = (trace.chasePoint or -1) >= 0,
        chasePoint = trace.chasePoint,
        seasonAttrs = copy(trace.seasonChaseAttrDic)
      }
    end)
    run("presets", function()
      local list = {}
      for _, scheme in ipairs(SchemeModel.schemeList or {}) do
        list[#list + 1] = {
          id = scheme.id,
          type = scheme.schoolConfig and scheme.schoolConfig.Type,
          unlocked = scheme.unlock,
          selected = scheme.select,
          equipSlots = copy(scheme.slot),
          statPoints = copy(scheme.roleAddPointList),
          engineUuids = copy(scheme.engine_uuid),
          cards = copy(scheme.cardMap),
          skills = copy(scheme.roleSkillInfo)
        }
      end
      return list
    end)
    run("attributeSources", function()
      local list = {}
      for _, entry in ipairs(attributeSources or {}) do
        list[#list + 1] = {
          statId = entry.statId,
          attrId = entry.attrId,
          requested = entry.requested,
          received = entry.received,
          errCode = entry.errCode,
          data = copy(entry.data)
        }
      end
      return list
    end)
    payload.skippedObjects = skippedObjects
    payload.budgetLeft = budget
    local summary = {}
    for _, section in ipairs(payload.sections) do
      summary[#summary + 1] = section.name .. "=" .. section.status
    end
    return JsonEncode(payload), table.concat(summary, " ")
  end)
  if exportOk and "string" == type(exportJson) then
    UnityEngine_GUIUtility.systemCopyBuffer = exportJson
    AlertController.ShowTips("Character data copied to clipboard.")
    Logger.LogInfoNoTrace("[BRTNW][CharacterExport] bytes=" .. tostring(#exportJson) .. " clipboard " .. tostring(exportSummary))
    return
  end
  Logger.LogInfoNoTrace("[BRTNW][CharacterExport] failed: " .. tostring(exportJson))
  AlertController.ShowTips("Character export failed. Please try again.")
  end
  local function brtnwOnExportClick(view)
    local state = {
      done = false,
      pending = 0,
      relic = {requested = false, received = false},
      sources = {}
    }
    local function finish()
      if state.done then
        return
      end
      state.done = true
      brtnwExport(state.relic, state.sources)
    end
    local function settle()
      state.pending = state.pending - 1
      if state.pending <= 0 then
        finish()
      end
    end
    state.pending = state.pending + 1
    local relicSent = pcall(AmuletController.RpcLoadAmuletEquips, AmuletController, function()
      state.relic.received = true
      settle()
    end)
    if relicSent then
      state.relic.requested = true
    else
      state.pending = state.pending - 1
    end
    local sourceOk, sourceRequest = pcall(require, "MainGame/Message/RoleAttribute/RpcC2B_RoleAttrGetSourceInfo")
    for _, ids in ipairs({{2, 2}, {4, 4}, {209, 205}, {210, 206}, {211, 207}, {212, 208}}) do
      local entry = {statId = ids[1], attrId = ids[2], requested = false, received = false}
      state.sources[#state.sources + 1] = entry
      if sourceOk and sourceRequest then
        state.pending = state.pending + 1
        local sent = pcall(function()
          local rpc = sourceRequest:Create()
          rpc.m_requestData.attr_id = ids[2]
          rpc:Send(function(responseData)
            entry.received = true
            entry.errCode = responseData and responseData.err_code
            entry.data = responseData and responseData.attr_source_data
            settle()
          end)
        end)
        if sent then
          entry.requested = true
        else
          state.pending = state.pending - 1
        end
      end
    end
    if state.pending <= 0 then
      finish()
    else
      view:AddTimer(finish, 5, 1)
    end
  end
  local brtnwCopyButton = self.copyIDBtn
  local brtnwSetupOk, brtnwSetupError = pcall(function()
    local exportObject = UnityEngine.GameObject.Instantiate(brtnwCopyButton.gameObject, brtnwCopyButton.transform.parent)
    exportObject.name = "btnBRTNWExport"
    local copyPosition = brtnwCopyButton.transform.anchoredPosition
    exportObject.transform.anchoredPosition = Vector2.New(copyPosition.x + 71, copyPosition.y)
    local tweenRoot = exportObject.transform:Find("TweenRoot") or exportObject.transform
    local copyIcon = exportObject.transform:Find("TweenRoot/juese_0074")
    if copyIcon then
      copyIcon.gameObject:SetActive(false)
    end
    local groupRoot = brtnwCopyButton.transform.parent.parent
    local pillSource = groupRoot:Find("role_0014")
    if pillSource then
      local pillObject = UnityEngine.GameObject.Instantiate(pillSource.gameObject, tweenRoot)
      pillObject.name = "imgBRTNWExport"
      pillObject.transform.anchoredPosition = Vector2.New(0, 0)
      local pillImage = pillObject:GetComponent(typeof(SGEngine.UI.SGImage))
      if pillImage then
        pillImage.raycastTarget = true
      end
    end
    local labelSource = groupRoot:Find("公会名称")
    if labelSource then
      local labelObject = UnityEngine.GameObject.Instantiate(labelSource.gameObject, tweenRoot)
      labelObject.name = "txtBRTNWExport"
      labelObject.transform.anchoredPosition = Vector2.New(0, 0)
      local label = labelObject:GetComponent(typeof(SGEngine.UI.SGText))
      if label then
        label.text = "Export"
      end
    end
    local exportButton = exportObject:GetComponent(typeof(SGEngine.UI.SGButton))
    self:AddButtonListener(exportButton, brtnwOnExportClick, 10, nil, function(view)
      local wrap = view.buttonClickWrapDic and view.buttonClickWrapDic[exportButton]
      local remaining = 10
      if wrap and wrap.lastClickButtonTime then
        remaining = math.ceil(10 - (XHBattleMain:GetTime() * 0.001 - wrap.lastClickButtonTime))
      end
      AlertController.ShowTips("Action on cooldown. Please try again in " .. tostring(remaining) .. " sec.")
    end)
  end)
  if not brtnwSetupOk then
    Logger.LogInfoNoTrace("[BRTNW][CharacterExport] button setup failed: " .. tostring(brtnwSetupError))
  end
      views[self] = true
    end)

    F:OnToggle(function(enabled)
      for view in pairs(views) do
        local button = exportButton(view)
        if button then
          button.gameObject:SetActive(enabled)
        end
      end
    end)
  end)
end)
