S = "C:\\Projects\\Roblox\\Kart\\assets\\cases\\v2\\src\\"
exec(open(S + "job_manifest.py").read(), globals()); r1 = result
exec(open(S + "job_export.py").read(), globals()); result = dict(parts=r1, tris=result)
