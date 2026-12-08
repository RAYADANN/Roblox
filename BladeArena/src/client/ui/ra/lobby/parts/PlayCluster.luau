--!strict
-- B1. Низ-центр: белая подсказка «Press to play!» с хвостиком, большая зелёная Play (44), слева оранжевая кнопка-геймпад
-- (режимы: пока один — Free for all), справа круглая аватарка игрока и тёмно-фиолетовый «+» (пригласить друга).
-- Идл главной кнопки: пробегающий блик + мягкий пульс подсказки (раз в 3 с) — только у Play.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Kit = require(script.Parent.Parent.Parent.kit)
local LobbyConfig = require(script.Parent.Parent.LobbyConfig)
local Txt = require(script.Parent.Txt)
local e = React.createElement
local T = Kit.Tokens
local M = Kit.Motion

local PLAY_W, PLAY_H, SIDE = 364, 92, 92 -- RA 01 (кадр 1009): Play 340×86, геймпад 84×86 → ×1080/1009

export type Props = { position: UDim2, pending: boolean, onPlay: () -> () }

local function Tooltip()
	local bob, bobM = M.useMotor(0)
	React.useEffect(function()
		local alive = true
		task.spawn(function()
			while alive do
				M.to(bobM, 1, 0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut) -- ui-fix4: Sine InOut
				task.wait(0.35)
				M.to(bobM, 0, 0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut) -- ui-fix4: Sine InOut
				task.wait(2.6)
			end
		end)
		return function()
			alive = false
		end
	end, {})
	return e("Frame", {
		Name = "Tooltip",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = bob:map(function(b: number)
			return UDim2.new(0.5, 0, 0, -18 - 5 * b)
		end),
		Size = UDim2.fromOffset(176, 44),
		BackgroundColor3 = T.C.white,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		T = e(Txt.T, { text = LobbyConfig.Text.pressToPlay, size = 20, font = T.Font.Bold, color = Color3.new(0, 0, 0), box = UDim2.fromScale(1, 1) }),
		-- хвостик вниз: квадрат 14 под 45°, половина спрятана под плашкой
		Tail = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 1, 0),
			Size = UDim2.fromOffset(14, 14),
			Rotation = 45,
			BackgroundColor3 = T.C.white,
			BorderSizePixel = 0,
			ZIndex = 0,
		}),
	})
end

local function Modes(p: { onClose: () -> () })
	return e("Frame", {
		Name = "Modes",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 0, -14),
		Size = UDim2.fromOffset(260, 104),
		BackgroundColor3 = T.C.panel,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		H = e(Txt.T, {
			text = LobbyConfig.Text.modes,
			size = 14,
			font = T.Font.Bold,
			color = T.C.textCaps,
			box = UDim2.fromOffset(220, 20),
			position = UDim2.fromOffset(16, 10),
			align = Enum.TextXAlignment.Left,
			z = 5,
		}),
		Row = e("TextButton", {
			Position = UDim2.fromOffset(10, 36),
			Size = UDim2.fromOffset(240, 56),
			BackgroundColor3 = T.C.white,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			ZIndex = 5,
			[React.Event.Activated] = p.onClose,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			I = e("ImageLabel", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Image = T.Icon.knife, ZIndex = 6 }),
			T = e(Txt.T, {
				text = LobbyConfig.Text.ffa,
				size = 19,
				color = T.C.textDark,
				box = UDim2.fromOffset(170, 56),
				position = UDim2.fromOffset(60, 0),
				align = Enum.TextXAlignment.Left,
				z = 6,
			}),
			Bar = e("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, 0),
				Size = UDim2.fromOffset(40, 4),
				BackgroundColor3 = T.C.tabBar,
				BorderSizePixel = 0,
				ZIndex = 6,
			}),
		}),
	})
end

local function PlayCluster(props: Props)
	local modesOpen, setModesOpen = React.useState(false)
	local player = Players.LocalPlayer
	local uid = if player then player.UserId else 0
	local avatar = if uid > 0 then `rbxthumb://type=AvatarHeadShot&id={uid}&w=150&h=150` else ""
	return e("Frame", {
		Name = "PlayCluster",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = props.position,
		Size = UDim2.fromOffset(PLAY_W, PLAY_H),
		BackgroundTransparency = 1,
	}, {
		Tip = e(Tooltip),
		Play = e(Kit.Button, {
			variant = if props.pending then "grey" else "green",
			size = Vector2.new(PLAY_W, PLAY_H),
			text = LobbyConfig.Text.play,
			textSize = 50, -- RA: прописная 26 px из 1009 (Builder Sans: прописная = 0,56 кегля)
			shine = true,
			idleSweep = Kit.Motion.D.idleSweep, -- идл главной кнопки: блик-свип раз в 3 с (+ на hover, как у всех больших кнопок)
			hoverScale = 1.06,
			onClick = props.onPlay,
		}),
		Modes = e("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(0, -16, 0, 0),
			Size = UDim2.fromOffset(SIDE, SIDE),
			BackgroundTransparency = 1,
		}, {
			B = e(Kit.Button, {
				variant = "orange",
				size = Vector2.new(SIDE, SIDE),
				icon = T.Icon.gamepad,
				iconSize = 64,
				onClick = function()
					setModesOpen(not modesOpen)
				end,
			}),
			Pop = if modesOpen
				then e(Modes, {
					onClose = function()
						setModesOpen(false)
					end,
				})
				else nil,
		}),
		Avatar = e("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(1, 20, 0.5, -2),
			Size = UDim2.fromOffset(66, 66), -- RA: аватар 62
			BackgroundColor3 = T.hex("#1A1C22"),
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			S = e("UIStroke", { Color = T.C.white, Thickness = 2.5 }),
			I = e("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = avatar }, {
				C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			}),
		}),
		Invite = e("TextButton", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(1, 93, 0.5, -2),
			Size = UDim2.fromOffset(62, 62), -- RA: «+» 58
			BackgroundColor3 = T.hex("#3A1E4A"),
			AutoButtonColor = true,
			Text = "",
			BorderSizePixel = 0,
			[React.Event.Activated] = function()
				if player then
					pcall(function()
						SocialService:PromptGameInvite(player)
					end)
				end
			end,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			T = e(Txt.T, { text = "+", size = 30, box = UDim2.fromScale(1, 1) }),
		}),
	})
end

return PlayCluster
