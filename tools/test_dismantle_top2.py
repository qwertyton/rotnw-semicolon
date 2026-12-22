"""Exercise the Dismantle Filters Keep Top 2 logic and button wiring."""

from __future__ import annotations

from pathlib import Path

from lupa import lua54

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "src" / "dismantle_filters.lua").read_text(encoding="utf-8-sig")

L = lua54.LuaRuntime(encoding="utf-8")
env = L.globals()

helper = r'''
PREFS = {}
SAVES = 0

function JsonEncode(value)
  local function encode(item)
    local kind = type(item)
    if "table" == kind then
      local keys = {}
      for key in pairs(item) do
        keys[#keys + 1] = key
      end
      table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
      local parts = {}
      for _, key in ipairs(keys) do
        parts[#parts + 1] = "[" .. encode(key) .. "]=" .. encode(item[key])
      end
      return "{" .. table.concat(parts, ",") .. "}"
    elseif "string" == kind then
      return string.format("%q", item)
    elseif "number" == kind then
      return tostring(item)
    elseif "boolean" == kind then
      return item and "true" or "false"
    elseif "nil" == kind then
      return "nil"
    end
    error("unsupported type: " .. kind)
  end
  return "return " .. encode(value)
end

function JsonDecode(text)
  local chunk = assert(load(text, "@json", "t", {}))
  return chunk()
end

UnityEngine = {
  PlayerPrefs = {
    HasKey = function(key) return PREFS[key] ~= nil end,
    GetString = function(key) return PREFS[key] or "" end,
    SetString = function(key, value) PREFS[key] = value end,
    Save = function() SAVES = SAVES + 1 end,
  },
}
RoleInfoModel = {playerData = {playerId = 12345, jobData = {jobId = 1}}}
CONST = {BagTips = {ValueType = {attr = 1, buff = 2}}}
AttributeConfig = {
  [201] = {ShowName = "ATK%"},
  [202] = {ShowName = "ATK"},
  [301] = {ShowName = "Max HP%"},
}
BuffConfigTable = {
  [9001] = {Name = "Aggressive"},
  [9002] = {Name = "Defensive"},
}
DisasterDungeonSeasonAttrConfig = {}
SkyStarEntryAttributeTableConfig = {
  [1] = {Type = 1, Quality = 4},
  [2] = {Type = 1, Quality = 5},
  [3] = {Type = 1, Quality = 6},
  [4] = {Type = 1, Quality = 3},
  [10] = {Type = 2, BuffId = 9001, Quality = 5},
  [11] = {Type = 2, BuffId = 9001, Quality = 6},
  [12] = {Type = 2, BuffId = 9001, Quality = 4},
  [13] = {Type = 2, BuffId = 9002, Quality = 5},
}
ItemConfig = {
  [1301] = {ItemType = 130},
  [1302] = {ItemType = 130},
  [1303] = {ItemType = 130},
  [9999] = {ItemType = 1},
}
LIBRARY = {
  [1301] = {AssemblyType = {4}},
  [1302] = {AssemblyType = {6}},
  [1303] = {AssemblyType = {9, 10}},
  [9999] = {AssemblyType = {4}},
}
CULTIVATE = {
  GetSkyStarLibraryTableByItemID = function(self, itemId) return LIBRARY[itemId] end,
}
SkyStarModel = {
  GetCultivateData = function(self) return CULTIVATE end,
  CheckSpecialAttribute = function(self, attrId) return nil end,
}
BAG = {}
BagMainModel = {
  MainCurrentTableId = 1,
  GetBagItems = function(self) return BAG end,
  GetPbEquipLeftTime = function(self, item, entry)
    if nil ~= item.left then return item.left end
    return 10000
  end,
}
ItemBagTypeConfig = {[1] = {Id = 307}, [2] = {Id = 302}, [3] = {Id = 202}}

function attr(attrType, value, level)
  return {shadow_type = 1, attr = {attr_type = attrType, attr_value = value}, level = level}
end

function buff(buffId, level)
  return {shadow_type = 2, buff = {buff_id = buffId}, level = level}
end

function star(uuid, itemId, entries, left)
  return {uuid = uuid, item_id = itemId, left = left, pbItem = {skystar = {{entry_attrs = entries}}}}
end

function is_nil(value) return value == nil end
LOG = {}
AFTER = {}
WRAP = {}
local modules = {}
local function newF()
  return {
    enabled = true,
    OnModule = function(self, name, fn)
      modules[name] = modules[name] or {}
      modules[name][#modules[name] + 1] = fn
    end,
    After = function(self, target, method, fn, opts)
      AFTER[target] = AFTER[target] or {}
      AFTER[target][method] = fn
    end,
    Before = function(self, target, method, fn, opts) end,
    Wrap = function(self, target, method, fn, opts)
      WRAP[target] = WRAP[target] or {}
      WRAP[target][method] = fn
    end,
    OnToggle = function() end,
  }
end
F = newF()
BRTNW = {
  Define = function(name, fn) fn(F) end,
  Log = function(msg) LOG[#LOG + 1] = tostring(msg) end,
}
function TRIGGER_MODULE(name, target)
  for _, fn in ipairs(modules[name] or {}) do
    fn(target)
  end
end
'''

