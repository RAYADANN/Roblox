--!strict
-- A6. Keycap-подсказка: белая плашка, тёмный ExtraBold, UICorner 6, серая губа 2 px снизу.
-- «Q»/«E» — 34×28; длинные («Enter», «Bksp», «Space») — по ширине текста + 12.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local e = React.createElement

export type Props = {
	label: string,
	height: number?,
	textSize: number?,
	empty: boolean?,
	position: UDim2?,
	anchorPoint: Vector2?,
	layoutOrder: number?,
}

local function KeyHint(props: Props)
	local h = props.height or 28
	local ts = props.textSize or 16 -- RA: прописная 9 px (кадр 1009) → 16 (ui-polish 22.11)
	local w = 34
	if utf8.len(props.label) ~= nil and (utf8.len(props.label) :: number) > 1 then
		local b = TextService:GetTextSize(props.label, ts, Enum.Font.BuilderSansExtraBold, Vector2.new(1000, 100))
		w = math.max(34, math.ceil(b.X) + 14)
	end
	local face = if props.empty then Color3.fromHex("#5A5D66") else Tokens.C.white
	local lipC = if props.empty then Color3.fromHex("#3A3D46") else Tokens.C.keyLip
	return e("Frame", {
		Name = "Key_" .. props.label,
		Size = UDim2.fromOffset(w, h),
		Position = props.position,
		AnchorPoint = props.anchorPoint,
		BackgroundColor3 = lipC,
		BorderSizePixel = 0,
		LayoutOrder = props.layoutOrder,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.key) }),
		Face = e("Frame", {
			Size = UDim2.new(1, 0, 1, -2),
			BackgroundColor3 = face,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.key) }),
			Label = e("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				FontFace = Tokens.Font.ExtraBold,
				Text = if props.empty then "–" else props.label,
				TextSize = ts,
				TextColor3 = if props.empty then Tokens.C.white else Tokens.C.textDark,
			}),
		}),
	})
end

return KeyHint
