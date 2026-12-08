R = r"C:\Projects\Roblox\Kart\assets\cases\v2\wip\\"
clear_scene(); MATS.clear()
a = finalize('SkillCase', chest_A('SkillCase'))
setup_render((900, 900)); camera()
render(R + "skill_A.png"); ta = a['tris']
clear_scene(); MATS.clear()
b = finalize('SkillCase', chest_B('SkillCase'))
setup_render((900, 900)); camera(target=(0, 0, 1.3))
render(R + "skill_B.png")
result = {"A": ta, "B": b['tris']}
