--!strict
-- Этап 5 UI: короткое уведомление сверху по центру (под валютой): итог покупки, подарок отправлен/получен, ошибки.
-- Появление — пружина pop + fade (Motion), держится 2,6 с, уход — Quint In.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local M = Kit.Motion
local EcoData = require(script.Parent.EcoData)
local Canvas = require(script.Parent.Parent.lobby.Canvas)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local e = React.createElement
local TXT = EcoData.Text

local REASONS = {
	owned = "You already own this",
	soldOut = "Sold out",
	notConfigured = "Not available yet",
	busy = "Please wait…",
	failed = "Purchase failed",
	notFriend = "You can only gift friends",
	gems = "Not enough gems",
	coins = "Not enough coins",
}

local function EcoToast(_p: {})
	local msg, setMsg = React.useState(nil :: { text: string, color: Color3?, id: number }?)
	local a, aM = M.useMotor(0)
	local sc, scM = M.useMotor(1)
	React.useEffect(function()
		local seq = 0
		local function show(text: string, color: Color3?)
			seq += 1
			local my = seq
			setMsg({ text = text, color = color, id = my })
			M.to(aM, 1, M.D.pageIn)
			M.springFrom(scM, 0.8, 1, "pop")
			task.delay(2.6, function()
				if seq == my then
					M.to(aM, 0, M.D.pageOut, M.Curve.exit[1], M.Curve.exit[2])
				end
			end)
		end
		local conns = {}
		table.insert(conns, EcoData.Toast:Connect(function(t)
			show(t.text, t.color)
		end))
		local ec = EcoData.economy()
		if ec then
			table.insert(conns, ec.Result:Connect(function(r)
				if r.action == "purchase" then
					if r.ok then
						EcoData.sfx("ui_toast", 1.2)
						show(TXT.thanks, T.C.positiveHi)
					else
						show(REASONS[r.reason or "failed"] or TXT.failed, T.C.negative)
					end
				elseif r.action == "gift" then
					if r.ok then
						local who = "your friend"
						if r.giftTo then
							local ok, name = pcall(function()
								return game:GetService("Players"):GetNameFromUserIdAsync(r.giftTo)
							end)
							if ok and name then
								who = name
							end
						end
						EcoData.sfx("ui_toast", 1.2)
						show(string.format(TXT.giftSent, who), T.C.positiveHi)
					else
						show(REASONS[r.reason or "failed"] or TXT.failed, T.C.negative)
					end
				end
			end))
			table.insert(conns, ec.GiftReceived:Connect(function(g)
				EcoData.sfx("ui_toast", 1.3)
				show(string.format(TXT.giftFrom, g.fromName), T.C.coinText)
			end))
		end
		return function()
			for _, c in conns do
				c:Disconnect()
			end
		end
	end, {})
	if not msg then
		return nil
	end
	return e(Canvas, {
		zIndex = 60,
		render = function(m: any)
			return {
				Toast = e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = a:map(function(v: number)
						return UDim2.fromOffset(m.w / 2, 120 - 12 * (1 - v))
					end),
					Size = UDim2.fromOffset(0, 52),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = T.C.panel,
					BackgroundTransparency = a:map(function(v: number)
						return 1 - 0.92 * v
					end),
					BorderSizePixel = 0,
				}, {
					S = e("UIScale", { Scale = sc }),
					C = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
					St = e("UIStroke", { Color = msg.color or T.C.white, Thickness = 2, Transparency = a:map(function(v: number)
						return 1 - v
					end) }),
					Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24) }),
					T = e(Txt.T, { text = msg.text, size = 24, color = msg.color or T.C.white, position = UDim2.fromScale(0, 0.5), anchor = Vector2.new(0, 0.5), transparency = a:map(function(v: number)
						return 1 - v
					end) }),
				}),
			}
		end,
	})
end

return EcoToast
