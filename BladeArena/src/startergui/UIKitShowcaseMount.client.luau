--!strict
-- StarterGui.UIKit_Showcase.Mount — монтирует витрину RA UI-кита (этап 1 UI v4) по требованию.
-- Включение: атрибут LocalPlayer «UIKitShowcase» = true, ScreenGui.Enabled = true, либо F8 в Studio.
-- Монтирование ленивое: пока витрину не открыли, React-дерево не создаётся.
-- Источник: src/startergui/UIKitShowcaseMount.client.luau (Rojo: default.project.json → StarterGui).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local gui = script.Parent :: ScreenGui
local player = Players.LocalPlayer

local React: any = nil
local root: any = nil
local Showcase: any = nil
local open = false
local closeToken = 0
-- Пока витрина открыта, остальные ScreenGui игрока скрыты (как страницы меню RA прячут HUD).
local hidden: { ScreenGui } = {}

local function hideOthers(v: boolean)
	if v then
		for _, g in player.PlayerGui:GetChildren() do
			if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
				g.Enabled = false
				table.insert(hidden, g)
			end
		end
	else
		for _, g in hidden do
			if g.Parent then
				g.Enabled = true
			end
		end
		table.clear(hidden)
	end
end

local function render()
	if not root then
		local Packages = ReplicatedStorage:WaitForChild("Packages")
		React = require(Packages:WaitForChild("React"))
		local ReactRoblox = require(Packages:WaitForChild("ReactRoblox"))
		Showcase = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("ra"):WaitForChild("showcase"):WaitForChild("Showcase"))
		-- отдельный контейнер: createRoot очищает детей контейнера (иначе удалит этот скрипт)
		local host = Instance.new("Folder")
		host.Name = "ReactRoot"
		host.Parent = gui
		root = ReactRoblox.createRoot(host)
	end
	root:render(React.createElement(Showcase, {
		open = open,
		onClose = function()
			player:SetAttribute("UIKitShowcase", false)
		end,
	}))
end

local function setOpen(v: boolean)
	if v == open then
		return
	end
	open = v
	closeToken += 1
	if v then
		gui.Enabled = true
		hideOthers(true)
		render()
	elseif root then
		hideOthers(false)
		render()
		local token = closeToken
		task.delay(0.3, function()
			if token == closeToken and not open then
				gui.Enabled = false
			end
		end)
	else
		gui.Enabled = false
	end
end

player:GetAttributeChangedSignal("UIKitShowcase"):Connect(function()
	setOpen(player:GetAttribute("UIKitShowcase") == true)
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled and not open then
		player:SetAttribute("UIKitShowcase", true)
	end
end)
if RunService:IsStudio() then
	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.F8 then
			player:SetAttribute("UIKitShowcase", not (player:GetAttribute("UIKitShowcase") == true))
		end
	end)
end
if player:GetAttribute("UIKitShowcase") == true or gui.Enabled then
	open = false
	setOpen(true)
end
