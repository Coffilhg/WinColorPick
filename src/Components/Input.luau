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
const Active, Button, Inactive, Hover, Outline = Colors.Active, Colors.Button, Colors.Inactive, Colors.Hover, Colors.Outline
const Font = Style.Font

const UIPadding = require(`./UIPadding`)


const BaseInterval = 0.3
const TimeFunction = os.clock
const ProceduralArrowGradientTransparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0, 0),
	NumberSequenceKeypoint.new(0.5, 0, 0),
	NumberSequenceKeypoint.new(0.5, 1, 0),
	NumberSequenceKeypoint.new(1, 1, 0)
})

type V<T> = T | Reaction.V<T>
export type Props = {
	Size: V<UDim2>,
	Min: Reaction.V<number>,
	Max: Reaction.V<number>,
	Step: Reaction.V<number>,
	Offset: Reaction.V<number>,
	Value: Reaction.V<number>,
	Label: V<string> | false,
	Placeholder: V<string>?, -- its fallback follows the value, which FixProps can't see
	Position: V<UDim2>,
	AnchorPoint: V<Vector2>,
	LayoutOrder: V<number>,
	CornerRadius: V<UDim>,
}
export type PropsOptional = {
	Size: V<UDim2>?,
	Min: V<number>?,
	Max: V<number>?,
	Step: V<number>?,
	Offset: V<number>?, -- the values are Offset + a multiple of Step
	Value: Reaction.V<number>,
	Label: (V<string> | false)?, -- the text left of the box; false leaves it out and the box takes the whole width
	Placeholder: V<string>?, -- shown while the box is empty; follows the value when not given
	Position: V<UDim2>?,
	AnchorPoint: V<Vector2>?,
	LayoutOrder: V<number>?,
	CornerRadius: V<UDim>?, -- the box's corners; 6 px when not given
}

const UIStrokeParent = Reaction.V(nil :: Instance?) -- the TextBox that has focus, if any
C "UIStroke" {
	Parent = UIStrokeParent,
	Color = Colors.Hover,
	Thickness = 3,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}

const IndicatorProceduralGradientProps = {
	Rotation = -45,
	Transparency = ProceduralArrowGradientTransparency,
}
-- The arrows live in a column on the TextBox's right edge, 18 x 26 px at the reference size
-- (input 50 x 26). The column keeps its aspect ratio, so every size and position inside it is a
-- fraction of the column, and the buttons and the indicators scale together.
const ArrowColumnWidth, ArrowColumnHeight = 18, 26
const ArrowWidth = 8 -- the diamond's diagonal, which is the triangle's base
const ArrowSide = ArrowWidth / math.sqrt(2) -- the side of the square that is rotated into the diamond
const ButtonSize = 12
const UpCenterY, DownCenterY = 0.25, 0.75
-- The triangle is the half of the diamond on one side of its center, so its middle is a quarter of
-- the diagonal away from the diamond's center. Moving the diamond toward the column's middle by
-- that much centers the visible triangle in its button.
const ArrowCenterShift = ArrowWidth / 4 / ArrowColumnHeight

const function MakeIndicator(rotation: number, centerY: number, indicatorColor: Reaction.V<Color3>)
	return C "Frame" {
		AnchorPoint=Vector2.new(.5, .5), -- Rotation turns around the center, so the center is the position
		BackgroundColor3=indicatorColor,
		BorderSizePixel=0,
		Position=UDim2.fromScale(.5, centerY),
		Rotation=rotation,
		Size=UDim2.fromScale(ArrowSide / ArrowColumnWidth, ArrowSide / ArrowColumnHeight),
		ZIndex=2,
		C "UIStroke" {
			Name="UIStroke",	
			Color=Outline,
			C("UIGradient")(IndicatorProceduralGradientProps :: any),
		},
		C("UIGradient")(IndicatorProceduralGradientProps :: any),
		C "Frame" { -- Line
			AnchorPoint=Vector2.new(0.5, 0.5),
			BackgroundColor3=Outline,
			BorderSizePixel=0,
			Position=UDim2.new(0.5, 0, 0.5, 0),
			Rotation=rotation,
			Size=UDim2.new(0, 2, 1.414, 0),
		},
	}
end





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

-- how many decimals a number is written with, up to 10; 0.01 has 2, 5 has 0
const function Decimals(n: number): number
	const fraction = string.match(string.format(`%.10f`, n), `%.(%d-)0*$`)
	return if fraction then #fraction else 0
