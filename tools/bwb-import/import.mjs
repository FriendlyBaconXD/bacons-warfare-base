#!/usr/bin/env node
/**
 * BWB import pipeline — step 2 (stats -> BWB weapons).
 *
 *   node import.mjs --csv <weapons.csv> --era mw19 --out ../../imported/mw19-pack [--limit 3] [--model-map model-map.json]
 *
 * Step 1 (assets) happens before this: extract/copy the source game's view/world models,
 *         materials and sounds into <out>/ (Source .mdl/.vmt/.vtf pass through unchanged;
 *         non-Source meshes/textures must be converted first — see README.md in this folder).
 *         A model-map (per class or weapon_id) points generated weapons at those files.
 *         Without a model-map entry a stock HL2 stand-in model is used and flagged.
 *
 * Input CSV columns (MW19 Warzone BR mod format):
 *   weapon_id,display_name,era,class,tier,damage_per_shot,rpm,dps,range_m,notes
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync, copyFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2);
const opt = (name, def) => {
	const i = args.indexOf("--" + name);
	return i >= 0 && args[i + 1] ? args[i + 1] : def;
};
const csvPath = opt("csv", null);
const eraFilter = opt("era", null);
const limit = Number(opt("limit", "0")) || 0;
const outDir = resolve(process.cwd(), opt("out", join(here, "..", "..", "imported", "mw19-pack")));
const modelMapPath = opt("model-map", join(here, "model-map.example.json"));

if (!csvPath || !existsSync(csvPath)) {
	console.error("Usage: node import.mjs --csv <weapons.csv> [--era mw19] [--out <dir>] [--limit N] [--model-map <json>]");
	process.exit(2);
}

const modelMap = existsSync(modelMapPath) ? JSON.parse(readFileSync(modelMapPath, "utf8")) : {};

// --- tiny CSV parser (handles quoted fields) ---
function parseCSV(text) {
	const rows = [];
	let row = [], field = "", quoted = false;
	for (let i = 0; i < text.length; i++) {
		const c = text[i];
		if (quoted) {
			if (c === '"') { if (text[i + 1] === '"') { field += '"'; i++; } else quoted = false; }
			else field += c;
		} else if (c === '"') quoted = true;
		else if (c === ",") { row.push(field); field = ""; }
		else if (c === "\n" || c === "\r") {
			if (c === "\r" && text[i + 1] === "\n") i++;
			row.push(field); field = "";
			if (row.length > 1 || row[0] !== "") rows.push(row);
			row = [];
		} else field += c;
	}
	if (field !== "" || row.length) { row.push(field); rows.push(row); }
	const head = rows.shift().map((h) => h.trim());
	return rows.map((r) => Object.fromEntries(head.map((h, i) => [h, (r[i] ?? "").trim()])));
}

// Source hammer units: 1 unit = 0.75in => ~52.5 units per metre.
const M = 52.5;

// Per-class stat presets. damage/rpm/range come from the CSV; everything else is tuned per class.
const PRESETS = {
	pistol:   { holdtype: "pistol", ammo: "pistol",  clip: 17, modes: ["semi"],            spreadHip: 0.025, spreadADS: 0.008, recoilV: 0.7, recoilH: 0.3, punch: 0.5, deploy: 0.45, reload: 1.4, slot: 1, standinVM: "models/weapons/v_pistol.mdl", standinWM: "models/weapons/w_pistol.mdl", sounds: { fire: "Weapon_Pistol.Single", dry: "Weapon_Pistol.Empty" } },
	smg:      { holdtype: "smg",    ammo: "smg1",    clip: 32, modes: ["auto", "semi"],      spreadHip: 0.028, spreadADS: 0.010, recoilV: 0.9, recoilH: 0.5, punch: 0.6, deploy: 0.5,  reload: 1.8, slot: 2, standinVM: "models/weapons/v_smg1.mdl",  standinWM: "models/weapons/w_smg1.mdl",  sounds: { fire: "Weapon_SMG1.Single", dry: "Weapon_Pistol.Empty" } },
	ar:       { holdtype: "ar2",    ammo: "ar2",     clip: 30, modes: ["auto", "burst3", "semi"], spreadHip: 0.02, spreadADS: 0.006, recoilV: 1.2, recoilH: 0.6, punch: 0.8, deploy: 0.6, reload: 2.1, slot: 2, standinVM: "models/weapons/v_ar2.mdl",   standinWM: "models/weapons/w_ar2.mdl",   sounds: { fire: "Weapon_AR2.Single", dry: "Weapon_Pistol.Empty" } },
	lmg:      { holdtype: "ar2",    ammo: "ar2",     clip: 75, modes: ["auto"],              spreadHip: 0.03,  spreadADS: 0.012, recoilV: 1.4, recoilH: 0.7, punch: 0.9, deploy: 0.8,  reload: 4.0, slot: 2, standinVM: "models/weapons/v_smg1.mdl",  standinWM: "models/weapons/w_smg1.mdl",  sounds: { fire: "Weapon_SMG1.Single", dry: "Weapon_Pistol.Empty" } },
	shotgun:  { holdtype: "shotgun", ammo: "buckshot", clip: 6, modes: ["semi"],             spreadHip: 0.06,  spreadADS: 0.05,  recoilV: 2.2, recoilH: 0.4, punch: 1.4, deploy: 0.7,  reload: 0,   slot: 2, standinVM: "models/weapons/v_shotgun.mdl", standinWM: "models/weapons/w_shotgun.mdl", sounds: { fire: "Weapon_Shotgun.Single", dry: "Weapon_Pistol.Empty" }, pellets: 8, shellByShell: true },
	sniper:   { holdtype: "sniper", ammo: "ar2",     clip: 5,  modes: ["semi"],              spreadHip: 0.09,  spreadADS: 0.0008, recoilV: 2.6, recoilH: 0.2, punch: 1.6, deploy: 0.7,  reload: 2.8, slot: 3, standinVM: "models/weapons/v_crossbow.mdl", standinWM: "models/weapons/w_crossbow.mdl", sounds: { fire: "Weapon_Crossbow.Single", dry: "Weapon_Pistol.Empty" } },
	marksman: { holdtype: "ar2",    ammo: "ar2",     clip: 20, modes: ["semi", "auto"],      spreadHip: 0.03,  spreadADS: 0.003, recoilV: 1.6, recoilH: 0.3, punch: 1.0, deploy: 0.65, reload: 2.4, slot: 2, standinVM: "models/weapons/v_ar2.mdl",   standinWM: "models/weapons/w_ar2.mdl",   sounds: { fire: "Weapon_AR2.Single", dry: "Weapon_Pistol.Empty" } },
};
const SKIP_CLASSES = new Set(["launcher", "melee", "throwable", "gadget"]);

const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "");
const luaStr = (s) => JSON.stringify(String(s));

function weaponLua(w, preset, models) {
	const pellets = preset.pellets || 1;
	const damage = Math.round((w.damagePerShot / pellets) * 10) / 10;
	const rangeUnits = Math.min(Math.round(w.rangeM * M * 2), 60000);
	const fallMin = Math.round(w.rangeM * M * 0.5);
	const fallMax = Math.round(w.rangeM * M * 1.5);
	const modes = w.modes && w.modes.length ? w.modes : preset.modes;
	const clip = w.clipSize || preset.clip;
	const reloadTime = w.reloadTime || preset.reload;
	const reloadEmpty = w.reloadTimeEmpty || reloadTime * 1.25;
	const deployTime = w.deployTime || preset.deploy;
	const reload = preset.shellByShell
		? `\nSWEP.BWB_Reload = { Type = "shell", Time = 0, TimeEmpty = 0, ShellByShell = true, ShellStart = 0.5, ShellInsert = 0.55, ShellFinish = 0.7 }`
		: `\nSWEP.BWB_Reload = { Type = "mag", Time = ${reloadTime}, TimeEmpty = ${Number(reloadEmpty).toFixed(1)}, ShellByShell = false }`;
	return `-- Generated by tools/bwb-import/import.mjs from ${w.era} CSV row ${w.weaponId}. Do not edit by hand; regenerate.
-- Source game: ${w.era} | class: ${w.class} | tier: ${w.tier}${models.standin ? `\n-- NOTE: stock HL2 stand-in model — replace with imported assets (see IMPORTING.md)` : ""}
SWEP.Base = "bwb_base"
SWEP.PrintName = ${luaStr(w.displayName)}
SWEP.Category = "Bacon's Warfare Base (Imported)"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Slot = ${preset.slot}

SWEP.ViewModel = ${luaStr(models.viewModel)}
SWEP.WorldModel = ${luaStr(models.worldModel)}
SWEP.UseHands = true
SWEP.HoldType = ${luaStr(preset.holdtype)}
SWEP.Primary.Automatic = ${modes.includes("auto") || modes.includes("burst3") ? "true" : "false"}

SWEP.BWB_Primary = {
\tAmmo = ${luaStr(preset.ammo)}, ClipSize = ${clip}, Reserve = ${clip * 6},
\tDamage = ${damage}, Range = ${rangeUnits}, FalloffMin = ${fallMin}, FalloffMax = ${fallMax},
\tRPM = ${w.rpm}, FireModes = { ${modes.map(luaStr).join(", ")} }, Bullets = ${pellets},
\tSpreadHip = ${preset.spreadHip}, SpreadADS = ${preset.spreadADS}, Penetration = ${preset.class === "sniper" ? 32 : 8},
}
SWEP.BWB_Recoil = { Vertical = ${preset.recoilV}, Horizontal = ${preset.recoilH}, Punch = ${preset.punch}, Recovery = 4 }${reload}
SWEP.BWB_Handling = { DeployTime = ${deployTime}, HolsterTime = 0.4, SprintSpeed = 0.9 }
SWEP.BWB_ViewModel = { FOV = 62, Bob = 1, Sway = 1 }
SWEP.BWB_Sounds = {
\tFire = ${luaStr(models.fireSound || preset.sounds.fire)}, DryFire = ${luaStr(preset.sounds.dry)},
\tReload = "Weapon_SMG1.Special1", ReloadEmpty = "Weapon_SMG1.Special2",
}
SWEP.BWB_Slots = {
\toptic = { label = "Optic", options = { "bwb_reflex" } },
\tmuzzle = { label = "Muzzle", options = { "bwb_muzzlebrake" } },
\tmagazine = { label = "Magazine", options = { "bwb_extmag" } },
\tunderbarrel = { label = "Underbarrel", options = { "bwb_grip" } },
}
`;
}

// Copy any real assets listed in the model-map (step 1 output) into the pack FIRST,
// so generation below can verify which mapped files actually exist.
for (const [key, entry] of Object.entries(modelMap)) {
	if (key.startsWith("_") || key === "classes" || !entry || typeof entry !== "object") continue;
	for (const field of ["viewModel", "worldModel"]) {
		const src = entry[field + "Source"];
		if (src && entry[field] && existsSync(src)) {
			const dest = join(outDir, entry[field]);
			mkdirSync(dirname(dest), { recursive: true });
			copyFileSync(src, dest);
			console.log(`copied asset ${src} -> ${entry[field]}`);
		}
	}
}

const rows = parseCSV(readFileSync(csvPath, "utf8"));
const manifest = [];
let skipped = [], generated = [];

for (const r of rows) {
	if (eraFilter && r.era !== eraFilter) continue;
	const cls = (r.class || "").toLowerCase();
	if (SKIP_CLASSES.has(cls)) { skipped.push(`${r.weapon_id} (class ${cls}: projectile/melee not hitscan)`); continue; }
	const preset = PRESETS[cls];
	if (!preset) { skipped.push(`${r.weapon_id} (unknown class ${cls})`); continue; }
	if (limit && generated.length >= limit) break;

	const w = {
		weaponId: r.weapon_id, displayName: r.display_name, era: r.era, class: cls,
		tier: r.tier, damagePerShot: Number(r.damage_per_shot) || 0,
		rpm: Number(r.rpm) || 600, rangeM: Number(r.range_m) || 30,
		// Optional CSV override columns (pipe-separated firemodes e.g. "auto|burst3|semi")
		modes: (r.firemodes || "").split("|").map((s) => s.trim()).filter(Boolean),
		clipSize: Number(r.clip_size) || 0,
		reloadTime: Number(r.reload_time) || 0,
		reloadTimeEmpty: Number(r.reload_time_empty) || 0,
		deployTime: Number(r.deploy_time) || 0,
		notes: r.notes || "",
	};
	const className = `bwb_${slug(w.era)}_${slug(w.weaponId.replace(/^iw8_/, "").replace(/_mp$/, ""))}`;

	// Models: model-map[weapon_id] > model-map.classes[class] > stand-in.
	// A mapped path only counts if the file was actually copied into the pack.
	const mm = modelMap[w.weaponId] || (modelMap.classes || {})[cls] || {};
	const hasAsset = (p) => !!p && existsSync(join(outDir, p));
	const models = {
		viewModel: hasAsset(mm.viewModel) ? mm.viewModel : preset.standinVM,
		worldModel: hasAsset(mm.worldModel) ? mm.worldModel : preset.standinWM,
		fireSound: (mm.fireSound && existsSync(join(outDir, "sound", mm.fireSound))) ? mm.fireSound : null,
		standin: !(hasAsset(mm.viewModel) && hasAsset(mm.worldModel)),
	};

	const dir = join(outDir, "lua", "weapons", className);
	mkdirSync(dir, { recursive: true });
	writeFileSync(join(dir, "shared.lua"), weaponLua(w, preset, models));
	generated.push(className);
	manifest.push({ className, ...w, models, standinModel: models.standin });
	console.log(`generated ${className}  (${w.displayName}: dmg ${w.damagePerShot}, rpm ${w.rpm}, range ${w.rangeM}m, standin=${models.standin})`);
}

mkdirSync(outDir, { recursive: true });
writeFileSync(join(outDir, "addon.json"), JSON.stringify({
	title: `Bacon's Warfare Base — Imported (${eraFilter || "all"})`,
	type: "weapon",
	tags: ["fun", "realism"],
	ignore: ["*.md", "*.gma", "manifest.json"],
}, null, "\t") + "\n");
writeFileSync(join(outDir, "manifest.json"), JSON.stringify({ sourceCsv: csvPath, eraFilter, generated, skipped, weapons: manifest }, null, 2) + "\n");

console.log(`\nDone: ${generated.length} weapon(s) -> ${outDir}`);
if (skipped.length) console.log(`Skipped ${skipped.length}: ${skipped.slice(0, 8).join("; ")}${skipped.length > 8 ? "; ..." : ""}`);
console.log("Requires the Bacon's Warfare Base addon (bwb_base) installed alongside.");
