-- Bacon's Warfare Base (BWB) | base SWEP. Weapons inherit via SWEP.Base = "bwb_base"
-- Schema keys are dotted paths resolved by SWEP:GetStat(): "Primary.Damage", "Recoil.Punch", ...

SWEP.Author = "Bacon"
SWEP.Category = "Bacon's Warfare Base"
SWEP.Spawnable = false
SWEP.AdminOnly = false
SWEP.BWB_IsBase = true

SWEP.Primary.ClipSize = 30
SWEP.Primary.DefaultClip = 120
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "ar2"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = ""

SWEP.ViewModel = "models/weapons/v_smg1.mdl"
SWEP.WorldModel = "models/weapons/w_smg1.mdl"
SWEP.UseHands = true
SWEP.HoldType = "ar2"

-- ===== BWB schema (defaults; override per-weapon) =====
SWEP.BWB_Primary = {
	Ammo = "ar2", ClipSize = 30, Reserve = 120, -- Reserve only used if gamemode has custom ammo handling via givAmmo
	Damage = 25, Range = 20000, FalloffMin = 8000, FalloffMax = 20000,
	RPM = 700, FireModes = { "auto" }, Bullets = 1,
	SpreadHip = 0.02, SpreadADS = 0.006, Penetration = 8,
}
SWEP.BWB_Recoil = { Vertical = 1.0, Horizontal = 0.5, Punch = 0.7, Pattern = nil, Recovery = 5 }
SWEP.BWB_ADS = { Enabled = true, Time = 0.22, FOV = 70, ViewModelFOV = 55, Pos = Vector(0, 0, 0), Ang = Angle(0, 0, 0) }
SWEP.BWB_Reload = { Type = "mag", Time = 2.0, TimeEmpty = 2.6, ShellByShell = false, ShellStart = 0.5, ShellInsert = 0.55, ShellFinish = 0.7 }
SWEP.BWB_Handling = { DeployTime = 0.55, HolsterTime = 0.35, SprintSpeed = 0.9 }
SWEP.BWB_ViewModel = { FOV = 62, Bob = 1, Sway = 1 }
SWEP.BWB_Sounds = {
	Fire = "Weapon_SMG1.Single", DryFire = "Weapon_Pistol.Empty",
	Reload = "Weapon_SMG1.Special1", ReloadEmpty = "Weapon_SMG1.Special2",
	MagOut = "Weapon_SMG1.Special1", MagIn = "Weapon_SMG1.Special2",
	ShellInsert = "Weapon_Shotgun.Special1",
}
SWEP.BWB_Effects = { MuzzleAttachment = 1, ShellAttachment = 2, Tracer = "Tracer" }
SWEP.BWB_Slots = {} -- [slot] = { label, options = { attID, ... } }

-- ===== Stats =====
local function lookup(tbl, key)
	local cur = tbl
	for part in string.gmatch(key, "[^.]+") do
		if type(cur) ~= "table" then return nil end
		cur = cur[part]
	end
	return cur
end

local SCHEMAS = {
	Primary = "BWB_Primary", Recoil = "BWB_Recoil", ADS = "BWB_ADS",
	Reload = "BWB_Reload", Handling = "BWB_Handling",
}