end
const function FixProps(props: PropsOptional?): Props
	const p: Props = (type(props) == `table` and props or {}) :: Props
	
	if IsntFieldOk(p.Size, `UDim2`) then
		p.Size = UDim2.new(1, 0, 0, 26)
	end
	p.Min = ForceFieldOk(p.Min, `number`, 1)
	p.Max = ForceFieldOk(p.Max, `number`, 255)
	p.Step = ForceFieldOk(p.Step, `number`, 1)
	p.Offset = ForceFieldOk(p.Offset, `number`, 0)
	if p.Step() <= 0 then
		p.Step(1) -- applyValue divides by it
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
	const boxShare = if p.Label == false then 1 else 5/12
	local min, max = 0, 0
	
	const function limits()
		const mn, mx = p.Min(), p.Max()
		if mn > mx then
			min, max = mx, mn
			return min, max
		end
		min, max = mn, mx
		return min, max
	end
	limits()
	
	
	-- Rounds around Offset, so that applying an applied value changes nothing; adding Offset
	-- after rounding moved the value by Offset on every pass through the TextBox.
	const function applyValue(v: number)
		const step, offset = p.Step(), p.Offset()
		return math.clamp(math.round((v - offset) / step) * step + offset, min, max)
	end
	const value = ForceFieldOk(p.Value, `number`, applyValue((p.Min() + p.Max()) / 2)	) :: Reaction.V<number>
	-- The text of a value, with no more decimals than Step and Offset have: 94 steps of 0.01 are
	-- 0.9400000000000001, which shows as 0.94. Only the text is rounded, never the value.
	const function formatValue(v: number): string
		const decimals = math.max(Decimals(p.Step()), Decimals(p.Offset()))
		local text = string.format(`%.{decimals}f`, v)
		if decimals > 0 then
			text = (string.gsub(text, `%.?0+$`, ``)) -- 0.50 is 0.5, 1.00 is 1
		end
		return if text == `-0` then `0` else text
	end
	--for k, v in p do
	--	if ifV(v) then
	--		print(k, v())
	--	end
	--end
	
	const IndicatorColorUp = Copy(function()
		const _, max = limits() -- read => depends on min&max
		return if value() >= max then Inactive() else Active()
	end)
	const IndicatorColorDown = Copy(function()
		const min = limits() -- read => depends on min&max
		return if value() <= min then Inactive() else Active()
	end)
	
	const TextButtonUp = C "TextButton" {
		Name="TextButtonUp",
		Font=Enum.Font.Code,
		Text="",
		TextSize=14,
		AnchorPoint=Vector2.new(.5, .5),
		BackgroundColor3=Button,
		BorderSizePixel=0,
		Position=UDim2.fromScale(.5, UpCenterY),
		Size=UDim2.fromScale(ButtonSize / ArrowColumnWidth, ButtonSize / ArrowColumnHeight),
		C "UICorner" {
			CornerRadius=UDim.new(0, 3),
		},
	}
	const TextButtonDown = C "TextButton" {
		Name="TextButtonDown",
		Font=Enum.Font.Code,
		Text="",
		TextSize=14,
		AnchorPoint=Vector2.new(.5, .5),
		BackgroundColor3=Button,
		BorderSizePixel=0,
		Position=UDim2.fromScale(.5, DownCenterY),
		Size=UDim2.fromScale(ButtonSize / ArrowColumnWidth, ButtonSize / ArrowColumnHeight),
		C "UICorner" {
			CornerRadius=UDim.new(0, 3),
		},
	}
	-- A sibling of the TextBox laid over its right edge: inside the TextBox, its UIPadding
	-- would shrink and move the area the arrows are measured in.
	const Arrows = C "Frame" {
		Name="Arrows",
		AnchorPoint=Vector2.new(1, .5),
		BackgroundTransparency=1,
		BorderSizePixel=0,
		Position=UDim2.fromScale(1, .5),
		Size=UDim2.fromScale(boxShare, 1), -- the TextBox's size; the constraint fits the column inside it
		ZIndex=2,
		C "UIAspectRatioConstraint" {
			AspectRatio=ArrowColumnWidth / ArrowColumnHeight,
		},
		TextButtonUp,
		TextButtonDown,
		MakeIndicator(135, UpCenterY + ArrowCenterShift, IndicatorColorUp),
		MakeIndicator(-45, DownCenterY - ArrowCenterShift, IndicatorColorDown),
	}
	
	const TextBox = C("TextBox") {
		PlaceholderColor3=Active(),
		PlaceholderText=p.Placeholder or Copy(function()
			return formatValue(value())
		end),
		Text=formatValue(value()),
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
		-- the right padding also keeps the text out of the arrow column (12 of the 50 px)
		UIPadding({UDim.new(0, 2), UDim.new(0.12 + ButtonSize/50, 0), UDim.new(0, 2), UDim.new(0.12, 0)}),
	}
	
	local isFocused = false
	-- the last text that was a number or the start of one; typing anything else brings it back
	local acceptedText = TextBox.Text

	local function updateTransparency(isEmpty: boolean)
		TextBox.TextTransparency = isEmpty and 0.6 or 0
	end
	updateTransparency(1 > #TextBox.Text)

	-- Never while the user types: the text is theirs until FocusLost. The equality check is
	-- what keeps the TextBox and the value from echoing each other: Roblox doesn't fire Changed
	-- for an equal Text either, but the check doesn't rely on that.
	const function writeText(v: number)
		if isFocused then
			return
		end
		const text = formatValue(v)
		if TextBox.Text ~= text then
			TextBox.Text = text
		end
	end

	TextBox.Focused:Connect(function()
		isFocused = true
		UIStrokeParent(TextBox)
		--TextBox.BackgroundColor3 = Hover() -- I dont want this it doesnt look cool
	end)
	TextBox.FocusLost:Connect(function()
		isFocused = false
		if UIStrokeParent() == TextBox then
			UIStrokeParent(nil)
		end
		--TextBox.BackgroundColor3 = Button() -- I dont want this it doesnt look cool
		-- shows the value the typing ended on: clamped, on a step, or the last one if nothing valid was typed
		writeText(value())
	end)
	
	TextBox:GetPropertyChangedSignal("Text"):Connect(function()
		const text = TextBox.Text
		updateTransparency(text == ``)
		if not isFocused then
			acceptedText = text -- written by writeText
			return
		end

		const trimmedInput = string.match(text, `^%s*(.-)%s*$`) :: string -- this match pattern can never fail as long as the input is a string
		-- a number or the start of one, e.g. 123, 123.4, -432.1, -, 12., .5
		if not trimmedInput:match(`^[%+%-]?%d*%.?%d*$`) then
			-- undo the keystroke and keep the cursor where it was before it
			const cursor = TextBox.CursorPosition - (#text - #acceptedText)
			TextBox.Text = acceptedText
			TextBox.CursorPosition = math.max(cursor, 1)
			return
		end
		acceptedText = text

		-- `-`, `.` and `` aren't numbers yet; the value waits for one
		const inputNumber = tonumber(trimmedInput)
		if inputNumber then
			value(applyValue(inputNumber))
		end
	end)

	O(value, function(newValue: number, isDestroyed: true?)
		if isDestroyed then
			return
		end
		writeText(newValue)
	end)

	const function IncrementBy(increment: number)
		value(applyValue(value() + increment))
	end

	local clickId = 0
	TextButtonUp.MouseButton1Down:Connect(function()
		TextBox:ReleaseFocus() -- an arrow click ends the typing, like a click anywhere else
		clickId = clickId % 15 + 1
		const thisClickId = clickId
		local isHolding = true
		const connection = TextButtonUp.MouseButton1Up:Once(function()
			isHolding = false
		end)

		IncrementBy(p.Step())

		local start = TimeFunction()
		local lastChange = start
		local interval = BaseInterval

		while task.wait(1/30) do
			if thisClickId ~= clickId then break end
			if not isHolding then break end
			if TimeFunction() - lastChange < interval then continue end
			if value() >= select(2, limits()) then break end
			IncrementBy(p.Step())
			lastChange = TimeFunction()
			if interval > 0 then
				interval = BaseInterval - BaseInterval*((TimeFunction()-start)^4)/(TimeFunction() - start)
			end
		end
		connection:Disconnect()
	end)

	TextButtonDown.MouseButton1Down:Connect(function()
		TextBox:ReleaseFocus() -- an arrow click ends the typing, like a click anywhere else
		clickId = clickId % 15 + 1
		const thisClickId = clickId
		local isHolding = true
		const connection = TextButtonDown.MouseButton1Up:Once(function()
			isHolding = false
		end)

		IncrementBy(-p.Step())

		local start = TimeFunction()
		local lastChange = start
		local interval = BaseInterval

		while task.wait(1/30) do
			if thisClickId ~= clickId then break end
			if not isHolding then break end
			if TimeFunction() - lastChange < interval then continue end
			if value() <= limits() then break end
			IncrementBy(-p.Step())
			lastChange = TimeFunction()
			if interval > 0 then
				interval = BaseInterval - BaseInterval*((TimeFunction()-start)^4)/(TimeFunction() - start)
			end
		end
		connection:Disconnect()
	end)

	return (C "Frame" {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = p.Size,
		Position = p.Position,
		AnchorPoint = p.AnchorPoint,
		LayoutOrder = p.LayoutOrder,
		TextBox,
		Arrows,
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
			Size=UDim2.new(7/12, 0, 1, 0),
			(UIPadding(3)),
		},
		C "UIAspectRatioConstraint" {
			AspectRatio = 121/28 * (5/12) / boxShare, -- 121/28 with the label
		}
	})
end