--!strict
-- Счётчик FPS + ping (Settings → HUD → FPS + ping, ui-settings 22.11). Слева сверху под банком монет.
-- Обновление 2 раза в секунду: FPS — кадры за окно, ping — Player:GetNetworkPing() (туда-обратно, мс).
-- Цвет числа: зелёный / жёлтый / красный по порогам (FPS 50 / 30, ping 100 / 200).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens

local GOOD = Color3.fromHex("#7EE13A")
local MID = Color3.fromHex("#FFD84A")
local BAD = Color3.fromHex("#FF5C6C")

export type Props = { position: UDim2 }

local function grade(v: number, good: number, mid: number, higherBetter: boolean): Color3
	if higherBetter then
		return if v >= good then GOOD elseif v >= mid then MID else BAD
	end
	return if v <= good then GOOD elseif v <= mid then MID else BAD
end

local function FpsPing(props: Props)
	local st, setSt = React.useState({ fps = 60, ping = 0 })
	React.useEffect(function()
		local frames, t0 = 0, os.clock()
		local conn = RunService.RenderStepped:Connect(function()
			frames += 1
			local now = os.clock()
			if now - t0 >= 0.5 then
				local p = Players.LocalPlayer
				local ok, ping = pcall(function()
					return p:GetNetworkPing()
				end)
				setSt({ fps = math.floor(frames / (now - t0) + 0.5), ping = if ok then math.floor(ping * 2000 + 0.5) else 0 })
				frames, t0 = 0, now
			end
		end)
		return function()
			conn:Disconnect()
		end
	end, {})
	local function chip(order: number, value: string, unit: string, color: Color3)
		return e("Frame", {
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = HudKit.C.chip,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			LayoutOrder = order,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 5),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			V = e("TextLabel", {
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 24),
				BackgroundTransparency = 1,
				FontFace = Tokens.Font.ExtraBold,
				Text = value,
				TextSize = 18,
				TextColor3 = color,
				LayoutOrder = 1,
			}),
			U = e("TextLabel", {
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 24),
				BackgroundTransparency = 1,
				FontFace = Tokens.Font.Bold,
				Text = unit,
				TextSize = 14,
				TextColor3 = Tokens.C.textSecondary,
				LayoutOrder = 2,
			}),
		})
	end
	return e("Frame", {
		Name = "FpsPing",
		Position = props.position,
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, {
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Fps = chip(1, tostring(st.fps), "FPS", grade(st.fps, 50, 30, true)),
		Ping = chip(2, tostring(st.ping), "ms", grade(st.ping, 100, 200, false)),
	})
end

return FpsPing
