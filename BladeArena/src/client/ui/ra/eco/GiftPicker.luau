--!strict
-- Этап 5 UI: выбор друга для подарка (синяя кнопка подарка в Shop). Друзья — Players:GetFriendsAsync (сервер всё равно
-- проверяет дружбу). Сначала друзья на этом сервере. GIFT → EconomyClient.purchase(offer, userId).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local EcoData = require(script.Parent.EcoData)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local e = React.createElement
local TXT = EcoData.Text

type Friend = { id: number, name: string, display: string, here: boolean }

local function GiftPicker(p: { m: any, offer: string, onClose: () -> () })
	local friends, setFriends = React.useState(nil :: { Friend }?)
	React.useEffect(function()
		local alive = true
		task.spawn(function()
			local out: { Friend } = {}
			local lp = Players.LocalPlayer
			local ok, pages = pcall(function()
				return Players:GetFriendsAsync(lp.UserId)
			end)
			if ok and pages then
				local guard = 0
				while alive and guard < 10 do
					guard += 1
					for _, f in pages:GetCurrentPage() do
						table.insert(out, { id = f.Id, name = f.Username, display = f.DisplayName or f.Username, here = Players:GetPlayerByUserId(f.Id) ~= nil })
					end
					if pages.IsFinished then
						break
					end
					local ok2 = pcall(function()
						pages:AdvanceToNextPageAsync()
					end)
					if not ok2 then
						break
					end
				end
			end
			table.sort(out, function(a, b)
				if a.here ~= b.here then
					return a.here
				end
				return a.display < b.display
			end)
			if alive then
				setFriends(out)
			end
		end)
		return function()
			alive = false
		end
	end, {})

	local rows: { [string]: any } = {
		L = e("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, f in friends or {} do
		rows["F" .. f.id] = e("Frame", { Size = UDim2.new(1, -8, 0, 72), BackgroundColor3 = T.C.row, BorderSizePixel = 0, LayoutOrder = i }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, T.R.row) }),
			S = e("UIStroke", { Color = T.C.rowStroke, Thickness = 1 }),
			A = e("ImageLabel", { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = T.C.iconSquare, Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", f.id) }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			}),
			N = e(Txt.T, { text = f.display, size = 24, position = UDim2.fromOffset(80, 24), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
			U = e(Txt.T, { text = "@" .. f.name .. (if f.here then "   ·   " .. TXT.giftOnline else ""), size = 16, font = T.Font.Bold, color = if f.here then T.C.online else T.C.textCaps, position = UDim2.fromOffset(80, 50), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
			G = e(Kit.Button, { variant = "blue", size = Vector2.new(140, 52), icon = EcoData.Icon.gift, iconSize = 36, text = TXT.giftSend, textSize = 22, anchorPoint = Vector2.new(1, 0.5), position = UDim2.new(1, -12, 0.5, 0), onClick = function()
				local ec = EcoData.economy()
				if ec then
					ec.purchase(p.offer, f.id)
				end
				p.onClose()
			end }),
		})
	end
	local W, H = 620, math.min(640, p.m.h - 200)
	return e("Frame", { Name = "GiftPicker", Size = UDim2.fromOffset(p.m.w, p.m.h), BackgroundTransparency = 1, ZIndex = 30 }, {
		Dim = e("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, ZIndex = 30, [React.Event.Activated] = p.onClose }),
		Win = e(Kit.Appear, { visible = true, size = UDim2.fromOffset(W, H), anchorPoint = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(p.m.w / 2, p.m.h / 2), zIndex = 31 }, {
			P = e(Kit.Panel, { size = UDim2.fromScale(1, 1) }, {
				I = e("ImageLabel", { Position = UDim2.fromOffset(18, 12), Size = UDim2.fromOffset(72, 72), BackgroundTransparency = 1, Image = EcoData.Icon.gift }),
				T = e(Txt.T, { text = TXT.giftTitle, size = 36, position = UDim2.fromOffset(102, 38), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
				S = e(Txt.T, { text = TXT.giftSub, size = 17, font = T.Font.Medium, color = T.C.textSecondary, position = UDim2.fromOffset(102, 72), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
				X = e(Kit.CloseButton, { onClose = p.onClose, bindKey = false, anchorPoint = Vector2.new(1, 0), position = UDim2.new(1, -14, 0, 14) }),
				List = if friends and #friends > 0
					then e(Kit.Scroll.Frame, { Position = UDim2.fromOffset(18, 104), Size = UDim2.new(1, -30, 1, -120), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.fromOffset(0, #friends * 80), ScrollingDirection = Enum.ScrollingDirection.Y }, rows)
					else e(Txt.T, { text = if friends then TXT.giftNone else "…", size = 24, font = T.Font.Bold, color = T.C.textSecondary, position = UDim2.fromScale(0.5, 0.55), anchor = Vector2.new(0.5, 0.5) }),
			}),
		}),
	})
end

return GiftPicker
