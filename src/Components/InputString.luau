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
const V, O, Copy, rmV, ifV, fiV = Reaction:Unpack()

const Style = require(`../Style`)
const Colors = Style.Colors
const Active, Button, Hover = Colors.Active, Colors.Button, Colors.Hover
const Font = Style.Font

const UIPadding = require(`./UIPadding`)


type V<T> = T | Reaction.V<T>
export type Props = {
	Size: V<UDim2>,
	Value: Reaction.V<string>,
	Pattern: string?,
	Validate: ((text: string) -> boolean)?,
	Label: V<string> | false,
	Placeholder: V<string>?, -- its fallback follows the value, which FixProps can't see
	Position: V<UDim2>,
	AnchorPoint: V<Vector2>,
	LayoutOrder: V<number>,
	AspectRatio: V<number>,
	BoxShare: number,
	CornerRadius: V<UDim>,
}
export type PropsOptional = {
	Size: V<UDim2>?,
	Value: Reaction.V<string>?,
	-- Every keystroke must pass both, or it's undone. Pattern goes through string.match, so
	-- anchor it (^...$) to check the whole text; Validate returns true to allow, false to cancel.
	Pattern: string?,
	Validate: ((text: string) -> boolean)?,
	Label: (V<string> | false)?, -- the text left of the box; false leaves it out and the box takes the whole width
	Placeholder: V<string>?, -- shown while the box is empty; follows the value when not given
	Position: V<UDim2>?,
	AnchorPoint: V<Vector2>?,
	LayoutOrder: V<number>?,
	AspectRatio: V<number>?, -- width : height of the whole input; 121/28 like Input when not given
	BoxShare: number?, -- the box's share of the width next to a label; 5/12 like Input when not given
	CornerRadius: V<UDim>?, -- the box's corners; 6 px when not given
}

const UIStrokeParent = Reaction.V(nil :: Instance?) -- the TextBox that has focus, if any
C "UIStroke" {
	Parent = UIStrokeParent,
	Color = Hover,
	Thickness = 3,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}



const function IsntFieldOk(v: any | Reaction.V<any>, expectedTypeof: string): boolean
	const typeofV = typeof(v)
	if typeofV == expectedTypeof then
		return false
	end

	-- no nil for v() allowed!
	if ifV(v) and typeof(v()) == expectedTypeof then
		return false
	end

	return true
end
const function ForceFieldOk(v: any | Reaction.V<any>, expectedTypeof: string, default: any): Reaction.V<any>
	const typeofV = typeof(v)
	if typeofV == expectedTypeof then
		return V(v)
	end

	-- no nil for v() allowed!
	if ifV(v) then
		if typeof(v()) == expectedTypeof then
			return v
		end
		return v(default)
	end

	return V(default)
end
const function FixProps(props: PropsOptional?): Props
	const p: Props = (type(props) == `table` and props or {}) :: Props

	if IsntFieldOk(p.Size, `UDim2`) then
		p.Size = UDim2.new(1, 0, 0, 26)
	end
	p.Value = ForceFieldOk(p.Value, `string`, ``)
	if type(p.Pattern) ~= `string` then
		p.Pattern = nil
	end
	if type(p.Validate) ~= `function` then
		p.Validate = nil
	end

	if p.Label ~= false and IsntFieldOk(p.Label, `string`) then
		p.Label = ``
	end
	if IsntFieldOk(p.Placeholder, `string`) then
		p.Placeholder = nil
	end
	if IsntFieldOk(p.Position, `UDim2`) then
		p.Position = UDim2.new()
	end
	if IsntFieldOk(p.AnchorPoint, `Vector2`) then
		p.AnchorPoint = Vector2.zero
	end
	if IsntFieldOk(p.LayoutOrder, `number`) then
		p.LayoutOrder = 0
	end
	if IsntFieldOk(p.AspectRatio, `number`) then
		p.AspectRatio = 121/28
	end
	if type(p.BoxShare) ~= `number` or p.BoxShare <= 0 or p.BoxShare > 1 then
		p.BoxShare = 5/12
	end
	if IsntFieldOk(p.CornerRadius, `UDim`) then
		p.CornerRadius = UDim.new(0, 6)
	end

	return p
