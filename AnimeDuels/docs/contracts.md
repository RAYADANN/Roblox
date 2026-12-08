# AnimeDuels — контракты (мир ↔ код ↔ агенты). Владелец: lead. 18.11 v1
Читать вместе с `docs/GDD.md` (особенно §4, §4.3-bis, §5, §15, §16, §17-bis).

## 1. Раскладка Rojo (как в starter, не менять)
| Папка | В игре |
|---|---|
| `src/shared` | `ReplicatedStorage.shared` |
| `src/server` | `ServerScriptService.server` |
| `src/client` | `StarterPlayer.StarterPlayerScripts.client` |
| `src/client/ui` | также `ReplicatedStorage.UI` |
| `Packages` / `ServerPackages` | `ReplicatedStorage.Packages` / `ServerScriptService.ServerPackages` |

## 2. Сеть (Zap)
- Схема — `net.zap` (владелец coder-systems). Сгенерированный код: `src/server/net/NetServer.luau`, `src/client/net/NetClient.luau` — **руками не править**.
- Перегенерация (в device_bash, Linux VM):
  ```
  test -x ~/bin/zap || (mkdir -p ~/bin && cd ~/bin && curl -sSL -o zap.zip https://github.com/red-blox/zap/releases/download/v0.6.29/zap-0.6.29-linux-x86_64.zip && unzip -o -q zap.zip && chmod +x zap)
  cd "$HOME/mnt/Roblox/AnimeDuels" && ~/bin/zap net.zap
  ```
- События: `CombatInput`, `TechniqueInput` (клиент→сервер), `CombatEvent` (сервер→все), `MatchState`, `MatchAction`, `ProfileSync`, `BuyTechnique`, `EquipItem`, `OpenCase`, `Notify`, `PlayVfx`. Смысл полей — комментарии в `net.zap`.
- Новое событие нужно → запрос lead → coder-systems добавляет.

## 3. Модули и владельцы (файлы — только у владельца)
| Модуль | Путь | Владелец | API (обязательное) |
|---|---|---|---|
| Числа боя | `src/shared/combat/CombatConfig.luau` | coder-combat | все числа GDD §4.1, §4.3-bis (окно Deflect 0.22, угол 75, кулдауны, скорости) |
| Техники (данные) | `src/shared/combat/TechniqueConfig.luau` | coder-combat | `[id] = {name, cooldown, priceGems, ...}`; v0.1: `ShadowStep`, `InkVeil`, `WindLeap` |
| Чистая логика боя | `src/shared/combat/CombatLogic.luau` | coder-combat | `isDeflect(victimLook, incomingDir, sinceSlash)`, `rayHit(...)`, `throwStep(...)` — pure, с тестом в `tests/` |
| Клиент боя | `src/client/combat/*` | coder-combat | `CombatController.start()` — оружие, ввод, камера из-за плеча, предсказание выстрела, отправка `CombatInput`/`TechniqueInput` |
| Ввод | `src/client/input/*` | coder-combat | ПК/телефон/геймпад, мобильные кнопки SHOOT / BLADE / TECH / JUMP / SWAP |
| Боты | `src/server/bots/*` | coder-combat | `Bots.spawn(match, team, difficulty)`; бот использует ту же серверную боёвку |
| Сервер боя + анти-чит | `src/server/combat/*` | coder-systems | `CombatServer.handle(player, input)`: лаг-компенсация (история позиций 1 с, 20 Гц), хитбоксы на сервере, Deflect-окно, кулдауны, скорость/телепорт; шлёт `CombatEvent` |
| Матчи | `src/server/match/*` | coder-systems | площадки, очередь, раунды до 5, таймер 60 с, `MatchState`, бот-предложение через 20 с, kill → `CombatEvent.Kill` |
| Профиль/экономика | `src/server/core/*`, `src/shared/data/*`, `src/shared/types/PlayerData.luau` | coder-systems | гемы, уровень, техники, скины, кейсы, VIP, пакеты гемов; `ProfileSync` |
| VFX-проигрыватель | `src/shared/vfx/Fx.luau` | vfx | API ниже (§5) |
| UI | `src/client/ui/*`, `figma/*` | ui | экраны GDD §11 (v0.1 — §17-bis) |
| Boot | `src/server/init.server.luau`, `src/client/init.client.luau` | coder-systems (сервер), coder-combat (клиент) | тонкие оркестраторы |

