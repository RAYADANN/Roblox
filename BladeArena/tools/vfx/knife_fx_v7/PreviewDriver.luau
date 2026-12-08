-- Копия PreviewDriver витрины Workspace.VFX_Showcase.KnifeFx_v7 (живой — ModuleScript внутри витрины).
-- Каждый запуск превью: свежий Clone KnifeFxV5 (без кэша require) + apply актуальных эффектов v7 на ножи.
local D={} local conns={}
function D.start(show,api)
	local M=require(game:GetService("ReplicatedStorage").shared.vfx.KnifeFxV5:Clone())
	for _,slot in show:GetChildren() do
		local var=slot:GetAttribute("KnifeFxV5")
		if var then for _,k in slot:GetChildren() do if k:IsA("Model") then
			local ok,err=pcall(M.apply,k,var,{lite=k.Name:find("_LOD")~=nil})
			if not ok then warn("[PreviewDriver] apply "..k.Name..": "..tostring(err)) end
			local c=M.run(k) if c then table.insert(conns,c) end
		end end end
	end
	table.insert(conns,game:GetService("RunService").Heartbeat:Connect(function(dt)
		if api and api.alive and not api.alive() then return end
		M.editEmit(show,math.min(dt,0.1))
	end))
end
function D.play(slot,api) end
function D.stop(api) for _,c in conns do c:Disconnect() end table.clear(conns) end
return D
