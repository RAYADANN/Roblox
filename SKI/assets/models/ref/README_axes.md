# Эталон R15 — оси, масштаб, экспорт (3d-rig, 15.11.2026)

Манекен: `ref_r15.blend`, коллекция `REF_R15_20261115` (body / attachments / clouds). Данные: `assets/ref_rig/r15_ref.json`. Сборка: `ref_r15_build.py` (exec с `G={"ROOT": r"C:\Projects\Roblox\SKI"}`, затем `build()`).

## Оси (единое правило студии, как в Bike)
- 1 BU = 1 stud. Blender Z вверх. **Перед персонажа = +Y Blender.** HumanoidRootPart в начале координат.
- Roblox → Blender: `B = (x, −z, y)`.  Blender → Roblox: `R = (x, z, −y)`. Поворот, не зеркало (det = +1).
- Левая рука R15 (Roblox x = −1.5) лежит на x = −1.5 и в Blender.
- Вид «Front» (Numpad 1) смотрит в спину персонажа; лицо — Ctrl+Numpad 1 (Back).

## Экспорт FBX
`bpy.ops.export_scene.fbx(use_selection=True, object_types={"MESH"}, apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y", mesh_smooth_type="FACE", bake_space_transform=False, use_triangles=True)`
- С `axis_forward="-Z"` (дефолт) Roblox поворачивает модель на 180° вокруг вертикали (урок Snowboard 10.11) — не использовать.
- Пустышки (Empty) из FBX в Roblox не переносятся: точки крепления задаются Attachment по числам ниже.

## Посадка Accessory (жёсткий, Handle = MeshPart)
1. Модель вещи строится на манекене в мировых координатах (относительно HatAttachment / NeckAttachment / ...).
2. Перед экспортом меш делится на коэффициент AddAccessory **вокруг точки крепления** (Roblox X/Y/Z → Blender X/Z/Y):
   - Head (Hat/Hair/FaceFront/FaceCenter): k = (0.968866, 0.982608, 0.968866)
   - UpperTorso (Neck/BodyFront/BodyBack/Collar): k = (0.971604, 1.061270, 1.004000)
   - LowerTorso (Waist*): k = (0.995706, 1.001400, 1.004000); RightHand (Grip): k = (0.984267, 1.052190, 1.028267)
   (k = Size/MeshSize части тела; Roblox умножает и Handle.Size, и Attachment.Position на k.)
3. Origin объекта = центр bbox. В Studio: `Handle.Size` = bbox (Roblox-оси), `Attachment.Position` = `Att_world − bbox_center`, переведённое в Roblox-оси `(x, z, −y)`.
