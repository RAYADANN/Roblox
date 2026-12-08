# AGENTS.md — Collapse

Стек и правила — из **roblox-starter**. Жанр: Steal an Egg + Collapse chase.

## Быстрый старт

```sh
rokit install
wally install
zap net.zap
stylua src tests
selene src tests
lune run tests
rojo serve
```

В Studio подключи Rojo к этому `rojo serve` (должен появиться `ReplicatedStorage.Packages`).

## Как писать код

1. `.cursor/rules/template.mdc` — индекс
2. `docs/GAME_ARCHITECTURE.md` — куда класть код
3. Фича: `*Logic` (shared) → test → `*Manager` (server, DI) → Zap → client
4. Сеть — только Zap (`net.zap`). Сырые RemoteEvent запрещены.

## Структура

```
src/shared/data/      CollapseConfig, BrainrotConfig
src/shared/util/      CollapseLogic, BrainrotLogic, Logger
src/shared/net/       NetTypes
src/server/core/      CollapseManager, EggManager, BrainrotManager
src/server/net/       NetServer (zap codegen)
src/client/core/      CollapseFx, CameraShake, CollapseAudio
src/client/net/       NetClient (zap codegen)
tests/                Lune unit tests
```

## Эталоны в этом репо

| Файл | Паттерн |
|------|---------|
| `CollapseLogic` + test | Pure scheduling |
| `BrainrotLogic` + test | Pure AI helpers |
| `CollapseManager` | DI + Signal + Promise + Trove + Zap |
| `init.server` / `init.client` | Boot only |

## Scope

См. `docs/MVP_SLICE.md` и `docs/BACKLOG.md`.
