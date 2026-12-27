-- Bacon's Warfare Base (BWB) bootstrap. Load order matters: core before weapons read it.
include("bwb/sh_core.lua")

if SERVER then
	include("bwb/sv_net.lua")
else
	include("bwb/cl_hud.lua")
	include("bwb/cl_customization.lua")
	include("bwb/cl_fx.lua")
end
