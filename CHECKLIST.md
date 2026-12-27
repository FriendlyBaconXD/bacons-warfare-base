# Bacon's Warfare Base (BWB) — Implementation Checklist

Reference checklist used while building the addon. Tick items as verified in-game / by review.

## Naming
- [x] Addon/namespace: **Bacon's Warfare Base**, Lua `BWB`, fields `BWB_*`, hooks `BWB_*`, convars `bwb_*`, base `bwb_base`
- [x] Custom API (ArcCW-inspired structure, **no ArcCW dependency**)

## 1. Foundation
- [x] `lua/autorun/bwb_init.lua` — bootstrap, include order, shared/server/client split
- [x] `BWB` namespace + `BWB.Version`
- [x] `BWB.RegisterAttachment(id, def)` registry (`lua/bwb/sh_core.lua`)
- [x] `bwb_*` convars: damage/recoil/spread mults, `bwb_aim_hold`, `bwb_crosshair`, `bwb_penetration`, `bwb_debug` (multipliers replicated)
- [x] Net messages: `bwb_equip`, `bwb_unequip`, `bwb_firemode`, `bwb_fx_fire` (all server-validated where client-sent)
- [ ] Verify: no Lua errors on join (console clean with `bwb_debug 1`)

## 2. Base SWEP (`bwb_base`)
- [x] Lifecycle: `Initialize`, `Deploy` (draw time), `Holster` (holster time), `OnRemove`, state machine (`idle/firing/reloading/sprinting/holstering/deploying`)
- [x] Stat resolution: `SWEP:GetStat("Primary.Damage")` = weapon table → attachment modifiers → convar mults → `BWB_ModifyStat` hook
- [x] Gamemode-agnostic: no DarkRP/TTT globals; only base GMod SWEP hooks/APIs
- [x] `SWEP.BWB_*` schema with sane defaults for every field (weapons only override what they need)

## 3. Firing core (server-authoritative for damage/ammo-critical paths)
- [x] Firemodes `semi` / `auto` / `burst3`, cycling (`IN_ZOOM` key edge, `bwb_firemode_next` concommand, `bwb_firemode` net)
- [x] RPM gating via `NextPrimaryFire`; burst counting; dry-fire click + auto-reload attempt
- [x] Hitscan traces, cone spread (hip/ADS/move/sprint modifiers), damage falloff (`FalloffMin`→`FalloffMax`)
- [x] Optional penetration (`bwb_penetration` convar + `Primary.Penetration` depth budget, `--` hook `BWB_PropagateBullet`)
- [x] Server validates state/ammo/rate, performs trace, applies damage; client only predicts feel (recoil punch, effects, sound)
- [ ] Verify: client cannot force damage (fire with empty clip / wrong state does nothing serverside)

## 4. Feel & handling
- [x] Procedural recoil + view punch, optional pattern table (`BWB_Recoil.Pattern`), recovery over time
- [x] ADS: hold (default) or toggle (`bwb_aim_hold`), lerped VM pos/ang/FOV, spread/recoil modifiers, sprint cancels ADS
- [x] Sprint blocks firing, sprint VM offset; deploy/holster delays block firing
- [x] Viewmodel bob/sway/sprint motion in `PreDrawViewModel` (`cl_init.lua`)
- [x] Worldmodel holdtype/ACT mapping (`SetWeaponHoldType`)
- [ ] Verify: ADS lerp smooth, no VM clipping through walls worse than base weapons

## 5. Reload & presentation
- [x] Magazine reload FSM (tactical vs empty timing), interrupt on weapon switch/deploy
- [x] Shell-by-shell reload (shotgun style): start/insert/finish phases, clip +1 per insert, stoppable early
- [x] Sounds: fire/dry/reload/mag/shell events, 3D for other players, local prediction for owner; HL2 fallbacks
- [x] Effects: muzzle flash + shell eject (owner predicted, others via `bwb_fx_fire` broadcast)
- [ ] Verify: reload-switch cancels cleanly, reserve ammo decremented correctly serverside

## 6. Attachments (v1: stat/behavior modifiers)
- [x] Registry + weapon `BWB_Slots` whitelist per slot; equip/unequip API + validated net sync (NW2 per slot)
- [x] Modifier stack: numeric = additive, `{mult=n}` = multiplicative, applied in `GetStat`
- [x] Basic customization UI: `bwb_customize` concommand (bindable) — slot buttons, remove
- [x] Sample attachments: reflex sight, muzzle brake, extended mag, angled grip (`sh_core.lua`)
- [ ] Phase 2 (deferred): visual VM/WM attachment models, sight reticles — fields reserved, not in v1 logic

## 7. Hooks / callbacks
- [x] SWEP: `BWB_CanFire`, `BWB_PrePrimaryAttack`, `BWB_PostPrimaryAttack`, `BWB_PreReload`, `BWB_PostReload`, `BWB_OnFireModeChanged`, `BWB_ModifyStat`, `BWB_PropagateBullet`
- [x] Global: `BWB_PreFire` (return false cancels), `BWB_PostFire`, `BWB_RegisterAttachments`
- [ ] Verify: one external test hook can modify damage without errors

## 8. Example weapons
- [x] `bwb_example_pistol` — semi, mag reload, simple ADS
- [x] `bwb_example_rifle` — auto/burst3/semi, falloff, attachment slots populated
- [ ] In-game (Sandbox): both spawn (Q menu → Bacon's Warfare Base), fire, ADS, reload, burst correctly

## 9b. Import pipeline (Delta Force target)
- [x] Importer: `tools/bwb-import/import.mjs` (CSV → generated BWB pack, class presets, model-map with stand-in fallback + manifest)
- [x] Proof pack generated: `imported/mw19-pack/` (M19/MP5/M4A1/725 from MW19 CSV, stand-ins flagged)
- [x] Proof verified in-game: generated weapons register, CSV stats correct (M4A1 32 dmg/750 RPM, 725 8 pellets/shell reload)
- [ ] Re-verify NPC damage on generated pack (diagnostic script bug `npc:SetState`, not addon)
- [ ] Delta Force category 1 — pistols: weapon list + stats CSV, generate pack, in-game verify
- [ ] Delta Force categories 2–8 in order (SMGs, ARs, shotguns, LMGs, DMRs, snipers, launchers/projectiles)
- [ ] DF attachments/features per weapon (slots already in generated schema; visuals are Phase 2)
- [ ] Manual unblock: FModel/CUE4Parse + DF AES key for pak extraction; Blender + Crowbar for mesh conversion (none installed)

## 9. Hardening
- [x] Edge cases: switch mid-reload, empty clip, missing model/sound fields (fallbacks), owner disconnect mid-burst
- [x] `bwb_debug 1` prints resolved stats + attachment stack (`bwb_printstats` concommand)
- [ ] Verify in-game: multiplayer listen client — other player sees muzzle/sound/ads sprint states

## Controls reference
| Input | Action |
|---|---|
| LMB | Fire (per firemode) |
| RMB (hold) | ADS (`bwb_aim_hold 0` = toggle) |
| R | Reload |
| Zoom key, edge | Cycle firemode (or `bwb_firemode_next`) |
| `bwb_customize` (bind a key) | Attachment menu |
| `bwb_equip <slot> <id>` / `bwb_unequip <slot>` | Console attachment control (testing) |

Bind example: `bind v "bwb_customize"`
