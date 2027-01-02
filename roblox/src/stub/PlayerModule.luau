--!strict
-- In place of Roblox's own walking and camera controls. There is no character here to walk, and the camera is the street's.
local nothing = {}
function nothing:Enable() end
function nothing:Disable() end

return {
	GetControls = function()
		return nothing
	end,
	GetCameras = function()
		return nothing
	end,
}
