# Thumbnail Studio

Open `Launch.cmd` to start the local app and open your browser at http://127.0.0.1:4317. The server binds only to this computer. Node.js is already available on this machine; there are no npm dependencies.

1. Browse References, favorite examples, and save notes.
2. Review Concepts and approve directions. Save specific feedback.
3. Return to this chat and ask to generate the first 10 from approved concepts.
4. Review imported images, request revisions, and work toward 25 approved images.
5. Export approved images. Each export is a new folder under `exports/`, with originals and a JSON manifest.

Generation and Roblox Studio capture run through Codex chat. The browser does not independently generate images or control Studio. Approval changes do not automatically notify chat: send a message when ready.

References are read directly from C:\Roblox\References; originals are never changed. Add PNG, JPEG, or WebP files to that folder and use Rescan. Use **Working on** in the sidebar to switch games, or **+ New project** to create one. Each game keeps separate concepts, images, versions, feedback, reference notes and project details. The reference image library, Faces and Bacon-Proportions are shared. New games start empty; provide game details and competitor links in chat to begin research and concepts.

Durable data: the original game stays in `data/project.json`; additional games live in `data/projects/<id>.json`; image files live in `data/images/`. Back up the entire `data` folder. Project switching flushes pending feedback before navigating. Do not edit project JSON files while browser writes are in progress; use the HTTP endpoints.

`GET /api/projects` lists project IDs and names; `POST /api/projects` with `{name}` creates an empty project. Scope project APIs and image URLs using `?projectId=<id>`. Omitting it selects the original `melt-ice-for-pets` project for compatibility. Browser selection is per tab and is included in the URL when switching. For CLI imports set `THUMBNAIL_PROJECT_ID` to the intended project ID. Always check the selected game's identity before generation/import.

Agent import: `node import-image.mjs FILE TITLE CONCEPT_ID PARENT_ID KIND PROMPT_FILE` (last four optional). Importing revisions preserves earlier images and links their versions. Use screenshot as KIND for captures. Final collection includes every approved image, including multiple versions if explicitly approved; reject/reset obsolete approved versions to exclude them.

`GET /api/state` reads the whole project. `GET /api/brief` downloads approved concepts and feedback. `POST /api/import` accepts title, conceptId, parentId, kind, prompt, data (image data URL). `POST /api/review` accepts collection (concepts/images), id, status (pending/approved/rejected/revise), feedback. User approval decisions must come from the user.

Run `node --test tests.mjs` for integration checks against an isolated test database. Tests do not alter the real project.

## Start here in a new chat

1. Read the workspace `AGENTS.md` and `C:/Users/PCZONE.GE/.codex/skills/roblox-thumbnail-studio/SKILL.md`. These contain the user's standing preferences. Use the imagegen skill when generating, and its built-in ChatGPT image generator; no paid API fallback or API key unless explicitly requested.
2. Check `GET http://127.0.0.1:4317/api/health`. If stopped, run `Launch.cmd`, or launch `node server.mjs` from this directory in a hidden background process. Do not launch a second server on the same port.
3. Read `/api/projects`. Determine which game the user selected in **Working on** (the browser URL includes projectId after a switch); don't assume the open Studio place and selected thumbnail project match. Ask only if identity is unclear. The original game ID is `melt-ice-for-pets`, Studio place ID `109366331956139`.
4. Read `/api/state?projectId=THE_ID`. This is the source of truth for concept approvals, image versions, feedback and references. Never infer approval from a generated image or from an earlier assistant's statement. The browser saves reviews but does not notify chat or trigger generation.
5. Inspect the current reference library, selected face images and proportion brief visually. Use actual image inputs, not filenames or text descriptions alone.
6. For new concepts, research the actual game, capture relevant Studio models/environments, add pending briefs, then STOP for user approval. After approval generate the requested number of individual thumbnails, inspect them, and import as pending for review. For revisions use parentId and the exact feedback; never overwrite earlier files or approvals.

## Non-negotiable art direction

- **Do not stylize animals.** Preserve actual Studio model geometry, silhouette, proportions, face, colors, markings and accessories. Pose and presentation may be enhanced without redesigning anatomy.
- Every animal needs a visible **black inner outline plus white outer outline around its own silhouette**, including wings, horns, tails and feet. Outlining the ice or avatar alone is insufficient. Check readability at thumbnail size.
- Use `Faces/1.jpg` through `Faces/11.jpg` actively for every thumbnail, with minimal deviations. Attach the selected face and name it in the prompt. Only invent a new emotion if the library lacks it; derive it minimally from this native Roblox face family.
- `Bacon-Proportions/3.jpg` is the front full-body brief; `2.jpg` is a rear action view; `1.jpg` another action view. Attach appropriate references. Preserve original Bacon head/body ratios, rectangular torso, limb lengths/thickness and normal hands/shoes. No ugly, squat, swollen, oversized-headed or huge-footed caricatures. This means reference Roblox proportions, not photoreal human anatomy.
- Keep backgrounds simple and coherent; preserve strong action, expression and focus. No unsupported rarity odds, timers, income claims, text or UI added by default.

Face index: 1 excited grin; 2 expressive sad; 3 simple worried/sad; 4 sunglasses/helmet (do not transfer accessories unless wanted); 5 subtle confident smile; 6 confident grin; 7 close-up smug grin; 8 strain/effort; 9 sideways confident grin; 10 startled (source is upside-down: orient upright); 11 happy closed-eye laugh. Always inspect rather than relying only on this index.

## Studio capture procedure

