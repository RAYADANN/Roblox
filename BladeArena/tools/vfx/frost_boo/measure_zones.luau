-- vfx-frostboo: замер зон-эмиттеров по НАСТОЯЩЕЙ геометрии ножа (Edit, execute_luau). EditableMesh → 2500 точек по площади
-- граней (body-space, studs) → k-means → эллипсоиды {x,y,z, sx,sy,sz(=2σ·1.7), n}. Результат вставлен в FrostBooFx.luau (таблица Z).
local AS = game:GetService("AssetService")
local rng = Random.new(7)
local function samples(part, body, n)
 local em = AS:CreateEditableMeshAsync(Content.fromUri(part.MeshId))
 local mn, mx = Vector3.new(1e9,1e9,1e9), Vector3.new(-1e9,-1e9,-1e9)
 for _, v in em:GetVertices() do local p = em:GetPosition(v); mn = mn:Min(p); mx = mx:Max(p) end
 local sc = part.Size / (mx - mn); local cen = (mx+mn)/2
 local tris, tot = {}, 0
 for _, f in em:GetFaces() do local vs = em:GetFaceVertices(f)
  local a,b,c = em:GetPosition(vs[1]), em:GetPosition(vs[2]), em:GetPosition(vs[3])
  a,b,c = (a-cen)*sc,(b-cen)*sc,(c-cen)*sc
  local ar = (b-a):Cross(c-a).Magnitude/2; tot += ar; table.insert(tris,{a,b,c,tot}) end
 local pts = {}
 for i=1,n do local x = rng:NextNumber()*tot
  local lo, hi = 1, #tris
  while lo < hi do local m = (lo+hi)//2; if tris[m][4] < x then lo = m+1 else hi = m end end
  local t = tris[lo]; local u, v = rng:NextNumber(), rng:NextNumber(); if u+v>1 then u,v=1-u,1-v end
  table.insert(pts, body.CFrame:PointToObjectSpace(part.CFrame:PointToWorldSpace(t[1] + (t[2]-t[1])*u + (t[3]-t[1])*v)))
 end
 em:Destroy(); return pts
end
local function kmeans(pts, k)
 table.sort(pts, function(a,b) return a.Z<b.Z end)
 local c = {}; for i=1,k do c[i] = pts[math.floor((i-0.5)/k*#pts)+1] end
 local asg = {}
 for it=1,12 do
  local s, cnt = {}, {}
  for i=1,k do s[i]=Vector3.zero; cnt[i]=0 end
  for j,p in pts do local bi, bd = 1, 1e9; for i=1,k do local d=(p-c[i]).Magnitude; if d<bd then bd=d; bi=i end end; asg[j]=bi; s[bi]+=p; cnt[bi]+=1 end
  for i=1,k do if cnt[i]>0 then c[i]=s[i]/cnt[i] end end
 end
 local res = {}
 for i=1,k do local sq, n = Vector3.zero, 0
  for j,p in pts do if asg[j]==i then local d=p-c[i]; sq += d*d; n+=1 end end
  if n > 3 then table.insert(res, {c[i], Vector3.new(math.sqrt(sq.X/n),math.sqrt(sq.Y/n),math.sqrt(sq.Z/n))*2*1.7, n}) end
 end
 table.sort(res, function(a,b) return a[1].Z<b[1].Z end)
 return res
end
local out = {}
for _, spec in { {"SlotF1", {Body=14, Glow=14, Shards_Glow=3, Eye_Gem=1}}, {"SlotB1", {Body=14, Glow=12, Gem=2}} } do
 local body = workspace.VFX_Showcase.FrostBoo_v1[spec[1]].Knife.Body
 for pn, k in spec[2] do
  local part = pn == "Body" and body or body:FindFirstChild(pn)
  local t = {}
  for _, r in kmeans(samples(part, body, 2500), k) do table.insert(t, string.format("{%.3f,%.3f,%.3f, %.3f,%.3f,%.3f}", r[1].X,r[1].Y,r[1].Z, math.max(r[2].X,0.06),math.max(r[2].Y,0.06),math.max(r[2].Z,0.06))) end
  table.insert(out, spec[1].."."..pn.." = {"..table.concat(t, ",").."}")
  task.wait()
 end
end
return table.concat(out, "\n")
