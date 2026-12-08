import sys, os, re
root = sys.argv[1]
def P(rel): return os.path.join(root, rel)
def edit(rel, pairs):
    p = P(rel); s = open(p, encoding='utf-8').read()
    for old, new in pairs:
        n = s.count(old)
        if n != 1:
            print("FAIL", rel, n, repr(old[:70])); sys.exit(1)
        s = s.replace(old, new)
    open(p, 'w', encoding='utf-8', newline='').write(s)
    print("ok", rel)

# DataService: AnalyticsV2 field, template, migration
edit("src/server/Services/DataService.luau", [
 ("\tAnalyticsOnb: number,\n}",
  "\tAnalyticsOnb: number,\n"
  "\t-- analytics v2 (19.11): Mask — маска отправленных шагов онбординга v2 (бит n-1 = шаг n, Analytics/Config.Onboarding);\n"
  "\t-- Sessions — число входов (1 = первая сессия → Leave New); RunBase — Stats.Runs в момент TutorialDone (RunNEnd).\n"
  "\t-- AnalyticsOnb (v1) больше не используется. Миграция: нет поля → у кого были заезды / TutorialDone — всё пройдено.\n"
  "\tAnalyticsV2: { Mask: number, Sessions: number, RunBase: number },\n}"),
 ("\tAnalyticsOnb = 0,\n} :: Data",
  "\tAnalyticsOnb = 0,\n\tAnalyticsV2 = { Mask = 0, Sessions = 0, RunBase = 0 },\n} :: Data"),
 ("\t\td.AnalyticsOnb = if runs > 0 then 0xFFFF else 0\n\tend\n",
  "\t\td.AnalyticsOnb = if runs > 0 then 0xFFFF else 0\n\tend\n"
  "\t-- analytics v2 (19.11): до Reconcile и до OfferStart (OfferStart > 0 = уже был вход после 11.11)\n"
  "\tif type(d.AnalyticsV2) ~= \"table\" then\n"
  "\t\tlocal runs = if type(d.Stats) == \"table\" then tonumber(d.Stats.Runs) or 0 else 0\n"
  "\t\tlocal veteran = runs > 0 or d.TutorialDone == true\n"
  "\t\tlocal seen = veteran or (tonumber(d.OfferStart) or 0) > 0\n"
  "\t\td.AnalyticsV2 = { Mask = if veteran then 0xFFFFFFFF else 0, Sessions = if seen then 1 else 0, RunBase = 0 }\n"
  "\tend\n"),
 ("\t\td.CasePity = {}\n\t\td.PurchaseHistory = history\n",
  "\t\td.CasePity = {}\n\t\td.AnalyticsV2 = { Mask = 0, Sessions = 1, RunBase = 0 }\n\t\td.PurchaseHistory = history\n"),
])

# RunManager: RunEnd for cancelled runs
edit("src/server/Services/RunManager.luau", [
 ("\tprint((\"[Run] cancel %s run %d: %s\"):format(player.Name, run.Id, why))\n",
  "\tprint((\"[Run] cancel %s run %d: %s\"):format(player.Name, run.Id, why))\n"
  "\tAnalytics.RunCancelled(player, why) -- analytics v2: RunEnd Reason (Lobby/Replay/Timeout/Reset)\n"),
])

# Loading: LoadingStage = Cutscene at flyover start
edit("src/first/Loading/init.client.luau", [
 ("\tFlyover.Start()\n\toverlay = Overlay.new(",
  "\tplayer:SetAttribute(\"LoadingStage\", \"Cutscene\") -- analytics v2: 2D-экран ушёл (онбординг LoadingDone, Leave Where)\n"
  "\tFlyover.Start()\n\toverlay = Overlay.new("),
])

# client Analytics: Where sender (own limiter in AnalyticsWhere, bypasses Send's gap/limit)
edit("src/client/Analytics.luau", [
 ("local function windowStore(): any",
  "-- v2: «где игрок» (AnalyticsWhere) — мимо RepeatGap / MaxPerWindow Send: у AnalyticsWhere свой лимит,\n"
  "-- а A → B → A за секунду должно дойти (иначе Leave покажет B).\n"
  "function Analytics.Where(w: string)\n"
  "\tlocal ok, err = pcall(function()\n"
  "\t\tNet.AnalyticsClient.Fire({ kind = \"Where\" :: any, a = string.sub(w, 1, 32), b = \"\" })\n"
  "\tend)\n"
  "\tif not ok then\n"
  "\t\twarn(\"[Analytics] where failed: \" .. tostring(err))\n"
  "\tend\n"
  "end\n\n"
  "local function windowStore(): any"),
])

# Onboarding UI: no more onboarding steps from spotlight taps; SKIP → custom Skip (Guide, step)
edit("src/client/ui/onboarding/Onboarding.luau", [
 ("-- Analytics: onboarding steps UiPlayTap / UiStartPick / UiGo (server Analytics/Config.Onboarding 17–19) via\n-- Client.Analytics.Send(\"Tutorial\", <name>) (no Zap change).",
  "-- Analytics v2 (19.11): the spotlight taps are no longer onboarding steps (not every player sees the spotlight —\n"
  "-- the funnel uses PlayOpen / Go from the real actions); SKIP → Client.Analytics.Send(\"Skip\", \"Guide\", <step id>)."),
 ("\t\tlocal name = C.Steps[i].analytics\n\t\tif not sent[name] then\n\t\t\tsent[name] = true\n\t\t\tif Analytics and Analytics.Send then\n\t\t\t\tAnalytics.Send(\"Tutorial\", name)\n\t\t\tend\n\t\tend\n",
  "\t\tsent[C.Steps[i].id] = true\n"),
 ("\t\t\tlog(\"skip at step\", step)\n",
  "\t\t\tlog(\"skip at step\", step)\n"
  "\t\t\tif Analytics and Analytics.Send and C.Steps[step] then\n"
  "\t\t\t\tAnalytics.Send(\"Skip\", \"Guide\", C.Steps[step].id) -- analytics v2\n"
  "\t\t\tend\n"),
])

# net.zap: kinds Where, Skip
edit("net.zap", [
 ("kind: enum { Device, Loading, Spawned, Window, WindowClose, Tab, CaseContents, CaseReveal, Tutorial, Trick, Crash, Prompt, Setting },",
  "kind: enum { Device, Loading, Spawned, Window, WindowClose, Tab, CaseContents, CaseReveal, Tutorial, Trick, Crash, Prompt, Setting, Where, Skip },"),
])
print("all done")
