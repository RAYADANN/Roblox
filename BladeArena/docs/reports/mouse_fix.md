# mouse_fix (30.11, coder-mouse)

Баг: в лобби пропадал курсор.
Причина: LookInput.setMouseLocked(true) ставит LockCenter + MouseIconEnabled=false, а LookInput.consume каждый кадр
повторно ставит LockCenter. Захват приходил в лобби от FirstPersonCamera.start, ArenaBridge.syncMouse (итоги/голосование/смерть
-> при смене фазы setMouseLocked(true)) и LoadoutController.close -> LobbyClient.applyMode их не перебивал надолго.

Фикс:
- camera/LookInput.luau: wantLocked + forceFree; setMouseForceFree(bool); эффективный захват = wantLocked and not forceFree;
  запросы захвата в лобби запоминаются и применяются при выходе из лобби. Во время ПКМ-орбиты (LockCurrentPosition) не сбрасывается.
- camera/FirstPersonCamera.luau: экспорт setMouseForceFree.
- lobby/LobbyClient.luau: applyMode -> Camera.setMouseForceFree(lobby); followCamera: вне ПКМ принудительно Default + MouseIconEnabled=true.
Поведение: лобби — курсор виден/свободен, ПКМ-зажим = орбита (LockCurrentPosition), после отпускания Default. Матч — LockCenter как раньше.

Проверка Play (Studio Blade Arena): лобби beh=Default icon=true; play -> LockCenter icon=false; lobby -> Default icon=true. Ошибок нет.
Копии: tools/coder_mouse/_old_*. Place не сохранён.
