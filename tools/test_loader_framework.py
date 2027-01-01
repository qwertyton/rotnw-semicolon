"""Unit tests for the standalone loader framework using the vendored Lua 5.4.4."""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))

from compile_lua544 import lua54_exe  # noqa: E402

LOADER_TEMPLATE = ROOT / "src" / "loader_base.lua"
MARKER = "local brtnwMainBytes = ORIGINAL_MAIN_BYTECODE"

TEST_LUA = r"""
local fails = 0
local function check(name, cond, extra)
  if not cond then
    fails = fails + 1
    io.stderr:write("FAIL " .. name .. (extra and (" - " .. tostring(extra)) or "") .. "\n")
  else
    print("PASS " .. name)
  end
end

-- Catalog sanity
check("catalog title", BRTNW.Catalog.title == "Semicolon", BRTNW.Catalog.title)
local seen = {}
for _, entry in ipairs(BRTNW.Catalog.entries) do
  seen[entry.feature] = true
end
for _, id in ipairs({
  "boss_presets", "apocalypse_auto_transfer", "dismantle_filters",
  "compact_channel_ui", "short_crystal_attempt_text", "infinity_tower_first_floor",
  "compact_legend_cup_button", "fade_out_of_range_players", "suppress_raid_popup_in_combat",
  "claims_event_widget", "full_map_chests", "guild_league_battle_export",
  "party_random_teleport", "char_sim_export", "combat_log", "extended_options",
  "bag_weight", "nameplate_filter", "banquet_frame_switch", "chat_channel_filter", "tweaks",
  "pet_auto_switch",
}) do
  check("catalog has " .. id, seen[id] == true)
end
check("options_menu fixed feature exists", BRTNW.Feature("options_menu") ~= nil)
check("options_menu cannot toggle", BRTNW.SetEnabled("options_menu", false) == false)

-- Fake module loading through require hook
local received = {}
package.preload["TestModule/View"] = function()
  local obj = {}
  function obj:Add(a, b) return a + b, "orig" end
  function obj:Greet(name) return "hi " .. tostring(name) end
  function obj:Run(x) received.before = (received.before or 0) + x; return x * 2 end
  return obj
end

local feature
BRTNW.Define("unit_feature", function(F)
  feature = F
  F:OnModule("TestModule/View", function(View)
    received.module = View
    F:After(View, "Add", function(results, self, a, b)
      received.after = (received.after or 0) + 1
      results[1] = results[1] + 10
    end)
    F:After(View, "Greet", function(results)
      results[1] = results[1] .. "!"
    end, {always = true})
    F:Before(View, "Run", function(self, x)
      if x < 0 then return BRTNW.SKIP, "skipped" end
    end)
    F:Wrap(View, "Greet", function(original)
      return function(self, name)
        return original(self, name) .. "?"
      end
    end)
  end)
  F:OnToggle(function(enabled)
    received.toggle = enabled
  end)
end)

check("feature defined", feature ~= nil and feature.id == "unit_feature")
check("module callback not run before require", received.module == nil)
local View = require("TestModule/View")
check("OnModule ran on require", received.module == View)
local a, tag = View:Add(1, 2)
check("After modifies results", a == 13 and tag == "orig", tostring(a) .. "," .. tostring(tag))
check("Wrap wraps function", View:Greet("bob") == "hi bob!?", tostring(View:Greet("bob")))
local runOk, runValue = View:Run(5)
check("Before passes through", runOk == 10, tostring(runValue))
local skipOk, skipValue = View:Run(-1)
check("Before SKIP returns custom result", skipOk == "skipped", tostring(skipValue))
check("Before skipped original", received.before == 5, tostring(received.before))

-- Disable feature: normal hooks bypass, always hooks still run
BRTNW.SetEnabled("unit_feature", false)
check("OnToggle called on disable", received.toggle == false)
check("toggle persisted", UnityEngine.PlayerPrefs.GetInt("BRTNW_Feature_unit_feature") == 0)
local d1 = View:Add(1, 2)
check("disabled After bypassed", d1 == 3, tostring(d1))
check("disabled Wrap bypassed", View:Greet("ann") == "hi ann!", tostring(View:Greet("ann")))
check("always After still runs when disabled", View:Greet("ann") == "hi ann!")
BRTNW.SetEnabled("unit_feature", true)
check("re-enabled feature works", View:Add(1, 2) == 13)

-- Module already loaded before OnModule runs immediately
local late = false
BRTNW.Define("late_feature", function(F)
  F:OnModule("TestModule/View", function(View2)
    late = View2 == View
  end)
end)
check("OnModule immediate for loaded module", late == true)

-- Try / Guard / Upvalue / Instead
local up = 7
local function owner() return up end
check("Upvalue lookup", BRTNW.Upvalue(owner, "up") == 7)
local tryFeature = BRTNW.Feature("unit_feature")
local tryOk, tryValue = tryFeature:Try("try", function() return 5 end)
check("Try success", tryOk == true and tryValue == 5)
local guardOk = tryFeature:Guard("guard", function() error("x") end)
check("Guard fails feature", guardOk == false and feature.active == false)

-- Guild gate catalog visibility hook compatibility
check("Catalog entries writable", type(BRTNW.Catalog.entries) == "table")
BRTNW.Catalog.entries[#BRTNW.Catalog.entries + 1] = {id = "test-extra", feature = "unit_feature"}
check("Catalog entry added", #BRTNW.Catalog.entries > 21)

if fails > 0 then
  io.stderr:write("FAILED: " .. fails .. "\n")
  os.exit(1)
end
print("LOADER FRAMEWORK TESTS PASSED")
"""


def main() -> int:
    template = LOADER_TEMPLATE.read_text(encoding="utf-8")
    index = template.find(MARKER)
    if index < 0:
        raise RuntimeError("loader marker not found")
    prefix = template[:index]
    with tempfile.TemporaryDirectory(prefix="semicolon-fw-") as tmp:
        tmp_path = Path(tmp)
        script = tmp_path / "fw_test.lua"
        prelude = r"""
local __prefs = {}
UnityEngine = {
  Application = {
    persistentDataPath = [==[__LOG_DIR__]==],
    isMobilePlatform = false,
  },
  PlayerPrefs = {
    HasKey = function(k) return __prefs[k] ~= nil end,
    GetInt = function(k) return __prefs[k] or 0 end,
    SetInt = function(k, v) __prefs[k] = v end,
    Save = function() end,
  },
}
""".replace("__LOG_DIR__", str(tmp_path).replace("\\", "/"))
        script.write_text(prelude + "\n" + prefix + "\n" + TEST_LUA, encoding="utf-8")
        result = subprocess.run(
            [str(lua54_exe()), str(script)],
            capture_output=True,
            text=True,
        )
        print(result.stdout, end="")
        if result.stderr:
            print(result.stderr, end="", file=sys.stderr)
        if result.returncode != 0:
            return result.returncode
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