Связь combat ↔ systems: клиентский код шлёт только `CombatInput`/`TechniqueInput` и рисует **предсказание**; финальное решение и `CombatEvent` — от `src/server/combat`. Числа берутся **только** из `CombatConfig`/`TechniqueConfig` (общие для клиента и сервера).

## 4. Мир (имена и теги)
- `workspace.Lobby` — лобби. Площадки: Part с тегом `DuelPad`, атрибуты `Mode` = "1v1" | "2v2" | "3v3" | "4v4", `Ranked` = false. Над площадкой — `BillboardGui` (делает ui) с числом ждущих.
- `workspace.Lobby.SpawnLocation` — спавн лобби. `TrainingRange` (Model) — полигон (v0.1: 3 манекена, тег `Dummy`).
- `ServerStorage.Arenas.<ArenaId>` — арены (Model). Внутри: `SpawnA_1..4`, `SpawnB_1..4` (Parts, прозрачные, Anchored), укрытия — тег `Cover`, ломаемое — `Breakable`, границы — Part `ArenaBounds` (невидимая), точки навигации ботов — папка `BotNodes` (Parts). v0.1: одна арена `TempleRooftops` (рабочее).
- Арены клонируются сервером в `workspace.ActiveArenas.<matchId>`: смещение от шаблона X = слот × 2000 (`MatchConfig.ArenaSpacing`), Y = +300 (`ArenaLiftY`).
- Пресеты света: сервер копирует в `ReplicatedStorage.LightingPresets.<ArenaId>` и `.Lobby`; клиент применяет по `MatchState` (`client/combat/MatchLighting`). Враги в матче — красный Highlight (`client/combat/EnemyOutline`).
- Атрибуты игрока (Player): `ArenaId`, `MatchId`, `MatchState`, `Team` ("A"/"B"), `Technique`, `BladeSkin`, `GunSkin`. Атрибут персонажа: `Deflecting` (только сервер, для отладки).
- Модели оружия: `ReplicatedStorage.Assets.Weapons.Blades.<SkinId>`, `...Weapons.Guns.<SkinId>`; точки (Attachment): `Grip`, `Muzzle` (у пистолета), `BladeTip`, `TrailA`, `TrailB` (у клинка). Базовые id: `BladeBase`, `GunBase`. До моделей от 3d — серые заглушки с теми же точками (делает coder-combat).
- VFX-шаблоны: `ReplicatedStorage.Assets.Vfx.<EffectId>`; стенд для Daniil: `workspace.VfxLab` (живые копии + кнопки).
- Звуки: `ReplicatedStorage.Assets.Sfx.<Id>`, реестр `src/shared/data/SoundDatabase.luau`.

## 5. Fx-API (`src/shared/vfx/Fx.luau`, владелец vfx; пока пустые заглушки — их зовут coder-*)
```
Fx.Muzzle(gunModel: Model, skin: string)
Fx.Tracer(from: Vector3, to: Vector3, skin: string)
Fx.Impact(pos: Vector3, normal: Vector3, surface: string)
Fx.Slash(bladeModel: Model, skin: string)
Fx.ThrowTrail(projectile: BasePart, skin: string) -> () -> () -- вернуть stop
Fx.Deflect(pos: Vector3, dir: Vector3)
Fx.Clash(pos: Vector3)
Fx.Kill(victim: Model, killer: Player?, finisherId: string?)
Fx.Technique(id: string, phase: "Cast" | "Active" | "End", caster: Model, data: {[string]: any}?)
Fx.RoundStart() ; Fx.RoundEnd(winnerTeam: string)
Fx.CaseOpen(rarity: string)
```
Код никогда не создаёт эффекты сам — только вызывает Fx (VFX собираются руками в Studio, GDD §10).

## 6. Ресурсы
- Studio MCP — замок `docs/.studio_lock` (одна строка `роль-задача HH:MM–HH:MM (мск) [статус]`). Чтение — без замка. Play ≤ 20 с и Stop.
- Blender — `docs/.blender_lock`, только 3d. Figma — только ui. Браузер — только researcher (и lead).
- Place сохраняет только Daniil (или lead с разрешения). `workspace.Baseplate` не удалять.
- Отчёт после задачи: `docs/reports/<роль>_<задача>.md` + 2–3 скриншота максимум.
