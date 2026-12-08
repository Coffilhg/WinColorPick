--!strict
-- Opens the picker for a swatch; click the swatch to open it again. Prints every color written into the value.

const Players = game:GetService(`Players`)
const RS = game:GetService(`ReplicatedStorage`)

const Packages = RS:WaitForChild(`Packages`)
const WinColorPick = require(Packages:WaitForChild(`WinColorPick`))
const Reaction = require(Packages:WaitForChild(`Reaction`))
const CreateInstanceReaction = require(Packages:WaitForChild(`CreateInstanceReaction`))
const C = CreateInstanceReaction:Unpack()
const V, O = Reaction.V, Reaction.O

const swatchColor = V(Color3.fromRGB(0, 170, 255))
O(swatchColor, function(color: Color3)
	print(`[WinColorPick test] value = #{color:ToHex()}`)
end)

const gui = C "ScreenGui" {
	Name="WinColorPickTest",
	ResetOnSpawn=false,
	ZIndexBehavior=Enum.ZIndexBehavior.Sibling, -- with Global, the panel's ZIndex would hide its own children
	ClipToDeviceSafeArea=false,
	Parent=(Players.LocalPlayer :: Player):WaitForChild(`PlayerGui`),
}

const swatch = C "TextButton" {
	Name="Swatch",
	AutoButtonColor=false,
	BackgroundColor3=swatchColor,
	Position=UDim2.fromOffset(24, 24),
	Size=UDim2.fromOffset(96, 48),
	Text=`Pick`,
	Parent=gui,
}
swatch.MouseButton1Click:Connect(function()
	WinColorPick.Open(swatchColor, gui)
end)

WinColorPick.Open(swatchColor, gui)
WinColorPick.GetDragElement():ApplyPreset("PictureInPicture")