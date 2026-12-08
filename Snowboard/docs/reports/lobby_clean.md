# lobby_clean (ui, 12.11)
- PodiumPlates.luau: W_STUDS 13->6.5, W_PX 24->12, H_STUDS 6->3, H_PX 14->7, RANK1_LIFT 6->3, GAP 1.2->0.8 (стиль не менялся).
- LobbyInteract.luau: табличка над зоной строится только если у зоны есть атрибут Product (PREMIUM, Secret Case). Zone_Locker/Shop/Daily/Boards - без табличек. Полы-коврики не тронуты.
- workspace.Lobby.Showcase (витрина BOARDS): удалено 5 BillboardGui PriceSign: SignAnchor (заголовок BOARDS) + Item_Glacier/Thunder/Phoenix/Dragon.
- Снимок удалённого: ServerStorage._Snapshots.billboards_before (5 клонов).
- Lobby.Huts: BillboardGui нет - нечего удалять. PremiumBoards и DropLane (DROP IN) не тронуты.
- luau-compile: оба файла OK; Rojo синкает (Source в Studio = диск).
- Play не запускал, кадр lobby_clean.jpg не снят (screen_capture нестабилен). Place не сохранён.
