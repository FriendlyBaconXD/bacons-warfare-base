-- BWB server net receivers. Every client request is validated server-side.
local function getWeapon(ply)
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) or not wep.BWB_IsBase then return nil end
	return wep
end

net.Receive("bwb_equip", function(_, ply)
	local wep = getWeapon(ply)
	if not wep then return end
	local slot = net.ReadString()
	local id = net.ReadString()
	wep:BWB_EquipAttachment(slot, id)
end)

net.Receive("bwb_unequip", function(_, ply)
	local wep = getWeapon(ply)
	if not wep then return end
	wep:BWB_EquipAttachment(net.ReadString(), nil)
end)

net.Receive("bwb_firemode", function(_, ply)
	local wep = getWeapon(ply)
	if not wep then return end
	wep:BWB_NextFireMode()
end)

concommand.Add("bwb_equip", function(ply, _, args)
	if not IsValid(ply) or not args[1] or not args[2] then return end
	local wep = getWeapon(ply)
	if wep then wep:BWB_EquipAttachment(args[1], args[2]) end
end)

concommand.Add("bwb_unequip", function(ply, _, args)
	if not IsValid(ply) or not args[1] then return end
	local wep = getWeapon(ply)
	if wep then wep:BWB_EquipAttachment(args[1], nil) end
end)

concommand.Add("bwb_printstats", function(ply)
	local wep = ply and getWeapon(ply)
	if not wep then return end
	PrintTable(wep:BWB_DebugStats())
end)