- Discover tools and call `list_roblox_studios`; verify the intended place. Call `get_studio_state` before choosing Edit/Client/Server.
- Inspect live `ReplicatedStorage.Shared.Config` for zone names, pet assignments and verified mechanics; don't rely on old thumbnail captions or HUD labels.
- Use `screen_capture` with explicit camera/look-at coordinates. Inspect the returned image. Reposition if scenery obscures the target.
- For stored pets, use temporary anchored clones of exact `ReplicatedStorage.Assets.Pets` models, positioned away from the map. Clean up only the temporary folder after capture; leave original models and game scripts untouched. Do not save/publish staging changes.
- The capture tool can return JPEG bytes despite a PNG-looking filename. Detect magic bytes and use matching MIME/extension on import. HUD overlays and distant staged pets are not part of the model reference; say so in the brief. Retain unmodified captures.
- Import captures with kind `screenshot`. Concept `captureIds` link them to the brief and display previews in its creative-brief section.

## Creating concepts and importing images

`POST /api/concepts?projectId=THE_ID` accepts `{concepts:[...]}`. Each item has a unique id plus title, hook, scene, composition, why, needs, referenceNames (library filenames), and captureIds (existing screenshot IDs). New concepts are always pending. Existing IDs are rejected to protect decisions. Use `/api/review` to save the user's approval/feedback.

`POST /api/import?projectId=THE_ID` accepts `{title,kind,conceptId,parentId,prompt,data}`. `data` is a matching PNG/JPEG/WebP data URL. Use kind thumbnail for generated work or screenshot for Studio captures. A new concept's first output has no parentId; revisions point to the prior image ID and automatically increment version. Assets are copied into data/images and remain grouped into one review card per lineage. The prompt should record face/proportion/model reference filenames and constraints.

Example scoped calls in JavaScript:

```js
const base = 'http://127.0.0.1:4317';
const scope = '?projectId=' + encodeURIComponent(projectId);
const state = await (await fetch(base + '/api/state' + scope)).json();
// Read latest feedback and approval before generating.
await fetch(base + '/api/import' + scope, {
  method: 'POST', headers: {'Content-Type':'application/json'},
  body: JSON.stringify({title, kind:'thumbnail', conceptId, parentId, prompt, data})
});
```

Check HTTP status and response before reporting success. Use scoped URLs even if the user switches projects while a generation is running. Never directly rewrite a live project JSON file. Back up data before server migrations. Tests must use a temporary data directory and a separate port.

## Handoff snapshot — 2026-10-22

- Melt Ice for Pets has ten original thumbnail lineages with V1–V4 preserved (40 thumbnails). V4 uses the user's face/proportion library; review decisions may change, so reread state.
- Shared reference library expanded to 226 images at last scan; it is rescanned on state reads.
- User requested five NEW concepts, one each from **Snowy Meadow, Verdant Vale, Haunted Hollow, Moonspire Citadel, Neon Frost City**, explicitly excluding Aurora Tundra from this batch.
- Concepts c07–c11 were approved. On 2026-10-23, five new V1 thumbnails were imported as pending review: Snow Leopard scale surprise, Moss Bear heavy haul, Nightmare Stag spooky discovery, Spire Drake wing reveal, Neon Kitsune tail reveal. Haunted Hollow includes purple edge effects; Neon Kitsune includes “SO MANY TAILS!” text. Read current feedback before revisions; use each image's parentId to preserve lineage.
- `output/zone-batch-05.json` records the built-in generator prompts, reference paths and final source images. Imported assets are saved in `data/images/`. There are now 45 thumbnails across 15 lineages, plus 15 Studio captures. No image approvals were assigned by the agent.
- Ten linked Studio captures (one environment and one pet per selected zone) are imported. Originals are in `screenshots/zones/zone-1.jpg` through `zone-5.jpg` and matching `pet-N.jpg`. Auxiliary Aurora captures also exist on disk but are excluded from this requested batch.
- `output/zone-concepts-05.json` records briefs and capture IDs; `output/revision-04.json` records the V4 prompts and generated source files. Refer to app state for current statuses.
- Current build actually has six configured zones; display signs sometimes differ from Config names. Live Config maps SnowLeopard=1, MossBear=2, NightmareStag=3, SpireDrake=4, NeonKitsune=5. Source captures are authoritative for model design, including Nightmare Stag's white skull-like face.

The workflow ends each round with the user reviewing. Do not mark images approved yourself or generate the remaining target count merely to reach 25 raw files; the goal is 25 user-approved finals.

### Latest handoff — Halloween batch, 2026-10-23

Concepts c12–c16 were user-approved and five V1 images are imported pending review: cute duo, rope chase, pumpkin ambush, Ghost Pup riding with Kitty alongside, and DAY 1 / DAY 1000 SnowBunny/FrostDragon riding comparison. No ice blocks in this batch. `output/halloween-batch-06.json` records final prompts and generated sources; imported images are in `data/images/`. Total is now 50 thumbnails across 20 lineages. Read current review feedback before proceeding.

Live `Shared.MountConfig` confirms all pet rarities can be forged into mounts. Mounts are resized with back height about 4 studs and receive brown/brass saddles with rarity-colored blankets. New pet and saddle captures are in `screenshots/*-06.jpg`. Temporary capture clones were removed; no game changes were saved or published.

### Latest handoff — Funny animals batch, 2026-10-23

Approved concepts c17–c21 now each have a new V1 thumbnail pending review: Mecha Tiger laser chase, Akira Drake narrow gate, Tome Toad tongue mishap, Chandelier Jelly reading lamp, Twilight Unicorn bunting mishap. Final prompts and sources: `output/funny-batch-07.json`. Model references: `screenshots/*-07.jpg`. Assets are imported into `data/images/`. There are now 55 thumbnails across 25 lineages; this is NOT 25 approved finals. Read current review decisions before revisions. No images were approved by the agent.
