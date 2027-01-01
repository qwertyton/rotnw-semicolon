BRTNW.Define("combat_log", function(F)
  local function Recording()
    return nil ~= XHDamageShow and XHDamageShow.BRTNWRecording
  end

  local function Notify(name, ...)
    local fn = XHDamageShow and XHDamageShow[name]
    if fn then
      pcall(fn, ...)
    end
  end

  F:OnModule("MainGame/BattleLibs/Damage/XHDamageShow", function(XHDamageShow)
do
local brtnwMarker = "__BRTNW_COMBAT_LOG__"
local brtnwFilePath
local brtnwStopped = true
local brtnwBuffer
local brtnwMessage = "Ready. Start a capture before fighting."
local brtnwSequence = 0
local brtnwBytes = 0
local brtnwMaxBytes = 33554432
local brtnwSkillContext
local brtnwBuffIDs = {}
local brtnwTouched = {}
local brtnwEnemies = {}
local brtnwHidden = {}
local brtnwEventsOn = false
local brtnwSetEvents
local brtnwSeen = {}
local brtnwHeroAttrs = {}
local brtnwPresses = {}
local brtnwMode = "manual"
local brtnwAutoKey = "BRTNW_DamageAutoCapture"
local brtnwListener
local brtnwDungeonState
local brtnwMeterTabPending = false
local brtnwAutoFolder
local brtnwBossID
local brtnwBossWatch = {}
local brtnwRun
local brtnwSave
local brtnwWatchEnemy
local brtnwAutoResults = 0
local brtnwAutoStarts = 0
local brtnwDamageRecords = 0
local brtnwT0 = 0
local brtnwScene
local brtnwFixedDamage = {}
local brtnwStartSeen = {}
local brtnwShortKinds = {damage = "d", buff = "b", skill_start = "s", skill_reply = "r", skill_cd = "c", skill_cancel = "x", meter_increment = "m"}
local brtnwUnitKeys = {objectID = "id", configID = "cfg", unitType = "ut", isHero = "hero", ancestorObjectID = "anc", masterObjectID = "mst", bodyType = "body", raceType = "race", clientDefenseElementsType = "def", hp = "hp", maxHp = "mx"}

local function brtnwCompactUnit(unit)
  if type(unit) ~= "table" then return nil end
  local out = {}
  for key, value in pairs(unit) do
    local short = brtnwUnitKeys[key]
    if short and value ~= false then out[short] = value end
  end
  return out
end

local function brtnwCompact(record, now)
  local kind = record.kind
  local out = {kind = brtnwShortKinds[kind] or kind, t = math.floor((now - brtnwT0) * 1000000 + 0.5)}
  if kind == "damage" then
    local ctx = record.context or {}
    out.cu = ctx.casterUUID
    out.tg = record.targetUUID
    out.di = ctx.damageID
    out.src = ctx.sourceType
    out.v = record.total
    out.el = record.casterElementsType
    if record.resultType ~= 1 then out.r = record.resultType end
    if record.shield and record.shield ~= 0 then out.sh = record.shield end
    if record.damageCount and record.damageCount ~= 1 then out.n = record.damageCount end
    if record.elementsCorrectRatio and record.elementsCorrectRatio ~= 100 then out.er = record.elementsCorrectRatio end
    local io = (record.outgoing and 1 or 0) + (record.incoming and 2 or 0)
    if io ~= 1 then out.io = io end
    if ctx.castSkillID and ctx.castSkillID ~= ctx.configSkillID then out.cs = ctx.castSkillID end
    if ctx.damageID ~= nil then
      local fixed = brtnwFixedDamage[ctx.damageID]
      if not fixed then
        fixed = {}
        brtnwFixedDamage[ctx.damageID] = fixed
      end
      if ctx.configSkillID ~= nil and fixed.sk ~= ctx.configSkillID then
        out.sk = ctx.configSkillID
        fixed.sk = ctx.configSkillID
      end
      if record.dmgType ~= nil and fixed.dt ~= record.dmgType then
        out.dt = record.dmgType
        fixed.dt = record.dmgType
      end
    else
      out.sk = ctx.configSkillID
      out.dt = record.dmgType
    end
    local scene = XHBattleBridge.GetCurrentSceneID()
    if scene ~= brtnwScene then out.sc = scene end
    out.ca = brtnwCompactUnit(record.caster)
    out.ta = brtnwCompactUnit(record.target)
    out.ha = record.heroAttrs
  elseif kind == "buff" then
    out.op = record.op:sub(1, 1)
    out.o = record.ownerUUID
    out.u = record.uuid
    out.id = record.id
    if record.op ~= "remove" then
      out.c = record.casterUUID
      if record.stack and record.stack ~= 1 then out.st = record.stack end
      out.d = record.duration
      if record.startTime then out.s = out.t - (XHBattleMain:GetTime() - record.startTime) * 1000 end
      if record.enabled == false then out.en = 0 end
    end
    if record.removeAll then out.all = 1 end
  elseif kind == "skill_start" then
    out.cu = record.casterUUID
    out.sk = record.skillID
    if not brtnwStartSeen[record.casterUUID] then
      out.cfg = record.configID
      out.ut = record.unitType
      brtnwStartSeen[record.casterUUID] = true
    end
    out.rq = record.req
    if record.bg then out.bg = 1 end
  elseif kind == "skill_reply" then
    out.rq = record.req
    if record.ok then out.ok = 1 else out.res = record.result end
  elseif kind == "skill_cd" then
    out.kd = record.kindID
    out.tot = record.total
    out.rem = record.remain
  elseif kind == "skill_cancel" then
    out.rq = record.req
    out.et = record.endType
  elseif kind == "meter_increment" then
    local rows = {}
    for _, category in pairs(record.types or {}) do
      for _, source in pairs(category.sources or {}) do
        for _, unit in pairs(source.units or {}) do
          rows[#rows + 1] = {category.statistics_type, source.source_type, unit.fix_id, unit.source_id, unit.value}
        end
      end
    end
    out.u = rows
    if record.damageType ~= 1 then out.dmt = record.damageType end
    if record.durationType ~= 4 then out.dut = record.durationType end
  else
    for key, value in pairs(record) do
      if key ~= "kind" then out[key] = value end
    end
  end
  return out
end


local function brtnwPlain(value, depth)
  local valueType = type(value)
  if valueType == "number" then
    if value ~= value or value == math.huge or value == -math.huge then
      return tostring(value)
    end
    if value >= 100000000000000 or value <= -100000000000000 then
      return tostring(value)
    end
    return value
  end
  if valueType == "boolean" or valueType == "string" then
    return value
  end
  if valueType ~= "table" then
    return nil
  end
  if depth > 8 or getmetatable(value) ~= nil then
    error("unsupported snapshot object")
  end
  local result = {}
  local count, size = 0, #value
  for _ in pairs(value) do count = count + 1 end
  if size > 0 and count == size then
    for index = 1, size do result[index] = brtnwPlain(value[index], depth + 1) end
    return result
  end
  for key, item in pairs(value) do
    result[tostring(key)] = brtnwPlain(item, depth + 1)
  end
  return result
end

local function brtnwNotify()
  if brtnwListener then pcall(brtnwListener) end
end

local function brtnwAutoStarted()
  brtnwAutoStarts = brtnwAutoStarts + 1
  brtnwNotify()
end

function XHDamageShow.BRTNWSetCaptureListener(callback)
  brtnwListener = callback
end

function XHDamageShow.BRTNWClearCaptureListener(callback)
  if brtnwListener == callback then brtnwListener = nil end
end

local function brtnwStop(reason)
  if brtnwStopped then return end
  brtnwStopped = true
  XHDamageShow.BRTNWRecording = false
  if brtnwSetEvents then pcall(brtnwSetEvents, false) end
  local line = require("cjson").encode({kind = "capture_stopped", reason = reason, recordsWritten = brtnwSequence, bytesWritten = brtnwBytes}) .. "\n"
  brtnwBuffer[#brtnwBuffer + 1] = line
  brtnwBytes = brtnwBytes + #line
  brtnwMessage = "Capture stopped. Save to write the file."
  brtnwNotify()
end

function XHDamageShow.BRTNWCaptureStatus()
  return {active = not brtnwStopped, pending = brtnwBuffer ~= nil, autoResults = brtnwAutoResults, autoStarts = brtnwAutoStarts, auto = XHDamageShow.BRTNWAutoEnabled(), message = brtnwMessage}
end

local function brtnwBegin(name, mode)
  local ok, header, path, now, scene = pcall(function()
    local root = UnityEngine.Application.persistentDataPath
    if not root or root == "" then error("missing persistentDataPath") end
    local destination = root .. "/" .. name .. ".jsonl"
    if mode ~= "auto" then
      local existing = io.open(destination, "r")
      if existing then
        existing:close()
        error("Name already exists. Use a different name.")
      end
    end
    local hero = XHObjectManager.GetHero()
    local initialBuffs = {}
    local buffs = hero and hero.m_BuffComponent
    if buffs then
      for key, buff in pairs(buffs:GetBuffDict()) do
        initialBuffs[#initialBuffs + 1] = {uuid = key, id = buff:GetID(), casterUUID = buff:GetCasterUUID(), stack = buff:GetStackCount(), startTime = buff:GetStartTime(), duration = buff:GetDuration(), enabled = buff:IsEnable()}
      end
    end
    local now = UnityEngine.Time.realtimeSinceStartup
    local scene = XHBattleBridge.GetCurrentSceneID()
    return require("cjson").encode({kind = "header", marker = brtnwMarker, schemaVersion = 1, compactFormat = 1, client = "SEA", captureName = name, heroUUID = hero and hero.m_ObjectID or nil, sceneID = scene, initialBuffs = initialBuffs, realtime = now, battleTime = XHBattleMain:GetTime()}) .. "\n", destination, now, scene
  end)
  if not ok then return false, tostring(header) end
  brtnwT0 = now
  brtnwScene = scene
  brtnwFixedDamage = {}
  brtnwStartSeen = {}
  brtnwBuffer = {header}
  brtnwSequence = 0
  brtnwBytes = #header
  brtnwFilePath = path
  brtnwStopped = false
  XHDamageShow.BRTNWRecording = true
  brtnwSkillContext = nil
  brtnwBuffIDs = {}
  brtnwTouched = {}
  brtnwEnemies = {}
  brtnwHidden = {}
  brtnwSeen = {}
  brtnwHeroAttrs = {}
  brtnwPresses = {}
  brtnwMode = mode
  brtnwBossID = nil
  brtnwRun = nil
  brtnwDamageRecords = 0
  brtnwMessage = mode == "auto" and "Auto capture recording." or "Recording. Save to stop and write the file."
  brtnwNotify()
  if brtnwSetEvents then pcall(brtnwSetEvents, true) end
  pcall(function()
    local hero = XHObjectManager.GetHero()
    local buffs = hero and hero.m_BuffComponent
    if not buffs then return end
    for key, buff in pairs(buffs:GetBuffDict()) do
      brtnwBuffIDs[tostring(hero.m_ObjectID) .. ":" .. tostring(key)] = {id = buff:GetID(), casterUUID = buff:GetCasterUUID()}
    end
  end)
  return true, brtnwMessage
end

function XHDamageShow.BRTNWStartCapture(name)
  if type(name) ~= "string" or #name < 1 or #name > 64 or name:find("[^A-Za-z0-9_-]") then
    return false, "Use 1-64 letters, digits, underscores or hyphens."
  end
  if brtnwBuffer and brtnwMode == "auto" then brtnwSave("manual_start") end
  return brtnwBegin(name, "manual")
end

brtnwSave = function(reason)
  if not brtnwBuffer then return false, "No capture to save. Start first." end
  if brtnwMode == "auto" and brtnwDamageRecords == 0 then
    brtnwStop(reason)
    brtnwBuffer = nil
    brtnwBossID = nil
    brtnwRun = nil
    brtnwMessage = "Nothing fought, auto log discarded."
    brtnwNotify()
    return false, brtnwMessage
  end
  local ok, result = pcall(function()
    brtnwStop(reason)
    local path = brtnwFilePath
    if brtnwMode ~= "auto" then
      local existing = io.open(path, "r")
      if existing then
        existing:close()
        error("File already exists. Move it aside before retrying Save.")
      end
    end
    if brtnwMode == "auto" then
      local made, dirError = pcall(SGEngine.Core.ForLuaUtility.EnsureDirectoryForFile, path)
      if not made then error(dirError) end
    end
    local file, err = io.open(path, brtnwMode == "auto" and "w" or "a")
    if not file then error(err) end
    local writeOK, written, writeError = pcall(file.write, file, table.concat(brtnwBuffer))
    local closeOK, closed, closeError = pcall(file.close, file)
    if not writeOK or not written or not closeOK or not closed then
      error(tostring(writeError or closeError or (not writeOK and written) or (not closeOK and closed) or "Save failed") .. ". Capture retained. Move any partial file aside before retrying Save.")
    end
  end)
  if not ok then
    brtnwMessage = "Save failed: " .. tostring(result)
    if brtnwMode == "auto" then
      brtnwAutoResults = brtnwAutoResults + 1
    end
    brtnwNotify()
    return false, brtnwMessage
  end
  brtnwBuffer = nil
  brtnwBossID = nil
  brtnwRun = nil
  brtnwMessage = "Log saved"
  if brtnwMode == "auto" then
    brtnwAutoResults = brtnwAutoResults + 1
  end
  brtnwNotify()
  return true, brtnwMessage
end

function XHDamageShow.BRTNWSaveCapture()
  return brtnwSave("manual_save")
end

function XHDamageShow.BRTNWAutoEnabled()
  local ok, value = pcall(function() return PlayerPrefsHelper.GetInt(brtnwAutoKey) end)
  return ok and value == 1
end

function XHDamageShow.BRTNWSetAuto(on)
  local ok, err = pcall(function() PlayerPrefsHelper.SetInt(brtnwAutoKey, on and 1 or 0) end)
  if not ok then return false, tostring(err) end
  return true, on and "Auto capture on: boss dungeons with a damage meter." or "Auto capture off."
end

local function brtnwSlug(text)
  if type(text) ~= "string" then return "" end
  local slug = text:lower():gsub("[^a-z0-9]+", "_"):gsub("^_+", ""):gsub("_+$", "")
  if not slug:find("[a-z]") then return "" end
  return slug:sub(1, 48)
end

local function brtnwAutoName()
  local config = DungeonsConfig[DungeonModel.dungeonConfigID]
  local slug = brtnwSlug(config and config.Name)
  if slug == "" then
    local dungeonType = DungeonModel:GetDungeonType()
    slug = ""
    for key, value in pairs(CONST.Dungeon.k_DungeonType) do
      if value == dungeonType then slug = key:gsub("(%u)", function(c) return "_" .. c:lower() end) end
    end
    if slug == "" then slug = "dungeon_" .. tostring(dungeonType) end
  end
  return slug
end

local function brtnwOnBossHatred(watch, battleObject, targetId, isEnter)
  if not isEnter or not brtnwAutoFolder or brtnwBossID then return end
  if brtnwBuffer and brtnwMode ~= "auto" then return end
  pcall(function()
    if not XHDamageShow.BRTNWAutoEnabled() then return end
    local boss = XHObjectManager.GetObject(targetId)
    local monsterType = boss and XHMonsterManager.GetMonsterType(boss)
    if monsterType ~= XHMonsterType.k_Boss and monsterType ~= XHMonsterType.k_MVP then return end
    local name = brtnwSlug(XHMonsterManager.GetMonsterName(boss))
    if name == "" then name = "boss_" .. tostring(XHMonsterManager.GetConfigID(boss)) end
    if brtnwBuffer and brtnwMode == "auto" and brtnwRun == "timer" then
      brtnwFilePath = UnityEngine.Application.persistentDataPath .. "/logs/" .. brtnwAutoFolder .. "/" .. name .. ".jsonl"
      brtnwBossID = targetId
      brtnwRun = "boss"
      pcall(brtnwWatchEnemy, boss)
      return
    end
    local started = brtnwBegin("logs/" .. brtnwAutoFolder .. "/" .. name, "auto")
    if started then
      brtnwBossID = targetId
      brtnwRun = "boss"
      pcall(brtnwWatchEnemy, boss)
      brtnwAutoStarted()
    end
  end)
end

local function brtnwWatchBosses(on)
  if on == (brtnwBossWatch.on == true) then return end
  if on then
    XHBattleMain:RegisterHeroEvent(XHEventType.k_BeHatredChange, brtnwOnBossHatred, brtnwBossWatch)
  else
    XHBattleMain:UnregisterHeroEvent(XHEventType.k_BeHatredChange, brtnwOnBossHatred, brtnwBossWatch)
  end
  brtnwBossWatch.on = on
end

function XHDamageShow.BRTNWDungeonState(stateType)
  if brtnwMeterTabPending and DungeonModel.isInDungeon then
    brtnwMeterTabPending = false
    if DungeonController:CheckDungeonUIControl(ConstDefine.DungeonUIControl.Statistics) then
      UpperRightModel.m_HideMinMap = true
    end
  end
  local previous = brtnwDungeonState
  brtnwDungeonState = stateType
  if stateType == PbDungeonTypeEnum.k_PDTE_OnStarting then
    if previous == stateType or not XHDamageShow.BRTNWAutoEnabled() then return end
    if DungeonModel:GetDungeonType() == CONST.Dungeon.k_DungeonType.trainingGround then return end
    if not DungeonController:CheckDungeonUIControl(ConstDefine.DungeonUIControl.Statistics) then return end
    brtnwAutoFolder = brtnwAutoName()
    pcall(brtnwWatchBosses, true)
    if DungeonModel:GetDungeonType() == CONST.Dungeon.k_DungeonType.trainingChallenge then
      if brtnwStopped and not brtnwBuffer then
        local started = brtnwBegin("logs/" .. brtnwAutoFolder .. "/" .. brtnwAutoFolder, "auto")
        if started then
          brtnwRun = "timer"
          brtnwAutoStarted()
        end
      end
    end
  elseif stateType == PbDungeonTypeEnum.k_PDTE_OnEndKeeping then
    if brtnwBuffer and brtnwMode == "auto" then brtnwSave("dungeon_end") end
  end
end

function XHDamageShow.BRTNWDungeonEnter()
  brtnwMeterTabPending = not DungeonModel.isInDungeon and DungeonModel:GetDungeonType() ~= CONST.Dungeon.k_DungeonType.trainingGround
end

function XHDamageShow.BRTNWDungeonSettled()
  if brtnwBuffer and brtnwMode == "auto" then brtnwSave("dungeon_settled") end
end

function XHDamageShow.BRTNWDungeonExit()
  brtnwDungeonState = nil
  brtnwMeterTabPending = false
  if brtnwBuffer and brtnwMode == "auto" then brtnwSave("dungeon_exit") end
  brtnwAutoFolder = nil
  pcall(brtnwWatchBosses, false)
end

function XHDamageShow.BRTNWTimerState(old, new)
  if old == new or not brtnwAutoFolder or not XHDamageShow.BRTNWAutoEnabled() then return end
  local states = CONST.Dungeon.k_CountDownState
  if new == states.ShowRun then
    if brtnwBuffer and (brtnwMode ~= "auto" or brtnwRun == "boss" or brtnwRun == "timer") then
      return
    end
    local started = brtnwBegin("logs/" .. brtnwAutoFolder .. "/" .. brtnwAutoFolder, "auto")
    if started then
      brtnwRun = "timer"
      brtnwAutoStarted()
    end
  elseif old == states.ShowRun and (new == states.ShowClear or new == states.Hide) then
    if brtnwBuffer and brtnwMode == "auto" and (brtnwRun == "timer" or brtnwRun == "boss") then brtnwSave("timer_stop") end
  end
end

function XHDamageShow.BRTNWSceneChanged()
  if brtnwBuffer and brtnwMode == "auto" and (brtnwRun == "boss" or brtnwRun == "timer") then brtnwSave("scene_change") end
  if brtnwBuffer and brtnwMode ~= "auto" then brtnwSave("scene_change") end
end

local function brtnwWrite(record)
  if brtnwStopped then return end
  local json = require("cjson")
  local line = json.encode(brtnwPlain(brtnwCompact(record, UnityEngine.Time.realtimeSinceStartup), 0)) .. "\n"
  if brtnwBytes + #line > brtnwMaxBytes - 1024 or #line > 262144 then
    brtnwStop("capture_limit")
    return
  end
  brtnwSequence = brtnwSequence + 1
  brtnwBuffer[#brtnwBuffer + 1] = line
  brtnwBytes = brtnwBytes + #line
  if record.kind == "damage" then brtnwDamageRecords = brtnwDamageRecords + 1 end
end

local function brtnwSafeWrite(record)
  if brtnwStopped then
    return
  end
  local ok, err = pcall(brtnwWrite, record)
  if not ok then
    pcall(brtnwStop, "capture_error")
    brtnwStopped = true
    brtnwMessage = "Capture stopped after an error. Save the retained records."
  end
end

local function brtnwUnit(object, isHeroObject)
  if not object then return nil end
  local id = object.m_ObjectID
  local seen = brtnwSeen[id]
  local result
  if not seen then
    seen = {}
    brtnwSeen[id] = seen
    result = {objectID = id, isHero = isHeroObject or nil, configID = XHObjectManager.GetConfigID(object), unitType = XHObjectManager.GetUnitType(object)}
    local ancestor = XHObjectManager.GetAncestorObject(object)
    if ancestor and ancestor ~= object then result.ancestorObjectID = ancestor.m_ObjectID end
    local master = XHObjectManager.GetMasterObject(object, true)
    if master and master ~= ancestor and master ~= object then result.masterObjectID = master.m_ObjectID end
    local attr = object.m_AttrComponent
    if attr then
      result.bodyType = attr:GetBodyType()
      result.raceType = attr:GetRaceType()
      result.clientDefenseElementsType = attr:GetDefenseElementsType()
    end
  end
  local attr = object.m_AttrComponent
  if not isHeroObject and attr then
    local hp, maxHp = attr:GetHP(), attr:GetMaxHP()
    if seen.hp ~= hp or seen.maxHp ~= maxHp then
      seen.hp, seen.maxHp = hp, maxHp
      result = result or {objectID = id}
      result.hp, result.maxHp = hp, maxHp
    end
  end
  if result then result.present = true end
  return result
end

local function brtnwHeroDelta(hero)
  local attr = hero.m_AttrComponent
  if not attr then return nil end
  local current = attr:GetAttrDict()
  local delta, changed = {}, false
  for key, value in pairs(current) do
    local name = tostring(key)
    if brtnwHeroAttrs[name] ~= value then
      delta[name] = value
      brtnwHeroAttrs[name] = value
      changed = true
    end
  end
  for name, value in pairs(brtnwHeroAttrs) do
    if value ~= 0 and current[tonumber(name)] == nil then
      delta[name] = 0
      brtnwHeroAttrs[name] = 0
      changed = true
    end
  end
  return changed and delta or nil
end

local function brtnwOwned(object, hero)
  return object and (object == hero or XHObjectManager.GetAncestorObject(object) == hero)
end

local function brtnwMine(object, casterUUID)
  local hero = XHObjectManager.GetHero()
  if not hero or not object then return false end
  if brtnwOwned(object, hero) then return true end
  return casterUUID ~= nil and brtnwOwned(XHObjectManager.GetObject(casterUUID), hero) == true
end

local function brtnwPlayerSide(object)
  local ancestor = XHObjectManager.GetAncestorObject(object)
  return XHObjectManager.IsPlayer(object) == true or (ancestor ~= nil and XHObjectManager.IsPlayer(ancestor) == true)
end

local function brtnwBuffCaster(object, casterUUID, mine)
  if mine or casterUUID == nil then return casterUUID end
  if casterUUID == object.m_ObjectID then return casterUUID end
  local caster = XHObjectManager.GetObject(casterUUID)
  if caster and not brtnwPlayerSide(caster) then return casterUUID end
  return nil
end

local function brtnwHiddenWrite(object, uuid, item, op)
  local casterUUID = brtnwBuffCaster(object, item.casterUUID, brtnwMine(object, item.casterUUID))
  item.logged = true
  brtnwSafeWrite({kind = "buff", op = op, ownerUUID = object.m_ObjectID, uuid = uuid, id = item.id, casterUUID = casterUUID, stack = item.stack, startTime = item.startTime, duration = item.duration, enabled = item.enabled})
end

brtnwWatchEnemy = function(target)
  local id = target.m_ObjectID
  if brtnwEnemies[id] then return end
  if brtnwPlayerSide(target) then return end
  brtnwEnemies[id] = true
  for uuid, item in pairs(brtnwHidden[id] or {}) do
    if not item.logged then
      brtnwHiddenWrite(target, uuid, item, "add")
    end
  end
  local buffs = target.m_BuffComponent
  if not buffs then return end
  for uuid, buff in pairs(buffs:GetBuffDict()) do
    local key = tostring(id) .. ":" .. tostring(uuid)
    if not brtnwBuffIDs[key] then
      local casterUUID = brtnwBuffCaster(target, buff:GetCasterUUID(), false)
      brtnwBuffIDs[key] = {id = buff:GetID(), casterUUID = casterUUID}
      brtnwSafeWrite({kind = "buff", op = "add", ownerUUID = id, uuid = uuid, id = buff:GetID(), casterUUID = casterUUID, stack = buff:GetStackCount(), startTime = buff:GetStartTime(), duration = buff:GetDuration(), enabled = buff:IsEnable()})
    end
  end
end

local function brtnwDamage(context, targetUUID, resultType, total, shield, count, element, ratio)
  if brtnwStopped then
    return
  end
  local hero = XHObjectManager.GetHero()
  if not hero then
    return
  end
  local caster = XHObjectManager.GetObject(context.casterUUID)
  local target = XHObjectManager.GetObject(targetUUID)
  local outgoing = brtnwOwned(caster, hero)
  local incoming = brtnwOwned(target, hero)
  if not outgoing and not incoming then
    return
  end
  if outgoing then
    brtnwTouched[targetUUID] = true
    if target and not incoming then
      local results = XHDamageResultType
      if results and resultType ~= results.k_Heal and resultType ~= results.k_HealMP then
        pcall(brtnwWatchEnemy, target)
      end
    end
  end
  local ctx = {casterUUID = context.casterUUID, damageID = context.damageID, configSkillID = context.configSkillID, sourceType = context.sourceType}
  local skill = brtnwSkillContext
  local skillSource = XHFightSourceType and XHFightSourceType.k_Skill
  if skill and skillSource and context.sourceType == skillSource and skill.casterUUID == context.casterUUID and skill.damageID == context.damageID then
    ctx.castSkillID = skill.castSkillID
  end
  local record = {kind = "damage", context = ctx, targetUUID = targetUUID, resultType = resultType, total = total, shield = shield, damageCount = count, casterElementsType = element, elementsCorrectRatio = ratio, outgoing = outgoing == true, incoming = incoming == true, caster = brtnwUnit(caster, caster == hero), target = brtnwUnit(target, target == hero), heroAttrs = brtnwHeroDelta(hero)}
  local ok, damageType = pcall(function()
    local row = DamageConfigTable[context.damageID]
    return row and row.SkillDamageType or nil
  end)
  if ok then record.dmgType = damageType end
  brtnwSafeWrite(record)
end

function XHDamageShow.BRTNWCaptureDamage(...)
  if brtnwStopped then
    return
  end
  local ok, err = pcall(brtnwDamage, ...)
  if not ok then
    brtnwSafeWrite({kind = "capture_error", error = tostring(err)})
    pcall(brtnwStop, "capture_error")
    brtnwStopped = true
    brtnwMessage = "Capture stopped after an error. Save the retained records."
  end
end

function XHDamageShow.BRTNWMeterRecord(data)
  if brtnwStopped or type(data) ~= "table" then
    return
  end
  local ok, err = pcall(function()
    local playerID = XHObjectManager.GetHeroPlayerID()
    if playerID == 0 then
      return
    end
    for _, player in pairs(data.data_list or {}) do
      if player.member_avatar and player.member_avatar.player_id == playerID then
        local types = {}
        for key, category in pairs(player.type_list or {}) do
          local sources = {}
          for sourceKey, source in pairs(category.source_list or {}) do
            local units = {}
            for unitKey, unit in pairs(source.unit_list or {}) do
              units[tostring(unitKey)] = {fix_id = unit.fix_id, source_id = unit.source_id, value = unit.value}
            end
            sources[tostring(sourceKey)] = {source_type = source.source_type, units = units}
          end
          types[tostring(key)] = {statistics_type = category.statistics_type, sources = sources}
        end
        brtnwSafeWrite({kind = "meter_increment", types = types, damageType = PbDungeonStatisticsType.k_DungeonStatisticsDamage, durationType = PbDungeonStatisticsType.k_DungeonStatisticsDamSec})
      end
    end
  end)
  if not ok then
    brtnwSafeWrite({kind = "capture_error", error = tostring(err)})
    pcall(brtnwStop, "capture_error")
    brtnwStopped = true
    brtnwMessage = "Capture stopped after an error. Save the retained records."
  end
end

function XHDamageShow.BRTNWSkillContext(cache)
  if brtnwStopped then
    brtnwSkillContext = nil
    return
  end
  brtnwSkillContext = {casterUUID = cache:GetCasterUUID(), damageID = cache.m_DamageID, castSkillID = cache.m_BRTNWSkillID}
end

local function brtnwBuffEvent(op, object, buff)
  if brtnwStopped or not object or not buff then return end
  pcall(function()
    local casterUUID = buff:GetCasterUUID()
    local mine = brtnwMine(object, casterUUID)
    if not mine and not brtnwEnemies[object.m_ObjectID] then return end
    casterUUID = brtnwBuffCaster(object, casterUUID, mine)
    local uuid = buff:GetUUID()
    local id = buff:GetID()
    brtnwBuffIDs[tostring(object.m_ObjectID) .. ":" .. tostring(uuid)] = {id = id, casterUUID = casterUUID}
    brtnwSafeWrite({kind = "buff", op = op, ownerUUID = object.m_ObjectID, uuid = uuid, id = id, casterUUID = casterUUID, stack = buff:GetStackCount(), startTime = buff:GetStartTime(), duration = buff:GetDuration(), enabled = buff:IsEnable()})
  end)
end

function XHDamageShow.BRTNWHiddenBuffs(object, adds, removes, isInit)
  if brtnwStopped or not object then return end
  pcall(function()
    local id = object.m_ObjectID
    local open = brtnwHidden[id]
    local function close(uuid, item)
      if item.logged then
        brtnwSafeWrite({kind = "buff", op = "remove", ownerUUID = id, uuid = uuid, id = item.id})
      end
    end
    if isInit and open then
      for uuid, item in pairs(open) do
        close(uuid, item)
      end
      open = nil
      brtnwHidden[id] = nil
    end
    for _, add in ipairs(adds or {}) do
      if not open then
        open = {}
        brtnwHidden[id] = open
      end
      local previous = open[add.uuid]
      local item = {id = add.id, casterUUID = add.casterUUID, stack = add.stack, startTime = XHBattleMain:GetTime() - (add.elapse or 0), duration = add.duration, enabled = add.enabled, logged = previous and previous.logged or nil}
      open[add.uuid] = item
      if brtnwEnemies[id] or brtnwMine(object, add.casterUUID) then
        brtnwHiddenWrite(object, add.uuid, item, item.logged and "update" or "add")
      end
    end
    for _, uuid in ipairs(removes or {}) do
      local item = open and open[uuid]
      if item then
        open[uuid] = nil
        close(uuid, item)
      end
    end
  end)
end

local function brtnwOnBuffAdd(object, buff)
  brtnwBuffEvent("add", object, buff)
end

local function brtnwOnBuffUpdate(object, buff)
  brtnwBuffEvent("update", object, buff)
end

local function brtnwOnBuffRemove(object, uuid)
  if brtnwStopped or not object then return end
  pcall(function()
    local key = tostring(object.m_ObjectID) .. ":" .. tostring(uuid)
    local known = brtnwBuffIDs[key]
    if not known then return end
    brtnwBuffIDs[key] = nil
    brtnwSafeWrite({kind = "buff", op = "remove", ownerUUID = object.m_ObjectID, uuid = uuid, id = known.id, casterUUID = known.casterUUID})
  end)
end

local function brtnwOnBuffRemoveAll(object)
  if brtnwStopped or not object then return end
  pcall(function()
    local prefix = tostring(object.m_ObjectID) .. ":"
    local removed = {}
    for key, known in pairs(brtnwBuffIDs) do
      if key:sub(1, #prefix) == prefix then
        removed[#removed + 1] = {key = key, uuid = key:sub(#prefix + 1), known = known}
      end
    end
    for _, item in ipairs(removed) do
      brtnwBuffIDs[item.key] = nil
      brtnwSafeWrite({kind = "buff", op = "remove", ownerUUID = object.m_ObjectID, uuid = item.uuid, id = item.known.id, casterUUID = item.known.casterUUID, removeAll = true})
    end
  end)
end

local function brtnwOnDead(object, killerUUID)
  if brtnwStopped or not object then return end
  pcall(function()
    local id = object.m_ObjectID
    if not (brtnwTouched[id] or brtnwMine(object, killerUUID)) then return end
    brtnwSafeWrite({kind = "death", objectUUID = id, configID = XHObjectManager.GetConfigID(object), unitType = XHObjectManager.GetUnitType(object), isHero = XHObjectManager.IsHero(object), killerUUID = killerUUID})
  end)
  if brtnwBossID and object.m_ObjectID == brtnwBossID and brtnwBuffer and brtnwMode == "auto" then brtnwSave("boss_dead") end
end

local function brtnwOnRevive(object)
  if brtnwStopped or not object then return end
  pcall(function()
    local hero = XHObjectManager.GetHero()
    if not hero or not brtnwOwned(object, hero) then return end
    brtnwSafeWrite({kind = "revive", objectUUID = object.m_ObjectID, isHero = XHObjectManager.IsHero(object)})
  end)
end

local function brtnwOnSkillStart(object, skillID)
  if brtnwStopped or not object then return end
  pcall(function()
    local hero = XHObjectManager.GetHero()
    if not hero or not brtnwOwned(object, hero) then return end
    local record = {kind = "skill_start", casterUUID = object.m_ObjectID, configID = XHObjectManager.GetConfigID(object), unitType = XHObjectManager.GetUnitType(object), skillID = skillID}
    local component = object.m_XHSkillComponent
    local skill = component and component:GetCurrentSkillInstance()
    if skill and skill:IsStart() and skill:GetID() == skillID and skill:GetStartTime() == XHBattleMain:GetTime() then
      if skill:IsClientRequest() then
        record.req = skill:GetClientRequestUUID()
        brtnwPresses[skill] = {req = record.req, id = skillID, owner = object}
      end
    else
      record.bg = true
    end
    brtnwSafeWrite(record)
  end)
end

local function brtnwOnSkillEnd(object, skillID, endType)
  if brtnwStopped or not object then return end
  pcall(function()
    for skill, item in pairs(brtnwPresses) do
      if item.owner == object and item.id == skillID and not skill:IsStart() then
        brtnwPresses[skill] = nil
        if skill:GetCastStateType() ~= XHSkillCastStateType.k_Backswing and skill:GetHitIndex() == 0 then
          brtnwSafeWrite({kind = "skill_cancel", req = item.req, endType = endType})
        end
        return
      end
    end
  end)
end

function XHDamageShow.BRTNWSkillCooldown(object, kindID, total, remain)
  if brtnwStopped or not object or object ~= XHObjectManager.GetHero() then return end
  brtnwSafeWrite({kind = "skill_cd", kindID = kindID, total = total, remain = remain})
end

function XHDamageShow.BRTNWSkillReply(object, clientRequestUUID, resultType)
  if brtnwStopped or not object or not clientRequestUUID or clientRequestUUID == 0 then return end
  if object ~= XHObjectManager.GetHero() then return end
  if resultType == nil then
    brtnwSafeWrite({kind = "skill_reply", req = clientRequestUUID, ok = true})
  else
    brtnwSafeWrite({kind = "skill_reply", req = clientRequestUUID, result = resultType})
  end
end

local brtnwListeners = {
  {"k_BuffAdd", brtnwOnBuffAdd},
  {"k_BuffUpdate", brtnwOnBuffUpdate},
  {"k_BuffRemove", brtnwOnBuffRemove},
  {"k_BuffRemoveAll", brtnwOnBuffRemoveAll},
  {"k_Dead", brtnwOnDead},
  {"k_Revive", brtnwOnRevive},
  {"k_SkillStart", brtnwOnSkillStart},
  {"k_SkillEnd", brtnwOnSkillEnd}
}

local brtnwMeterWatch = {}

local function brtnwOnStatistics(watch, responseData)
  if brtnwStopped or type(responseData) ~= "table" then return end
  XHDamageShow.BRTNWMeterRecord(responseData.statistics_data)
end

brtnwSetEvents = function(on)
  if on == brtnwEventsOn or not XHEventType or not XHBattleMain or not XHBattleMain.RegisterGlobalEvent then return end
  for _, item in ipairs(brtnwListeners) do
    local eventType = XHEventType[item[1]]
    if eventType then
      if on then
        XHBattleMain:RegisterGlobalEvent(eventType, item[2])
      else
        XHBattleMain:UnregisterGlobalEvent(eventType, item[2])
      end
    end
  end
  local statistics = Dispatcher and PtcContainer and PtcContainer.PtcB2C_OnNotifyDungeonStatistics
  if statistics then
    if on then
      Dispatcher.AddEventListener(statistics, brtnwOnStatistics, brtnwMeterWatch)
    else
      Dispatcher.RemoveEventListener(statistics, brtnwOnStatistics, brtnwMeterWatch)
    end
  end
  brtnwEventsOn = on
end
end

    local autoEnabled = XHDamageShow.BRTNWAutoEnabled
    XHDamageShow.BRTNWAutoEnabled = function()
      return F.enabled and autoEnabled()
    end

    F:Wrap(XHDamageShow, "Init", function(original)
      return function(self, uuid, owner, damageConfig, casterUUID, castPointX, castPointY, castPointZ, castAngle, damageResultType, damageTotalValue, shieldValue, damageCount, casterElementsType, elementsCorrectRatio, resultTargetType, sourceType, ...)
        local result = original(self, uuid, owner, damageConfig, casterUUID, castPointX, castPointY, castPointZ, castAngle, damageResultType, damageTotalValue, shieldValue, damageCount, casterElementsType, elementsCorrectRatio, resultTargetType, sourceType, ...)
        if owner and damageConfig and XHDamageShow.BRTNWRecording then
          F:Try("XHDamageShow.Init", XHDamageShow.BRTNWCaptureDamage, {sourceType = sourceType, casterUUID = casterUUID, damageID = damageConfig.ID, configSkillID = damageConfig.SkillID}, owner.m_ObjectID, damageResultType, damageTotalValue, shieldValue, damageCount, casterElementsType, elementsCorrectRatio)
        end
        return result
      end
    end)
  end)

  F:OnModule("MainGame/BattleLibs/Skill/XHSkillDamageCache", function(Cache)
    F:Before(Cache, "AddDamage", function(self, targetObject, damageResultType, damageTotalValue, shieldValue, damageCount, casterElementsType, elementsCorrectRatio, skillID)
      if Recording() then
        self.m_BRTNWSkillID = skillID
      elseif self.m_BRTNWSkillID then
        self.m_BRTNWSkillID = nil
      end
    end, {observe = true})
    F:Before(Cache, "Execute", function(self)
      if self.m_DamageList and Recording() then
        Notify("BRTNWSkillContext", self)
      end
    end, {observe = true})
  end)

  F:OnModule("MainGame/BattleLibs/Components/XHComponentSkill", function(Skill)
    F:Before(Skill, "SyncSkillStart", function(self, skillUUID, skillID, castPointX, castPointY, castPointZ, castAngle, targetUUID, castSpeed, clientRequestUUID)
      if Recording() then
        Notify("BRTNWSkillReply", self.m_Owner, clientRequestUUID, nil)
      end
    end, {observe = true})
    F:Before(Skill, "SyncSkillCastRequestResult", function(self, clientRequestUUID, skillCastResultType)
      if Recording() then
        Notify("BRTNWSkillReply", self.m_Owner, clientRequestUUID, skillCastResultType)
      end
    end, {observe = true})
    F:Before(Skill, "SyncSkillCoolDownUpdate", function(self, kindID, cdTotalTime, cdRemainTime)
      if Recording() then
        Notify("BRTNWSkillCooldown", self.m_Owner, kindID, cdTotalTime, cdRemainTime)
      end
    end, {observe = true})
  end)

  F:OnModule("MainGame/BattleLibs/Components/XHComponentBuff", function(Buff)
    local function ReadDiscarded(self, buffer, withRemoves)
      local owner = self.m_Owner
      local hero = XHObjectManager.GetHero()
      if not owner or not hero then
        return nil
      end
      local heroID = hero.m_ObjectID
      local adds, removes = {}, {}
      local count = buffer:ReadShort()
      for i = 1, count do
        local uuid = buffer:ReadInt()
        local id = buffer:ReadInt()
        local duration = buffer:ReadInt64()
        local stackCount = buffer:ReadShort()
        local elapse = buffer:ReadInt64()
        local casterUUID = buffer:ReadInt()
        local castAngle = buffer:ReadIntDegree()
        local isEnable = 1 == buffer:ReadUByte()
        local startIndex = buffer.BodyReadStartIndex
        local length = buffer:ReadShort()
        buffer:Reuse(startIndex + length)
        local config = XHBuffTableManager:Get(id)
        if config and config.SyncOtherType == XHBuffSyncOtherType.k_Caster and casterUUID ~= heroID and not XHFollowerManager.IsMaster(owner, hero) then
          adds[#adds + 1] = {uuid = uuid, id = id, duration = duration, stack = stackCount, elapse = elapse, casterUUID = casterUUID, enabled = isEnable}
        end
      end
      if withRemoves then
        local removeCount = buffer:ReadShort()
        for i = 1, removeCount do
          removes[#removes + 1] = buffer:ReadInt()
          buffer:ReadUByte()
        end
      end
      return adds, removes
    end

    local function Peek(self, buffer, withRemoves)
      local startIndex = buffer.BodyReadStartIndex
      local ok, adds, removes = pcall(ReadDiscarded, self, buffer, withRemoves)
      buffer:Reuse(startIndex)
      if ok then
        return adds, removes
      end
    end

    F:Before(Buff, "DoDeserializeSyncUpdate", function(self, buffer)
      if Recording() then
        local adds, removes = Peek(self, buffer, true)
        if adds and (#adds > 0 or #removes > 0) then
          Notify("BRTNWHiddenBuffs", self.m_Owner, adds, removes, false)
        end
      end
    end)
    F:Wrap(Buff, "DoDeserializeSyncInit", function(original)
      local function finish(self, adds, ...)
        if adds then
          Notify("BRTNWHiddenBuffs", self.m_Owner, adds, nil, true)
        end
        return ...
      end
      return function(self, buffer, ...)
        local adds = nil
        if Recording() then
          adds = Peek(self, buffer, false)
        end
        return finish(self, adds, original(self, buffer, ...))
      end
    end)
  end)

  F:OnModule("MainGame/UI/Module/Dungeon/Process/Model/InfoCoutDownData", function(Timer)
    F:Before(Timer, "SetCoutDownState", function(self, state)
      Notify("BRTNWTimerState", self.countDownState, state)
    end, {observe = true})
  end)

  F:OnModule("MainGame/UI/Module/Dungeon/Controller/DungeonController", function(Controller)
    F:Before(Controller, "ProcessStateType", function(self, stateType)
      Notify("BRTNWDungeonState", stateType)
    end, {observe = true})
    F:Before(Controller, "OnExitDungeon", function(self)
      Notify("BRTNWDungeonExit")
    end, {always = true, observe = true})
    F:Before(Controller, "OnAfterChangeScene", function(self)
      Notify("BRTNWSceneChanged")
    end, {always = true, observe = true})
    F:Before(Controller, "OnEnterDungeon", function(self)
      Notify("BRTNWDungeonEnter")
    end, {observe = true})
    F:After(Controller, "OnRegister", function(results, self)
      Dispatcher.AddEventListener(PtcContainer.PtcB2C_OnNotifyDungeonSettlement, function()
        Notify("BRTNWDungeonSettled")
      end)
    end, {always = true})
  end)

  F:OnModule("MainGame/UI/Module/UpperRight/View/Statistics/StatisticsComponent", function(StatisticsComponent)
local function brtnwAttachCaptureUI(view)
  if view.m_BRTNWRefreshCaptureUI and XHDamageShow and XHDamageShow.BRTNWSetCaptureListener then
    XHDamageShow.BRTNWSetCaptureListener(view.m_BRTNWRefreshCaptureUI)
    view.m_BRTNWRefreshCaptureUI()
  end
end

local function brtnwDetachCaptureUI(view)
  if XHDamageShow and XHDamageShow.BRTNWClearCaptureListener then
    XHDamageShow.BRTNWClearCaptureListener(view.m_BRTNWRefreshCaptureUI)
  end
end

local function brtnwCreateCaptureUI(view)
  if view.m_BRTNWDamageStart then
    return
  end
  local function notify(message, duration)
    AlertController.ShowTips(message, duration)
  end
  local function guarded(callback)
    return function(...)
      local ok, message = pcall(callback, ...)
      if not ok then
        notify("Combat Log controls could not complete this action.")
      end
    end
  end
  local function backend()
    if XHDamageShow and XHDamageShow.BRTNWCaptureStatus then
      return XHDamageShow
    end
    notify("Damage capture is unavailable.")
  end
  local function buildButton(view, name, title, slot)
    local cloned = UnityEngine.GameObject.Instantiate(view.dropDownBtn.gameObject)
    cloned.name = name
    cloned.transform:SetParent(view.m_Transform, false)
    local button = cloned:GetComponent(typeof(UnityEngine.UI.Button))
    local rect = cloned:GetComponent(typeof(UnityEngine.RectTransform))
    if not button or not rect then
      UnityEngine.GameObject.Destroy(cloned)
      return nil
    end
    button.onClick:RemoveAllListeners()
    local height = MainController.GetUILayoutType() == UILayoutType.PC and 36 or 30
    rect.anchorMin = Vector2.New(0.5, 0)
    rect.anchorMax = Vector2.New(0.5, 0)
    rect.pivot = Vector2.New(0.5, 0.5)
    rect.sizeDelta = Vector2.New(68, height)
    rect.anchoredPosition = Vector2.New(105 - slot * 70, 36 == height and -22 or 11)
    local icon = cloned.transform:Find("TweenRoot/zhujiemian_0189")
    if not icon then
      UnityEngine.GameObject.Destroy(cloned)
      return nil
    end
    icon.gameObject:SetActive(false)
    local label = cloned:GetComponentInChildren(typeof(SGEngine.UI.SGText))
    local labelRect = label and label.gameObject:GetComponent(typeof(UnityEngine.RectTransform))
    if not label or not labelRect then
      UnityEngine.GameObject.Destroy(cloned)
      return nil
    end
    labelRect.anchorMin = Vector2.New(0.5, 0.5)
    labelRect.anchorMax = Vector2.New(0.5, 0.5)
    labelRect.pivot = Vector2.New(0.5, 0.5)
    labelRect.anchoredPosition = Vector2.New(0, 0)
    labelRect.sizeDelta = Vector2.New(68, height)
    label.fontSize = 24
    label.text = title
    cloned:SetActive(true)
    return button, label
  end
  local function refresh(view)
    local api = backend()
    if not api then
      return
    end
    local state = api.BRTNWCaptureStatus()
    view.m_BRTNWDamageStart.interactable = true
    view.m_BRTNWDamageSave.interactable = state.pending
    view.m_BRTNWDamageAutoLabel.text = state.auto and "<color=#3DB22E>Auto</color>" or "Auto"
    if view.m_BRTNWAutoResults and state.autoResults ~= view.m_BRTNWAutoResults then
      notify(state.message, 4)
    end
    view.m_BRTNWAutoResults = state.autoResults
    if view.m_BRTNWAutoStarts and state.autoStarts ~= view.m_BRTNWAutoStarts and state.active then
      notify("Started logging", 3)
    end
    view.m_BRTNWAutoStarts = state.autoStarts
  end
  local function create()
    if not view or not view.dropDownBtn then
      return
    end
    if not view.m_BRTNWDamageStart then
      local start = buildButton(view, "BRTNW_DamageStart", "Start", 1)
      local save = buildButton(view, "BRTNW_DamageSave", "Save", 0)
      local auto, autoLabel = buildButton(view, "BRTNW_DamageAuto", "Auto", 2)
      if not start or not save or not auto then
        for _, made in ipairs({start or false, save or false, auto or false}) do
          if made then UnityEngine.GameObject.Destroy(made.gameObject) end
        end
        notify("Damage capture controls could not be created.")
        return
      end
      view.m_BRTNWDamageStart = start
      view.m_BRTNWDamageSave = save
      view.m_BRTNWDamageAuto = auto
      view.m_BRTNWDamageAutoLabel = autoLabel
      view:AddButtonListener(auto, guarded(function()
        local api = backend()
        if not api then return end
        local ok, message = api.BRTNWSetAuto(not api.BRTNWAutoEnabled())
        notify(message, 4)
        refresh(view)
      end))
      view:AddButtonListener(start, guarded(function()
        local api = backend()
        if not api then return end
        PopupController.ShowPopupSimpleInput("Start capture (clears unsaved)", nil, guarded(function(name)
          local ok, message = api.BRTNWStartCapture(name)
          notify(message)
          if not is_nil(view.m_GameObject) then
            refresh(view)
          end
        end), "Letters, digits, _ or - (1-64)", 64)
      end))
      view:AddButtonListener(save, guarded(function()
        local api = backend()
        if not api then return end
        local ok, message = api.BRTNWSaveCapture()
        notify(message, 4)
        refresh(view)
      end))
    end
    view.m_BRTNWRefreshCaptureUI = guarded(function()
      if not is_nil(view.m_GameObject) then refresh(view) end
    end)
    brtnwAttachCaptureUI(view)
  end
  guarded(create)()
end

    local huds = setmetatable({}, {__mode = "k"})

    local function showCaptureUI(view, on)
      for _, field in ipairs({"m_BRTNWDamageStart", "m_BRTNWDamageSave", "m_BRTNWDamageAuto"}) do
        local button = view[field]
        if nil ~= button then
          button.gameObject:SetActive(on)
        end
      end
    end

    F:Before(StatisticsComponent, "OnInit", function(self)
      brtnwCreateCaptureUI(self)
      huds[self] = true
      showCaptureUI(self, F.enabled)
    end, {always = true, observe = true})
    F:Before(StatisticsComponent, "OnOpen", function(self)
      if F.enabled then
        brtnwAttachCaptureUI(self)
      end
    end, {always = true, observe = true})
    F:Before(StatisticsComponent, "OnClose", function(self)
      brtnwDetachCaptureUI(self)
    end, {always = true, observe = true})
    F:Before(StatisticsComponent, "OnDestroy", function(self)
      huds[self] = nil
      brtnwDetachCaptureUI(self)
    end, {always = true, observe = true})

    F:OnToggle(function(enabled)
      for view in pairs(huds) do
        showCaptureUI(view, enabled)
        if enabled then
          brtnwAttachCaptureUI(view)
        else
          brtnwDetachCaptureUI(view)
        end
      end
    end)
  end)
end)
