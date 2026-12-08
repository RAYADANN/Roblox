-- E: 4 витрины (клоны витрин Lobby_v2.ArenaTarget: пьедестал, пад, лучи, свет, логотип) по дуге между подиумом и
-- порталом, скины с эффектами; LobbyScene подменяет заглушку на нож по SkinPath и крутит его.
local src = store.ArenaTarget.Showcases
local sc = hub:FindFirstChild("Showcases")
if sc then sc:Destroy() end
sc = Instance.new("Model"); sc.Name = "Showcases"; sc.Parent = hub
local list = {
	{ "Showcase_Dragon", "Dragon@Toxic", "TOXIC", Vector3.new(-25, 0, -21) },
	{ "Showcase_Tanto", "Kunai@Galaxy", "GALAXY", Vector3.new(-14, 0, -33) },
	{ "Showcase_RoyalStiletto", "RoyalStiletto@Phoenix", "PHOENIX", Vector3.new(14, 0, -33) },
	{ "Showcase_Hunter", "Hunter@Vampire", "VAMPIRE", Vector3.new(25, 0, -21) },
}
local out = {}
for _, e in list do
	local m = src:FindFirstChild(e[1]):Clone()
	local piv = m:GetPivot()
	local rot = piv - piv.Position
	local floorY = 1500 -- v2 и v3 стоят на полу y=1500
	local lift = piv.Position.Y - floorY
	local pos = (O * CFrame.new(e[4])).Position + Vector3.new(0, lift, 0)
	local d = (O.Position + Vector3.new(0, 0, 10)) - pos
	local yaw = math.atan2(d.X, d.Z)
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * rot)
	for _, x in m:GetDescendants() do
		if x:IsA("Model") and x:GetAttribute("SkinPath") then
			x:SetAttribute("SkinPath", e[2])
		elseif x:IsA("TextLabel") then
			table.insert(out, e[1] .. " text: " .. x.Text)
			if x.Text:upper() == x.Text and #x.Text > 3 and not x.Text:find("SKIN") then
				x.Text = e[3]
			end
		end
	end
	m.Parent = sc
end
return table.concat(out, "\n")
