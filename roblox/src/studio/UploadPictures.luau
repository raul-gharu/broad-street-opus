--!strict
--[[
	For putting the game on Roblox. Nobody needs this to play it in Studio.

	The pictures travel inside this file, but a game that other people can play has to use pictures that Roblox has been
	given and has checked. This gives it them, all at once. Press Ctrl and 9 for the Command Bar, paste in this line and
	press Enter:

		require(game.ServerStorage.UploadPictures)()

	It says how it is getting on in the Output window. If it stops half way, run it again and it carries on from there.
	When it says it is finished, publish the game.
]]
local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

type Send = (image: EditableImage, name: string) -> number

local function reason(why: any): string
	return if type(why) == "table" then `{why.Code}: {why.Message}` else tostring(why)
end
--- Give Roblox one picture, and get its number back.
local function send(image: EditableImage, name: string): number
	for try = 1, 6 do
		local ok, got = pcall(function(): any
			return (AssetService :: any):CreatePlatformContentAsync(image, Enum.AssetType.Image, {
				Name = name, Description = "A page of drawings for Broad Street",
			})
		end)
		if ok then
			return assert(tonumber(got.Uri:match("%d+")), "Roblox did not say what number it has")
		end
		local slow = type(got) == "table" and got.Code == "RateLimited"
		if try == 6 or not (slow or type(got) == "table" and got.Retryable) then
			error(reason(got), 0)
		end
		local wait = if slow then got.RetryAfter or 60 else 5
		print(`Broad Street: Roblox would like a rest. Carrying on in {math.ceil(wait)} seconds`)
		task.wait(wait)
	end
	error("Roblox was too busy", 0)
end

return function(other: Send?)
	assert(other or not RunService:IsRunning(), "Stop the game first, and then run this again")
	local Pages = require(ReplicatedStorage.Shared.Pages)
	local folder = ReplicatedStorage.Art
	local boxes: { StringValue } = {}
	for _, box in folder:GetChildren() do
		if box:IsA("StringValue") then
			table.insert(boxes, box)
		end
	end
	table.sort(boxes, function(a: StringValue, b: StringValue): boolean
		return a.Name < b.Name
	end)
	if #boxes == 0 then
		print("Broad Street: every picture is on Roblox already. There is nothing left to do")
		return
	end
	local done: { [string]: { any } } = {}
	for n, box in boxes do
		local name = box.Name
		local id = Pages.id(name)
		if not id then
			local raw = assert(Pages.open(name), `{name} is empty`)
			local image = assert(AssetService:CreateEditableImage({ Size = Vector2.new(raw.w, raw.h) }), "there is no room for a picture")
			image:WritePixelsBuffer(Vector2.zero, image.Size, Pages.paint(raw, raw.colours))
			local ok, got = pcall(other or send, image, `Broad Street {name}`)
			image:Destroy()
			if not ok then
				warn(`Broad Street: stopped at picture {n} of {#boxes}. {reason(got)}`)
				warn("Everything up to there is safe. Run the same line again to carry on")
				return
			end
			id = got
			folder:SetAttribute(Pages.mark(name), id)
			print(`Broad Street: {n} of {#boxes}`)
		end
		done[name] = { id, box:GetAttribute("Sum") }
	end
	-- the copies that came in the file have done their job
	for _, box in boxes do
		box:Destroy()
	end
	print("Broad Street: finished. Now publish the game")
	print("Keep the next line. With it, a new version of the game will not have to upload these again:")
	print(HttpService:JSONEncode(done))
end