function SWEP:GetStat(key, fallback)
	local section = string.match(key, "^[^.]+")
	local subkey = string.sub(key, #section + 2) -- strip "Section." prefix; BWB_Primary holds Damage, not Primary.Damage
	local val = lookup(self[SCHEMAS[section] or ""], subkey)
	if val == nil and SCHEMAS[section] == nil then val = lookup(self, key) end
	if val == nil then val = fallback end
	if val == nil then return nil end

	if type(val) == "number" then
		for slot, _ in pairs(self.BWB_Slots or {}) do
			local id = self:GetNW2String("bwb_att_" .. slot, "")
			local att = id ~= "" and BWB.GetAttachment(id)
			local mod = att and att.Stats and att.Stats[key]
			if type(mod) == "number" then
				val = val + mod
			elseif type(mod) == "table" and mod.mult then
				val = val * mod.mult
			end
		end

		if key == "Primary.Damage" then val = val * BWB.CVars.DamageMult:GetFloat() end
		if string.find(key, "^Recoil%.") then val = val * BWB.CVars.RecoilMult:GetFloat() end
		if string.find(key, "Spread") then val = val * BWB.CVars.SpreadMult:GetFloat() end
	end

	local hookVal = hook.Run("BWB_ModifyStat", self, key, val, self:GetOwner())
	if hookVal ~= nil then val = hookVal end
	return val
end

function SWEP:BWB_DebugStats()
	local out = {}
	for _, k in ipairs({ "Primary.Damage", "Primary.RPM", "Primary.SpreadHip", "Recoil.Vertical", "Recoil.Punch", "Reload.Time" }) do
		out[k] = self:GetStat(k)
	end
	for slot in pairs(self.BWB_Slots or {}) do
		out["att." .. slot] = self:GetNW2String("bwb_att_" .. slot, "")
	end
	return out
end

-- ===== Attachments =====
function SWEP:BWB_EquipAttachment(slot, id)
	if not self.BWB_Slots[slot] then return false end
	if id ~= nil then
		local att = BWB.GetAttachment(id)
		local allowed = false
		for _, opt in ipairs(self.BWB_Slots[slot].options or {}) do
			if opt == id then allowed = true end
		end
		if not att or not allowed then return false end -- server rejects tampered client requests
		if att.Category and att.Category ~= slot then return false end
	end
	if SERVER then
		self:SetNW2String("bwb_att_" .. slot, id or "")
		self.Primary.ClipSize = self:GetStat("Primary.ClipSize", 30) -- stock field follows stat (e.g. ext mag)
	end
	if self.BWB_OnEquipAttachment then self:BWB_OnEquipAttachment(slot, id) end
	return true
end

function SWEP:BWB_GetAttachment(slot)
	return self:GetNW2String("bwb_att_" .. slot, "")
end

-- ===== Firemodes =====
function SWEP:BWB_FireMode()
	local modes = self:GetStat("Primary.FireModes") or { "auto" }
	local idx = self:GetNW2Int("bwb_mode", 1)
	return modes[math.Clamp(idx, 1, #modes)]
end

function SWEP:BWB_NextFireMode()
	local modes = self:GetStat("Primary.FireModes") or { "auto" }
	if #modes < 2 then return end
	local idx = self:GetNW2Int("bwb_mode", 1) % #modes + 1
	if SERVER then self:SetNW2Int("bwb_mode", idx) end
	self.BurstLeft = 0
	if self.BWB_OnFireModeChanged then self:BWB_OnFireModeChanged(modes[idx]) end
	hook.Run("BWB_OnFireModeChanged", self, modes[idx])
	if CLIENT then
		self:GetOwner():EmitSound("Weapon_SMG1.Special1", 60, 120)
	end
end

-- ===== Lifecycle / state =====
function SWEP:Initialize()
	-- Keep stock SWEP fields in sync with BWB_Primary so spawn clip/ammo type are correct
	if self.BWB_Primary then
		if self.BWB_Primary.ClipSize then self.Primary.ClipSize = self.BWB_Primary.ClipSize end
		if self.BWB_Primary.Ammo then self.Primary.Ammo = self.BWB_Primary.Ammo end
		if self.BWB_Primary.Reserve then self.Primary.DefaultClip = self.BWB_Primary.Reserve end
	end
	self:SetHoldType(self.HoldType)
	self.BurstLeft = 0
	self.RecoilHeat = 0
	self.ADSAmt = 0
	self.Reloading = false
	self.ReloadEnd = 0
	self.NextShell = 0
	self.BusyUntil = 0
	if SERVER then self:SetNW2Int("bwb_mode", 1) end
end

function SWEP:Deploy()
	self:SetHoldType(self.HoldType)
	self.Reloading = false
	self.BusyUntil = CurTime() + self:GetStat("Handling.DeployTime", 0.55)
	return true
end

function SWEP:Holster()
	self.Reloading = false
	self.BusyUntil = CurTime() + self:GetStat("Handling.HolsterTime", 0.35)
	return true
end

function SWEP:OnRemove()
	self.Reloading = false
end

-- ===== ADS =====
function SWEP:BWB_IsSprinting()
	local o = self:GetOwner()
	return o:IsPlayer() and o:KeyDown(IN_SPEED) and o:GetVelocity():Length2D() > 10
		and not o:KeyDown(IN_ATTACK2) and o:IsOnGround()
end

function SWEP:SecondaryAttack()
	if BWB.CVars.AimHold:GetBool() then return end -- hold handled in Think
	self.ADSToggled = not self.ADSToggled
	if SERVER then self:SetNW2Bool("bwb_ads_toggle", self.ADSToggled) end
	self:SetNextSecondaryFire(CurTime() + 0.15)
end

function SWEP:BWB_UpdateADS(dt)
	local o = self:GetOwner()
	if not IsValid(o) or not self:GetStat("ADS.Enabled", true) then return end

	local target = 0
	if self.Reloading or self:BWB_IsSprinting() or CurTime() < self.BusyUntil then
		target = 0
	elseif BWB.CVars.AimHold:GetBool() then
		target = o:KeyDown(IN_ATTACK2) and 1 or 0
	else
		target = self:GetNW2Bool("bwb_ads_toggle", false) and 1 or 0
	end

	local speed = 1 / math.max(self:GetStat("ADS.Time", 0.22), 0.01)
	self.ADSAmt = math.Clamp(self.ADSAmt + (target - self.ADSAmt) * math.min(speed * dt * 3, 1), 0, 1)
	if math.abs(target - self.ADSAmt) < 0.01 then self.ADSAmt = target end
	self:SetNW2Float("bwb_ads", self.ADSAmt)
end

-- ===== Spread / recoil =====
function SWEP:BWB_CurrentSpread()
	local ads = self:GetNW2Float("bwb_ads", self.ADSAmt or 0)
	local spread = Lerp(ads, self:GetStat("Primary.SpreadHip", 0.02), self:GetStat("Primary.SpreadADS", 0.006))
	local o = self:GetOwner()
	if IsValid(o) then
		local vel = o:GetVelocity():Length2D()
		if vel > 50 then spread = spread * (1 + vel / 300) end
		if o:IsPlayer() and o:KeyDown(IN_JUMP) and not o:IsOnGround() then spread = spread * 3 end
	end
	if self:BWB_IsSprinting() then spread = spread * 4 end
	return spread * (1 + self.RecoilHeat * 0.5)
end

function SWEP:BWB_ApplyRecoil()
	local o = self:GetOwner()
	if not IsValid(o) then return end
	local pattern = self:GetStat("Recoil.Pattern")
	local vert, horiz = self:GetStat("Recoil.Vertical", 1), self:GetStat("Recoil.Horizontal", 0.5)
	if type(pattern) == "table" and pattern[self.ShotsFired or 1] then
		vert, horiz = pattern[self.ShotsFired].v or vert, pattern[self.ShotsFired].h or horiz
	end
	self.RecoilHeat = math.min(self.RecoilHeat + 0.15, 1)
	if CLIENT and o == LocalPlayer() then
		local punch = self:GetStat("Recoil.Punch", 0.7)
		o:SetViewPunchAngles(Angle(-vert * punch * 0.6, horiz * punch * 0.3 * (math.random(0, 1) == 0 and -1 or 1), 0))
	end
end

-- ===== Firing =====
function SWEP:BWB_CanFire()
	if SERVER and hook.Run("BWB_PreFire", self) == false then return false end
	-- Derived weapons override SWEP:BWB_CanFire entirely; this is the base implementation.
	if self.Reloading or CurTime() < self.BusyUntil then return false end
	if self:BWB_IsSprinting() then return false end
	local o = self:GetOwner()
	if o:IsPlayer() and o:GetAmmoCount(self:GetPrimaryAmmoType()) < 0 then return false end
	return true
end

function SWEP:OnSecondaryAttack() end -- no-op; ADS via SecondaryAttack/Think

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + 60 / self:GetStat("Primary.RPM", 700))
	local mode = self:BWB_FireMode()

	if self:Clip1() <= 0 then
		if CLIENT then self:GetOwner():EmitSound(self.BWB_Sounds.DryFire, 70, 100) end
		self:SetNextPrimaryFire(CurTime() + 0.35)
		self:Reload()
		return
	end
	if not self:BWB_CanFire() then return end
	if mode == "semi" and self._semiLatch then return end
	if self.BWB_PrePrimaryAttack and self:BWB_PrePrimaryAttack() == false then return end

	self:TakePrimaryAmmo(1)
	self.ShotsFired = (self.ShotsFired or 0) + 1

	if SERVER then
		self:BWB_FireBulletsServer()
		self:BWB_BroadcastFX()
	else
		self:GetOwner():EmitSound(self.BWB_Sounds.Fire, 90, math.random(95, 105), 1, CHAN_WEAPON)
		self:BWB_ApplyRecoil()
	end

	self._semiLatch = true -- cleared in Think when trigger released
	if (mode == "burst3" or mode == "burst") and (self.BurstLeft or 0) == 0 then
		self.BurstLeft = 2 -- 2 more after this shot = 3-round burst
	elseif mode == "auto" then
		self:SetNextPrimaryFire(CurTime() + 60 / self:GetStat("Primary.RPM", 700))
	end

	if self.BWB_PostPrimaryAttack then self:BWB_PostPrimaryAttack() end
	hook.Run("BWB_PostFire", self)
end

function SWEP:BWB_BurstThink()
	if (self.BurstLeft or 0) <= 0 then return end
	if CurTime() < self:GetNextPrimaryFire() then return end
	self.BurstLeft = self.BurstLeft - 1
	self:PrimaryAttack()
end

function SWEP:BWB_BroadcastFX()
	if SERVER then
		net.Start("bwb_fx_fire")
		net.WriteEntity(self)
		net.Broadcast()
	end
end

local function hasPenetrable(hitEnt, tr)
	return IsValid(hitEnt) and (hitEnt:IsPlayer() or hitEnt:IsNPC() or hitEnt:IsWorld())
end

function SWEP:BWB_FireBulletsServer()
	local o = self:GetOwner()
	if not IsValid(o) then return end
	local bullets = self:GetStat("Primary.Bullets", 1)
	local dmgBase = self:GetStat("Primary.Damage", 25)
	local range = self:GetStat("Primary.Range", 20000)
	local penEnabled = BWB.CVars.Penetration:GetBool()
	local penBudget = penEnabled and self:GetStat("Primary.Penetration", 0) or 0

	for _ = 1, bullets do
		local src = o:GetShootPos()
		local aim = o:GetAimVector()
		local spread = self:BWB_CurrentSpread()
		local dir = (aim + Vector(math.Rand(-spread, spread), math.Rand(-spread, spread), math.Rand(-spread, spread))):GetNormalized()

		local remaining = penBudget
		local origin, direction, skip = src, dir, o
		local lastHitEnt = nil -- penetration passes must not damage the same entity twice with one bullet
		for _pass = 1, 6 do
			local tr = util.TraceLine({ start = origin, endpos = origin + direction * range, filter = skip, mask = MASK_SHOT })
			local dist = tr.StartPos:Distance(tr.HitPos)
			local falloff = 1
			local fmin, fmax = self:GetStat("Primary.FalloffMin", 8000), self:GetStat("Primary.FalloffMax", 20000)
			if dist > fmin then falloff = math.Clamp(1 - (dist - fmin) / math.max(fmax - fmin, 1) * 0.6, 0.4, 1) end

			if tr.Hit then
				if IsValid(tr.Entity) and tr.Entity ~= o and tr.Entity ~= lastHitEnt and (tr.Entity:IsPlayer() or tr.Entity:IsNPC()) then
					lastHitEnt = tr.Entity
					local di = DamageInfo()
					di:SetAttacker(o)
					di:SetInflictor(self)
					di:SetDamage(dmgBase * falloff)
					di:SetDamageType(DMG_BULLET)
					di:SetDamagePosition(tr.HitPos)
					di:SetDamageForce(direction * dmgBase * falloff * 2)
					tr.Entity:TakeDamageInfo(di)
				end
				local fx = EffectData()
				fx:SetOrigin(tr.HitPos)
				fx:SetNormal(-direction)
				util.Effect("ImpactSpark", fx, true)
			end

			if remaining <= 0 or not tr.Hit or not hasPenetrable(tr.Entity, tr) then break end
			local thick = math.min(remaining, 16)
			remaining = remaining - thick
			origin = tr.HitPos + direction * (thick + 2)
			if hook.Run("BWB_PropagateBullet", self, tr, remaining) == false then break end
		end
	end
	self:BWB_ApplyRecoil()
end

-- ===== Reload =====
function SWEP:Reload()
	if self.Reloading or self:Clip1() >= self:GetStat("Primary.ClipSize", 30) then return end
	if self.BWB_PreReload and self:BWB_PreReload() == false then return end
	local o = self:GetOwner()
	if IsValid(o) and o:IsPlayer() and o:GetAmmoCount(self:GetPrimaryAmmoType()) <= 0 and self:Clip1() > 0 then return end

	self.Reloading = true
	self.BurstLeft = 0
	self.ADSToggled = false
	if SERVER then self:SetNW2Bool("bwb_reloading", true) end

	local empty = self:Clip1() <= 0
	local shellByShell = self:GetStat("Reload.ShellByShell", false)
	if shellByShell then
		self.ReloadEnd = CurTime() + self:GetStat("Reload.ShellStart", 0.5)
		self.NextShell = self.ReloadEnd
	else
		local mult = self:GetStat("Handling.ReloadTimeMult", 1) or 1
		self.ReloadEnd = CurTime() + (empty and self:GetStat("Reload.TimeEmpty", 2.6) or self:GetStat("Reload.Time", 2.0)) * mult
		self.ReloadNeedsAmmo = self:GetStat("Primary.ClipSize", 30) - self:Clip1()
	end

	if CLIENT then
		self:GetOwner():EmitSound(empty and self.BWB_Sounds.ReloadEmpty or self.BWB_Sounds.Reload, 75, 100)
	end
end

function SWEP:BWB_CancelReload()
	self.Reloading = false
	if SERVER then self:SetNW2Bool("bwb_reloading", false) end
end

function SWEP:BWB_FinishReload()
	if SERVER then
		local need = self.ReloadNeedsAmmo or (self:GetStat("Primary.ClipSize", 30) - self:Clip1())
		local have = self:GetOwner():IsPlayer() and self:GetOwner():GetAmmoCount(self:GetPrimaryAmmoType()) or 9999
		local give = math.min(need, have)
		if self:GetOwner():IsPlayer() then self:GetOwner():RemoveAmmo(give, self:GetPrimaryAmmoType()) end
		self:SetClip1(self:Clip1() + give)
	end
	self.Reloading = false
	if SERVER then self:SetNW2Bool("bwb_reloading", false) end
	if self.BWB_PostReload then self:BWB_PostReload() end
end

function SWEP:BWB_ReloadThink()
	if not self.Reloading then return end
	local now = CurTime()

	if self:GetStat("Reload.ShellByShell", false) then
		if now >= self.ReloadEnd then
			if SERVER then
				if self:Clip1() < self:GetStat("Primary.ClipSize", 30) and self:GetOwner():GetAmmoCount(self:GetPrimaryAmmoType()) > 0 then
					self:SetClip1(self:Clip1() + 1)
					self:GetOwner():RemoveAmmo(1, self:GetPrimaryAmmoType())
					self.ReloadEnd = now + self:GetStat("Reload.ShellInsert", 0.55)
				else
					self:BWB_CancelReload()
				end
			else
				self.ReloadEnd = now + self:GetStat("Reload.ShellInsert", 0.55)
			end
			if CLIENT then self:GetOwner():EmitSound(self.BWB_Sounds.ShellInsert, 70, 100) end
		end
		if CLIENT and IsValid(self:GetOwner()) and self:GetOwner():KeyDown(IN_ATTACK) then
			self:BWB_CancelReload() -- fire interrupts shell reload
		end
	else
		if now >= self.ReloadEnd then self:BWB_FinishReload() end
	end
end

-- ===== Think =====
function SWEP:Think()
	local o = self:GetOwner()
	if not IsValid(o) then return end
	local dt = FrameTime()

	self:BWB_UpdateADS(dt)
	self:BWB_ReloadThink()
	self:BWB_BurstThink()
	if not o:KeyDown(IN_ATTACK) then self._semiLatch = false end

	if self.RecoilHeat > 0 then
		self.RecoilHeat = math.max(self.RecoilHeat - dt * self:GetStat("Recoil.Recovery", 5) * 0.3, 0)
	end

	-- firemode cycle on zoom-key edge (client input, validated/executed locally + server via net if needed)
	if CLIENT and o == LocalPlayer() then
		if o:KeyDown(IN_ZOOM) and not self._zoomWas then
			net.Start("bwb_firemode")
			net.SendToServer()
		end
		self._zoomWas = o:KeyDown(IN_ZOOM)
	end

	if SERVER and self.Reloading and CurTime() < self.ReloadEnd then
		-- timer-driven completion happens above; nothing extra per-tick
	end

	self:SetNextSecondaryFire(CurTime())
end

function SWEP:CanPrimaryAttack()
	return self:Clip1() >= 0 and not self.Reloading and CurTime() >= self.BusyUntil
end

-- FOV kick while ADS (client only, harmless on server)
function SWEP:AdjustMouseSensitivity()
	local ads = self:GetNW2Float("bwb_ads", 0)
	return Lerp(ads, 1, 0.6)
end
