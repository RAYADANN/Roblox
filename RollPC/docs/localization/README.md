# Make a Robot - localization CSV

## Languages (8)
es, pt-br, de, fr, id, tr, ja, ko  (source language: English, en-us).
No locale list exists in the code (Traduction / Textes / LocaleId searched), so the default set was used.
Column headers use Roblox language codes / locale IDs (both are accepted by Creator Hub).

## Files
- `make_a_robot_localization.csv` - the full table: 1125 keys x 8 languages.
- `make_a_robot_localization_part1.csv` (keys 1-1000) and `..._part2.csv` (keys 1001-1125) - the same table split,
  because Creator Hub accepts at most 1,000 added/modified entries per upload (max 2 MB, 10,000 entries per table).

Columns: `Key, Context, Example, Source, es, pt-br, de, fr, id, tr, ja, ko`.

## How the game reads it (Traduction module)
`Traduction` calls `translator:FormatByKey(key, params)` with the Textes `cle` as the **Key**, so Key = Textes `cle`
and Source = the English `source`. `{placeholders}` and `<br />` are kept identical in every language.
Roblox forbids two entries with the same Source AND Context: 52 keys share an English source with an earlier key,
so those rows carry `Context = Key`; all other rows leave Context empty (the capture fallback `Translate(game, source)` still works).
`Example` is left empty (translator notes stay in the Textes module; they are not needed by runtime).
Untranslated on purpose (same text in every language): rarity proper names (Cracked ... Flatline), gear/set/title names,
"Proving Grounds", "Admin Abuse", "Reactor Titan", unit suffixes (K, M, Qa...).
Keys in `Textes.ROBOT_RESKIN` are currently forced to English by Traduction until the new table is live; after upload,
remove them from `ROBOT_RESKIN` so translations are used.

## Upload steps
1. Creator Hub (create.roblox.com) -> Creations -> **Make a Robot** (group **J-inx Games**) -> Localization.
2. Open the **Table Management** tab (Translations section) and, if the cloud table is empty, add the language columns:
   the 8 languages above must be added under Supported Languages first (Localization -> Languages -> Add language).
3. Click **Upload CSV**, choose `make_a_robot_localization_part1.csv`, **Confirm**.
4. Upload `make_a_robot_localization_part2.csv` the same way, **Confirm**.
   (Existing entries are updated; rows missing from a CSV are never deleted.)
5. Check Localization -> Translations: filter by language, no "Missing"/"Automatic" for the 1125 keys.

## Enable automatic language detection
Creator Hub -> Make a Robot -> Localization -> **Settings** tab:
1. Turn on "Use Roblox localization / Automatically translate in-experience" (translation of experience content).
2. Make sure each of the 8 languages is **enabled** (published) in the Languages list.
3. Roblox then serves each player the language of their Roblox account/device automatically
   (`GetTranslatorForPlayerAsync` in Traduction returns that locale; `Traduction.Langue()` reads it).
4. Test in Studio: Game Settings -> Localization -> "Preview language" / Test with the Locale emulator, then Play.
Publish the experience after changing the table or the settings.
