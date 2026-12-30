from pathlib import Path
from lupa import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
source = (ROOT / "src" / "apocalypse_auto.lua").read_text(encoding="utf-8")

L = LuaRuntime()
L.globals().auto_source = source
L.execute(r'''
BRTNW = {
  Define = function(name, fn)
    local F = setmetatable({}, {__index = function(t, k) return function() end end})
    fn(F)
  end,
}
CONST = { BagTips = { ValueType = { attr = 1, buff = 2 } } }
SkyStarModel = {
  currentSeason = 10,
  GetCurrentSeason = function(self) return self.currentSeason end,
  CheckSpecialAttribute = function(self, attr)
    if attr == 185 then return 1 end
    return nil
  end,
}
SkyStarSuitTableConfig = {
  [1] = {Quality = 2, Num = 4, AttributeUp = 100},
  [2] = {Quality = 3, Num = 4, AttributeUp = 200},
  [3] = {Quality = 4, Num = 4, AttributeUp = 300},
  [4] = {Quality = 5, Num = 4, AttributeUp = 400},
  [5] = {Quality = 6, Num = 4, AttributeUp = 500},
}
SkyStarEntryAttributeTableConfig = {}
RoleInfoModel = {playerData = {playerId = 1, jobData = {jobId = 1}}}
BagMainModel = {}
ItemConfig = {}
GameSettings = {}
UnityEngine = {PlayerPrefs = {HasKey=function() return false end, SetString=function() end, Save=function() end}}
JsonDecode = function() return {} end
JsonEncode = function() return "" end
local chunk, err = load(auto_source)
if not chunk then error(err) end
chunk()
M = BRTNW.ApocalypseAuto

function make_inst(pos, key, q, owned, current, attr_type, attr_val, mark, season_attr)
  local config = {Season = 10, SameAttributeMark = mark, SeasonAttribute = season_attr or 0}
  return {
    pos = pos, key = key, quality = q, owned = owned, current = current,
    dead = false, cost = false, entry = {shadow_type = 1, level = 1,
      attr = {attr_type = attr_type, attr_value = attr_val}},
    config = config, empty = false, value = attr_val, pct = 1, mark = mark,
  }
end
function make_state(owned, cands, base)
  return {owned = owned, cands = cands, base = base or {}}
end
function make_settings(overrides)
  local settings = {
    q = {[2] = true, [3] = true, [4] = true, [5] = true, [6] = true},
    h = true, s = true, f = true,
  }
  for k, v in pairs(overrides or {}) do settings[k] = v end
  return settings
end
function make_red_slot()
  return {
    make_inst(1, 'a185', 6, true, true, 185, 100, 1, 1),
    make_inst(2, 'a200', 6, true, true, 200, 100, 2, 0),
    make_inst(3, 'a201', 6, true, true, 201, 100, 3, 0),
    make_inst(4, 'a140', 6, true, true, 140, 100, 4, 0),
  }
end
function make_three_cands()
  return {
    make_inst(1, 'a76', 6, false, true, 76, 100, 5, 0),
    make_inst(2, 'a106', 5, false, true, 106, 100, 6, 0),
    make_inst(3, 'a138', 6, false, true, 138, 100, 7, 0),
  }
end
function old_slot(prefix, quality)
  quality = quality or 5
  local owned = {}
  for i = 1, 4 do
    owned[i] = make_inst(i, tostring(prefix or 'old') .. i, quality, true, true, 500 + i, 10, i, 0)
  end
  return owned
end
''')

g = L.globals()


def table(value):
    return L.table_from(value)


def lua_table(value):
    if isinstance(value, dict):
        return L.table_from({k: lua_table(v) for k, v in value.items()})
    if isinstance(value, list):
        return L.table_from([lua_table(v) for v in value])
    return value