L.execute(helper)
env.DEFINE_SOURCE = SOURCE
L.execute("assert(load(DEFINE_SOURCE, '@dismantle_filters'))()")

result = L.execute(
    r'''
local M = BRTNW.DismantleFilters
local function assert_equal(actual, expected, label)
  if actual ~= expected then
    error((label or "assertion failed") .. ": expected " .. tostring(expected) ..
      ", got " .. tostring(actual), 2)
  end
end

-- Fresh store defaults: Top 2 is empty and keeps nothing.
assert_equal(type(M.Store().top), "table", "top store table")
assert_equal(M.Store().topAll, false, "topAll default false")
assert_equal(M.ActiveCount("top"), 0, "top count empty")
assert_equal(next(M.Store().top), nil, "top store empty")
assert_equal(M.TopKept(star("x", 1301, {})), false, "nothing kept by default")

-- Traits carry numeric values: %/flat attrs use effective attr_value, buffs use quality.
BAG = {
  star("w1", 1301, {attr(201, 300, 1)}),
  star("w2", 1301, {attr(201, 360, 1)}),
  star("w3", 1301, {attr(201, 400, 1)}),
  star("a1", 1302, {attr(201, 100, 1)}),
  star("a2", 1302, {attr(201, 200, 1)}),
  star("a3", 1302, {attr(201, 300, 1)}),
  star("c1", 1303, {attr(301, 500, 1)}),
  star("c2", 1303, {attr(301, 600, 1)}),
  star("flat1", 1301, {attr(202, 50, 1)}),
}
local w1 = M.Traits(BAG[1])[1]
assert_equal(w1.key, "a201", "attr key")
assert_equal(w1.value, 300, "percent trait value")
assert_equal(w1.quality, 4, "attr quality")
local flat1 = M.Traits(BAG[9])[1]
assert_equal(flat1.key, "a202", "flat key")
assert_equal(flat1.value, 50, "flat trait number")

-- Multi-select: top 2 highest-scoring Starcore per gear slot among eligible pieces
-- (accessories share one group; selected traits qualify a piece).
M.Store().top = {a201 = "ATK%", a301 = "Max HP%"}
M.NewPass()
local kept = M.TopKeepSet()
for _, uuid in ipairs({"w2", "w3", "a2", "a3", "c1", "c2"}) do
  assert_equal(kept[uuid], true, "kept " .. uuid)
end
for _, uuid in ipairs({"w1", "a1", "flat1"}) do
  assert_equal(kept[uuid], nil, "not kept " .. uuid)
end
assert_equal(M.TopKept(BAG[3]), true, "TopKept w3")
assert_equal(M.TopKept(BAG[1]), false, "TopKept w1")
assert_equal(M.TopKept(BAG[8]), true, "TopKept c2")
assert_equal(M.TopKept(BAG[9]), false, "TopKept unmatched flat1")
assert_equal(M.ActiveCount("top"), 2, "top count selected traits")

-- Every trait part on a Starcore counts toward its score, even an unselected trait.
BAG = {
  star("x1", 1301, {attr(201, 100, 1), attr(202, 100, 1)}),
  star("x2", 1301, {attr(201, 150, 1)}),
  star("x3", 1301, {attr(201, 130, 1)}),
  star("x4", 1301, {attr(202, 999, 1)}),
}
M.Store().top = {a201 = "ATK%"}
M.NewPass()
kept = M.TopKeepSet()
assert_equal(kept.x1, true, "all parts counted: x1 score 200")
assert_equal(kept.x2, true, "x2 score 150")
assert_equal(kept.x3, nil, "x3 score 130 dropped")
assert_equal(kept.x4, nil, "piece without chosen trait is not eligible")

-- All traits mode keeps top 2 per trait per gear type (a kept Starcore
-- counts for every trait it has, and its other traits are not removed).
BAG = {
  star("w1", 1301, {attr(201, 300, 1)}),
  star("w2", 1301, {attr(201, 360, 1)}),
  star("w3", 1301, {attr(201, 400, 1)}),
  star("w4", 1301, {attr(202, 50, 1)}),
  star("w5", 1301, {attr(202, 70, 1)}),
  star("w6", 1301, {attr(202, 60, 1)}),
  star("a1", 1302, {attr(301, 100, 1)}),
}
M.Store().top = {}
M.Store().topAll = true
M.NewPass()
kept = M.TopKeepSet()
-- a201 bucket: w3 (400), w2 (360); a202 bucket: w5 (70), w6 (60); a301 armor: a1.
for _, uuid in ipairs({"w2", "w3", "w5", "w6", "a1"}) do
  assert_equal(kept[uuid], true, "all traits kept " .. uuid)
end
for _, uuid in ipairs({"w1", "w4"}) do
  assert_equal(kept[uuid], nil, "all traits dropped " .. uuid)
end
assert_equal(M.TopKept(BAG[3]), true, "all traits TopKept w3")
assert_equal(M.TopKept(BAG[1]), false, "all traits TopKept w1")
assert_equal(M.TopKept(BAG[7]), true, "all traits keeps armor top")
M.Store().topAll = false
M.NewPass()

-- Multiple chosen traits in one gear type each keep their own top 2; a shared
-- Starcore is kept once and its other traits remain part of its score.
BAG = {
  star("w1", 1301, {attr(201, 100, 1)}),
  star("w2", 1301, {attr(201, 90, 1)}),
  star("w3", 1301, {attr(201, 80, 1)}),
  star("w4", 1301, {attr(202, 50, 1)}),
  star("w5", 1301, {attr(202, 40, 1)}),
  star("w6", 1301, {attr(202, 30, 1)}),
  star("wmix", 1301, {attr(201, 10, 1), attr(202, 999, 1)}),
}
M.Store().top = {a201 = "ATK%", a202 = "ATK"}
M.NewPass()
kept = M.TopKeepSet()
assert_equal(kept.wmix, true, "mixed orb kept by both trait buckets")
assert_equal(kept.w1, true, "a201 top kept w1")
assert_equal(kept.w2, nil, "a201 third dropped w2")
assert_equal(kept.w4, true, "a202 top kept w4")
assert_equal(kept.w5, nil, "a202 third dropped w5")
assert_equal(kept.w6, nil, "a202 fourth dropped w6")
M.Store().top = {}
M.NewPass()

-- Percent traits and flat traits are independent groups; selecting flat uses its number.
BAG = {
  star("w1", 1301, {attr(201, 300, 1)}),
  star("w2", 1301, {attr(201, 360, 1)}),
  star("w3", 1301, {attr(201, 400, 1)}),
  star("a1", 1302, {attr(201, 100, 1)}),
  star("a2", 1302, {attr(201, 200, 1)}),
  star("a3", 1302, {attr(201, 300, 1)}),
  star("c1", 1303, {attr(301, 500, 1)}),
  star("c2", 1303, {attr(301, 600, 1)}),
  star("flat1", 1301, {attr(202, 50, 1)}),
}
M.Store().top = {a202 = "ATK"}
M.NewPass()
assert_equal(M.TopKept(BAG[9]), true, "flat selected kept")
-- add a second flat item in armor slot (different group) and verify each group keeps its own top 2
BAG[#BAG + 1] = star("flat2", 1302, {attr(202, 70, 1)})
BAG[#BAG + 1] = star("flat3", 1302, {attr(202, 80, 1)})
BAG[#BAG + 1] = star("flat4", 1302, {attr(202, 60, 1)})
M.NewPass()
kept = M.TopKeepSet()
assert_equal(kept.flat1, true, "weapon flat kept")
assert_equal(kept.flat3, true, "armor flat top")
assert_equal(kept.flat2, true, "armor flat second")
assert_equal(kept.flat4, nil, "armor flat third dropped")
assert_equal(kept.w3, nil, "other trait not kept")

-- Season effectiveness scales attr_value the same way Apocalypse Auto does.
BAG = {
  star("w3", 1301, {attr(201, 400, 1)}, 10000),
  star("wold", 1301, {attr(201, 1000, 1)}, 5000),
  star("w1", 1301, {attr(201, 300, 1)}, 10000),
}
M.Store().top = {a201 = "ATK%"}
M.NewPass()
kept = M.TopKeepSet()
assert_equal(kept.wold, true, "decayed old starcore effective value 500")
assert_equal(kept.w3, true, "current starcore 400")
assert_equal(kept.w1, nil, "lower starcore dropped")

-- Buff/skill traits have no number: rank by quality; ties: quality then uuid (strict top 2).
BAG = {
  star("b5", 1301, {buff(9001, 10)}),
  star("b6", 1301, {buff(9001, 11)}),
  star("b4", 1301, {buff(9001, 12)}),
  star("f1", 1302, {attr(202, 50, 1)}),
  star("f2", 1302, {attr(202, 50, 2)}),
  star("f3", 1302, {attr(202, 50, 1)}),
  star("f4", 1302, {attr(202, 50, 1)}),
}
local b5 = M.Traits(BAG[1])[1]
assert_equal(b5.key, "b9001", "buff key")
assert_equal(b5.value, 5, "buff value uses quality")
M.Store().top = {b9001 = "Aggressive", a202 = "ATK"}
M.NewPass()
kept = M.TopKeepSet()
assert_equal(kept.b6, true, "highest quality buff kept")
assert_equal(kept.b5, true, "second quality buff kept")
assert_equal(kept.b4, nil, "lowest quality buff dropped")
assert_equal(kept.f2, true, "tie value: higher quality kept")
assert_equal(kept.f1, true, "tie value/quality: lower uuid kept")
assert_equal(kept.f3, nil, "strict top 2 drops third tied")
assert_equal(kept.f4, nil, "strict top 2 drops fourth tied")

-- Non-Starcore items are ignored.
BAG = {
  star("w3", 1301, {attr(201, 400, 1)}),
  {uuid = "gear", item_id = 9999, pbItem = {skystar = {{entry_attrs = {attr(201, 999, 3)}}}}},
  star("w2", 1301, {attr(201, 360, 1)}),
  star("w1", 1301, {attr(201, 300, 1)}),
}
M.Store().top = {a201 = "ATK%"}
M.NewPass()
kept = M.TopKeepSet()
assert_equal(kept.gear, nil, "gears are not Starcore candidates")
assert_equal(kept.w3, true, "w3 kept")
assert_equal(kept.w2, true, "w2 kept")
assert_equal(kept.w1, nil, "w1 dropped")

-- Saved top keys still appear in the catalog even when no bag Starcore has them.
M.Store().top.a999 = "Ghost Trait"
M.NewPass()
local found
for _, trait in ipairs(M.TraitCatalog()) do
  if "a999" == trait.key then found = trait end
end
assert(found ~= nil and "Ghost Trait" == found.label, "saved top trait in catalog")

-- Save persists the top selections.
M.Store().top.a999 = nil
M.Save()
local saved = JsonDecode(PREFS["BRTNW_DismantleFilters_12345"])
assert_equal(saved.top.a201, "ATK%", "saved top selection")
assert_equal(saved.topAll, false, "saved topAll default")
assert_equal(saved.apoQ, 0, "existing defaults preserved")

-- IsMeetFilter hook: kept Top 2 items return false; others keep the native result.
local FilterUI = {}
TRIGGER_MODULE("MainGame/UI/Module/ItemDecompose/View/DecomposeSkyStarFilterUI", FilterUI)
local hook = AFTER[FilterUI] and AFTER[FilterUI].IsMeetFilter
assert(hook ~= nil, "IsMeetFilter hook registered")
local r1 = {true}
hook(r1, {}, BAG[1])
assert_equal(r1[1], false, "hook excludes top kept w3")
local r2 = {true}
hook(r2, {}, BAG[4])
assert_equal(r2[1], true, "hook leaves unkept w1")
local r3 = {false}
hook(r3, {}, BAG[4])
assert_equal(r3[1], false, "hook never turns false into true")
local r4 = {true}
hook(r4, {}, {uuid = "missing"})
assert_equal(r4[1], true, "unknown item stays true")

-- Button refresh: Top 2 and Filters both show in Starcore tab; Top 2 is hidden elsewhere.
local function fakeGo()
  return {active = nil, SetActive = function(self, value) self.active = value end}
end
local host = {kind = "decompose", button = fakeGo(), buttonText = {}, topButton = fakeGo(), topButtonText = {}}
M.RefreshButton(host)
assert_equal(host.button.active, true, "filters visible on star tab")
assert_equal(host.topButton.active, true, "top 2 visible on star tab")
assert_equal(host.topButtonText.text, "Top 2 (1)", "top 2 active count")
M.Store().topAll = true
M.RefreshButton(host)
assert_equal(host.topButtonText.text, "Top 2 (All)", "top 2 all traits label")
M.Store().topAll = false
M.NewPass()
BagMainModel.MainCurrentTableId = 2
M.RefreshButton(host)
assert_equal(host.button.active, true, "filters visible on gear tab")
assert_equal(host.topButton.active, false, "top 2 hidden on gear tab")
BagMainModel.MainCurrentTableId = 3
local sellHost = {kind = "sell", button = fakeGo(), buttonText = {}, topButton = fakeGo(), topButtonText = {}}
M.RefreshButton(sellHost)
assert_equal(sellHost.button.active, true, "filters visible on sell tab")
assert_equal(sellHost.topButton.active, false, "top 2 hidden on sell tab")
BagMainModel.MainCurrentTableId = 1
F.enabled = false
M.RefreshButton(host)
assert_equal(host.button.active, false, "filters hidden when disabled")
assert_equal(host.topButton.active, false, "top 2 hidden when disabled")
F.enabled = true
M.RefreshButton(host)
assert_equal(host.topButton.active, true, "top 2 back when enabled")

-- UI smoke: open the Keep Top 2 panel with a minimal kit and toggle a trait chip.
BAG = {
  star("w3", 1301, {attr(201, 400, 1)}),
  star("w2", 1301, {attr(201, 360, 1)}),
  star("w1", 1301, {attr(201, 300, 1)}),
  star("a1", 1302, {attr(301, 500, 1)}),
}
M.Store().top = {a201 = "ATK%", a301 = "Max HP%"}
M.Store().topAll = false
M.NewPass()
Color = {New = function(r, g, b, a) return {r = r, g = g, b = b, a = a} end}
Vector2 = {New = function(x, y) return {x = x, y = y} end}
System = {Type = {GetType = function(name) return {name = name} end}}
function typeof(value) return value end
UnityEngine.Canvas = {t = "canvas"}
UnityEngine.RectTransform = {t = "rect"}
Window = {BagMainView = 7}
UIManager = {GetUI = function() return nil end}
local function makeLayer()
  local L = {clicks = {}, labels = {}, boxes = 0}
  function L:begin() self.clicks = {}; self.labels = {}; self.boxes = 0 end
  function L:finish() end
  function L:box(x, y, w, h, color, onClick)
    self.boxes = self.boxes + 1
    if nil ~= onClick then self.clicks[#self.clicks + 1] = onClick end
  end
  function L:label(x, y, w, h, str) self.labels[#self.labels + 1] = tostring(str) end
  return L
end
local function makeGo(name)
  local go = {name = name, active = true}
  go.transform = {
    SetAsLastSibling = function() end,
    SetLocalScale = function() end,
  }
  function go:SetActive(value) self.active = value end
  return go
end
local K = {Core = {GetOrAddComponent = function(go, t) return {} end},
  rectType = {t = "rect"}, textType = {t = "text"}, shapeType = {t = "shape"}, buttonType = {t = "button"},
  TextAnchor = {MiddleLeft = 1, MiddleCenter = 2}}
function K.node(name, parent)
  local go = makeGo(name)
  local rect = {sizeDelta = {x = 0, y = 0}, anchoredPosition = {x = 0, y = 0}}
  return go, rect
end
function K.centered(rect, width, height) rect.sizeDelta = {x = width, y = height} end
function K.click(go, onClick) go.onClick = onClick end
function K.layer(parent)
  local L = makeLayer()
  parent.layer = L
  return L
end
function K.scroll(parent, x, y, w, h)
  local go = makeGo("content")
  go.transform = {SetAsLastSibling = function() end, SetLocalScale = function() end}
  local rect = {sizeDelta = {x = 0, y = 0}, anchoredPosition = {x = 0, y = 0}}
  local scroll = {StopMovement = function() end}
  return go, rect, scroll
end
local uiHost = {
  kind = "decompose",
  canvas = {transform = {}},
  canvasRect = {rect = {width = 1280, height = 720}},
  kit = K,
}
M.OpenTopPanel(uiHost)
local panel = uiHost.topPanel
assert(panel ~= nil, "top panel built")
assert_equal(panel.root.active, true, "top panel active")
local clicks = panel.list.clicks
assert(#clicks >= 2, "top panel has All and trait chips")
clicks[1]()
assert_equal(M.Store().topAll, true, "All chip enables all traits")
assert_equal(M.Store().top.a201, "ATK%", "All mode keeps explicit trait selection")
assert_equal(M.Store().top.a301, "Max HP%", "All mode keeps every selected trait")
local allClicks = panel.list.clicks
assert_equal(allClicks[2] ~= clicks[1], true, "panel redraws after All click")
allClicks[1]()
assert_equal(M.Store().topAll, false, "All chip toggles off")
assert_equal(M.Store().top.a201, "ATK%", "All off restores preserved trait selection")
assert_equal(M.Store().top.a301, "Max HP%", "All off restores all preserved traits")
-- All on then click a trait: exits All mode and selects every other trait.
panel.list.clicks[1]()
assert_equal(M.Store().topAll, true, "All chip re-enables all traits")
local allClicks2 = panel.list.clicks
allClicks2[2]()
assert_equal(M.Store().topAll, false, "trait click leaves All mode")
assert_equal(M.Store().top.a201, nil, "clicked trait is excluded from all selection")
assert_equal(M.Store().top.a301, "Max HP%", "other traits selected after exclude")
local lastClicks = panel.list.clicks
lastClicks[2]()
assert_equal(M.Store().top.a201, "ATK%", "trait chip selects trait")
panel.list.clicks[2]()
assert_equal(M.Store().top.a201, nil, "trait chip deselects trait")
panel.close()
assert_equal(panel.root.active, false, "panel closes")

return "ok"
''',
)
print("DISMANTLE TOP 2 TESTS PASSED", result)
