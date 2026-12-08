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

const Font = {
	-- a Font (for FontFace), not an Enum.Font: ColorPicker and Input set FontFace with it
	[`Main`] = Font.fromEnum(Enum.Font.Code),
}

table.freeze(Font)

return Font
