# Importing guns from other games into BWB

Goal: take a weapon from another game (model, materials, sounds, stats) and
produce a working `bwb_base` weapon with the real assets — no hand-editing of
the base required. The pipeline has three steps; step 2/3 are automated,
step 1 depends on the source game.

## Pipeline

```
source game ──(1 extract + convert)──> assets ──(2 import.mjs)──> generated addon pack ──(3 test in GMod)──> done
```

### Step 1 — Extract & convert assets (source-dependent)

| Source | Extraction | Conversion to Source format |
|---|---|---|
| TF2 / CS:GO / other Source games | `vpk.exe` (ships with GMod `bin/`) unpack `.vpk` | None — `.mdl/.vmt/.vtf` work in GMod as-is |
| COD MW19/BOCW/Vanguard (`data/patch_*.pak`) | Greyhound (IW engine exporter) to `.gltf/.fbx` + textures | Blender → SMD/DMX → `studiomdl.exe`; textures → `vtex`/`VTFCmd` (see Notes) |
| Unreal (Fortnite etc.) | CUE4Parse/FModel with AES keys (see `fortnite-gmod-import/` project) | Blender headless normalize → `studiomdl` (existing pipeline in that project) |
| Unity (H3VR, PAYDAY 2…) | AssetRipper/AssetStudio bundles | Same Blender → `studiomdl` route |

Sounds (`.wav/.ogg`) and Source-native assets pass through unchanged.
A Blender install and Crowbar/`studiomdl` are required for non-Source meshes —
**neither is installed on this machine yet**, so converted-model imports are
blocked on that tooling (see Status).

### Step 2 — Generate the pack (`tools/bwb-import/import.mjs`)

Stats come from a CSV. The MW19 Warzone BR mod's table works out of the box
(`Projects/MW19-Warzone-BR-Mod/mod/weapons_all_eras.csv`, 139 guns with
damage/RPM/range/class):

```powershell
node tools/bwb-import/import.mjs --csv <weapons.csv> --era mw19 --limit 4 --out imported/mw19-pack
```

- `--era` filters rows; `--limit N` caps output; `--model-map <json>` (default
  `model-map.example.json`) maps `weapon_id` or class → real asset paths,
  with optional `viewModelSource` absolute paths the importer copies in.
- Damage/RPM/range map to `BWB_Primary` (range metres → hammer units at
  52.5 u/m, falloff at 0.5×/1.5× range). Class presets supply ammo, clip,
  holdtype, firemodes, spread/recoil and reload style (shotguns get
  shell-by-shell + 8 pellets at damage/8).
- Launchers/melee/throwables are skipped — BWB is hitscan; projectiles need
  a separate projectile mode (Phase 2).
- A mapped model/sound only counts if the file actually lands in the pack;
  otherwise the weapon falls back to a stock HL2 stand-in and is flagged
  `standin=true` in the generated `manifest.json`. **Never ship a stand-in
  pack as the real import.**
- Output is a self-contained addon folder (`addon.json` + `lua/weapons/...`)
  that requires `bwb_base` installed alongside.

### Step 3 — Test in GMod

Junction/copy the generated pack into `garrysmod/addons/`, spawn the weapon,
and assert the CSV stats in-game (`GetStat("Primary.Damage")` = CSV damage,
firemode cycle, one-shot NPC damage). The MW19 proof pack was verified this
way (see Status).

## Converting assets you extracted (when the tools are installed)

1. **Mesh** (Blender): import glTF/FBX, apply scale (×52.5 units/m from
   metres; UE/Unity exports are cm — verify in Blender units), rotate to
   Source axis convention (forward = +X), export SMD for view (`v_`) and
   world (`w_`) models with `muzzle`/`shell_eject` attachments and `$cdmaterials`.
2. **Compile**: `studiomdl.exe` with a `.qc` per model (`$modelname`,
   `$sequence` idle at minimum — BWB does not require viewmodel animations
   for v1, a static idle is acceptable).
3. **Textures**: PNG/TGA → VTF (`vtex`/`VTFCmd`) + handwritten basic `.vmt`
   (`LightmappedGeneric`/`VertexLitGeneric`) per material.
4. **Sounds**: drop `.ogg/.wav` under `sound/weapons/bwb/<era>/`, reference
   in the model-map `fireSound`.
5. Re-run step 2 with the model-map pointing at the converted files
   (`viewModelSource` copies them into the pack), then step 3.

## Target scope: Delta Force, category by category

The import target is **Delta Force** (installed at
`W:\SteamLibrary\steamapps\common\Delta Force`), worked through one weapon
category at a time — pistols first, then the next category, until every DF
weapon is imported **with its attachments/other features**:

1. Pistols
2. SMGs
3. Assault rifles
4. Shotguns
5. LMGs
6. DMRs / marksman
7. Snipers
8. Launchers & specials (needs BWB projectile mode — Phase 2)

Per category the work is: authoritative weapon list + stats (from the game
data once extraction works, cross-checked against public data) → CSV in the
importer format → generated pack → assets via model-map → in-game verify
(stats, firemodes, attachments, NPC/player damage).

### Delta Force install inventory (verified 2026-12-27)

- UE paks (no IoStore `.utoc` in `Content`): `Game/DeltaForce/Content/Paks/pakchunk*-WindowsClient.pak`
  (multi-GB chunks), exe `Game/DeltaForceClient.exe`. The standard UE pak
  footer magic **is present** in `pak-0-0-pakchunk1-WindowsClient.pak`, so
  indexes may be readable without a key — worth testing with FModel/CUE4Parse
  before assuming AES decryption is required.
- No UE extraction tooling is installed on this machine (no FModel /
  CUE4Parse / UModel / retoc / AssetRipper found), and no Blender/Crowbar
  either. There is no maintained public "Delta Force pak extractor" repo
  (search found only cheat-offset dumps).

### Blockers for real DF assets (in order)

1. **Pak extraction**: install FModel or CUE4Parse/retoc and try opening a
   DF chunk (footer magic suggests the index may be unencrypted; if entries
   list but data won't decrypt, the DF AES key for the current build is
   needed — obtainable only from the running game/build, a manual step).
2. **Mesh/texture conversion**: Blender + Crowbar (or Blender SMD export) →
   `studiomdl.exe` (ships with GMod `bin/`); textures → VTF via `vtex`/`VTFCmd`.
   Neither Blender nor Crowbar is installed yet.
3. **Stats data**: DF DataTables live inside the same encrypted paks, so
   authoritative stats wait on (1); until then use public wiki stats as a
   stopgap, clearly marked unverified.

Until (1)–(2) are unblocked, DF work proceeds stats-first through the same
importer (stand-in models flagged in the manifest — never shipped as final).

## Status

- [x] Step 2 automated: CSV → generated BWB pack (`imported/mw19-pack/`, 4 guns:
      M19, MP5, M4A1, 725 — stand-in models, honestly flagged). Used as the
      pipeline proof before DF extraction is unblocked.
- [x] Step 3 (partial): generated weapons register in-game with CSV stats
      (M4A1 damage 32 / RPM 750, 725 pellets/shell reload). One NPC-damage
      re-verify is still pending — the diagnostic script itself had a bug
      (`npc:SetState` doesn't exist), not the addon.
- [ ] DF Step 1: blocked on extraction tooling + AES key + Blender/Crowbar
      (see above). Manual/tooling install is the next action.
- [ ] Phase 2: projectile weapons (launchers), viewmodel animations,
      per-weapon attachment visuals from the source game.

Only import assets from games you own, for private/local use. Do not
redistribute extracted publisher assets.
