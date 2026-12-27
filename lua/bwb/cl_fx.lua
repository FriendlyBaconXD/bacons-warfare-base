-- BWB client: fire effects for *other* players (owner predicts locally in PrimaryAttack).
net.Receive("bwb_fx_fire", function()
	local wep = net.ReadEntity()
	if not IsValid(wep) then return end

	local owner = wep:GetOwner()
	local vm = nil
	if IsValid(owner) and owner == LocalPlayer() then
		vm = owner:GetViewModel() -- GetViewModel is a Player method, not a Weapon method
	end
	local model = (IsValid(vm) and vm:GetModel() == wep.ViewModel) and vm or wep

	local attID = wep.BWB_Effects and wep.BWB_Effects.MuzzleAttachment or 1
	if model.LookupAttachment then
		local att = model:GetAttachment(attID)
		if att then
			local fx = EffectData()
			fx:SetOrigin(att.Pos)
			fx:SetAngles(att.Ang)
			fx:SetEntity(wep)
			util.Effect("MuzzleFlash", fx, true)
		end
	end

	if IsValid(owner) and owner:IsPlayer() and wep.BWB_Sounds and wep.BWB_Sounds.Fire then
		owner:EmitSound(wep.BWB_Sounds.Fire, 90, 100, 0.6, CHAN_WEAPON)
	end
end)
