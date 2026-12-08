R = "C:\\Projects\\Roblox\\Kart\\assets\\cases\\v2\\wip\\"
import math
res = {}
for n in ('SkillCase', 'EffectCase', 'CarCase', 'DemonicCase'):
    clear_scene(); MATS.clear()
    a = finalize(n, chest_A(n)); res[n] = a['tris']
    setup_render((900, 900)); camera(target=(0, 0, 1.9), dist=12.5)
    render(R + n + "_A.png")
    if n in ('SkillCase', 'DemonicCase'):
        a['Lid'].rotation_euler.x = math.radians(-105)
        render(R + n + "_open.png")
clear_scene(); MATS.clear()
b = finalize('SkillCase', chest_B('SkillCase')); res['B'] = b['tris']
setup_render((900, 900)); camera(target=(0, 0, 1.9), dist=12.5)
render(R + "SkillCase_B.png")
result = res
