-- BWB basic customization UI. Open with console: bwb_customize (bind a key, e.g. bind v bwb_customize)
local function equip(slot, id)
	net.Start(id and "bwb_equip" or "bwb_unequip")
	if id then
		net.WriteString(slot)
		net.WriteString(id)
	else
		net.WriteString(slot)
	end
	net.SendToServer()
end

local function openMenu()
	local ply = LocalPlayer()
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) or not wep.BWB_IsBase then return end

	local frame = vgui.Create("DFrame")
	frame:SetSize(360, 320)
	frame:Center()
	frame:SetTitle("Bacon's Warfare Base — Attachments")
	frame:MakePopup()

	local slots = wep.BWB_Slots or {}
	local y = 40
	for slot, def in pairs(slots) do
		local label = vgui.Create("DLabel", frame)
		label:SetText((def.label or slot) .. ": " .. (wep:GetNW2String("bwb_att_" .. slot, "") ~= "" and wep:GetNW2String("bwb_att_" .. slot) or "none"))
		label:Dock(TOP)
		label:SetPos(12, y)
		y = y + 22

		for _, id in ipairs(def.options or {}) do
			local att = BWB.GetAttachment(id)
			local btn = vgui.Create("DButton", frame)
			btn:SetText(att and att.Label or id)
			btn:SetPos(24, y)
			btn:SetSize(200, 24)
			btn.DoClick = function() equip(slot, id) frame:Close() end
			y = y + 28
		end

		local none = vgui.Create("DButton", frame)
		none:SetText("Remove")
		none:SetPos(24, y)
		none:SetSize(200, 24)
		none.DoClick = function() equip(slot, nil) frame:Close() end
		y = y + 34
	end
	frame:SetTall(math.max(y + 16, 160))
end
concommand.Add("bwb_customize", openMenu)
