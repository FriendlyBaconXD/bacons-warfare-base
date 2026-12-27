SWEP.Base = "bwb_base"
SWEP.PrintName = "BWB Example Rifle"
SWEP.Category = "Bacon's Warfare Base"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.ViewModel = "models/weapons/v_smg1.mdl"
SWEP.WorldModel = "models/weapons/w_smg1.mdl"
SWEP.UseHands = true
SWEP.HoldType = "ar2"
SWEP.Primary.Automatic = true
SWEP.Slot = 2
SWEP.DrawAmmo = true

SWEP.BWB_Primary = {
	Ammo = "ar2", ClipSize = 30, Reserve = 180,
	Damage = 26, Range = 20000, FalloffMin = 8000, FalloffMax = 20000,
	RPM = 750, FireModes = { "auto", "burst3", "semi" }, Bullets = 1,
	SpreadHip = 0.02, SpreadADS = 0.006, Penetration = 8,
}
SWEP.BWB_Recoil = { Vertical = 1.2, Horizontal = 0.6, Punch = 0.8, Recovery = 4 }
SWEP.BWB_ADS = { Enabled = true, Time = 0.25, FOV = 70, ViewModelFOV = 55, Pos = Vector(0, 0, 0), Ang = Angle(0, 0, 0) }
SWEP.BWB_Reload = { Type = "mag", Time = 2.1, TimeEmpty = 2.6 }
SWEP.BWB_Handling = { DeployTime = 0.6, HolsterTime = 0.4, SprintSpeed = 0.9 }
SWEP.BWB_ViewModel = { FOV = 62, Bob = 1, Sway = 1 }
SWEP.BWB_Sounds = {
	Fire = "Weapon_SMG1.Single", DryFire = "Weapon_Pistol.Empty",
	Reload = "Weapon_SMG1.Special1", ReloadEmpty = "Weapon_SMG1.Special2",
}
SWEP.BWB_Slots = {
	optic = { label = "Optic", options = { "bwb_reflex" } },
	muzzle = { label = "Muzzle", options = { "bwb_muzzlebrake" } },
	magazine = { label = "Magazine", options = { "bwb_extmag" } },
	underbarrel = { label = "Underbarrel", options = { "bwb_grip" } },
}
