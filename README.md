# Bacon's Warfare Base

A semi-realistic, gamemode-agnostic weapon base + framework for Garry's Mod.
Weapons are created by filling in `BWB_*` tables on a SWEP based on `bwb_base` —
no base edits needed. Works in Sandbox and any gamemode with no dependencies
(no DarkRP/TTT/ArcCW required).

> **Workshop description draft — copy from here when publishing with gmpublisher.**
> Icon / description / changenotes are entered in the gmpublisher GUI at publish
> time; they are not stored in `addon.json`.

## Features

- **Firing core** — semi / auto / burst firemodes, RPM gating, hitscan with
  distance falloff and optional penetration. Server-authoritative for damage,
  ammo and fire eligibility; the client only predicts feel.
- **Semi-realistic handling** — ADS (hold or toggle), procedural recoil +
  view punch (optional recoil pattern table), sprint/deploy/holster delays,
  viewmodel bob/sway/sprint motion.
- **Reloads** — magazine FSM (tactical vs. empty timing) and shell-by-shell
  shotgun reloads that can be stopped early.
- **Attachments (v1)** — slot-whitelisted registry with stat modifiers
  (additive or `{mult = n}`), server-validated equip/unequip, and a basic
  customization menu. Ships with a reflex sight, muzzle brake, extended mag
  and angled grip. Visual attachment models are planned for a later phase.
- **Extensible** — `bwb_*` convars for damage/recoil/spread tuning, SWEP
  callbacks (`BWB_CanFire`, `BWB_PreReload`, `BWB_ModifyStat`, …) and global
  hooks (`BWB_PreFire`, `BWB_PostFire`, `BWB_PropagateBullet`).

## Example weapons

- `bwb_example_pistol` — semi-auto pistol, mag reload, simple ADS.
- `bwb_example_rifle` — auto/burst3/semi rifle with falloff and all four
  attachment slots populated.

Both use stock HL2 models/sounds, so the base works with zero custom assets.

## Controls

| Input | Action |
|---|---|
| LMB | Fire (per firemode) |
| RMB (hold) | Aim down sights (`bwb_aim_hold 0` = toggle) |
| R | Reload |
| Zoom key, edge | Cycle firemode (or `bwb_firemode_next`) |
| `bwb_customize` | Attachment menu (e.g. `bind v bwb_customize`) |

Console: `bwb_equip <slot> <id>`, `bwb_unequip <slot>`, `bwb_printstats`, `bwb_debug 1`.

## ConVars

| ConVar | Default | Meaning |
|---|---|---|
| `bwb_damage_mult` | `1` | Global damage multiplier (replicated) |
| `bwb_recoil_mult` | `1` | Global recoil multiplier (replicated) |
| `bwb_spread_mult` | `1` | Global spread multiplier (replicated) |
| `bwb_aim_hold` | `1` | `1` = hold RMB to ADS, `0` = toggle |
| `bwb_crosshair` | `1` | Show BWB crosshair/HUD |
| `bwb_penetration` | `1` | Enable bullet penetration (replicated) |
| `bwb_debug` | `0` | Debug output |

## Creating a weapon

```lua
SWEP.Base = "bwb_base"
SWEP.PrintName = "My Rifle"
SWEP.Category = "Bacon's Warfare Base"

SWEP.BWB_Primary = {
	Ammo = "ar2", ClipSize = 30, Reserve = 180,
	Damage = 26, Range = 20000, FalloffMin = 8000, FalloffMax = 20000,
	RPM = 750, FireModes = { "auto", "burst3", "semi" }, Bullets = 1,
	SpreadHip = 0.02, SpreadADS = 0.006, Penetration = 8,
}
SWEP.BWB_Recoil = { Vertical = 1.2, Horizontal = 0.6, Punch = 0.8, Recovery = 4 }
SWEP.BWB_ADS = { Enabled = true, Time = 0.25, FOV = 70, ViewModelFOV = 55 }
SWEP.BWB_Reload = { Type = "mag", Time = 2.1, TimeEmpty = 2.6 }
-- optional: BWB_Handling, BWB_ViewModel, BWB_Sounds, BWB_Effects, BWB_Slots
```

See `lua/weapons/bwb_example_rifle/shared.lua` for a complete example and
`CHECKLIST.md` for the full implementation checklist.

## Install

Drop the `bacons-warfare-base` folder into `garrysmod/addons/` (or subscribe
on the Workshop once published).

## Status

v0.1.0 — base + framework and two example weapons. Multiplayer feel and
penetration are exercised in singleplayer/listen testing; a dedicated-server
pass is still TODO (see `CHECKLIST.md`).
