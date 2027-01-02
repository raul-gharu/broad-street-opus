--!strict
-- His settings, and what he has been told already, for the code that came from the browser version.
local Store = require(script.Parent.Parent.Store)
local save = setmetatable({
	store = function(_: any)
		Store.save()
	end,
}, {
	-- asked for every time, because both are replaced when the server answers
	__index = function(_: any, key: string): any
		return (Store :: any)[key]
	end,
})
return { save = save }