def run_slot(state, plan, overrides=None):
    settings = g.make_settings(lua_table(overrides) if overrides else None)
    moves = []
    for _ in range(8):
        move = g.M.NextMove(state, plan, settings)
        if move is None:
            break
        moves.append((move.old.key, move.new.key, move.new.quality, int(move.new.value)))
        g.M.Apply(state, move)
    return moves


# 1. Wanted orange trait must be transferred even if replacing a red trait
# lowers Stellar Power while a Stellar-counted special attribute is listed.
def run_plan(settings_overrides=None, cands_factory=None):
    cands = (cands_factory or g.make_three_cands)()
    state = g.make_state(g.make_red_slot(), cands, table({185: 1000}))
    return run_slot(state, table(['a185', 'a76', 'a106', 'a138']), settings_overrides)


moves = run_plan({'s': True})
assert ('a140', 'a106', 5, 100) in moves, moves
assert len(moves) == 3, moves

moves = run_plan({'s': False})
assert ('a140', 'a106', 5, 100) in moves, moves

# Swap unwanted regardless of quality OFF still keeps the old red trait.
moves = run_plan({'h': False})
assert all(not (old == 'a140' and new == 'a106') for old, new, _, _ in moves), moves

# 2. Lower colors still work in strict order red > orange > purple > blue > green.
moves = run_plan(cands_factory=lambda: table([
    g.make_inst(1, 'a76', 6, False, True, 76, 100, 5, 0),
    g.make_inst(2, 'a106', 4, False, True, 106, 100, 6, 0),
    g.make_inst(3, 'a138', 6, False, True, 138, 100, 7, 0),
]))
assert ('a140', 'a106', 4, 100) in moves, moves

# 3. For the same trait key, red wins even when orange has more power or is
# current-season while red is old-season.
for cands, expected_q, expected_value in (
    ([
        g.make_inst(1, 'aK', 6, False, True, 10, 50, 5, 0),
        g.make_inst(2, 'aK', 5, False, True, 10, 500, 6, 0),
    ], 6, 50),
    ([
        g.make_inst(1, 'aK', 6, False, False, 10, 50, 5, 0),
        g.make_inst(2, 'aK', 5, False, True, 10, 500, 6, 0),
    ], 6, 50),
    ([
        g.make_inst(1, 'aK', 5, False, True, 10, 10, 5, 0),
        g.make_inst(2, 'aK', 4, False, True, 10, 999, 6, 0),
    ], 5, 10),
    ([
        g.make_inst(1, 'aK', 4, False, True, 10, 10, 5, 0),
        g.make_inst(2, 'aK', 3, False, True, 10, 999, 6, 0),
    ], 4, 10),
    ([
        g.make_inst(1, 'aK', 3, False, True, 10, 10, 5, 0),
        g.make_inst(2, 'aK', 2, False, True, 10, 999, 6, 0),
    ], 3, 10),
):
    state = g.make_state(g.old_slot('x'), table(cands))
    moves = run_slot(state, table(['aK']))
    assert len(moves) == 1, moves
    assert moves[0][1] == 'aK' and moves[0][2] == expected_q and moves[0][3] == expected_value, moves

# 4. Same quality for the same key picks the highest power value.
state = g.make_state(g.old_slot('x'), table([
    g.make_inst(1, 'aK', 5, False, True, 10, 100, 5, 0),
    g.make_inst(2, 'aK', 5, False, True, 10, 300, 6, 0),
    g.make_inst(3, 'aK', 5, False, True, 10, 200, 7, 0),
]))
moves = run_slot(state, table(['aK']))
assert moves == [('x1', 'aK', 5, 300)], moves

# 5. If no allowed roll exists for the wanted key, keep the original trait.
state = g.make_state(g.old_slot('orig'), table([
    g.make_inst(1, 'aOther', 6, False, True, 10, 999, 5, 0),
]))
moves = run_slot(state, table(['aWanted']))
assert moves == [], moves
assert [inst.key for inst in state.owned.values()] == ['orig1', 'orig2', 'orig3', 'orig4']

