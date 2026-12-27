-- BWB base (client): viewmodel bob/sway/sprint/ADS motion.
include("shared.lua")

local bobPhase = 0

function SWEP:PreDrawViewModel(vm, _, _)
	local ads = self:GetNW2Float("bwb_ads", self.ADSAmt or 0)
	local pos, ang = vm:GetPos(), vm:GetAngles()
	local base = self.BWB_ADS or {}

	if ads > 0 then
		-- lerp toward ADS offset; ironsight alignment is per-weapon data (BWB_ADS.Pos/Ang)
		pos = pos + ang:Forward() * (base.Pos and base.Pos.z or 0) + ang:Right() * (base.Pos and base.Pos.x or 0) + ang:Up() * (base.Pos and base.Pos.y or 0)
		vm:SetPos(LerpVector(ads, vm:GetPos(), pos))
	end

	local o = self:GetOwner()
	if IsValid(o) then
		local speed = o:GetVelocity():Length2D()
		local bobAmt = (self.BWB_ViewModel and self.BWB_ViewModel.Bob or 1) * (1 - ads)
		if speed > 10 and o:IsOnGround() then
			bobPhase = bobPhase + FrameTime() * speed * 0.04
			vm:SetPos(vm:GetPos() + Vector(math.sin(bobPhase) * 0.15, 0, math.abs(math.cos(bobPhase)) * 0.12) * bobAmt)
		end
		if self:BWB_IsSprinting() then
			vm:SetPos(vm:GetPos() + Vector(0.6, 0, -0.3))
			vm:SetAngles(vm:GetAngles() + Angle(0, 12, 0) * self.BWB_ViewModel.Bob)
		end
	end

	vm:SetWeaponVisible(true)
end

function SWEP:TranslateFOV()
	local base = self:GetStat("ADS.ViewModelFOV", 55)
	local ads = self:GetNW2Float("bwb_ads", self.ADSAmt or 0)
	return math.Lerp(ads, self.BWB_ViewModel and self.BWB_ViewModel.FOV or 62, base)
end
