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

const CreateInstanceReaction = require(`../../CreateInstanceReaction`)
const C = CreateInstanceReaction:Unpack()
const Reaction = require(`../../Reaction`)
const Copy, ifV = Reaction.C, Reaction.ifV

--- Default Padding ---
local Padding = UDim.new(0, 12)

type UDimConvertable = UDim | number | Reaction.V<UDim | number>
export type PaddingOptions = (UDimConvertable | {[number]: UDimConvertable} | {})?
type UDimConverted = UDim | Reaction.V<UDim>

local function toUDim(v : UDimConvertable) : UDimConverted
	if typeof(v) == "UDim" then
		return v :: UDim
	end

	if type(v) == "number" then
		return UDim.new(0, v)
	end
	
	-- a V<UDim | number>: the type solver can't narrow a V by the type of its value, hence the casts
	if type(v) == "function" and ifV(v :: any) then
		const vv = (v :: any)()
		if typeof(vv) == `UDim` then
			return v :: any
		end
		if type(vv) == `number` then
			const numberV = (v :: any) :: Reaction.V<number>
			return Copy(function()
				return UDim.new(0, numberV())
			end)
		end
	end

	return Padding
end

local cbs : {
	["0" | "1" | "2" | "3" | "4"]: (({[number]: UDimConvertable} | {})) -> (UDimConverted, UDimConverted, UDimConverted, UDimConverted),
} = {
	["0"] = function()
		return Padding, Padding, Padding, Padding
	end,
	["1"] = function(padding)
		local p = toUDim(padding[1])
		return p, p, p, p
	end,
	["2"] = function(padding)
		local xp = toUDim(padding[2])
		local yp = toUDim(padding[1])
		return yp, xp, yp, xp
	end,
	["3"] = function(padding)
		local xp = toUDim(padding[2])
		return toUDim(padding[1]), xp, toUDim(padding[3]), xp
	end,
	["4"] = function(padding)
		return toUDim(padding[1]), toUDim(padding[2]), toUDim(padding[3]), toUDim(padding[4])
	end,
}

local function normalizePadding(p : PaddingOptions)
	p = type(p) == "table" and p or (p and {p} or {})

	local k = `{math.min(#p, 4)}` :: "0" | "1" | "2" | "3" | "4"
	local t, r, b, l = cbs[k](p)

	return {
		PaddingTop = t,
		PaddingRight = r,
		PaddingBottom = b,
		PaddingLeft = l,
	}
end

-- Write your paddingin a css like way
return function(
	PaddingOptions: PaddingOptions
): UIPadding
	const padding = normalizePadding(PaddingOptions)
	
	return C "UIPadding" {
		PaddingTop = padding.PaddingTop,
		PaddingRight = padding.PaddingRight,
		PaddingBottom = padding.PaddingBottom,
		PaddingLeft = padding.PaddingLeft,
	}
end