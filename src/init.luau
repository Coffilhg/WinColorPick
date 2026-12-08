--[[--
    WinColorPick V0.0.0
    Copyright © 2026 Coffilhg (Roblox UserId 517222346)
    
    Licensed under the Apache License, Version 2.0 (the "License");
    you may not use this file except in compliance with the License.
    You may obtain a copy of the License at

        http://www.apache.org/licenses/LICENSE-2.0

    Unless required by applicable law or agreed to in writing, software
    distributed under the License is distributed on an "AS IS" BASIS,
    WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
    See the License for the specific language governing permissions and
    limitations under the License.

    GitHub Repository/Branch with latest version, documentation, etc:
    https://github.com/Coffilhg/WinColorPick
    Stars are appreciated!
--]]--

--!strict
--!optimize 2

const UIS = game:GetService(`UserInputService`)

const CreateInstanceReaction = require(`./CreateInstanceReaction`)
const C = CreateInstanceReaction:Unpack()
const Reaction = require(`./Reaction`)
const V, O, Copy, rmV, ifV, fiV = Reaction:Unpack()

const GreatUIDrag = require(`./GreatUIDrag`)

const Style = require(`@self/Style`)
const Colors = Style.Colors
const Font = Style.Font

const Input = require(`@self/Components/Input`)
const InputString = require(`@self/Components/InputString`)
const UIPadding = require(`@self/Components/UIPadding`)


-- Sizes in pixels at Scale 1; a UIScale fits the whole panel to its parent
const PanelWidth, PanelHeight = 363, 565
const HeaderHeight = 36
const LagoonHeight, LagoonWidth = 252, 275 -- the hue/saturation square (a lagoon of colors)
const ValueBarWidth = 16
const ValuesHeight = 133
const PreviewWidth = 73
-- the Inputs' area right of the preview, and each of its two columns
const InputsWidth = PanelWidth - 2 * 22 - PreviewWidth - 32
const ColumnWidth = InputsWidth / 2
const RowHeight = ColumnWidth * 28/121 -- an Input's height at the column's width (Input.luau: 121/28)
const ButtonsHeight = 32

-- the share of its parent the panel may take, on each axis; the smaller fit wins
const WidthShare, HeightShare = 0.45, 0.6
const MinScale = 0.45 -- below this the inputs are too small to use

const DefaultThrottle = 0.03 -- ColorPicker.Throttle when it isn't a number of 0 or more

-- the top half opaque: a frame twice as tall as the header shows only its rounded top corners
const TopHalf = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(0.5, 1),
	NumberSequenceKeypoint.new(1, 1),
})
const ArrowTransparency = TopHalf -- the same cut, rotated, makes a triangle from a square

-- the hue wheel unrolled, right to left like the Lagoon's X axis (hue = 1 - x)
const function HueSequence(steps: number): ColorSequence
	const keypoints = {}
	for i = 0, steps - 1 do
		const x = i / (steps - 1)
		table.insert(keypoints, ColorSequenceKeypoint.new(x, Color3.fromHSV(1 - x, 1, 1)))
	end
	return ColorSequence.new(keypoints)
end



-- the shortest hex: "aa11ff" -> "a1f"
const function TostringColor3(c: Color3): string
	return (string.gsub(c:ToHex(), `(%x)%1(%x)%2(%x)%3`, `%1%2%3`))
