--[[--
    (From) WinColorPick V0.0.0
    Copyright © 2026 Coffilhg (Roblox UserId 517222346)

    This Source Code Form is not a subject to the Repository/Branch LICENSE.
	Treat this file as public domain: use, change and share it freely, with
	or without attribution.

    GitHub Repository/Branch with latest version, documentation, etc:
    https://github.com/Coffilhg/WinColorPick
    Stars are appreciated!
--]]--

--!strict
--!optimize 2

const Reaction = require(`../../Reaction`)
const V = Reaction.V

-- every color is a Reaction V, so changing one updates the picker live
const Colors = {
	[`Div`] = V(Color3.fromRGB(26, 26, 30)),
	[`Button`] = V(Color3.fromRGB(32, 32, 36)),
	[`Hover`] = V(Color3.fromRGB(46, 46, 51)),

	[`Active`] = V(Color3.fromRGB(218, 218, 220)),
	[`Inactive`] = V(Color3.fromRGB(90, 90, 96)),
	[`Outline`] = V(Color3.fromRGB(62, 62, 68)),
	[`Header`] = V(Color3.fromRGB(38, 38, 43)),
	[`Header Text`] = V(Color3.fromRGB(235, 235, 237)),
	[`Red`] = V(Color3.fromRGB(196, 43, 28)),
	[`Shadow`] = V(Color3.fromRGB(0, 0, 0)),
}

table.freeze(Colors)

return Colors
