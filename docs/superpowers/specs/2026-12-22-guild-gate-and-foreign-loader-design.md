# Guild Gate + Foreign Loader Fallback (v0.8.4)

Date: 2026-12-22
Status: Approved

## Goal

Only characters whose guild name is exactly `HorizOn` can use the features added
or modified by rotnw-semicolon. Everyone else gets the mod UI silently hidden,
with no in-game message. Also fix the installer error when the currently
installed loader hash is unknown (`DF1614...` in the report).

## Scope

Gated features (in-game mod only; installer UI is not gated):

- `boss_presets` (Boss Presets + Absorb Plan + Absorb-after-Boss triggering)
- `dismantle_filters` (Dismantle Filters + Keep Top 2)
- `auto_target_select` (Auto Target Select + its settings button/panel)

Not gated: upstream BetterRTNW features, including Apocalypse Auto itself.
The Own Guild Check log watcher stays active for every character.

## Guild Gate

- Owned by `src/bridge.lua`. Reads
  `RoleInfoModel.playerData.guildData.guildName`, trims whitespace, and compares
  case-sensitively with `HorizOn`.
- Initial state is blocked until a live read confirms `HorizOn`. No guild, not
  yet loaded, read error, or any other name all count as blocked.
- Reuses the existing 2-second Own Guild Watch poll so character switches,
  guild leaves/joins, and guild renames update the gate automatically.
- State changes are logged as `GUILD_GATE allowed=0|1 guild=<name|none>` in
  `BRTNW_loader.log`; no in-game notification is shown.

### Enforcement when blocked

- Each gated feature's current `enabled` value is remembered once as the user
  preference. While blocked, `feature.enabled = false` and each registered
  toggle callback is invoked directly (without writing PlayerPrefs).
- When allowed again, each feature is restored to the remembered preference.
  User toggles made while allowed are tracked by wrapping `BRTNW.SetEnabled`.
- While blocked, `BRTNW.SetEnabled(id, true)` for a gated feature is refused.
- Gated entries are removed from `BRTNW.Catalog.entries` while blocked and
  restored when allowed, hiding them from BetterRTNW Settings.
- `auto_target_select` gains an `OnToggle` cleanup and guards so its button and
  panel are never built, opened, or left visible while disabled.
- Absorb-after-Boss checks the gate before scheduling/starting and stops any
  active run if the gate becomes blocked mid-run.

`boss_presets.lua` and `dismantle_filters.lua` already react to `F.enabled` and
`OnToggle`, so they are not changed.

## Foreign Loader Fallback (installer)

When the installed loader hash matches no known base/patched/legacy hash:

- `cmd_install` refuses by default (unchanged safety behavior).
- Interactive menu asks for confirmation; CLI requires `--allow-unknown`.
- On confirmation the exact current loader bytes are backed up to
  `%LOCALAPPDATA%\BRTNW-Absorb-After-Boss\foreign-BRTNW_Main-<SHA256>.bundle`
  and the backup hash is recorded in `state.json` as `previousSha256` with
  `previousKind = "foreign"`.
- The patched bundle is then written atomically and verified.
- `--uninstall` restores that foreign backup byte-for-byte when it is the
  recorded previous loader of the current patched install; otherwise it keeps
  restoring the original BetterRTNW base backup.
- `--verify` validates the backup that uninstall would actually use.

## Testing

- `tools/test_target_auto.py`: default mock guild `HorizOn`; add cases for
  missing/other/wrong-case guild, catalog hiding, refused `SetEnabled`,
  dynamic guild change hiding/rebuilding UI, and user preference restore.
- `tools/test_bridge.py`: default mock guild `HorizOn`; add cases for Absorb
  skipped when blocked, allowed again, and stopped when guild changes mid-run.
- `standalone/test_installer.py`: foreign loader refused without flag;
  accepted with `--allow-unknown`; backup created; verify passes; uninstall
  restores the exact foreign bytes.
- Rebuild bundle and standalone exe as v0.8.4.
