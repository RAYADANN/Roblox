import json
ROOT='.'
rig=json.load(open('assets/models/ice_rig.json'))
parts=json.load(open('_tmp/3d_ice/parts.json'))
stats=json.load(open('tools/blender/sad_ice_stats.json'))
IDS={"Guardian_Ice":91933179361999,"Pet_Penguin":106292400141429,"Pet_ArcticFox":110773849132301,"Pet_SealPup":120514081507808,
"Pet_SnowOwl":99398772279377,"Pet_IceWolf":102868539009932,"Pet_FrostDragon":119032953897739,"Pedestal_Ice":110803664791303,
"Treadmill":92462314786629,"Lootbox_Ice_Common":133977040071640,"Lootbox_Ice_Rare":82592398143588,"Lootbox_Ice_Epic":106798889116970,
"Lootbox_Ice_Legendary":71409709558280,"Lootbox_Ice_Mythic":71757746389180}
chars={}; props={}
for mid,aid in IDS.items():
    p=parts[mid]
    if mid in rig:
        r=dict(rig[mid]); r['assetId']=aid; r['neon']=p['neon']; chars[mid]=r
    else:
        props[mid]=dict(assetId=aid, parts=p['parts'], neon=p['neon'], bbox=p['bbox'], pts=stats[mid]['pts'])
data=json.dumps(dict(chars=chars,props=props),separators=(',',':'))
json.dump(dict(chars=chars,props=props),open('docs/snapshots/3d_ice_manifest.json','w'),indent=1)
lua=open('_tmp/3d_ice/import_tpl.luau').read().replace('__DATA__',data)
open('tools/studio/import_3d_ice.luau','w').write(lua)
print(len(lua))
