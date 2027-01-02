--!nocheck
-- Writes down every part under some instances, so that tools/look.html can draw them.
local serde = require("@lune/serde")
local Dump = {}
local r = function(n) return math.round(n * 1000) / 1000 end
local function hex(c) return string.format("%02x%02x%02x", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)) end
function Dump.parts(root, out)
	out = out or {}
	for _, p in root:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency >= 1 then continue end
		local shape = "box"
		if p.ClassName == "WedgePart" then shape = "wedge"
		elseif p.ClassName == "CornerWedgePart" then shape = "corner"
		elseif p.ClassName == "Part" then
			shape = ({ Block = "box", Ball = "ball", Cylinder = "rod", Wedge = "wedge", CornerWedge = "corner" })[p.Shape.Name]
		end
		local mesh = p:FindFirstChildOfClass("SpecialMesh")
		if mesh then shape = "egg" end
		local c = { p.CFrame:GetComponents() }
		for i, v in c do c[i] = r(v) end
		local row = { s = shape, z = { r(p.Size.X), r(p.Size.Y), r(p.Size.Z) }, c = c, k = hex(p.Color), m = p.Material.Name }
		if p:GetAttribute("sky") then row.sky = true end
		if p.Transparency > 0 then row.t = r(p.Transparency) end
		if p.Reflectance > 0 then row.r = r(p.Reflectance) end
		for _, g in p:GetChildren() do
			if g:IsA("Light") then
				row.l = row.l or {}
				table.insert(row.l, { k = hex(g.Color), b = g.Brightness, r = g.Range, c = g.ClassName })
			elseif g.ClassName == "SurfaceGui" then
				local t = g:FindFirstChildOfClass("TextLabel")
				if t then row.w = { t.Text, hex(t.TextColor3), g.Face.Name } end
				local f = g:FindFirstChildOfClass("Frame")
				local u = f and f:FindFirstChildOfClass("UIGradient")
				if u then
					row.g = {}
					for _, k in u.Color.Keypoints do table.insert(row.g, { k.Time, hex(k.Value) }) end
				end
			end
		end
		table.insert(out, row)
	end
	return out
end
function Dump.write(path, scene)
	require("@lune/fs").writeFile(path, serde.encode("json", scene))
end
return Dump
