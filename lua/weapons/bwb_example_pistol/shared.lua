SWEP.Base = "bwb_base"
SWEP.PrintName = "BWB Example Pistol"
SWEP.Category = "Bacon's Warfare Base"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.ViewModel = "models/weapons/v_pistol.mdl"
SWEP.WorldModel = "models/weapons/w_pistol.mdl"
SWEP.UseHands = true
SWEP.HoldType = "pistol"
SWEP.Primary.Automatic = false
SWEP.Slot = 1
SWEP.DrawAmmo = true

SWEP.BWB_Primary = {
	Ammo = "pistol", ClipSize = 17, Reserve = 102,
	Damage = 18, Range = 12000, FalloffMin = 3000, FalloffMax = 12000,
	RPM = 450, FireModes = { "semi" }, Bullets = 1,
	SpreadHip = 0.025, SpreadADS = 0.008, Penetration = 0,
}
SWEP.BWB_Recoil = { Vertical = 0.7, Horizontal = 0.3, Punch = 0.5, Recovery = 6 }
SWEP.BWB_ADS = { Enabled = true, Time = 0.18, FOV = 72, ViewModelFOV = 58, Pos = Vector(0, 0, 0), Ang = Angle(0, 0, 0) }
SWEP.BWB_Reload = { Type = "mag", Time = 1.4, TimeEmpty = 1.9 }
SWEP.BWB_Handling = { DeployTime = 0.45, HolsterTime = 0.3, SprintSpeed = 0.95 }
SWEP.BWB_ViewModel = { FOV = 62, Bob = 1, Sway = 1 }
SWEP.BWB_Sounds = {
	Fire = "Weapon_Pistol.Single", DryFire = "Weapon_Pistol.Empty",
	Reload = "Weapon_Pistol.Special1", ReloadEmpty = "Weapon_Pistol.Special2",
}
SWEP.BWB_Slots = {
	optic = { label = "Optic", options = { "bwb_reflex" } },
	muzzle = { label = "Muzzle", options = { "bwb_muzzlebrake" } },
}