end
-- a 3 or 6 digit hex, with or without #; nil for anything else (half-typed hexes included)
const function FromstringColor3(text: string): Color3?
	const hex = string.match(text, `^#?(%x+)$`)
	if not hex or (#hex ~= 6 and #hex ~= 3) then
		return nil
	end
	return Color3.fromHex(hex)
end



--- State ---
-- Hue, saturation and value are the source of truth; Color3 loses the hue of greys and the
-- saturation of black, so converting back and forth would make the markers jump.
const hue, sat, val = V(0), V(0), V(1)
const color = Copy(function()
	return Color3.fromHSV(hue(), sat(), val())
end)

-- the Inputs' values, in the ranges they show
const HueInput, SatInput, ValInput = V(0), V(0), V(255)
const RedInput, GreenInput, BlueInput = V(255), V(255), V(255)
const HexInput = V(`ffffff` :: string)

-- while true, the inputs are being written from the state and their observers stay quiet
local isSyncing = false
const function setHSV(h: number, s: number, v: number)
	isSyncing = true
	hue(h)
	sat(s)
	val(v)
	const c = color()
	HueInput(math.round(h * 359))
	SatInput(math.round(s * 255))
	ValInput(math.round(v * 255))
	RedInput(math.round(c.R * 255))
	GreenInput(math.round(c.G * 255))
	BlueInput(math.round(c.B * 255))
	HexInput(TostringColor3(c))
	isSyncing = false
end
const function setColor(c: Color3)
	local h, s, v = c:ToHSV()
	if s == 0 or v == 0 then
		h = hue() -- a grey has no hue; keep the one shown
	end
	if v == 0 then
		s = sat() -- black has no saturation; keep it too
	end
	setHSV(h, s, v)
end

O(HueInput, function(n: number)
	if not isSyncing then
		setHSV(n / 359, sat(), val())
	end
end)
O(SatInput, function(n: number)
	if not isSyncing then
		setHSV(hue(), n / 255, val())
	end
end)
O(ValInput, function(n: number)
	if not isSyncing then
		setHSV(hue(), sat(), n / 255)
	end
end)
const function rgbChanged()
	if not isSyncing then
		setColor(Color3.fromRGB(RedInput(), GreenInput(), BlueInput()))
	end
end
O(RedInput, rgbChanged)
O(GreenInput, rgbChanged)
O(BlueInput, rgbChanged)
O(HexInput, function(text: string)
	if isSyncing then
		return
	end
	const c = FromstringColor3(text)
	if c then
		setColor(c)
		return
	end
	-- Not a color yet: the value goes back to the current color, so FocusLost shows it, while
	-- the text being typed stays (InputString doesn't write while focused).
	isSyncing = true
	HexInput(TostringColor3(color()))
	isSyncing = false
end)



--- Target ---
const ColorPicker = {
	-- how long an unsaved selection is kept after the picker closes, in seconds; opening the
	-- picker for the same value in that time brings the selection back
	CacheSeconds = 3 * 60,
	-- the panel's corner radius in pixels at Scale 1; every other rounded part follows it
	-- (the preview and the buttons at 3/4, the input boxes at 1/2); 0 to HeaderHeight
	CornerRadius = V(3),
	-- seconds between writes into the value while picking; 0 writes on every change
	-- (an invalid value falls back to the default 0.03)
	Throttle = DefaultThrottle,
}
-- a share of ColorPicker.CornerRadius, kept within what the header's half-frame trick can show
const function Rounded(share: number): Reaction.V<UDim>
	return Copy(function()
		return UDim.new(0, math.clamp(ColorPicker.CornerRadius(), 0, HeaderHeight) * share)
	end)
end

local target: Reaction.V<Color3>? = nil
local original: Color3? = nil -- the target's value before the picker opened; Cancel puts it back
type Cached = {Hue: number, Sat: number, Val: number, Time: number}
-- unsaved selections, timed from when the picker closed; weak keys, so dropped values don't stay alive
const cache: {[Reaction.V<Color3>]: Cached} = setmetatable({}, {__mode = `k`}) :: any

-- The selection goes into the target live, a Throttle after the last change (every change
-- cancels the waiting write and starts a new one), and at least every Throttle while it keeps
-- changing.
local pendingWrite: thread? = nil
local waitingSince: number? = nil -- when the oldest change that isn't written yet was made
const function cancelWrite()
	if pendingWrite then
		task.cancel(pendingWrite)
		pendingWrite = nil
	end
	waitingSince = nil
end
local isLoading = false -- while Open loads the target's own color, there's nothing to write back
O(color, function()
	const writeTo = target
	if not writeTo or isLoading then
		return
	end
	const throttle = ColorPicker.Throttle
	const delay = if type(throttle) == `number` and throttle >= 0 then throttle else DefaultThrottle
	const now = os.clock()
	const since = waitingSince or now
	cancelWrite()
	-- A continuous drag changes the color more often than every Throttle, so the delay would
	-- keep restarting and never finish. Once the oldest unwritten change is a Throttle old, the
	-- write happens right away, as if the delay had finished.
	if now - since >= delay then
		writeTo(color())
		return
	end
	waitingSince = since
	pendingWrite = task.delay(delay, function()
		pendingWrite = nil
		waitingSince = nil
		if target == writeTo then
			writeTo(color())
		end
	end)
end)



--- Building (once, on the first Open) ---
local Panel: Frame? = nil
local PanelDrag: GreatUIDrag.DragElement? = nil -- what drags the Panel by its header, made with it

-- a press on `hitBox` and its drag call `onMove` with the pointer's position in it, 0 to 1
const function DragArea(hitBox: GuiButton, onMove: (Vector2) -> ())
	local isDragging = false
	const function move(position: Vector3)
		const size = hitBox.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		const relative = (Vector2.new(position.X, position.Y) - hitBox.AbsolutePosition) / size
		onMove(Vector2.new(math.clamp(relative.X, 0, 1), math.clamp(relative.Y, 0, 1)))
	end
	hitBox.InputBegan:Connect(function(input: InputObject)
		const inputType = input.UserInputType
		if inputType ~= Enum.UserInputType.MouseButton1 and inputType ~= Enum.UserInputType.Touch then
			return
		end
		-- Only a press that starts here. A finger that went down anywhere else (dragging the
		-- camera, the panel's header, ...) fires InputBegan too as soon as it slides over the
		-- hit box, with the state Change, and the picker used to follow it.
		if input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		if isDragging then
			return
		end
		isDragging = true
		move(input.Position)

		-- a touch only follows its own finger; a mouse follows its movement
		const function isOurs(other: InputObject): boolean
			if inputType == Enum.UserInputType.Touch then
				return other == input
			end
			return other.UserInputType == Enum.UserInputType.MouseMovement
				or other.UserInputType == Enum.UserInputType.MouseButton1
		end
		local changedConnection: RBXScriptConnection
		local endedConnection: RBXScriptConnection
		changedConnection = UIS.InputChanged:Connect(function(other: InputObject)
			if isOurs(other) then
				move(other.Position)
			end
		end)
		endedConnection = UIS.InputEnded:Connect(function(other: InputObject)
			if other.UserInputType ~= inputType or not isOurs(other) then
				return
			end
			move(other.Position)
			isDragging = false
			changedConnection:Disconnect()
			endedConnection:Disconnect()
		end)
	end)
end

const function HitBox(): TextButton
	return C "TextButton" {
		Name="HitBox",
		AutoButtonColor=false,
		BackgroundTransparency=1,
		BorderSizePixel=0,
		Size=UDim2.fromScale(1, 1),
		Text=``,
		ZIndex=9,
	}
end

-- whether the pointer is over `button`
const function TrackHover(button: GuiButton, isHovered: Reaction.V<boolean>)
	button.MouseEnter:Connect(function()
		isHovered(true)
	end)
	button.MouseLeave:Connect(function()
		isHovered(false)
	end)
end
const function HoverColor(isHovered: Reaction.V<boolean>, idle: Reaction.V<Color3>, hovered: Reaction.V<Color3>): Reaction.V<Color3>
	return Copy(function()
		return if isHovered() then hovered() else idle()
	end)
end

const function Hide()
	target = nil
	original = nil
	if Panel then
		Panel.Visible = false
	end
end

-- Cancel, the close button, and opening for another value: the waiting write is dropped, the
-- target goes back to its value from before, and the selection is kept for CacheSeconds
const function Close()
	cancelWrite()
	if target then
		cache[target] = {Hue = hue(), Sat = sat(), Val = val(), Time = os.clock()}
		if original then
			target(original)
		end
	end
	Hide()
end

const function Apply()
	cancelWrite()
	if target then
		target(color())
		cache[target] = nil
	end
	Hide()
end

const function Header(): Frame
	const closeButton = C "TextButton" {
		Name="HitBox",
		AnchorPoint=Vector2.new(1, 0),
		AutoButtonColor=false,
		BackgroundTransparency=1,
		BorderSizePixel=0,
		Position=UDim2.fromScale(1, 0),
		Size=UDim2.fromScale(.5, .5),
		Text=``,
		ZIndex=9,
	}
	closeButton.MouseButton1Click:Connect(Close)
	const isHovered = V(false :: boolean)
	TrackHover(closeButton, isHovered)
	const closeColor = HoverColor(isHovered, Colors.Header, Colors.Red)
	const crossColor = HoverColor(isHovered, Colors[`Header Text`], Colors.Header)

	return C "Frame" {
		Name="Header",
		BackgroundColor3=Colors.Header,
		BorderSizePixel=0,
		ClipsDescendants=true,
		Size=UDim2.new(1, 0, 0, HeaderHeight * 2),
		C "UICorner" {
			CornerRadius=Rounded(1),
		},
		C "UIGradient" {
			Rotation=90,
			Transparency=TopHalf,
		},
		C "ImageLabel" {
			Name="Icon",
			AnchorPoint=Vector2.new(.5, .5),
			BackgroundTransparency=1,
			BorderSizePixel=0,
			ImageContent=Content.fromUri(`rbxassetid://76795402541754`),
			Position=UDim2.fromOffset(16, 16),
			Size=UDim2.fromOffset(24, 24),
		},
		C "TextLabel" {
			Name="Title",
			AnchorPoint=Vector2.new(0, .5),
			BackgroundTransparency=1,
			BorderSizePixel=0,
			FontFace=Font.Main,
			Position=UDim2.new(0, 36, .25, 0),
			Size=UDim2.fromOffset(180, 24),
			Text=`Select Color`,
			TextColor3=Colors[`Header Text`],
			TextScaled=true,
			TextXAlignment=Enum.TextXAlignment.Left,
		},
		-- The close button: a square as tall as the whole header, so that, like the header, only
		-- its top half shows, with the rounded top-right corner. A header-colored half covers
		-- its left side, which leaves a 36 x 36 button in the corner.
		C "Frame" {
			Name="Closer",
			AnchorPoint=Vector2.new(1, 0),
			BackgroundColor3=closeColor,
			BorderSizePixel=0,
			ClipsDescendants=true,
			Position=UDim2.fromScale(1, 0),
			Size=UDim2.fromOffset(HeaderHeight * 2, HeaderHeight * 2),
			C "UICorner" {
				CornerRadius=Rounded(1),
			},
			C "UIGradient" {
				Rotation=90,
				Transparency=TopHalf,
			},
			C "Frame" {
				Name="Cover",
				BackgroundColor3=Colors.Header,
				BorderSizePixel=0,
				Size=UDim2.fromOffset(HeaderHeight * 2, HeaderHeight),
				C "UIGradient" {
					Transparency=TopHalf, -- here the left half: unrotated, it runs left to right
				},
			},
			C "TextLabel" {
				Name="Cross",
				AnchorPoint=Vector2.new(1, 0),
				BackgroundTransparency=1,
				BorderSizePixel=0,
				FontFace=Font.Main,
				Position=UDim2.fromScale(1, 0),
				Size=UDim2.fromOffset(HeaderHeight, HeaderHeight),
				Text=`×`,
				TextColor3=crossColor,
				TextScaled=true,
			},
			closeButton,
		},
	}
end

const function Lagoon(): Frame
	const lagoonHitBox = HitBox()
	DragArea(lagoonHitBox, function(position: Vector2)
		setHSV(1 - position.X, 1 - position.Y, val())
	end)
	const valueHitBox = HitBox()
	DragArea(valueHitBox, function(position: Vector2)
		setHSV(hue(), sat(), 1 - position.Y)
	end)

	return C "Frame" {
		Name="Lagoon",
		BackgroundTransparency=1,
		BorderSizePixel=0,
		LayoutOrder=1,
		Size=UDim2.new(1, 0, 0, LagoonHeight),
		C "UIListLayout" {
			FillDirection=Enum.FillDirection.Horizontal,
			HorizontalAlignment=Enum.HorizontalAlignment.Center,
			Padding=UDim.new(0, 23),
			SortOrder=Enum.SortOrder.LayoutOrder,
			VerticalAlignment=Enum.VerticalAlignment.Center,
		},
		C "Frame" {
			Name="Square",
			BackgroundColor3=Colors.Div,
			BorderSizePixel=0,
			LayoutOrder=1,
			Size=UDim2.fromOffset(LagoonWidth, LagoonHeight),
			C "UIStroke" {
				Color=Colors.Outline,
			},
			C "Frame" {
				Name="Hues",
				BackgroundColor3=Color3.new(1, 1, 1), -- tinted by the gradient's colors
				BorderSizePixel=0,
				ClipsDescendants=true,
				Size=UDim2.new(1, 0, 1, -1),
				C "UIGradient" {
					Color=HueSequence(20),
				},
				C "Frame" {
					Name="Saturation", -- white over the hues, fading out toward the top
					BackgroundColor3=Color3.new(1, 1, 1),
					BorderSizePixel=0,
					Size=UDim2.fromScale(1, 1),
					C "UIGradient" {
						Rotation=-90,
						Transparency=NumberSequence.new(0, 1),
					},
				},
				C "Frame" {
					Name="Crosshair",
					AnchorPoint=Vector2.new(.5, .5),
					BackgroundTransparency=1,
					BorderSizePixel=0,
					Position=Copy(function()
						return UDim2.fromScale(1 - hue(), 1 - sat())
					end),
					Size=UDim2.fromOffset(25, 25),
					ZIndex=3,
					C "Frame" {
						AnchorPoint=Vector2.new(.5, .5),
						BackgroundColor3=Colors[`Header Text`],
						BorderSizePixel=0,
						Position=UDim2.fromScale(.5, .5),
						Size=UDim2.new(1, 0, 0, 3),
					},
					C "Frame" {
						AnchorPoint=Vector2.new(.5, .5),
						BackgroundColor3=Colors[`Header Text`],
						BorderSizePixel=0,
						Position=UDim2.fromScale(.5, .5),
						Size=UDim2.new(0, 3, 1, 0),
					},
				},
			},
			lagoonHitBox,
		},
		C "Frame" {
			Name="ValueBar",
			-- the color at full value, with black over it fading in toward the bottom, like the
			-- white over the hues: a transparency blend gives each height exactly
			-- fromHSV(h, s, v) = v * fromHSV(h, s, 1)
			BackgroundColor3=Copy(function()
				return Color3.fromHSV(hue(), sat(), 1)
			end),
			BorderSizePixel=0,
			LayoutOrder=2,
			Size=UDim2.fromOffset(ValueBarWidth, LagoonHeight),
			C "Frame" {
				Name="Black",
				BackgroundColor3=Color3.new(0, 0, 0),
				BorderSizePixel=0,
				Size=UDim2.fromScale(1, 1),
				C "UIGradient" {
					Rotation=90,
					Transparency=NumberSequence.new(1, 0), -- clear at the top, black at the bottom
				},
			},
			C "UIStroke" {
				Color=Colors.Outline,
			},
			C "Frame" {
				Name="Marker", -- a triangle pointing at the value, from a square's half
				BackgroundColor3=Colors.Active,
				BorderSizePixel=0,
				Position=Copy(function()
					return UDim2.new(1, 2, 1 - val(), -4)
				end),
				Rotation=45,
				Size=UDim2.fromOffset(8, 8),
				C "UIStroke" {
					Color=Colors.Outline,
					C "UIGradient" {
						Rotation=-45,
						Transparency=ArrowTransparency,
					},
				},
				C "UIGradient" {
					Rotation=-45,
					Transparency=ArrowTransparency,
				},
				C "Frame" {
					Name="Line",
					AnchorPoint=Vector2.new(.5, .5),
					BackgroundColor3=Colors.Outline,
					BorderSizePixel=0,
					Position=UDim2.fromScale(.5, .5),
					Rotation=-45,
					Size=UDim2.new(0, 1, 1.414, 0),
				},
			},
			valueHitBox,
		},
	}
end

const function Column(layoutOrder: number, inputs: {Frame}): Frame
	const column = C "Frame" {
		BackgroundTransparency=1,
		BorderSizePixel=0,
		LayoutOrder=layoutOrder,
		Size=UDim2.fromScale(.5, 1),
		C "UIListLayout" {
			Padding=UDim.new(0, 8),
			SortOrder=Enum.SortOrder.LayoutOrder,
		},
	}
	for i, input in inputs do
		input.LayoutOrder = i
		input.Parent = column
	end
	return column
end

const function NumberInput(label: string, value: Reaction.V<number>, max: number): Frame
	return Input({
		Value = value,
		Min = 0,
		Max = max,
		Label = label,
		Size = UDim2.new(1, 0, 0, 26),
		CornerRadius = Rounded(1/2),
	})
end

const function Values(): Frame
	return C "Frame" {
		Name="Values",
		BackgroundTransparency=1,
		BorderSizePixel=0,
		LayoutOrder=2,
		Size=UDim2.new(1, 0, 0, ValuesHeight),
		C "UIListLayout" {
			FillDirection=Enum.FillDirection.Horizontal,
			Padding=UDim.new(0, 32),
			SortOrder=Enum.SortOrder.LayoutOrder,
		},
		C "Frame" {
			Name="Preview",
			BackgroundColor3=color,
			BorderSizePixel=0,
			LayoutOrder=1,
			Size=UDim2.fromOffset(PreviewWidth, ValuesHeight),
			C "UICorner" {
				CornerRadius=Rounded(3/4),
			},
		},
		C "Frame" {
			Name="Inputs",
			BackgroundTransparency=1,
			BorderSizePixel=0,
			LayoutOrder=2,
			Size=UDim2.new(1, -(PreviewWidth + 32), 0, ValuesHeight),
			C "UIListLayout" {
				Padding=UDim.new(0, ValuesHeight - (3 * 26 + 2 * 8) - RowHeight), -- the rest of the height
				SortOrder=Enum.SortOrder.LayoutOrder,
			},
			C "Frame" {
				Name="Columns",
				BackgroundTransparency=1,
				BorderSizePixel=0,
				LayoutOrder=1,
				Size=UDim2.new(1, 0, 0, 3 * 26 + 2 * 8),
				C "UIListLayout" {
					FillDirection=Enum.FillDirection.Horizontal,
					SortOrder=Enum.SortOrder.LayoutOrder,
				},
				Column(1, {
					NumberInput(`Hue:`, HueInput, 359),
					NumberInput(`Sat:`, SatInput, 255),
					NumberInput(`Val:`, ValInput, 255),
				}),
				Column(2, {
					NumberInput(`Red:`, RedInput, 255),
					NumberInput(`Green:`, GreenInput, 255),
					NumberInput(`Blue:`, BlueInput, 255),
				}),
			},
			InputString({
				Value = HexInput,
				Label = `Hex:`,
				Pattern = `^#?%x?%x?%x?%x?%x?%x?$`, -- up to 6 hex digits, after an optional #
				-- Lined up with the left column, like Windows' "HTML:": a label as wide as Hue's
				-- (7/12 of a column), then a box a whole column wide.
				BoxShare = 12/19,
				AspectRatio = ColumnWidth * 19/12 / RowHeight,
				Size = UDim2.fromOffset(ColumnWidth * 19/12, RowHeight),
				CornerRadius = Rounded(1/2),
				LayoutOrder = 2,
			}),
		},
	}
end

const function Button(text: string, layoutOrder: number, onClick: () -> ()): TextButton
	const isHovered = V(false)
	const button = C "TextButton" {
		AutoButtonColor=false,
		BackgroundColor3=HoverColor(isHovered, Colors.Outline, Colors.Hover),
		BorderSizePixel=0,
		FontFace=Font.Main,
		LayoutOrder=layoutOrder,
		Size=UDim2.new(.5, -4, 1, 0),
		Text=text,
		TextColor3=Colors.Active,
		TextScaled=true,
		C "UICorner" {
			CornerRadius=Rounded(3/4),
		},
		UIPadding({UDim.new(0, 3), UDim.new(0, 3), UDim.new(0, 6), UDim.new(0, 3)}),
	}
	TrackHover(button, isHovered)
	button.MouseButton1Click:Connect(onClick)
	return button
end

const function Build(): Frame
	const header = Header()
	-- dragged by the header, except the close button in its corner
	const dragHandle = C "TextButton" {
		Name="DragHandle",
		AutoButtonColor=false,
		BackgroundTransparency=1,
		BorderSizePixel=0,
		Size=UDim2.new(1, -HeaderHeight, 0, HeaderHeight),
		Text=``,
		ZIndex=9,
	}

	const scale = C "UIScale" {}
	const panel = C "Frame" {
		Name="ColorPicker",
		AnchorPoint=Vector2.new(.5, .5),
		BackgroundColor3=Colors.Div,
		BorderSizePixel=0,
		Position=UDim2.fromScale(.5, .5),
		Size=UDim2.fromOffset(PanelWidth, PanelHeight),
		Visible=false,
		ZIndex=10,
		C "UICorner" {
			CornerRadius=Rounded(1),
		},
		-- a soft shadow mostly below the panel, like the Windows color picker's
		C "UIShadow" {
			BlurRadius=UDim.new(0, 24),
			Color=Colors.Shadow,
			Offset=UDim2.fromOffset(0, 6),
			Transparency=0.5,
		},
		scale,
		header,
		dragHandle,
		C "Frame" {
			Name="Body",
			BackgroundTransparency=1,
			BorderSizePixel=0,
			ClipsDescendants=true,
			Position=UDim2.fromOffset(0, HeaderHeight),
			Size=UDim2.new(1, 0, 1, -HeaderHeight),
			UIPadding({24, 22}),
			C "UIListLayout" {
				HorizontalAlignment=Enum.HorizontalAlignment.Right,
				Padding=UDim.new(0, 32),
				SortOrder=Enum.SortOrder.LayoutOrder,
			},
			Lagoon(),
			Values(),
			C "Frame" {
				Name="Buttons",
				BackgroundTransparency=1,
				BorderSizePixel=0,
				LayoutOrder=3,
				Size=UDim2.new(1, 0, 0, ButtonsHeight),
				C "UIListLayout" {
					FillDirection=Enum.FillDirection.Horizontal,
					Padding=UDim.new(0, 8),
					SortOrder=Enum.SortOrder.LayoutOrder,
				},
				Button(`Apply`, 1, Apply),
				Button(`Cancel`, 2, Close),
			},
		},
	}

	-- Fits the panel into a share of its parent on both axes. The old formula looked at the
	-- width only, so a wide but short screen pushed the picker past the bottom, and it shrank
	-- by 12% the moment the width grew past 1000 px:
	--local multiplier = viewport.X < 1000 and 0.72 or 0.63
	--scale.Scale = math.max(0.45, viewport.X / 1080) * multiplier
	local sizeConnection: RBXScriptConnection? = nil
	const function fit()
		const parent = panel.Parent
		if not (parent and parent:IsA(`GuiBase2d`)) then
			return
		end
		const area = parent.AbsoluteSize
		scale.Scale = math.max(
			math.min(area.X * WidthShare / PanelWidth, area.Y * HeightShare / PanelHeight),
			MinScale
		)
	end
	panel:GetPropertyChangedSignal(`Parent`):Connect(function()
		if sizeConnection then
			sizeConnection:Disconnect()
			sizeConnection = nil
		end
		const parent = panel.Parent
		if parent and parent:IsA(`GuiBase2d`) then
			sizeConnection = parent:GetPropertyChangedSignal(`AbsoluteSize`):Connect(fit)
		end
		fit()
	end)

	PanelDrag = GreatUIDrag(
		panel,
		dragHandle,
		1,
		27,
		12,
		1,
		0.24
	)
	return panel
end

-- the picker's panel, built on the first call (or Open)
-- just lazy
function ColorPicker.Get(): Frame
	if not Panel then
		Panel = Build()
	end
	return Panel :: Frame
end

-- The GreatUIDrag DragElement that drags the panel by its header, to configure it with its
-- setters (e.g. :ApplyPreset(`PictureInPicture`), :SetPadding(...)). Builds the panel if needed.
function ColorPicker.GetDragElement(): GreatUIDrag.DragElement
	ColorPicker.Get()
	return PanelDrag :: GreatUIDrag.DragElement
end

--- API ---
-- Opens the picker for `value`. The picked color goes into `value` live (throttled); Apply
-- keeps it, Cancel and the close button put the value back. While it's open for another
-- value, that one is closed like Cancel. A closed selection is kept for CacheSeconds:
-- opening the picker for the same value in that time brings it back.
-- `parent` is needed on the first Open; later ones keep the last parent when not given.
function ColorPicker.Open(value: Reaction.V<Color3>, parent: Instance?)
	if not Panel then
		Panel = Build()
	end
	const panel = Panel :: Frame
	if parent then
		panel.Parent = parent
	elseif not panel.Parent then
		warn(`ColorPicker.Open: no parent given yet, so it can't be shown`)
	end

	if target ~= value then
		if target then
			Close()
		end
		target = value
		original = value()
		const cached = cache[value]
		cache[value] = nil
		if cached and os.clock() - cached.Time < ColorPicker.CacheSeconds then
			setHSV(cached.Hue, cached.Sat, cached.Val) -- written into the value like any pick
		else
			isLoading = true
			setColor(value())
			isLoading = false
		end
	end
	panel.Visible = true
end

-- Closes like Cancel: the value goes back to what it was before the picker opened
function ColorPicker.Close()
	Close()
end

-- whether the picker is open, and for which value
function ColorPicker.IsOpen(): (boolean, Reaction.V<Color3>?)
	return target ~= nil, target
end

return ColorPicker
