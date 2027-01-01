local BRTNW = {}
local brtnwLoaderMarker = "__SEMICOLON_HOOK_LOADER__"
local brtnwPcall = pcall
local brtnwPack = table.pack
local brtnwUnpack = table.unpack
local brtnwRawset = rawset
local brtnwLogLines = {}
local brtnwLogPath
local brtnwLogMode = "a"
local brtnwFeatures = {}
local brtnwAfter = {}

BRTNW.SKIP = {}

function BRTNW.Log(text)
  brtnwPcall(function()
    if not brtnwLogPath then
      local root = UnityEngine and UnityEngine.Application and UnityEngine.Application.persistentDataPath
      if root and root ~= "" then
        brtnwLogPath = root .. "/rotnw-semicolon.log"
        brtnwPcall(function()
          local existing = io.open(brtnwLogPath, "rb")
          if existing then
            local size = existing:seek("end")
            existing:close()
            if size and size > 262144 then
              brtnwLogMode = "w"
            end
          end
        end)
      end
    end
    local stamp = "?"
    brtnwPcall(function() stamp = os.date("%Y-%m-%d %H:%M:%S") end)
    if #brtnwLogLines < 2000 then
      brtnwLogLines[#brtnwLogLines + 1] = stamp .. " " .. tostring(text)
    end
    if brtnwLogPath then
      local file = io.open(brtnwLogPath, brtnwLogMode)
      if file then
        brtnwLogMode = "a"
        for i = 1, #brtnwLogLines do
          file:write(brtnwLogLines[i], "\n")
        end
        file:close()
        brtnwLogLines = {}
      end
    end
  end)
end

function BRTNW.Trace(text)
  if true == BRTNW.DefaultOn then
    BRTNW.Log(text)
  end
end

local FeatureMeta = {}
FeatureMeta.__index = FeatureMeta

function FeatureMeta:Fail(reason)
  if self.active then
    self.active = false
    BRTNW.Log("FEATURE_FAILED " .. self.id .. " " .. tostring(reason))
  end
end

local brtnwModule
local brtnwGameFunction = setmetatable({}, {__mode = "k"})

local function brtnwNormalize(data)
  if string.sub(data, 1, 5) ~= "\27LuaT" then
    error("unexpected string.dump header")
  end
  local byte, sub, pack = string.byte, string.sub, string.pack
  local pos = 33
  local function u8()
    local b = byte(data, pos)
    pos = pos + 1
    return b
  end
  local function size()
    local x = 0
    while true do
      local b = u8()
      x = (x << 7) | (b & 0x7F)
      if b & 0x80 ~= 0 then
        return x
      end
    end
  end
  local function str()
    local n = size()
    if 0 == n then
      return nil
    end
    local s = sub(data, pos, pos + n - 2)
    pos = pos + n - 1
    return s
  end
  local parts = {}
  local function add(s)
    parts[#parts + 1] = s
  end
  local function proto()
    str()
    size()
    size()
    add(sub(data, pos, pos + 2))
    pos = pos + 3
    local n = size()
    add(pack("<I4", n))
    add(sub(data, pos, pos + 4 * n - 1))
    pos = pos + 4 * n
    n = size()
    add(pack("<I4", n))
    for _ = 1, n do
      local tag = u8()
      add(string.char(tag))
      if 0x03 == tag or 0x13 == tag then
        add(sub(data, pos, pos + 7))
        pos = pos + 8
      elseif 0x04 == tag or 0x14 == tag then
        add(pack("<s4", str() or ""))
      elseif 0x00 ~= tag and 0x01 ~= tag and 0x11 ~= tag then
        error("unknown constant tag " .. tag)
      end
    end
    local upvalues = size()
    pos = pos + 3 * upvalues
    n = size()
    add(pack("<I4", n))
    for _ = 1, n do
      proto()
    end
    local lineinfo = size()
    pos = pos + lineinfo
    for _ = 1, size() do
      size()
      size()
    end
    for _ = 1, size() do
      str()
      size()
      size()
    end
    n = size()
    if n ~= upvalues then
      error("upvalue names are missing from the game bytecode")
    end
    add(pack("<I4", n))
    for _ = 1, n do
      add(pack("<s4", str() or ""))
    end
  end
  proto()
  if pos ~= #data + 1 then
    error("string.dump has trailing bytes")
  end
  return table.concat(parts)
end

function BRTNW.Fingerprint(fn)
  local text = brtnwNormalize(string.dump(fn))
  local h = 0xcbf29ce484222325
  local byte = string.byte
  for i = 1, #text do
    h = (h ~ byte(text, i)) * 0x100000001b3
  end
  return string.format("%016x", h)
end

function BRTNW.Signature(fn)
  local info = debug.getinfo(fn, "u")
  return info.nparams .. (info.isvararg and "+" or "")
end

function FeatureMeta:Expect(fn, key, observe)
  local expected, log = BRTNW.Fingerprints, BRTNW.FingerprintLog
  if nil == expected and nil == log then
    return
  end
  local game = brtnwGameFunction[fn] or fn
  local id = tostring(brtnwModule) .. "|" .. tostring(key) .. (observe and "|sig" or "")
  local actual = observe and ("sig:" .. BRTNW.Signature(game)) or ("code:" .. BRTNW.Fingerprint(game))
  if nil ~= log then
    log[#log + 1] = {feature = self.id, id = id, value = actual, source = debug.getinfo(game, "S").source}
    return
  end
  local want = expected[self.id] and expected[self.id][id]
  if nil == want then
    BRTNW.Log("FINGERPRINT_MISSING " .. self.id .. " " .. id .. " " .. actual)
    return
  end
  if want ~= actual then
    BRTNW.Log("FINGERPRINT_CHANGED " .. self.id .. " " .. id .. " want=" .. tostring(want) .. " got=" .. actual)
    return
  end
  self.checked = self.checked + 1
  BRTNW.Trace("FINGERPRINT_OK " .. self.id .. " " .. id)
end

local function brtnwRunEntry(entry, module)
  local feature = entry.feature
  feature.pending = feature.pending - 1
  if not feature.active then
    return
  end
  local outer = brtnwModule
  brtnwModule = entry.name
  local ok, err = brtnwPcall(entry.callback, module)
  brtnwModule = outer
  if ok then
    feature.modules = feature.modules + 1
    BRTNW.Trace("MODULE_HOOKED " .. feature.id .. " " .. entry.name .. " hooks=" .. feature.hooks)
  else
    feature:Fail(entry.name .. ": " .. tostring(err))
  end
end

function FeatureMeta:OnModule(name, callback)
  self.pending = self.pending + 1
  local entry = {feature = self, callback = callback, name = name}
  local loaded = package.loaded[name]
  if type(loaded) == "table" then
    brtnwRunEntry(entry, loaded)
    return
  end
  local list = brtnwAfter[name]
  if not list then
    list = {}
    brtnwAfter[name] = list
  end
  list[#list + 1] = entry
end

function FeatureMeta:Wrap(holder, key, build, options)
  if type(holder) ~= "table" then
    error("hook owner for " .. tostring(key) .. " is " .. type(holder))
  end
  local original = holder[key]
  if type(original) ~= "function" then
    error("missing function " .. tostring(key))
  end
  local observe = nil ~= options and true == options.observe
  self:Expect(original, key, observe)
  local replacement = build(original)
  if type(replacement) ~= "function" then
    error("hook builder for " .. tostring(key) .. " returned " .. type(replacement))
  end
  local feature = self
  local always = nil ~= options and true == options.always
  local wrapper = function(...)
    if feature.active and (always or feature.enabled) then
      return replacement(...)
    end
    return original(...)
  end
  brtnwGameFunction[wrapper] = brtnwGameFunction[original] or original
  brtnwRawset(holder, key, wrapper)
  self.hooks = self.hooks + 1
  return original
end

function FeatureMeta:Before(holder, key, fn, options)
  local feature = self
  local observe = nil ~= options and true == options.observe
  return self:Wrap(holder, key, function(original)
    return function(...)
      local ok, flag, r1, r2, r3 = brtnwPcall(fn, ...)
      if not ok then
        feature:Fail(tostring(key) .. ": " .. tostring(flag))
        return original(...)
      end
      if observe then
        return original(...)
      end
      if flag == BRTNW.SKIP then
        if nil == r1 and nil == r2 and nil == r3 then
          return
        end
        return r1, r2, r3
      end
      return original(...)
    end
  end, options)
end

function FeatureMeta:After(holder, key, fn, options)
  local feature = self
  return self:Wrap(holder, key, function(original)
    return function(...)
      local results = brtnwPack(original(...))
      local ok, err = brtnwPcall(fn, results, ...)
      if not ok then
        feature:Fail(tostring(key) .. ": " .. tostring(err))
      end
      return brtnwUnpack(results, 1, results.n)
    end
  end, options)
end

function FeatureMeta:Instead(holder, key, fn)
  local feature = self
  return self:Wrap(holder, key, function(original)
    return function(...)
      local results = brtnwPack(brtnwPcall(fn, ...))
      if not results[1] then
        feature:Fail(tostring(key) .. ": " .. tostring(results[2]))
        return original(...)
      end
      return brtnwUnpack(results, 2, results.n)
    end
  end)
end

function FeatureMeta:OnToggle(fn)
  self.toggles[#self.toggles + 1] = fn
end

function BRTNW.With(holder, key, value, fn, ...)
  local previous = rawget(holder, key)
  brtnwRawset(holder, key, value)
  local results = brtnwPack(brtnwPcall(fn, ...))
  brtnwRawset(holder, key, previous)
  if not results[1] then
    error(results[2], 0)
  end
  return brtnwUnpack(results, 2, results.n)
end

function FeatureMeta:Try(label, fn, ...)
  local results = brtnwPack(brtnwPcall(fn, ...))
  if not results[1] then
    self:Fail(tostring(label) .. ": " .. tostring(results[2]))
    return false
  end
  return true, brtnwUnpack(results, 2, results.n)
end

function FeatureMeta:Guard(label, fn, ...)
  local ok, err = brtnwPcall(fn, ...)
  if not ok then
    self:Fail(tostring(label) .. ": " .. tostring(err))
  end
  return ok
end

function BRTNW.Upvalue(fn, name)
  if type(fn) ~= "function" then
    error("upvalue owner for " .. tostring(name) .. " is " .. type(fn))
  end
  for i = 1, 255 do
    local upName, value = debug.getupvalue(fn, i)
    if upName == nil then
      break
    end
    if upName == name then
      return value, i
    end
  end
  error("missing upvalue " .. tostring(name))
end

local function brtnwCatalogId(id)
  local ids = BRTNW.CatalogIdOf
  return ids and ids[id] or id
end

local function brtnwSwitchKey(id)
  return "BRTNW_Feature_" .. brtnwCatalogId(id)
end

local function brtnwReadSwitch(id, mobileDefaultOff)
  local ok, value = brtnwPcall(function()
    local prefs = UnityEngine.PlayerPrefs
    local key = brtnwSwitchKey(id)
    if prefs.HasKey(key) then
      return prefs.GetInt(key) ~= 0
    end
    return not (mobileDefaultOff and true == UnityEngine.Application.isMobilePlatform)
  end)
  return not ok or true == value
end

function BRTNW.Feature(id)
  for _, feature in ipairs(brtnwFeatures) do
    if feature.id == id then
      return feature
    end
  end
  return nil
end

function BRTNW.SetEnabled(id, on)
  local feature = BRTNW.Feature(id)
  if nil == feature or feature.fixed then
    return false
  end
  local enabled = on and true or false
  if enabled == feature.enabled then
    return true
  end
  feature.enabled = enabled
  local saved = brtnwPcall(function()
    local prefs = UnityEngine.PlayerPrefs
    prefs.SetInt(brtnwSwitchKey(id), enabled and 1 or 0)
    prefs.Save()
  end)
  for _, fn in ipairs(feature.toggles) do
    local ok, err = brtnwPcall(fn, enabled)
    if not ok then
      BRTNW.Log("FEATURE_TOGGLE_FAILED " .. id .. " " .. tostring(err))
    end
  end
  BRTNW.Trace("FEATURE_SET " .. id .. " enabled=" .. tostring(enabled) .. " saved=" .. tostring(saved))
  return true
end

function BRTNW.Define(id, body, options)
  local fixed = nil ~= options and true == options.fixed
  local feature = setmetatable({id = id, active = true, fixed = fixed,
    enabled = fixed or brtnwReadSwitch(id, nil ~= options and true == options.mobileDefaultOff), toggles = {}, hooks = 0,
    pending = 0, modules = 0, checked = 0}, FeatureMeta)
  brtnwFeatures[#brtnwFeatures + 1] = feature
  local ok, err = brtnwPcall(body, feature)
  if not ok then
    feature:Fail("define: " .. tostring(err))
  end
  return feature
end

function BRTNW.Report(label)
  for _, feature in ipairs(brtnwFeatures) do
    BRTNW.Trace("FEATURE " .. feature.id .. " " .. tostring(label) .. " active=" .. tostring(feature.active) .. " enabled=" .. tostring(feature.enabled) .. " hooks=" .. feature.hooks .. " modules=" .. feature.modules .. " pending=" .. feature.pending .. " checked=" .. feature.checked)
  end
end

local brtnwOriginalRequire = require
require = function(name, ...)
  local results = brtnwPack(brtnwOriginalRequire(name, ...))
  local list = brtnwAfter[name]
  if list ~= nil then
    brtnwAfter[name] = nil
    for _, entry in ipairs(list) do
      brtnwRunEntry(entry, results[1])
    end
  end
  return brtnwUnpack(results, 1, results.n)
end

rawset(_G, "BRTNW", BRTNW)


BRTNW.Catalog = {
  title = "Semicolon",
  text = {section = "Managed by rotnw-semicolon"},
  tabs = {
    {id = "features", label = "Features"},
  },
  sections = {
    {id = "map", label = "Map"},
    {id = "party", label = "Party"},
    {id = "combat", label = "Combat"},
    {id = "interface", label = "Interface"},
    {id = "tools", label = "Tools"},
  },
  entries = {
    {id = "compact-channel-ui", tab = "features", section = "map", name = "Compact Channel UI", desc = "Improves Channel display on mini-map", feature = "compact_channel_ui"},
    {id = "short-crystal-attempt-text", tab = "features", section = "interface", name = "Short Guarantee Text", desc = "Makes Rune Engine harmony guarantee text fit without scrolling", feature = "short_crystal_attempt_text"},
    {id = "endless-tower-first-floor", tab = "features", section = "interface", name = "Endless Tower 1F Button", desc = "Adds a button beside the Endless Tower that jumps back to 1F, so you no longer scroll down from your highest floor.", feature = "infinity_tower_first_floor"},
    {id = "compact-legend-cup-button", tab = "features", section = "interface", name = "Compact Legend Cup Button", desc = "Reduces the oversized Legend Cup button and removes the sparkle effect from main-screen function buttons.", feature = "compact_legend_cup_button"},
    {id = "fade-out-of-range-players", tab = "features", section = "party", name = "Raid Frame Improvement", desc = "Adds the heal-skill option to fade out-of-range players and marks troop members separated from you by a Time Echoes instance.", feature = "fade_out_of_range_players"},
    {id = "suppress-raid-popup-in-combat", tab = "features", section = "party", name = "Suppress Raid Popup in Combat", desc = "Hides popup frame that appears when clicking on a member during combat", feature = "suppress_raid_popup_in_combat"},
    {id = "claims-event-widget", tab = "features", section = "tools", name = "Claims Event Widget", desc = "Shows local daily claim status for supported activities in the activity window", feature = "claims_event_widget"},
    {id = "full-map-chest-markers", tab = "features", section = "map", name = "Full-Map Chest Markers", desc = "Shows exploration progress marks and quests available in the current scene on the full map, with icon toggles.", feature = "full_map_chests"},
    {id = "guild-league-battle-export", tab = "features", section = "tools", name = "Guild League Battle Export", desc = "Adds Export Main and Export Sub buttons to the Guild League Battle Record that copy every player's battle stats for both guilds to the clipboard.", feature = "guild_league_battle_export"},
    {id = "party-random-teleport", tab = "features", section = "map", name = "Giant Fly Wing Button", desc = "Adds a Giant Fly Wing button next to the Fly Wing on the map. Teleports you and following party members to a random spot.", feature = "party_random_teleport"},
    {id = "char-sim-export", tab = "features", section = "tools", name = "Char Sim Export", desc = "Adds an Export button next to Copy ID that copies your build for Char Sim.", feature = "char_sim_export"},
    {id = "combat-log", tab = "features", section = "combat", name = "Combat Log", desc = "Save detailed fight logs.", feature = "combat_log"},
    {id = "extended-options", tab = "features", section = "interface", name = "Extended Options", desc = "Allows users to adjust floating text, disable speech bubbles etc.", feature = "extended_options"},
    {id = "boss-presets", tab = "features", section = "tools", name = "Boss Presets", desc = "Adds a button beside the chat (mobile layout) or the skill bar (PC layout) that equips your best bound cards and Special Skills for a chosen boss, with per-boss presets you can adjust.", feature = "boss_presets"},
    {id = "apocalypse-auto", tab = "features", section = "tools", name = "Apocalypse Auto", desc = "Adds Preset and Auto buttons under Quick Select on the Apocalypse Absorb page. Pick the traits you want per gear slot and preset, and Auto transfers the best ones from your Starcores, asking before each change. Override swaps only the traits you choose, once, without changing your preset lists.", feature = "apocalypse_auto_transfer"},
    {id = "dismantle-filters", tab = "features", section = "tools", name = "Recycle & Dismantle Filters", desc = "Adds a Filters button to the Recycle and Dismantle lists: skip slots or Shadow gear, keep gear with Special Skills for your job, keep the best item per slot for chosen Special Skills, and keep Starcores with chosen traits. Gear Dismantle also gets an Unbound Orange box.", feature = "dismantle_filters"},
    {id = "bag-weight", tab = "features", section = "tools", name = "Weight Breakdown", desc = "Tap the bag's weight number to see your weight by item type, how much to drop to get under 90%, and Recycle or Dismantle buttons for the listed items.", feature = "bag_weight"},
    {id = "nameplate-filter", tab = "features", section = "interface", name = "Nameplate Filter", desc = "Choose who shows each part of the text under characters and pets (name, guild icon, title, title frame, rank badge, newbie tag, pet name): All, Party, Self or None, in the Nameplates tab of the Semicolon settings.", feature = "nameplate_filter"},
    {id = "banquet-frame-switch", tab = "features", section = "interface", name = "Banquet Frame Switch", desc = "During a Guild or Family Banquet, adds a button at the left edge to switch between the banquet panel and the Quest/Party panel. The banquet keeps running while its panel is hidden.", feature = "banquet_frame_switch"},
    {id = "chat-channel-filter", tab = "features", section = "interface", name = "HUD Chat Channels", desc = "Adds Guild, Party, Team and DM labels next to the HUD chat to show only that channel, with a line below to write in it (DMs to a chosen player, /r to reply). Recruit posts show the members' jobs and a Join button, and names and links can be clicked. On PC, drag the top edge to make the chat taller and use + / - for the text size. A Chat tab in the settings can pulse the channel, play a sound or hide the game's popup when someone tags you or sends you a DM. Off by default on phones.", feature = "chat_channel_filter"},
    {id = "tweaks", tab = "features", section = "interface", name = "Tweaks", desc = "Adds a Tweaks tab to the Semicolon settings to unload models you don't need: other players (All, Enemy, Friendly or Non-Party), pets, outfit effects and decorative NPCs, in the scenes you pick (Guild League, Siege, Airship, Open World or All). Hidden players keep their name; your own character and pet always stay. It can also hide on-screen announcements by type, mute the button click sound and, on PC, keep the sound on while the game is in the background.", feature = "tweaks"},
    {id = "pet-auto-switch", tab = "features", section = "combat", name = "Pet Auto Switch", desc = "Adds an Auto button beside the ? on the Pet Outrab page. While on, switches the active battle pet through battle position and reserves 1-3 in order whenever the next pet is ready.", feature = "pet_auto_switch"},
  }
}
BRTNW.CatalogIdOf = {
  ["full_map_chests"] = "full-map-chest-markers",
  ["compact_channel_ui"] = "compact-channel-ui",
  ["compact_legend_cup_button"] = "compact-legend-cup-button",
  ["short_crystal_attempt_text"] = "short-crystal-attempt-text",
  ["infinity_tower_first_floor"] = "endless-tower-first-floor",
  ["suppress_raid_popup_in_combat"] = "suppress-raid-popup-in-combat",
  ["fade_out_of_range_players"] = "fade-out-of-range-players",
  ["claims_event_widget"] = "claims-event-widget",
  ["extended_options"] = "extended-options",
  ["char_sim_export"] = "char-sim-export",
  ["guild_league_battle_export"] = "guild-league-battle-export",
  ["party_random_teleport"] = "party-random-teleport",
  ["combat_log"] = "combat-log",
  ["boss_presets"] = "boss-presets",
  ["apocalypse_auto_transfer"] = "apocalypse-auto",
  ["dismantle_filters"] = "dismantle-filters",
  ["bag_weight"] = "bag-weight",
  ["nameplate_filter"] = "nameplate-filter",
  ["banquet_frame_switch"] = "banquet-frame-switch",
  ["chat_channel_filter"] = "chat-channel-filter",
  ["tweaks"] = "tweaks",
  ["pet_auto_switch"] = "pet-auto-switch",
}
BRTNW.DefaultOn = false
BRTNW.Fingerprints = {
  ["apocalypse_auto_transfer"] = {
    ["MainGame/UI/Module/BagMain/Model/BagMainModel|CheckSkyStarAttrActive"] = "code:15705fc1065cffea",
    ["MainGame/UI/Module/BagMain/Model/BagMainModel|GetPbEquipLeftTime"] = "code:7dadc0ac3cf92cc8",
    ["MainGame/UI/Module/BagMain/Model/BagMainModel|SkyStarFxHaveLeftTime"] = "code:bc0ade450367d386",
    ["MainGame/UI/Module/Popup/View/PopupView|OnClose"] = "code:46a0a0e5b91b74e6",
    ["MainGame/UI/Module/Scheme/Controller/SchemeController|CheckAllCondition"] = "code:1ea61309e8725ec1",
    ["MainGame/UI/Module/SkyStar/Controller/SkyStarController|OnLoadCaseSkyStarInfo"] = "code:70215d8e419a4ae9",
    ["MainGame/UI/Module/SkyStar/Controller/SkyStarController|OnLoadCaseSkyStarInfoFail"] = "code:d11e2373effa5919",
    ["MainGame/UI/Module/SkyStar/Controller/SkyStarController|ReqSkyStarAffix"] = "code:965089ce538b1fa4",
    ["MainGame/UI/Module/SkyStar/Controller/SkyStarController|ReqUseAtkSkyStar"] = "code:36c92525127e1480",
    ["MainGame/UI/Module/SkyStar/Controller/SkyStarController|RequestCaseSkyStarInfo"] = "code:d027859eb3fb1ec5",
    ["MainGame/UI/Module/SkyStar/Model/SkyStarModel|GetPlanSlotSkyStarInfo"] = "code:af9ca621695a5e38",
    ["MainGame/UI/Module/SkyStar/Model/SkyStarModel|SetCurrentEditSlotId"] = "code:c6a3f7ad8ca9ddfd",
    ["MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent|BeforeStarCharacterChange"] = "code:6d5309cd06eabb64",
    ["MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent|OnAttackStatusChange"] = "code:9223dce4ab34465e",
    ["MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent|OnClose"] = "code:6f88139af092fe76",
    ["MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent|OnCurrentCaseIdChange"] = "code:9a854fc706dc0c72",
    ["MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent|OnCurrentEditSlotIdChange"] = "code:6d757e09fe5aa80c",
    ["MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent|OnCurrentSelectStarCoreUUIDChange"] = "code:77954571297b0838",
    ["MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent|OnInit"] = "code:d82a10a4f4f77dd6",
    ["MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent|OnOpen"] = "code:11b214c0d0806474",
    ["MainGame/UI/Module/SkyStar/View/SkyStarCultivateComponent/SkyStarCultivateComponent|OnStarCharacterChange"] = "code:da4d38daf3cdf80d",
  },
  ["bag_weight"] = {
    ["MainGame/UI/Module/BagMain/View/BagMainView|BindEvent"] = "code:f6a0daab3fd96e73",
    ["MainGame/UI/Module/BagMain/View/BagMainView|OnClose"] = "code:1d8577dbba0df58e",
    ["MainGame/UI/Module/BagMain/View/BagMainView|SetSortingOrder"] = "code:c2650f6e9fed22e7",
    ["MainGame/UI/Module/BagTips/View/BagTipsView|CheckRefineSell"] = "code:c5e924d716c15a6c",
    ["MainGame/UI/Module/BagTips/View/BagTipsView|OnSellEvent"] = "code:6d714fdaa3ae8e4c",
    ["MainGame/UI/Module/ItemDecompose/Controller/ItemDecomposeController|IsUnlock"] = "code:884b1385be54951f",
    ["MainGame/UI/Module/ItemDecompose/Controller/ItemDecomposeController|OpenTipsDecomposeView"] = "code:97119fed46bc2c36",
    ["MainGame/UI/Module/ItemDecompose/Model/ItemDecomposeModel|ItemDecomposeIsShow"] = "code:0611d750e9e3d59f",
  },
  ["banquet_frame_switch"] = {
    ["MainGame/UI/Module/GuildBanquet/Controller/GuildBanquetController|CloseGuildBanquetView"] = "code:075a4cb90edd0f2f",
    ["MainGame/UI/Module/GuildBanquet/View/Component/BanquetProgressComponent|OnClose"] = "code:e2986cbf132e4e99",
    ["MainGame/UI/Module/GuildBanquet/View/Component/BanquetProgressComponent|OnOpen"] = "code:e46e8970761588a7",
    ["MainGame/UI/Module/LeftLayout/View/LeftFunctionView|OnClose"] = "code:a178e56a82d68db0",
    ["MainGame/UI/Module/LeftLayout/View/LeftFunctionView|OnOpen"] = "code:e7bd68b8992a80ec",
    ["MainGame/UI/Module/Main/View/MainView_PC|ChangeCurState"] = "code:ff3139aa09e84b65",
    ["MainGame/UI/Module/Main/View/MainView_PC|GetStateUIUrlList"] = "code:5a54a956b0fa5412",
  },
  ["boss_presets"] = {
    ["MainGame/UI/Module/BagMain/Model/BagMainModel|SlotChangeEvent"] = "code:fea40e0471a83fd9",
    ["MainGame/UI/Module/BagRefine/Controller/BagRefineController|ReqEquipSwap"] = "code:d3b1c2575acf15ee",
    ["MainGame/UI/Module/BagRefine/Controller/BagRefineController|ReqEquipSwap.BuildEquipSwapData"] = "code:04810faaf232edcd",
    ["MainGame/UI/Module/BagRefine/Controller/BagRefineController|ReqEquipSwap.SendEquipSwapDataList"] = "code:8d0e31266cba3eae",
    ["MainGame/UI/Module/BagRefine/Controller/BagRefineController|ReqEquipSwap.SendEquipSwapDataList.ApplySwapResult"] = "code:86fcd00313a9959d",
    ["MainGame/UI/Module/BagRefine/Controller/BagRefineController|SendEquipRemoveCard"] = "code:8118b1e0a0850545",
    ["MainGame/UI/Module/BagRefine/Controller/BagRefineController|SendOnUseItem"] = "code:f12d6748ff3f82be",
    ["MainGame/UI/Module/GuildLeague/Model/GuildLeagueModel|BattleFieldStageDataChangeEvent"] = "code:5f9ccdd071ffa19e",
    ["MainGame/UI/Module/Main/PCView/SkillView_PC|OnInit"] = "code:ed476de8a825f153",
    ["MainGame/UI/Module/Main/PCView/SkillView_PC|RefreshQiDan"] = "code:f75071f56676c4af",
    ["MainGame/UI/Module/Main/View/DwonRightView|OnInit"] = "code:ac6f88e9e419a552",
  },
  ["char_sim_export"] = {
    ["MainGame/UI/Module/RoleInfo/View/RoleInfoInformationView|OnInit"] = "code:f470612958dd27ec",
  },
  ["chat_channel_filter"] = {
    ["MainGame/UI/Module/Chat/ChatController|OpenView"] = "code:69dfd902b2adc063",
    ["MainGame/UI/Module/Chat/View/ChatMainView|OnChatUpdate"] = "code:027abfa0eef79192",
    ["MainGame/UI/Module/Chat/View/ChatMainView|OnDestroy"] = "code:b50ba4e7ec5c503f",
    ["MainGame/UI/Module/Chat/View/ChatMainView|OnInit"] = "code:a5e72a571deef984",
    ["MainGame/UI/Module/Chat/View/ChatMainView|OnOpen"] = "code:f40c87c8ec9dce03",
    ["MainGame/UI/Module/Chat/View/ChatMainView|SetContentActive"] = "code:14e4e4692baed3ec",
    ["MainGame/UI/Module/Chat/View/MainChatItem|OnPlayerDataChange"] = "code:185f479f7628f938",
    ["MainGame/UI/Module/CommonInvitation/Controller/CommonInvitationController|OpenCommonInvitationView"] = "code:3afb4081ea361c2e",
    ["MainGame/UI/Module/CommonInvitation/Model/CommonInvitationModel|ConvertAtInvitation"] = "code:0ed32f6930dbfab5",
    ["MainGame/UI/Module/CommonInvitation/Model/CommonInvitationModel|ConvertPrivateChat"] = "code:650c4d4ad2c5b63e",
    ["MainGame/UI/Module/Main/Component/ChatCollectionView|OnChatUpdate"] = "code:ccc131ad76d7ccf7",
    ["MainGame/UI/Module/Main/Component/ChatCollectionView|OnDestroy"] = "code:bb2c18be727a18e3",
    ["MainGame/UI/Module/Main/Component/ChatCollectionView|OnOpen"] = "code:f44fe6f22fcac572",
  },
  ["claims_event_widget"] = {
    ["MainGame/UI/Module/ActivityOverview/Controller/ActivityOverviewController|OnRegister"] = "code:8fc08a625c183cc8",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewItem|OnItemInit"] = "code:c95c51bfac56d1c6",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewItem|OnRecycle"] = "code:330167f26f0f8dea",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewItem|OnSetItemData"] = "code:a09926bd11af5d7c",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewTabItem|OnItemInit"] = "code:a902118956dcef13",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewTabItem|OnRecycle"] = "code:92e16c4470c7b420",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewTabItem|OnSetItemData"] = "code:c5ffd24b7994247e",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewView|OnActivityTabChanged"] = "code:9601faee8f09578e",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewView|OnClose"] = "code:cfa742b6cf5bd370",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewView|OnOpen"] = "code:1fcea0705fc4401c",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewView|OnReceiveActivityData"] = "code:784081fdb142130b",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewView|OnReceiveActivityRewardData"] = "code:f5b4394dec931a53",
    ["MainGame/UI/Module/ActivityOverview/View/ActivityOverviewView|ReFlushUI"] = "code:7eefaffb0eabe487",
    ["MainGame/UI/Module/Alert/Controller/AlertController|ShowTips|sig"] = "sig:3",
    ["MainGame/UI/Module/Dialogue/View/DialogueChooseItem|OnItemClick"] = "code:555dde6b50b812fe",
  },
  ["combat_log"] = {
    ["MainGame/BattleLibs/Components/XHComponentBuff|DoDeserializeSyncInit"] = "code:88315c17516c0218",
    ["MainGame/BattleLibs/Components/XHComponentBuff|DoDeserializeSyncUpdate"] = "code:18c09c75dad0ffe9",
    ["MainGame/BattleLibs/Components/XHComponentSkill|SyncSkillCastRequestResult|sig"] = "sig:3",
    ["MainGame/BattleLibs/Components/XHComponentSkill|SyncSkillCoolDownUpdate|sig"] = "sig:4",
    ["MainGame/BattleLibs/Components/XHComponentSkill|SyncSkillStart|sig"] = "sig:13",
    ["MainGame/BattleLibs/Damage/XHDamageShow|Init"] = "code:1728847f8664ccb8",
    ["MainGame/BattleLibs/Skill/XHSkillDamageCache|AddDamage|sig"] = "sig:9",
    ["MainGame/BattleLibs/Skill/XHSkillDamageCache|Execute|sig"] = "sig:2",
    ["MainGame/UI/Module/Dungeon/Controller/DungeonController|OnAfterChangeScene|sig"] = "sig:1",
    ["MainGame/UI/Module/Dungeon/Controller/DungeonController|OnEnterDungeon|sig"] = "sig:1",
    ["MainGame/UI/Module/Dungeon/Controller/DungeonController|OnExitDungeon|sig"] = "sig:1",
    ["MainGame/UI/Module/Dungeon/Controller/DungeonController|OnRegister"] = "code:fa45b081f67911be",
    ["MainGame/UI/Module/Dungeon/Controller/DungeonController|ProcessStateType|sig"] = "sig:2",
    ["MainGame/UI/Module/Dungeon/Process/Model/InfoCoutDownData|SetCoutDownState|sig"] = "sig:2",
    ["MainGame/UI/Module/UpperRight/View/Statistics/StatisticsComponent|OnClose|sig"] = "sig:1",
    ["MainGame/UI/Module/UpperRight/View/Statistics/StatisticsComponent|OnDestroy|sig"] = "sig:1",
    ["MainGame/UI/Module/UpperRight/View/Statistics/StatisticsComponent|OnInit|sig"] = "sig:1",
    ["MainGame/UI/Module/UpperRight/View/Statistics/StatisticsComponent|OnOpen|sig"] = "sig:1",
  },
  ["compact_channel_ui"] = {
    ["MainGame/UI/Module/UpperRight/View/Radar/RadarView|OnDestroy"] = "code:7032840520d80be6",
    ["MainGame/UI/Module/UpperRight/View/Radar/RadarView|OnInit"] = "code:b180b150b519f96c",
    ["MainGame/UI/Module/UpperRight/View/Radar/RadarView|RefreshName"] = "code:e6d491992f6bc92a",
  },
  ["compact_legend_cup_button"] = {
    ["MainGame/UI/Module/UpperRight/View/Function/FunctionBtn|SetData"] = "code:ccca31c1ea370681",
  },
  ["dismantle_filters"] = {
    ["MainGame/UI/Module/BagMain/Model/BagMainModel|ItemSellCondition"] = "code:11649d3973a8109e",
    ["MainGame/UI/Module/BagMain/View/BagMainSellComponent|RefreshToggle"] = "code:3b4632a8e480fe48",
    ["MainGame/UI/Module/BagMain/View/BagMainSellComponent|SetToggle|sig"] = "sig:2",
    ["MainGame/UI/Module/BagMain/View/BagMainView|OnClose"] = "code:1d8577dbba0df58e",
    ["MainGame/UI/Module/BagMain/View/BagMainView|SetSortingOrder"] = "code:c2650f6e9fed22e7",
    ["MainGame/UI/Module/ItemDecompose/View/BagMainDecompose|ClickToggle"] = "code:024c4826755ffb7a",
    ["MainGame/UI/Module/ItemDecompose/View/BagMainDecompose|ItemIsCanToggle"] = "code:97f7003123904f4c",
    ["MainGame/UI/Module/ItemDecompose/View/BagMainDecompose|RefreshToggleLogic|sig"] = "sig:1",
    ["MainGame/UI/Module/ItemDecompose/View/BagMainDecompose|RefreshToggleShow"] = "code:46c21f162d34b834",
    ["MainGame/UI/Module/ItemDecompose/View/DecomposeSkyStarFilterUI|IsMeetFilter"] = "code:0c91a4c10c19d963",
  },
  ["extended_options"] = {
    ["Engine/Systems/ObjectSystem/SGPet|ShowBubble"] = "code:cd4d2dea155afd7f",
    ["MainGame/BattleLibs/Damage/XHDamageShowManager|CheckDamageFloatValid"] = "code:26c19937a8f6c27c",
    ["MainGame/BattleLibs/Damage/XHDamageShowManager|CheckExpFloatValid"] = "code:8b048bf8c912c1e5",
    ["MainGame/BattleLibs/Damage/XHDamageShowUtilities|ShowDamageCommon"] = "code:9892189c848adf1d",
    ["MainGame/BattleLibs/UI/XHHUDManager|ShowSkillName"] = "code:9bcd85b4c9008de8",
    ["MainGame/UI/Module/GuildGVG/View/TargetListView|OnClose"] = "code:b161f57c9bcf553e",
    ["MainGame/UI/Module/GuildGVG/View/TargetListView|OnOpen"] = "code:804a2eae60c0c411",
    ["MainGame/UI/Module/UserSetting/Controller/UserSettingController|HandleSettingFunc"] = "code:e0aee4506693758e",
    ["MainGame/UI/Module/UserSetting/Model/UserSettingModel|SetFuncValue"] = "code:d577be24b523788b",
    ["MainGame/UI/Module/UserSetting/View/Component/SettingDropItem|InitFilter"] = "code:559871b9121fddd4",
    ["MainGame/UI/Module/UserSetting/View/SettingPanelBase|GetGroupListData"] = "code:ac41c02b5f984e15",
    ["MainGame/UI/Module/UserSetting/View/SettingPanelBase|InitFuncPanelList"] = "code:ff3841b2703b5811",
  },
  ["fade_out_of_range_players"] = {
    ["MainGame/UI/Module/LeftLayout/View/Team/TeamMainMemberItem|OnItemInit"] = "code:2f80e87eee8b6e8f",
    ["MainGame/UI/Module/LeftLayout/View/Team/TeamMainMemberItem|OnRecycle"] = "code:2d00633424e02cd5",
    ["MainGame/UI/Module/LeftLayout/View/Team/TeamMainMemberItem|OnSetItemData"] = "code:29af36317b0a046f",
    ["MainGame/UI/Module/LeftLayout/View/Team/TeamMainMemberItem|OnUpdate"] = "code:8e8bf4c94891f877",
    ["MainGame/UI/Module/SkillUp/View/SkillSettingModuleComponent|SetData"] = "code:f47abbadc15360ff",
    ["MainGame/UI/Module/SkillUp/View/SkillSettingToggleModule|OnInit"] = "code:d1ac683da5a79722",
    ["MainGame/UI/Module/SkillUp/View/SkillSettingToggleModule|SetData"] = "code:ea87fc37482095f1",
    ["MainGame/UI/Module/Troop/View/TroopMemberItem|OnItemDestroy"] = "code:c781e2f9384a9d4d",
    ["MainGame/UI/Module/Troop/View/TroopMemberItem|OnItemInit"] = "code:ae89c7304f61d224",
    ["MainGame/UI/Module/Troop/View/TroopMemberItem|OnOnlineValueChanged"] = "code:1ae0eee99e532825",
    ["MainGame/UI/Module/Troop/View/TroopMemberItem|OnRecycle"] = "code:97e0f16fda98e9b4",
    ["MainGame/UI/Module/Troop/View/TroopMemberItem|OnSetItemData"] = "code:161a6e59926d11fa",
    ["MainGame/UI/Module/Troop/View/TroopMemberItem|OnTroopMemberTypeValueChanged"] = "code:56a59ff633c7b7f3",
  },
  ["full_map_chests"] = {
    ["MainGame/BattleLibs/BattleMessage/XHBattleMessageReceiver|k_FuncList.ST_INTERACTIVE_OBJECT_MOVE_GUIDE_INTERACT_SYNC"] = "code:2041f32618e8b4ac",
    ["MainGame/BattleLibs/BattleMessage/XHBattleMessageReceiver|k_FuncList.ST_INTERACT_INTERACTIVE_OBJECT_DIRECT_RESULT_SYNC"] = "code:a1ca6e231213008d",
    ["MainGame/BattleLibs/Components/XHComponentInteractiveObjectManager|DoDeserializeSyncInit"] = "code:3156218e0f496b0e",
    ["MainGame/BattleLibs/Components/XHComponentInteractiveObjectManager|DoDeserializeSyncUpdate"] = "code:b45411d60d6d179a",
    ["MainGame/BattleLibs/InteractiveObject/XHInteractiveObjectManager|AddInteractiveObjectData"] = "code:098ff9ae714653f7",
    ["MainGame/BattleLibs/InteractiveObject/XHInteractiveObjectManager|RemoveInteractiveObjectInfo"] = "code:5d1d96a07807bf02",
    ["MainGame/BattleLibs/InteractiveObject/XHInteractiveObjectManager|UpdateInteractiveObjectData"] = "code:4ea28ea1d4a4730c",
    ["MainGame/UI/Module/Map/Model/MapData/MapData_InteractiveObj|Destroy"] = "code:1d69ef27cb52cdd4",
    ["MainGame/UI/Module/Map/Model/MapData/MapData_InteractiveObj|InitBaseData"] = "code:be8e2e2ea8491b72",
    ["MainGame/UI/Module/Map/View/MapView|OnInit"] = "code:7643d368113cf14e",
    ["MainGame/UI/Module/Map/View/MapView|SwitchPanel"] = "code:afcfb48d314cae25",
    ["MainGame/UI/Module/Map/View/Mark/MapMarkBase|RefreshIcon"] = "code:e31676102fedfa12",
    ["MainGame/UI/Module/Map/View/MiniMap/MiniMapBase|ClearUI"] = "code:42d60dbda19b1113",
    ["MainGame/UI/Module/Map/View/MiniMap/MiniMapBase|RefreshMark"] = "code:0310c99ba61607b5",
    ["MainGame/UI/Module/MapExploration/Controller/MapExplorationController|OnRegister"] = "code:76e4ebd09564e9c8",
    ["MainGame/UI/Module/MapExploration/Controller/MapExplorationController|OnRestart"] = "code:ac6f88e9e419a552",
  },
  ["guild_league_battle_export"] = {
    ["MainGame/UI/Module/GuildLeague/View/GuildLeagueBattleResultDetailView|Ctor"] = "code:4e7301f59bcf44a8",
    ["MainGame/UI/Module/GuildLeague/View/GuildLeagueBattleResultDetailView|OnInit"] = "code:39d87db5ef2f22dc",
    ["MainGame/UI/Module/GuildLeague/View/GuildLeagueBattleResultDetailView|OnOpen"] = "code:6bbffc2155b98062",
  },
  ["infinity_tower_first_floor"] = {
    ["MainGame/UI/Module/InfinityTower/View/InfinityTowerView|OnInit"] = "code:4dc9c32bae71f089",
  },
  ["nameplate_filter"] = {
    ["Engine/Systems/ObjectSystem/Components/ComponentHUDPetFoot|InitUI"] = "code:770b95a7fc55f5c9",
    ["Engine/Systems/ObjectSystem/Components/ComponentHUDPlayerFoot|InitUI"] = "code:5153b4f081d6b96c",
    ["Engine/Systems/ObjectSystem/Components/ComponentHUDPlayerFoot|OnNewbieOrReturnTagChange"] = "code:a92a932fcd585b69",
    ["Engine/Systems/ObjectSystem/Components/ComponentHUDPlayerFoot|Reset"] = "code:3053a8cd45bfd317",
    ["Engine/Systems/ObjectSystem/Components/ComponentHUDPlayerFoot|UpdateGuildInfo"] = "code:31ef591b5d97492b",
    ["Engine/Systems/ObjectSystem/Components/ComponentHUDPlayerFoot|UpdateHonorInfo"] = "code:4e515baa38bd6856",
    ["Engine/Systems/ObjectSystem/Components/ComponentHUDPlayerFoot|UpdateMemberInfo"] = "code:5f3c3d468902533e",
    ["Engine/Systems/ObjectSystem/Components/ComponentHUDPlayerFoot|UpdateTitleInfo"] = "code:d908d50c37d290bc",
    ["Engine/Systems/ObjectSystem/Components/HUD/MeshHUDObj/MeshHUDLabelIcon|RefreshUIByHonorLv"] = "code:d3de0c94e8052f76",
    ["MainGame/BattleLibs/Pet/XHPetManager|GetPetObjectList"] = "code:98cb68f082918c83",
    ["MainGame/UI/Module/Troop/Model/TroopMainData|ConvertPbTeamFullDataList"] = "code:4fe0ad1eaec2115a",
    ["MainGame/UI/Module/Troop/Model/TroopMainData|GetTroopTeamDataByPlayerId"] = "code:56e888bcc61b2639",
  },
  ["options_menu"] = {
    ["MainGame/UI/Module/UserSetting/Model/UserSettingModel|InitializeCategoryList"] = "code:a001fc3dbae6c602",
    ["MainGame/UI/Module/UserSetting/View/UserSettingView|OpenPanelByTab"] = "code:914e6d21953ab4e1",
  },
  ["party_random_teleport"] = {
    ["MainGame/UI/Module/Map/View/MapAreaPanel|BindUIEvent"] = "code:fd9b345d76dadf3e",
    ["MainGame/UI/Module/Map/View/MapAreaPanel|OnDestroy"] = "code:fa71efb259f924b5",
  },
  ["pet_auto_switch"] = {
    ["MainGame/UI/Module/PetMain/Controller/PetMainController|OnRegister"] = "code:91d6dc10f06a293d",
    ["MainGame/UI/Module/PetMain/View/PetBattleInfoView|OnInit"] = "code:911799c2f3c391b0",
    ["MainGame/UI/Module/PetMain/View/PetInBattleView|OnDestroy"] = "code:3399bc8cac8df488",
    ["MainGame/UI/Module/PetMain/View/PetInBattleView|OnInit"] = "code:8161b064682216a6",
    ["MainGame/UI/Module/PetMain/View/PetInBattleView|ShowPageInfo"] = "code:465e3269991acc46",
  },
  ["short_crystal_attempt_text"] = {
    ["MainGame/UI/Module/TalentNew/View/TalentNewCompoundView|RefreshCompoundOneItem"] = "code:d5fc167a2625be72",
  },
  ["suppress_raid_popup_in_combat"] = {
    ["MainGame/UI/Module/Troop/Controller/TroopController|OpenShotCutView"] = "code:5ac57a9e8a6a656c",
  },
  ["tweaks"] = {
    ["Engine/Audio/AudioManager|OnInitComplete"] = "code:545156563f54f88c",
    ["Engine/Audio/AudioManager|PlayUISound"] = "code:d93c8ef78d742365",
    ["Engine/Audio/AudioManager|SetSoundVolume"] = "code:64e4deea0eb82ea4",
    ["Engine/Game/Managers/CoreCallbackManager|Init"] = "code:1da44810bfcde8e3",
    ["Engine/Systems/ObjectSystem/Components/ComponentBase|IsOwnerExceedsMaxNum"] = "code:fc10d944b64bbe26",
    ["Engine/Systems/ObjectSystem/SGObject|GetBudgetRenderCeiling"] = "code:d7bdedaba5efe758",
    ["Engine/Systems/ObjectSystem/SGObject|ResolveDesiredRenderState"] = "code:b95c685b3515a075",
    ["Engine/Systems/ObjectSystem/SGPet|IsLogicEmptyModel"] = "code:8f71865b3d6b492d",
    ["Engine/Systems/ObjectSystem/SGPlayer|IsExceedsMaxNum"] = "code:c6ea14af0d6ec30e",
    ["Engine/UI/Event/Dispatcher|Init"] = "code:43fc2247e3d3f132",
    ["MainGame/BattleLibs/Bridge/XHSGObjectBridge|CreateClientObject"] = "code:3ad8f169d00173c8",
    ["MainGame/BattleLibs/Effects/XHEffectManager|End"] = "code:ec26e54c2181b970",
    ["MainGame/BattleLibs/Effects/XHEffectManager|ShouldCreateFashionEffect"] = "code:b5f7d177a06a831e",
    ["MainGame/BattleLibs/Effects/XHEffectManager|Start"] = "code:eb347c4b2438ff21",
    ["MainGame/BattleLibs/Effects/XHEffectManager|TryEnqueueOtherPlayerFashionRestore"] = "code:a6079662f2c94d44",
    ["MainGame/BattleLibs/ObjectModelQuality/XHModelQualityManager|GetStallRuntimeMaxLimit"] = "code:34ef9b3a6f12fd3c",
    ["MainGame/BattleLibs/SceneNpc/Data/XHNpcDataBase|Init"] = "code:8cc0a112e00b24e3",
    ["MainGame/BattleLibs/SceneNpc/Data/XHNpcDataBase|UpdateFovBySceneDetailQuality"] = "code:a12b14504859a732",
    ["MainGame/UI/Module/Marquee/Model/MarqueeModel|AddMsgRoll"] = "code:9650bba74ffa36fa",
    ["MainGame/UI/Module/Marquee/View/MarqueeView|SetEndTime"] = "code:e72220659cd242e6",
    ["MainGame/UI/Module/Troop/Model/TroopMainData|ConvertPbTeamFullDataList"] = "code:4fe0ad1eaec2115a",
    ["MainGame/UI/Module/Troop/Model/TroopMainData|GetTroopTeamDataByPlayerId"] = "code:56e888bcc61b2639",
  },
}
BRTNW.Trace("LOADER_START " .. brtnwLoaderMarker .. " " .. tostring(_VERSION))


BRTNW.Define("options_menu", function(F)
  local catalog = BRTNW.Catalog
  local tabId = 9100
  local rowHeight = 96
  local columnX = 397
  local titleHeight = 58

  local function buildPanel(view)
    local Core_ForLuaUtility = SGEngine.Core.ForLuaUtility
    local rectType = typeof(UnityEngine.RectTransform)
    local imageType = typeof(SGEngine.UI.SGImage)
    local canvasGroupType = typeof(UnityEngine.CanvasGroup)
    local scrollRectType = typeof(UnityEngine.UI.ScrollRect)
    local maskType = System.Type.GetType("UnityEngine.UI.RectMask2D, UnityEngine.UI")

    local function place(rect, anchorMinX, anchorMinY, anchorMaxX, anchorMaxY, pivotX, pivotY, width, height, x, y)
      rect.anchorMin = Vector2.New(anchorMinX, anchorMinY)
      rect.anchorMax = Vector2.New(anchorMaxX, anchorMaxY)
      rect.pivot = Vector2.New(pivotX, pivotY)
      rect.sizeDelta = Vector2.New(width, height)
      rect.anchoredPosition = Vector2.New(x, y)
    end

    local function makeObject(name, parent)
      local object = UnityEngine.GameObject.New(name)
      local rect = Core_ForLuaUtility.GetOrAddComponent(object, rectType)
      CommonUtil.ResetTransform(object.transform, parent)
      return object, rect
    end

    local function settle(ui, x, y)
      local rect = ui.m_GameObject:GetComponent(rectType)
      rect.anchorMin = Vector2.New(0.5, 1)
      rect.anchorMax = Vector2.New(0.5, 1)
      rect.pivot = Vector2.New(0.5, 1)
      rect.anchoredPosition = Vector2.New(x, y)
      local group = ui.m_GameObject:GetComponent(canvasGroupType)
      if nil ~= group then
        group.alpha = 1
      end
      return group
    end

    local TabRow = class("BRTNWOptionsTabRow", BaseUI)
    local TitleRow = class("BRTNWOptionsTitleRow", BaseUI)
    local SwitchRow = class("BRTNWOptionsSwitchRow", BaseUI)

    function SwitchRow:OnInit()
      self:AddButtonListener(self.btn, function()
        if nil ~= self.onToggle then
          self.onToggle(self)
        end
      end)
      self:AddButtonListener(self.tipsBtn, function()
        if nil ~= self.desc and "" ~= self.desc then
          CommonTipController:ShowCommonTips(self.desc)
        end
      end)
    end

    local rootObject, rootRect = makeObject("BRTNW_Options", view.panelRoot.transform)
    place(rootRect, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 1600, 830, 136, -13)

    local function addTitle(content, label, top)
      local title = view:CreateUI("SettingFuncTitleItem", content, nil, TitleRow)
      if nil == title then
        error("SettingFuncTitleItem prefab is not available")
      end
      settle(title, 0, top)
      title.txtTitleName.text = label
    end

    addTitle(rootObject, catalog.title, 0)
    local tabRow = view:CreateUI("SettingSelectItem", rootObject, nil, TabRow)
    if nil == tabRow then
      error("SettingSelectItem prefab is not available")
    end
    settle(tabRow, 0, -titleHeight)
    tabRow.text.text = ""
    local buttonListRect = tabRow.btnList
    buttonListRect.anchorMin = Vector2.New(0, 0.5)
    buttonListRect.anchorMax = Vector2.New(0, 0.5)
    buttonListRect.pivot = Vector2.New(0, 0.5)
    buttonListRect.anchoredPosition = Vector2.New(76, 0)

    local scrollTop = titleHeight + 104
    local scrollObject, scrollRectTransform = makeObject("Scroll", rootObject.transform)
    place(scrollRectTransform, 0.5, 1, 0.5, 1, 0.5, 1, 1600, 830 - scrollTop, 0, -scrollTop)
    local scrollRect = Core_ForLuaUtility.GetOrAddComponent(scrollObject, scrollRectType)
    local viewportObject, viewportRect = makeObject("Viewport", scrollObject.transform)
    place(viewportRect, 0, 0, 1, 1, 0.5, 0.5, 0, 0, 0, 0)
    if nil ~= maskType then
      Core_ForLuaUtility.GetOrAddComponent(viewportObject, maskType)
    end
    local viewportImage = Core_ForLuaUtility.GetOrAddComponent(viewportObject, imageType)
    viewportImage.IsEmpty = true
    viewportImage.raycastTarget = true
    scrollRect.viewport = viewportRect
    scrollRect.horizontal = false
    scrollRect.vertical = true

    local rows = {}
    local pages = {}
    local tabButtons = {}
    local currentIndex = 1
    local tabs = {}
    for _, tabInfo in ipairs(catalog.tabs) do
      tabs[#tabs + 1] = {id = tabInfo.id, label = tabInfo.label}
    end
    for _, extra in ipairs(BRTNW.OptionTabs or {}) do
      local feature = BRTNW.Feature(extra.feature)
      if nil ~= feature and feature.active then
        tabs[#tabs + 1] = {id = extra.feature, label = extra.label, build = extra.build}
      end
    end

    local function refreshRow(row)
      local entry = row.entry
      local feature = entry.feature and BRTNW.Feature(entry.feature) or nil
      row.text.text = entry.name
      row.desc = entry.desc
      row.defaultIconObj:SetActive(false)
      row.tipsBtnObj:SetActive(true)
      if nil == feature then
        row.btn.gameObject:SetActive(false)
        if nil ~= row.group then
          row.group.alpha = 0.6
        end
        return
      end
      local on = feature.enabled and feature.active
      row.btn.gameObject:SetActive(true)
      row.close:SetActive(not on)
      row.open:SetActive(on)
      if nil ~= row.group then
        row.group.alpha = feature.active and 1 or 0.6
      end
    end

    local function toggle(row)
      local entry = row.entry
      local feature = entry.feature and BRTNW.Feature(entry.feature) or nil
      if nil == feature or not feature.active then
        return
      end
      BRTNW.SetEnabled(entry.feature, not feature.enabled)
      refreshRow(row)
    end

    local function addRow(content, entry, slot, top)
      local row = view:CreateUI("SettingSwitchItem", content, nil, SwitchRow)
      if nil == row then
        error("SettingSwitchItem prefab is not available")
      end
      local column = (slot - 1) % 2
      row.group = settle(row, column == 0 and -columnX or columnX, top - math.floor((slot - 1) / 2) * rowHeight)
      row.entry = entry
      row.onToggle = toggle
      refreshRow(row)
      rows[#rows + 1] = row
      return math.floor((slot - 1) / 2) + 1
    end

    local shown = {}
    for _, tabInfo in ipairs(tabs) do
      local content, contentRect = makeObject("Page_" .. tabInfo.id, viewportObject.transform)
      if nil ~= tabInfo.build then
        place(contentRect, 0, 1, 1, 1, 0.5, 1, 0, 830 - scrollTop, 0, 0)
        local ok, page = pcall(tabInfo.build, {view = view, object = content, rect = contentRect, scroll = scrollRect})
        if ok then
          pages[#pages + 1] = {object = content, rect = contentRect, show = page and page.Show}
          shown[#shown + 1] = tabInfo
        else
          BRTNW.Log("OPTIONS_TAB_FAILED " .. tostring(tabInfo.id) .. " " .. tostring(page))
          content:SetActive(false)
        end
      else
        local ordered = {}
        for pass = 1, 2 do
          for _, section in ipairs(catalog.sections) do
            for _, entry in ipairs(catalog.entries) do
              if entry.tab == tabInfo.id and entry.section == section.id and (pass == 1) == (nil ~= entry.feature) then
                ordered[#ordered + 1] = entry
              end
            end
          end
        end
        local top = -8
        local used = 0
        for slot, entry in ipairs(ordered) do
          used = addRow(content, entry, slot, top)
        end
        top = top - used * rowHeight
        place(contentRect, 0, 1, 1, 1, 0.5, 1, 0, -top + 8, 0, 0)
        pages[#pages + 1] = {object = content, rect = contentRect}
        shown[#shown + 1] = tabInfo
      end
    end

    local function selectTab(index)
      currentIndex = index
      for i, page in ipairs(pages) do
        page.object:SetActive(i == index)
        if i == index then
          scrollRect.content = page.rect
          page.rect.anchoredPosition = Vector2.New(0, 0)
          if nil ~= page.show then
            local ok, err = pcall(page.show)
            if not ok then
              BRTNW.Log("OPTIONS_TAB_FAILED " .. tostring(shown[i].id) .. " " .. tostring(err))
            end
          end
        end
      end
      for _, button in ipairs(tabButtons) do
        button:SetSelect(button.index == index)
        button:RefreshLineActive(index)
      end
    end

    for index, tabInfo in ipairs(shown) do
      local button = tabRow:CreateUI("SettingSelectBtn", tabRow.btnList)
      if nil == button then
        error("SettingSelectBtn prefab is not available")
      end
      tabButtons[index] = button
      button:SetItemData(index, {OptionName = tabInfo.label, Option = {index}}, index == #shown, 1, function(value)
        selectTab(value)
      end)
      button:SetActive(true)
    end

    selectTab(1)

    local panel = {}
    function panel:SetActive(value)
      rootObject:SetActive(value)
    end
    function panel:ShowPanel()
      for _, row in ipairs(rows) do
        refreshRow(row)
      end
      selectTab(currentIndex)
    end
    function panel:Close()
    end
    return panel
  end

  F:OnModule("MainGame/UI/Module/UserSetting/Model/UserSettingModel", function(Model)
    F:After(Model, "InitializeCategoryList", function(results, self)
      ObservableTable.New(self.categoryTree, {id = tabId, content = catalog.title, subID = tabId})
    end)
  end)

  F:OnModule("MainGame/UI/Module/UserSetting/View/UserSettingView", function(View)
    F:Before(View, "OpenPanelByTab", function(self)
      local panel = self.panelList[tabId]
      if UserSettingModel.selectTabIndex == tabId then
        if nil == panel then
          self.panelList[tabId] = buildPanel(self)
        end
      elseif nil ~= panel and self.curTabIndex ~= tabId then
        panel:SetActive(false)
      end
    end)
  end)
end, {fixed = true})

local brtnwMainBytes = ORIGINAL_MAIN_BYTECODE
local brtnwMainChunk, brtnwMainError = load(brtnwMainBytes, "@Main", "b")
if not brtnwMainChunk then
  BRTNW.Log("MAIN_LOAD_FAILED " .. tostring(brtnwMainError))
  error(brtnwMainError)
end
local brtnwMainResults = table.pack(brtnwMainChunk(...))
BRTNW.Report("main_chunk")
return table.unpack(brtnwMainResults, 1, brtnwMainResults.n)
