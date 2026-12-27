-- BWB optional HUD: ammo, firemode, dynamic crosshair. Disable with bwb_crosshair 0.
surface.CreateFont("BWB_HUD", { font = "Roboto", size = 20, weight = 600 })

local function drawHUD()
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:IsPlayer() then return end
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) or not wep.BWB_IsBase then return end
	if not BWB.CVars.Crosshair:GetBool() then return end

	local ads = wep:GetNW2Float("bwb_ads", 0)
	local ok, spread = pcall(function() return wep:BWB_CurrentSpread() end)
	if not ok then spread = 0.02 end
	local gap = 8 + spread * 900 * (1 - ads * 0.6)
	local cx, cy = ScrW() / 2, ScrH() / 2

	surface.SetDrawColor(255, 255, 255, 220)
	local len, thick = 10, 2
	surface.DrawRect(cx - gap - len, cy - thick / 2, len, thick)
	surface.DrawRect(cx + gap, cy - thick / 2, len, thick)
	surface.DrawRect(cx - thick / 2, cy - gap - len, thick, len)
	surface.DrawRect(cx - thick / 2, cy + gap, thick, len)

	draw.SimpleTextOutlined(wep:Clip1() .. " / " .. ply:GetAmmoCount(wep:GetPrimaryAmmoType()),
		"BWB_HUD", ScrW() - 24, ScrH() - 24, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM, 1, color_black)
	draw.SimpleTextOutlined(string.upper(wep:BWB_FireMode()), "BWB_HUD", ScrW() - 24, ScrH() - 52,
		color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM, 1, color_black)
end
hook.Add("HUDPaint", "BWB_HUDPaint", drawHUD)