state = g.make_state(g.old_slot('orig'), table([
    g.make_inst(1, 'aWanted', 5, False, True, 10, 999, 5, 0),
]))
moves = run_slot(state, table(['aWanted']), {'q': {6: True}})
assert moves == [], moves
assert [inst.key for inst in state.owned.values()] == ['orig1', 'orig2', 'orig3', 'orig4']

# 6. Shared Starcore pool across two weapon slots:
#    slot 1 takes red atk% (highest) + red ranged;
#    slot 2 takes remaining red atk% (highest) + orange ranged (highest).
shared_cands = table([
    g.make_inst(1, 'atk', 6, False, True, 10, 100, 101, 0),
    g.make_inst(2, 'atk', 6, False, True, 10, 80, 102, 0),
    g.make_inst(3, 'rng', 6, False, True, 20, 90, 103, 0),
    g.make_inst(4, 'rng', 5, False, True, 20, 70, 104, 0),
    g.make_inst(5, 'rng', 5, False, True, 20, 60, 105, 0),
])
state1 = g.make_state(g.old_slot('w1old'), shared_cands)
moves1 = run_slot(state1, table(['atk', 'rng']))
assert len(moves1) == 2, moves1
got1 = sorted((new, q, v) for _, new, q, v in moves1)
assert got1 == [('atk', 6, 100), ('rng', 6, 90)], got1

state2 = g.make_state(g.old_slot('w2old'), shared_cands)
moves2 = run_slot(state2, table(['atk', 'rng']))
assert len(moves2) == 2, moves2
got2 = sorted((new, q, v) for _, new, q, v in moves2)
assert got2 == [('atk', 6, 80), ('rng', 5, 70)], got2

# 7. '=' tie group: exact keys compete within the group by color then power;
#    if room is short, lower-ranked group members are left out and the old
#    trait stays in that slot.
state = g.make_state(g.old_slot('orig', 5), table([
    g.make_inst(1, 'L1', 6, False, True, 10, 10, 201, 0),
    g.make_inst(2, 'G1', 6, False, True, 11, 50, 202, 0),
    g.make_inst(3, 'G2', 5, False, True, 12, 500, 203, 0),
    g.make_inst(4, 'G3', 6, False, True, 13, 80, 204, 0),
    g.make_inst(5, 'G4', 4, False, True, 14, 900, 205, 0),
]))
moves = run_slot(
    state,
    table(['L1', '=G1', '=G2', '=G3', '=G4']),
    {'f': False},
)
got = sorted((new, q, v) for _, new, q, v in moves)
assert got == [
    ('G1', 6, 50),
    ('G2', 5, 500),
    ('G3', 6, 80),
    ('L1', 6, 10),
], got
assert 'G4' not in [new for _, new, _, _ in moves]

# 8. Special seasonal traits are still taken first in the plan, even when a
# lower-quality seasonal roll competes with higher-quality normal traits.
state = g.make_state(g.old_slot('orig', 5), table([
    g.make_inst(1, 'S1', 5, False, True, 10, 100, 301, 1),
    g.make_inst(2, 'G1', 6, False, True, 11, 10, 302, 0),
    g.make_inst(3, 'G2', 6, False, True, 12, 20, 303, 0),
    g.make_inst(4, 'G3', 6, False, True, 13, 30, 304, 0),
    g.make_inst(5, 'G4', 6, False, True, 14, 40, 305, 0),
]))
moves = run_slot(
    state,
    table(['S1', '=G1', '=G2', '=G3', '=G4']),
    {'f': True},
)
got = sorted((new, q, v) for _, new, q, v in moves)
assert ('S1', 5, 100) in got, got
assert [new for new, _, _ in got] == ['G2', 'G3', 'G4', 'S1'], got

print('ALL APOCALYPSE AUTO TESTS PASSED')