end

-- mutates everything that isn't given correctly!
return function(
	props: PropsOptional?
)
	const p = FixProps(props)
	-- the box's share of the width; without a label it takes all of it
	const boxShare = if p.Label == false then 1 else p.BoxShare
	const value = p.Value

	const function isAllowed(text: string): boolean
		if p.Pattern and not string.match(text, p.Pattern) then
			return false
		end
		if p.Validate and not p.Validate(text) then
			return false
		end
		return true
	end

	const TextBox = C("TextBox") {
		PlaceholderColor3=Active(),
		PlaceholderText=p.Placeholder or value,
		Text=value(),
		TextColor3=Active(),
		TextScaled=true,
		TextWrapped=true,
		TextXAlignment=Enum.TextXAlignment.Left,
		AnchorPoint=Vector2.new(1, 0),
		BackgroundColor3=Button,
		BorderSizePixel=0,
		Position=UDim2.new(1, 0, 0, 0),
		Size=UDim2.new(boxShare, 0, 1, 0),
		ClearTextOnFocus = false,
		C("UICorner") {
			Name="UICorner",
			CornerRadius=p.CornerRadius,
		},
		UIPadding({UDim.new(0, 2), UDim.new(0.12, 0)}),
	}

	local isFocused = false
	-- the last text that passed the checks; typing anything else brings it back
	local acceptedText = TextBox.Text

	local function updateTransparency(isEmpty: boolean)
		TextBox.TextTransparency = isEmpty and 0.6 or 0
	end
	updateTransparency(1 > #TextBox.Text)

	-- Never while the user types: the text is theirs until FocusLost. The equality check is
	-- what keeps the TextBox and the value from echoing each other: Roblox doesn't fire Changed
	-- for an equal Text either, but the check doesn't rely on that.
	const function writeText(text: string)
		if isFocused then
			return
		end
		if TextBox.Text ~= text then
			TextBox.Text = text
		end
	end

	TextBox.Focused:Connect(function()
		isFocused = true
		UIStrokeParent(TextBox)
	end)
	TextBox.FocusLost:Connect(function()
		isFocused = false
		if UIStrokeParent() == TextBox then
			UIStrokeParent(nil)
		end
		-- shows the value the typing ended on, which the owner of the value may have adjusted
		writeText(value())
	end)

	TextBox:GetPropertyChangedSignal("Text"):Connect(function()
		const text = TextBox.Text
		updateTransparency(text == ``)
		if not isFocused then
			acceptedText = text -- written by writeText
			return
		end

		if not isAllowed(text) then
			-- undo the keystroke and keep the cursor where it was before it
			const cursor = TextBox.CursorPosition - (#text - #acceptedText)
			TextBox.Text = acceptedText
			TextBox.CursorPosition = math.max(cursor, 1)
			return
		end
		acceptedText = text
		value(text)
	end)

	O(value, function(newValue: string, isDestroyed: true?)
		if isDestroyed then
			return
		end
		writeText(newValue)
	end)

	return (C "Frame" {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = p.Size,
		Position = p.Position,
		AnchorPoint = p.AnchorPoint,
		LayoutOrder = p.LayoutOrder,
		TextBox,
		C "TextLabel" {
			FontFace=Font.Main,
			RichText=true,
			Text=if p.Label == false then `` else p.Label,
			Visible=p.Label ~= false,
			TextColor3=Active(),
			TextScaled=true,
			TextWrapped=true,
			TextXAlignment=Enum.TextXAlignment.Right,
			BackgroundTransparency=1,
			BorderSizePixel=0,
			Size=UDim2.new(1 - boxShare, 0, 1, 0),
			(UIPadding(3)),
		},
		C "UIAspectRatioConstraint" {
			AspectRatio = p.AspectRatio,
		}
	})
end
