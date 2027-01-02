--!strict
--!native
--!optimize 2
--[[
	Pages of small drawings, as tools/art.py packed them: a list of the colours on the page, and one number for each pixel.
	A game that has been published must not keep its pictures like that, because Roblox checks pictures as they are uploaded.
	So a page can also come from Roblox, and is turned back into the same thing. See UploadPictures in ServerStorage.
]]
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("Art")

local Pages = {}

export type Raw = { w: number, h: number, colours: { number }, wide: boolean, at: number, b: buffer }

--- What an uploaded page is called, where its number is kept.
function Pages.mark(name: string): string
	return "id_" .. (string.gsub(name, "[^%w]", "_"))
end
--- Its number on Roblox, if it has been uploaded.
function Pages.id(name: string): number?
	return folder:GetAttribute(Pages.mark(name)) :: number?
end
function Pages.load(id: number): EditableImage?
	return AssetService:CreateEditableImageAsync(Content.fromAssetId(id))
end

--- A page as it was packed.
function Pages.open(name: string): Raw?
	local box = folder:FindFirstChild(name)
	if not box or not box:IsA("StringValue") or box.Value == "" then
		return nil
	end
	local b = EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(box.Value)), Enum.CompressionAlgorithm.Zstd)
	local w, h, n, bytes = buffer.readu16(b, 0), buffer.readu16(b, 2), buffer.readu16(b, 4), buffer.readu16(b, 6)
	local colours = table.create(n, 0)
	for i = 1, n do
		colours[i] = buffer.readu32(b, 4 + i * 4)
	end
	return { w = w, h = h, colours = colours, wide = bytes == 2, at = 8 + n * 4, b = b }
end

--- A page that has been uploaded to Roblox, turned back into colours and numbers.
function Pages.fetch(name: string): Raw?
	local id = Pages.id(name)
	if not id then
		return nil
	end
	local image = Pages.load(id)
	if not image then
		return nil
	end
	local size = image.Size
	local px = image:ReadPixelsBuffer(Vector2.zero, size)
	image:Destroy()
	local n = size.X * size.Y
	local b = buffer.create(n * 2)
	local colours: { number } = { 0 }
	-- Roblox squeezes what it is given, which can turn a few hundred colours into very many. If there are more than two
	-- bytes can count, near ones are taken as one
	for _, keep in { 0xffffffff, 0xfffcfcfc, 0xfff8f8f8, 0xf0f0f0f0 } do
		local known: { [number]: number } = {}
		colours = { 0 }
		for i = 0, n - 1 do
			local c = buffer.readu32(px, i * 4)
			local k = 0
			if c >= 0x1000000 then
				local near = bit32.band(c, keep)
				k = known[near] or 0
				if k == 0 then
					table.insert(colours, c)
					k = #colours - 1
					known[near] = k
				end
			end
			if k > 65535 then
				break
			end
			buffer.writeu16(b, i * 2, k)
		end
		if #colours <= 65536 then
			break
		end
	end
	return { w = size.X, h = size.Y, colours = colours, wide = true, at = 0, b = b }
end

--- A page's pixels, given its colours.
function Pages.paint(raw: Raw, colours: { number }): buffer
	local n = raw.w * raw.h
	local out = buffer.create(n * 4)
	local b, at = raw.b, raw.at
	if raw.wide then
		for i = 0, n - 1 do
			local c = buffer.readu16(b, at + i * 2)
			if c ~= 0 then
				buffer.writeu32(out, i * 4, colours[c + 1])
			end
		end
	else
		for i = 0, n - 1 do
			local c = buffer.readu8(b, at + i)
			if c ~= 0 then
				buffer.writeu32(out, i * 4, colours[c + 1])
			end
		end
	end
	return out
end

return Pages
