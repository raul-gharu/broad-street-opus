--!strict
-- Words on the screen that are not part of the story, for the code that came from the browser version.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage:WaitForChild("Shared").Words)
return { TIER_NAME = Words.SUIT, KIND_NAME = Words.KIND, say = Words.say }
