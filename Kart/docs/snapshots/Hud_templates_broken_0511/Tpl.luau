--!nonstrict
-- Tpl (client, ui, 05.11): the HUD look lives in the PLACE, not in code. Daniil edits the templates by hand in Studio:
--   StarterGui.KartHUD / KartDeath / KartPodium (copied to PlayerGui), ReplicatedStorage.UI.TargetLock_Template.
-- Code only finds instances by name, clones *_Template and changes data (Text, Image, Visible, dynamic colours).
-- Rebuild / restore the templates: tools/hud_templates_build.luau (Studio Edit) or docs/ui_templates_backup_0511.txt.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tpl = {}

-- PlayerGui copy of StarterGui.<name> (the engine copies it on spawn; if it is late, clone it ourselves)
function Tpl.Screen(name: string): ScreenGui
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local g = pg:FindFirstChild(name) or pg:WaitForChild(name, 6)
	if not g then
		local src = StarterGui:FindFirstChild(name) or StarterGui:WaitForChild(name, 4)
		if not src then
			error(("[Hud] StarterGui.%s template is missing (rebuild: tools/hud_templates_build.luau)"):format(name))
		end
		g = src:Clone()
		g.Parent = pg
	end
	-- one copy only: a late engine copy (character spawn after our fallback clone) would draw a second HUD.
	-- Deferred: destroying a child inside ChildAdded fails silently while the engine is still parenting it.
	local function drop(c: Instance)
		if c ~= g and c.Name == name then
			task.defer(function()
				if c.Parent then
					c:Destroy()
				end
			end)
		end
	end
	for _, c in pg:GetChildren() do
		drop(c)
	end
	pg.ChildAdded:Connect(drop)
	return g
end

function Tpl.UI(name: string): Instance
	return ReplicatedStorage:WaitForChild("UI"):WaitForChild(name)
end

-- Find(root, "Top.Timer.Label"): a loud error names the missing template part instead of a silent nil
function Tpl.Find(root: Instance, path: string): any
	local node = root
	for part in string.gmatch(path, "[^%.]+") do
		local n = node:FindFirstChild(part)
		if not n then
			error(("[Hud] template part missing: %s.%s"):format(node:GetFullName(), part), 2)
		end
		node = n
	end
	return node
end

-- clone of a *_Template: same parent, name without the suffix, visible
function Tpl.Clone(template: GuiObject, parent: Instance?, name: string?): any
	local c = template:Clone()
	c.Name = name or (template.Name:gsub("_Template$", ""))
	c.Visible = true
	c.Parent = parent or template.Parent
	return c
end

-- attribute set on the template by Daniil (or the builder), else the default
function Tpl.Attr(inst: Instance, key: string, default: any): any
	local v = inst:GetAttribute(key)
	if v == nil then
		return default
	end
	return v
end

-- the template's own value of a property, remembered before the code first changes it (restore = Daniil's value)
local base = setmetatable({}, { __mode = "k" })
function Tpl.Base(inst: Instance, prop: string): any
	local t = base[inst]
	if not t then
		t = {}
		base[inst] = t
	end
	if t[prop] == nil then
		t[prop] = (inst :: any)[prop]
	end
	return t[prop]
end

-- title with a drop shadow (holder with Shadow + Main): the shadow follows the main text
function Tpl.TitleSync(holder: Instance): TextLabel
	local main = Tpl.Find(holder, "Main")
	local sh = holder:FindFirstChild("Shadow")
	if sh then
		sh.Text = main.Text
		main:GetPropertyChangedSignal("Text"):Connect(function()
			sh.Text = main.Text
		end)
	end
	return main
end

return Tpl
