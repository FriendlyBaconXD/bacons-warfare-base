-- Bacon's Warfare Base (BWB) | shared core: namespace, convars, attachments, net setup
BWB = BWB or {}
BWB.Version = "0.1.0"
BWB.Attachments = BWB.Attachments or {}

local function cv(name, def, replicated)
	local flags = replicated and FCVAR_REPLICATED or 0
	return CreateConVar(name, def, { flags, FCVAR_ARCHIVE }, "Bacon's Warfare Base: " .. name)
end

BWB.CVars = {
	DamageMult   = cv("bwb_damage_mult", "1", true),
	RecoilMult   = cv("bwb_recoil_mult", "1", true),
	SpreadMult   = cv("bwb_spread_mult", "1", true),
	AimHold      = cv("bwb_aim_hold", "1", false),   -- 1 = hold RMB, 0 = toggle
	Crosshair    = cv("bwb_crosshair", "1", false),
	Penetration  = cv("bwb_penetration", "1", true),
	Debug        = cv("bwb_debug", "0", false),
}

if SERVER then
	util.AddNetworkString("bwb_equip")
	util.AddNetworkString("bwb_unequip")
	util.AddNetworkString("bwb_firemode")
	util.AddNetworkString("bwb_fx_fire")
end

--- Register an attachment definition.
-- def: { Label, Category (slot name), Stats = { ["Recoil.Punch"] = 0.2 or {mult=0.8} } }
function BWB.RegisterAttachment(id, def)
	def = def or {}
	def.ID = id
	BWB.Attachments[id] = def
end

function BWB.GetAttachment(id)
	return id and BWB.Attachments[id] or nil
end

local function add(id, label, category, stats)
	BWB.RegisterAttachment(id, { Label = label, Category = category, Stats = stats })
end

add("bwb_reflex", "Reflex Sight", "optic", { ["ADS.FOV"] = -8, ["Primary.SpreadADS"] = { mult = 0.85 } })
add("bwb_muzzlebrake", "Muzzle Brake", "muzzle", { ["Recoil.Vertical"] = { mult = 0.8 }, ["Recoil.Punch"] = { mult = 0.85 } })
add("bwb_extmag", "Extended Mag", "magazine", { ["Primary.ClipSize"] = 15, ["Handling.ReloadTimeMult"] = { mult = 1.15 } })
add("bwb_grip", "Angled Grip", "underbarrel", { ["Recoil.Horizontal"] = { mult = 0.75 }, ["Primary.SpreadADS"] = { mult = 0.9 } })

hook.Run("BWB_RegisterAttachments")
