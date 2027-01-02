--!strict
-- What he is pressing, for the code that came from the browser version.
local Pads = require(script.Parent.Parent.Pads)
return {
	input = {
		read = function(_: any): any
			return Pads.read()
		end,
	},
}
