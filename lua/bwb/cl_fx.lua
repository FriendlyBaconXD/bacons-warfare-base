-- BWB client: fire effects for *other* players (owner predicts locally in PrimaryAttack).
net.Receive("bwb_fx_fire", function()
	local wep = net.ReadEntity()
	if not IsValid(wep) then return end

	local vm = wep.Owner and wep.Owner == LocalPlayer() and wep:GetViewModel()
	local model = (vm and IsValid(vm) and vm:GetModel() == wep.ViewModel) and vm or wep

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

	if wep.BWB_Sounds and wep.BWB_Sounds.Fire and wep:GetOwner():IsPlayer() then
		wep:GetOwner():EmitSound(wep.BWB_Sounds.Fire, 90, 100, 0.6, CHAN_WEAPON)
	end
end)
