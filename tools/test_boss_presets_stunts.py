"""Exercise Boss Presets Special Skills planning across all five gear slots."""

from __future__ import annotations

from pathlib import Path

from lupa import lua54

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "src" / "boss_presets.lua").read_text(encoding="utf-8-sig")

L = lua54.LuaRuntime(encoding="utf-8")
env = L.globals()

setup = r'''
PREFS = {}

function JsonEncode(value)
  return "{}"
end

function JsonDecode(text)
  return {}
end

UnityEngine = {
  PlayerPrefs = {
    HasKey = function(key) return PREFS[key] ~= nil end,
    GetString = function(key) return PREFS[key] or "" end,
    SetString = function(key, value) PREFS[key] = value end,
    Save = function() end,
  },
}
RoleInfoModel = {playerData = {playerId = 12345}}

BRTNW = {
  Define = function(name, fn)
    F = {
      OnModule = function() end,
      Expect = function() end,
      After = function() end,
      OnToggle = function() end,
      enabled = true,
    }
    fn(F)
  end,
  Log = function() end,
}
'''
L.execute(setup)
env.SOURCE = SOURCE
L.execute("assert(load(SOURCE, '@boss_presets'))()")
assert env.BRTNW.BossPresets is not None

result = L.execute(
    r'''
local M = BRTNW.BossPresets

local function assert_equal(actual, expected, label)
  if actual ~= expected then
    error((label or "assertion failed") .. ": expected " .. tostring(expected) ..
      ", got " .. tostring(actual), 2)
  end
end

local function assert_true(value, label)
  if not value then error(label or "assertion failed", 2) end
end

local ELITE = 3300091
local PLAYER = 3300111
local SIZE = 3300131

CONST = {BagMain = {GetSlotType = {Equip = 1}}}
BagTypeEnum = {EquipSkillTitleColor = {}}
StringUtil = {Format = function(fmt) return tostring(fmt) end}
XHElementsType = {k_Neutral = 1}
XHRaceType = {k_Human = 1}
XHBodyType = {k_Normal = 1}
XHMonsterType = {k_Player = 1}

ItemTypeConfig = {
  [51] = {ItemTypeName = "Weapon"},
  [54] = {ItemTypeName = "Armor"},
  [55] = {ItemTypeName = "Garment"},
  [60] = {ItemTypeName = "Accessory"},
}

StuntAttributeLibraryConfig = {
  [10] = {StuntGroup = ELITE, StuntBUFF2 = 110, StuntName = "E10", StuntLevel = 1, StuntColor = 1},
  [11] = {StuntGroup = ELITE, StuntBUFF2 = 111, StuntName = "E11", StuntLevel = 1, StuntColor = 1},
  [12] = {StuntGroup = PLAYER, StuntBUFF2 = 112, StuntName = "P12", StuntLevel = 1, StuntColor = 1},
  [13] = {StuntGroup = ELITE, StuntBUFF2 = 113, StuntName = "E13", StuntLevel = 1, StuntColor = 1},
  [14] = {StuntGroup = ELITE, StuntBUFF2 = 114, StuntName = "E14", StuntLevel = 1, StuntColor = 1},
  [15] = {StuntGroup = PLAYER, StuntBUFF2 = 115, StuntName = "P15", StuntLevel = 1, StuntColor = 1},
  [16] = {StuntGroup = SIZE, StuntBUFF2 = 116, StuntName = "S16", StuntLevel = 1, StuntColor = 1},
  [17] = {StuntGroup = 999, StuntBUFF2 = 117, StuntName = "Other", StuntLevel = 1, StuntColor = 1},
}
BuffConfigTable = {
  [110] = {DescArgs = {50}},
  [111] = {DescArgs = {100}},
  [112] = {DescArgs = {20}},
  [113] = {DescArgs = {60}},
  [114] = {DescArgs = {40}},
  [115] = {DescArgs = {90}},
  [116] = {DescArgs = {70}},
  [117] = {DescArgs = {999}},
}

ItemConfig = {
  [501] = {ItemType = 51},
  [502] = {ItemType = 51},
  [401] = {ItemType = 54},
  [402] = {ItemType = 54},
  [403] = {ItemType = 54},
  [701] = {ItemType = 55},
  [702] = {ItemType = 55},
  [901] = {ItemType = 60},
  [1001] = {ItemType = 60},
  [1501] = {ItemType = 60},
  [1502] = {ItemType = 60},
  [1503] = {ItemType = 60},
}

local function makeItem(uuid, itemId, skills)
  local list = {}
  for _, id in ipairs(skills or {}) do
    list[#list + 1] = {stunt_id = id}
  end
  return {uuid = uuid, item_id = itemId, itemBind = true, skillList = list}
end

local OPEN = {}
local function makeWorld()
  OPEN = {[5] = true, [4] = true, [7] = true, [9] = true, [10] = true}
  local slots = {
    [5] = makeItem("worn5", 501, {}),
    [4] = makeItem("worn4", 401, {}),
    [7] = makeItem("worn7", 701, {}),
    [9] = makeItem("worn9", 901, {}),
    [10] = makeItem("worn10", 1001, {}),
  }
  local bag = {
    makeItem("dWeapon", 502, {10}),    -- ELITE 50
    makeItem("dArmorE", 402, {11}),    -- ELITE 100
    makeItem("dArmorP", 403, {12}),    -- PLAYER 20
    makeItem("dGarment", 702, {13}),   -- ELITE 60
    makeItem("dAccE", 1501, {14}),     -- ELITE 40
    makeItem("dAccP", 1502, {15}),     -- PLAYER 90
    makeItem("dAccSize", 1503, {16}),  -- SIZE 70
  }
  BagMainModel = {
    GetSlotInfoWithOutVirtual = function() return slots end,
    GetBagItems = function() return bag end,
    GetEquipStuntDesByStuntId = function(self, id) return {des = "desc" .. tostring(id)} end,
  }
  BagRefineModel = {
    IsStuntSlotOpen = function(self, slot) return OPEN[slot] == true end,
    BuildTransferStuntKey = function(self, item) return "k:" .. tostring(item.uuid) end,
    HasTransferStuntDiff = function() return true end,
    CanStuntExchange = function() return true end,
  }
  EquipSwitchModel = {
    GetSwitchStuntCostBy2CommonItem = function() return nil end,
  }
end

makeWorld()

-- Slot labels use Accessory 1 / Accessory 2.
assert_equal(M.SlotName(5), "Weapon", "weapon slot name")
assert_equal(M.SlotName(9), "Accessory 1", "accessory 1 slot name")
assert_equal(M.SlotName(10), "Accessory 2", "accessory 2 slot name")

-- 1. All five slots are planned; auto picks the best non-clashing groups across them.
do
  local ctx = {key = "bossFive", monsterType = 3, player = true, body = 1}
  local preset = {s = {}}
  local plan = M.PlanStunts(ctx, preset)
  assert_equal(#plan.rows, 5, "five stunt rows")
  local keys = {}
  for _, row in ipairs(plan.rows) do keys[row.key] = row end
  for _, key in ipairs({"5", "4", "7", "9", "10"}) do
    assert_true(keys[key] ~= nil, "row exists for slot " .. key)
  end
  -- ELITE: armor donor 100 beats others; PLAYER: accessory donor 90;
  -- SIZE: the other accessory donor 70 (body=1 enables SIZE_FAMILY).
  assert_equal(keys["4"].choice.value, 100, "armor chooses elite 100")
  local accValues = {[keys["9"].choice.value or -1] = true, [keys["10"].choice.value or -1] = true}
  assert_true(accValues[90] and accValues[70], "accessories choose player 90 and size 70")
  assert_equal(#plan.pairs, 3, "three swaps: armor + both accessories")
  local paired = {}
  for _, pair in ipairs(plan.pairs) do
    paired[pair.row.slot] = true
  end
  assert_true(paired[4] == true, "slot 4 swaps")
  assert_true(paired[9] == true and paired[10] == true, "accessory slots swap")
  -- No duplicate StuntGroup among chosen options.
  local groups = {}
  for _, row in ipairs(plan.rows) do
    for group in pairs(row.choice.groups) do
      assert_true(groups[group] == nil, "chosen groups must not clash")
      groups[group] = true
    end
  end
end

-- 2. Fixed pick on Accessory 1 blocks its group on other auto slots.
do
  makeWorld()
  local ctx = {key = "bossFixedAcc", monsterType = 3, player = true}
  local preset = {s = {["9"] = {t = 14}, ["10"] = "keep"}} -- ELITE 40 fixed on Accessory 1
  local plan = M.PlanStunts(ctx, preset)
  local byKey = {}
  for _, row in ipairs(plan.rows) do byKey[row.key] = row end
  assert_equal(byKey["9"].choice.value, 40, "fixed accessory uses selected skill")
  assert_equal(byKey["9"].choice.ids[1], 14, "fixed accessory skill id")
  -- Armor cannot use ELITE now, so it falls back to PLAYER 20.
  assert_equal(byKey["4"].choice.value, 20, "armor avoids fixed group and takes player")
  assert_equal(byKey["4"].choice.ids[1], 12, "armor player skill id")
  assert_equal(#plan.pairs, 2, "fixed accessory + auto armor swap")
end

-- 3. Fixed pick on Weapon works and blocks its group on auto slots.
do
  makeWorld()
  local ctx = {key = "bossFixedWeapon", monsterType = 3, player = true}
  local preset = {s = {["5"] = {t = 10}}} -- ELITE 50 fixed on Weapon
  local plan = M.PlanStunts(ctx, preset)
  local byKey = {}
  for _, row in ipairs(plan.rows) do byKey[row.key] = row end
  assert_equal(byKey["5"].choice.value, 50, "weapon fixed skill")
  local accValue = math.max(byKey["9"].choice.value or 0, byKey["10"].choice.value or 0)
  assert_equal(accValue, 90, "accessory takes available player skill")
  local hasWeaponPair = false
  for _, pair in ipairs(plan.pairs) do
    if pair.row.slot == 5 then hasWeaponPair = true end
  end
  assert_true(hasWeaponPair, "weapon swap included")
end

-- 4. Keep mode on a slot leaves its current skill and excludes it from auto swaps.
do
  makeWorld()
  local ctx = {key = "bossKeep", monsterType = 3, player = true}
  local preset = {s = {["4"] = "keep"}}
  local plan = M.PlanStunts(ctx, preset)
  local byKey = {}
  for _, row in ipairs(plan.rows) do byKey[row.key] = row end
  assert_equal(byKey["4"].choice.current, true, "keep leaves armor current")
  local hasArmorPair = false
  for _, pair in ipairs(plan.pairs) do
    if pair.row.slot == 4 then hasArmorPair = true end
  end
  assert_true(not hasArmorPair, "keep slot must not swap")
end

-- 5. Unopened slots are omitted.
do
  makeWorld()
  OPEN[5] = false
  OPEN[10] = false
  local ctx = {key = "bossClosed", monsterType = 3, player = true}
  local plan = M.PlanStunts(ctx, {s = {}})
  local keys = {}
  for _, row in ipairs(plan.rows) do keys[row.key] = true end
  assert_equal(#plan.rows, 3, "only open slots become rows")
  assert_true(keys["4"] and keys["7"] and keys["9"], "remaining open slots")
  assert_true(not keys["5"] and not keys["10"], "closed slots omitted")
end

-- 6. A skill whose StuntGroup is not in the boss families is worth zero and not
-- chosen by Auto over doing nothing.
do
  makeWorld()
  local ctx = {key = "bossOtherGroup", monsterType = 0, player = false}
  local preset = {s = {}}
  local plan = M.PlanStunts(ctx, preset)
  assert_equal(#plan.pairs, 0, "no value from unmatched stunt groups")
end

-- 7. Manual pick on Accessory 2 (slot 10).
do
  makeWorld()
  local ctx = {key = "bossAcc2", monsterType = 3, player = true}
  local preset = {s = {["10"] = {t = 15}}} -- PLAYER 90 fixed on Accessory 2
  local plan = M.PlanStunts(ctx, preset)
  local byKey = {}
  for _, row in ipairs(plan.rows) do byKey[row.key] = row end
  assert_equal(byKey["10"].choice.value, 90, "accessory 2 fixed player skill")
  assert_equal(byKey["10"].choice.ids[1], 15, "accessory 2 skill id")
  assert_equal(byKey["4"].choice.value, 100, "armor takes elite")
  assert_equal(#plan.pairs, 2, "accessory 2 + armor swap")
end

-- 8. Skill picker blocks groups used by every fixed other slot (not only the last).
do
  makeWorld()
  local ctx = {key = "bossPicker", monsterType = 3, player = true, body = 1}
  local target = {
    key = "5",
    mode = "auto",
    options = {
      {current = true, ids = {10}}, -- ELITE (blocked by slot 7)
      {ids = {12}},                 -- PLAYER (blocked by slot 9)
      {ids = {16}},                 -- SIZE (allowed)
    },
  }
  local rows = {
    target,
    {key = "7", mode = {t = 10}, choice = {ids = {10}}},
    {key = "9", mode = {t = 12}, choice = {ids = {12}}},
  }
  local entries = M.SkillEntries(target, 10, {s = {}}, function() end, ctx, rows)
  assert_equal(#entries, 1, "only the unblocked group remains")
  assert_true(entries[1].recommended == true, "size skill recommended for size family")
end

-- 9. Hotkey preset uses explicit fixed skills only; unpinned slots keep current.
do
  makeWorld()
  local preset = M.HotkeyPreset(1)
  assert(preset.hk == true, "hotkey preset flag")
  preset.s["4"] = {t = 12}
  local plan = M.PlanStunts(M.HotkeyContext(1), preset)
  local byKey = {}
  for _, row in ipairs(plan.rows) do byKey[row.key] = row end
  assert_equal(byKey["4"].choice.ids[1], 12, "hotkey fixed armor skill")
  assert_equal(#plan.pairs, 1, "only pinned hotkey skill swaps")
  assert_equal(plan.pairs[1].row.slot, 4, "hotkey swap slot")
  assert_equal(byKey["5"].choice.current, true, "unpinned hotkey slot keeps current")
end

return "BOSS PRESETS SPECIAL SKILLS TESTS PASSED"
'''
)
print(result)
