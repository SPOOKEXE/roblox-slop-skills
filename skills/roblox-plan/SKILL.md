---
name: roblox-plan
description: Plan a Roblox game, system or map before it is built. Use when starting any Roblox feature, when the user gives a design reference (an image, a game, a named asset, a style) to expand into a reference sheet, when no art style is fixed yet, or when an idea must be grilled into decisions, a style brief and a dependency graph of solvable pieces.
---

# roblox-plan

planning ends with three things written into the **game notes**, and the user's yes: the decisions (`decisions.md`), the **style brief** (`style-brief.md`) and the piece graph (`pieces.md`).

side files:
- [references.md](references.md): read whenever a reference appears (an image, a video, a game, a named asset, a mockup, "like X"), from the user or gathered yourself. the steps that turn it into a **reference sheet**, and the index of worked examples.
- [art-styles.md](art-styles.md): read when writing the style brief with no style fixed, or when the user names a style. the style families and their rules.

## size the plan

match the plan to the ask, then run the steps at that size.

| the ask | grill | references and style | pieces | build order |
|---|---|---|---|---|
| a whole game | the core loop and its numbers first, then every system | full style brief | every system, the **slice** first | design order, then tracer bullets |
| one system or feature in a planned game | that system and its landmark ring | read the existing brief, add only what is new | the system's pieces | tracer bullet |
| one piece (a prop, a screen, an effect) | the open decisions on the piece, often one round | its reference sheet | one row, blockers checked | none: straight to the polish ladder |

a game with no written core loop gets the whole-game plan first, however small the ask. content planned on an unclear loop is remade.

## 1. grill the plan

grilling works as a design tree: every decision branches into the decisions that hang off it. each round:
- grill the **frontier**: every open decision whose parent decisions are already settled.
- facts (what services exist, what the place already has, how an api behaves) you look up yourself, with `roblox-engine` and the docs.
- decisions (gameplay, style, ui flow, scope) go to the user as numbered questions, each with your recommended answer and one line of why. at most five per round, the ones that unblock the most first. the user can answer "1 yes, 3 no, rest fine".
- a question a sketch answers better (layout, a floor plan, a hud) is asked as a request for the sketch.
- expand each answer (below), which opens the next frontier.
- write each settled decision into `decisions.md` with its reason, marked decided by the user or assumed (your default, not yet confirmed).

done when the frontier is empty: every branch visited, every decision in `decisions.md`, and every assumed one listed for the user in step 5. nothing is decided silently.

### what counts as written

a plan is its written decisions, not its headings.
- a sentence with a blank, "...", "tbd" or "in various ways" is an open decision. it goes to the frontier as a question with a recommended answer.
- the loop and unlock sentences carry numbers. "after 3 quests the shop opens, at level 5 the forge" is written. "after some quests they unlock menus" is a template still waiting for its answers.
- a heading with nothing under it is a `backlog.md` row, not a planned system.
- each system is listed once, in `pieces.md`. a second list (an ideas table beside the mechanics list) drifts from the first.
- the same estimate on every row means nothing was sized. size comes from breaking down to solvable pieces and counting blockers (step 3), never from hours typed beside a title.
- a link, a screenshot or "like game X" with no note is not yet a reference. each gets its keep and change lines ([references.md](references.md)) or leaves the plan.

### expanding a system

for every system, answer what, how, where, who and why, then expand each answer. example, "make a gun system":
- what: client side, server side, the communication between them.
- how: the server holds bullet data and validates every shot. the client does gun visuals, animations and shoot requests. remotes are the bridge. the feel needs weighted animations, sounds and muzzle flashes, so expand across visuals, audio, code and physics.
- where: client in StarterPlayerScripts, server in ServerScriptService, shared modules and remotes in ReplicatedStorage.
- who: the player drives the client, the server owns truth, RemoteEvents connect them.
- why: players need an interface, the server needs an interface, and a bridge connects them.

then expand again:
- what does the server track, and what do bullets do?
- how is the code structured: ecs, a projectile module that handles any projectile, a gun and equip system?
- which visuals does each client draw for itself and for others?
- how is each part verified: server prints and dumps, client screenshots, automated remote tests?
- what debug output is needed first, and what gets cleaned up once each part works?

### plan essentials

for any system:
- before rewriting a system, measure why the old one fails and write the causes down with numbers (e.g. "1 of 5 chained inputs landed"). plan against those causes.
- write an authority table: each piece of state or motion, and which side simulates it and which side has the final say (e.g. the client runs its own attack timeline and hit sweep, the server validates and owns npc physics and every consequence).
- list what is out of scope for this pass and what is deliberately left out, and where each would slot in later.
- say when the player first meets the system, and which shared owners it reads or writes (the wallet, the inventory, the stat pipeline, the save). a system that touches five owners is planned after them.
- a new content kind is an existing kind plus a field (a boss is an enemy with a boss id), not a parallel pipeline.
- the first build is a stub that proves the data shape end to end (a boss that only uses the basic attack), before any features.
- name the riskiest unknown (is it fun, does it hold frame rate, can the engine do it) and what would prove it. the first build goes through it.
- record hard rules the user states ("always dark here", "no hand-holding") as **standing rules** in `decisions.md`, not as chat.
- new ideas during a slice go to `backlog.md`, not into the current plan (`roblox-orchestrate` process.md).

for a whole game:
- write the constraints first, in `decisions.md`: who builds and how many hours a week, the budget, the target devices, the audience, a date if there is one. the plan is sized against them, and a plan larger than its constraints is cut before it is grilled.
- write three **pillars**, each as a choice of one thing over another ("cosmetics over paid power", "short sessions over long grinds"). every system serves at least one. a system that breaks one (a paid attack-speed boost under the first) is changed, or the pillar is rewritten with the user; either way the result is a line in `decisions.md`.
- count the systems. the slice holds the core loop and at most three supporting systems, and everything else waits in `backlog.md` with the loop step it would feed. a list of sixty systems is a backlog.
- write the unlock schedule: for every system and menu, what opens it (a level, a quest, a zone) and the minute of play that falls at, in the `opens at` column of `systems.md`. the first session opens about three, one at a time, each when the player has a use for it.
- draw the place map: which content shares the open world and which is its own place or reserved server (a dungeon, a raid, a match), and how a party arrives together (`roblox-platform` cross-server.md). the save shape and the travel flow hang off it.
- write the core loop before any world: what the player does each minute, each session and each week, the target playtime per stage, and the player count per server. map size, plot count, travel times and pacing are derived from these. agents left without a target guess pacing short.
- lock scale once, early: a standard character, the largest vehicle and the movement speeds go into the first greybox, and travel time between key places is set in seconds. every later rescale throws away placed work.
- the first slice is one **zone** with the loop playable in greybox. art, props, biomes and weather wait until the user has played it.
- lock the game's nouns early in `words.md`: currencies, rarity tiers, zone names. an agent with no list invents its own ("suns" next to coins).
- pick the player motivations it serves and plan the retention systems (onboarding, dailies, quests, events, social) now, not after launch (`roblox-gameplay` replayability.md).
- plan the paid catalogue with the loop: which loop step each pass or product attaches to, the entry price, the anchor, and one repeatable product (`roblox-platform` monetization.md).
- when the plan needs new content (what to add, an update, a gap in the loop), explore it with `roblox-new-content-explore` first; its accepted idea cards come back here as pieces.

### the design lenses

run every system through these lenses. each domain skill has the full version.

| lens | scripting | ui | animation | audio | gameplay |
|---|---|---|---|---|---|
| depth layers | core / service / adapter | hud / world / menus | primary / secondary / tertiary | sfx / ambience / music | seconds / minutes / days |
| one focal point | one main job per module | one main thing per screen | one key pose | one lead sound | one core loop |
| leading lines | one-way data flow | guide to the next action | anticipation | sound cues | pull to the next goal |
| rhythm | same module shape | same spacing scale | shared cadence | tempo follows pacing | tension and rest |
| every light has a source | logged causes | numbers from server state | motion has a cause | sound has a source | visible causes |
| warm against cool | hot vs cold paths | one accent color | fast vs slow | loud vs quiet | tense vs safe |
| landmark ring | supporting systems | supporting states | transitions, cancels | layered events | supporting features |
| edges hold detail | boundaries | empty/error states | blends | fades, ducking | edge players |
| clusters of mixed size | varied module depth | varied element size | big and small motion | big and small sounds | varied waves and drops |
| nature rules | config-driven | layout objects | procedural rules | reactive rules | world-state rules |
| level of development locks facts | interfaces first | flow first | key poses first | event list first | core loop first |

the **landmark ring** matters most when expanding: a core system arrives with its supporting systems planned. a gun system brings ammo, reload, hit validation, hit feedback, killfeed, stats, shop entries and debug commands. a car system brings lights, doors, horn, engine sounds, gears (manual and automatic), damage and config for all of them. think past the obvious list.

## 2. design references

every reference the user gives (an image, a game, a named asset, a style) is expanded into a written **reference sheet** before anything is built: researched, broken into concrete details, judged good and bad, and changed by the user's ask. read [references.md](references.md) whenever a reference appears. the expansion is what makes the result consistent with the reference.

getting references, in this order:
- ask the user for pictures of the design or theme they want.
- for layout, ask for a top-down sketch with a color legend (red is roads, orange is the shop). it beats any description.
- for a hero building, ask for (or draw) a top-down floor plan with rooms named by function, or a labelled cutaway. reference-examples image21 to image26 show plans with L shapes, bays, diagonal and curved walls.
- for structures and props, a real-world reference ("a normal road bridge with low fences", "a pickup like a full-size truck, unbranded") beats mood words, and metaphors get built literally. the result carries no brand names or trademarks.
- search for reference images, and look at other work in the session to see what style is wanted.
- with none of those, pick a design that fits the concept and theme the user describes (dark, horror, scary: gothic, zombie apocalypse, haunted house, or dirty and gritty), say which you picked, and build around the idea.

when looking at references, name what makes them work (depth layers, focal point, light sources, color accents, edge detail) with the `roblox-environment` terms, so the build copies the ideas, not the exact image. the style rules from each reference sheet join the style brief.

no style fixed yet, or a named style: [art-styles.md](art-styles.md) has the style families and their rules.

done = `style-brief.md` written before any visual building:
- theme, era, palette, materials, lighting mood
- detail level (stylised vs realistic)
- ui style (fonts, shapes, textures, icon style, how much ui lives in the world vs on screen)
- one memorable thing: the detail a player would describe to a friend
- the references used, each with its reference sheet in `references/`

## 3. break it into pieces

- take the high level idea and break it into steps, then break those into steps.
- write each **piece** down with what blocks it (the pieces that must be done first).
- the build frontier is every piece whose blockers are all done. those can start now, in parallel.

keep breaking down until every piece is a **solvable piece**:
- one domain (scripting, building, modeling, ui, animation, audio, vfx, or gameplay)
- fits in one agent session
- can be checked alone, with its own done criteria and **shot list**
- its done is one sentence a critic could check

a piece that fails any of these gets broken down again.

examples:
- "zombie apocalypse city": city -> districts (downtown, suburbs, military checkpoint) -> street blocks -> facade kit, prop kit, wrecked vehicles, ground (roads, cracks, puddles), lighting mood. a wrecked car -> body, smashed glass, rust and blood decals, open door, flat tire. "wrecked car" is solvable. "zombie city" is not.
- ui: ui -> theme module + shared components -> screens (hud, inventory, shop, menus) -> each screen's states and transitions. a shared button with all its states is solvable. "the shop ui" is not.
- car system for a city rp game: car chassis standard (blocked by nothing), car models that fit the chassis (blocked by the standard), multiplayer chassis code (blocked by the standard). the standard is the only frontier piece at the start. once it is done, models and code run in parallel.

standards come first in the graph: a size grid, a chassis, a rig, a theme module, a save shape. everything built on a standard is blocked by it, so nothing is built twice.

give each piece a **polish tier** (see `roblox-polish`).

done = `pieces.md` lists every piece with its domain, blockers, polish tier and status, every piece is solvable, and the graph has no cycle and at least one piece with no blockers.

## 4. build order

build **tracer bullets** first: the thinnest path that works end to end (click -> remote -> server check -> state change -> client visual), verified in studio. the first one runs through the riskiest unknown from step 1, so a dead end costs a day, not the project. then widen one feature at a time, verifying each before the next. a working thin system beats a wide one that has never run.

repeat until every piece meets its done bar:
- build
- verify
- polish

done = the plan names the tracer bullet (or the slice, for a whole game) and the pieces it runs through, in `pieces.md`.

### design order

a whole game moves through five stages in order. they overlap, but the emphasis follows this order, and polish never saves a broken foundation (reference-examples image27):
1. foundation: the core loop and its tension, "why is this fun?". ugly greybox is fine; the first slice.
2. frame: structure, session length, content kinds, number ranges, exchange rates, in config. learn fast with radical changes (double or halve a value) in playtests, not small tweaks.
3. rooms: each content kind and its identity, as rows in config with ratings (great, good, ok, bad). new kinds come from `roblox-new-content-explore`.
4. wiring: balance and pacing (`roblox-gameplay` balance.md). find dominant strategies; keep the fun ones and give them answers, fix the degenerate ones.
5. paint: names from `words.md`, clear text, flavor, the polish ladder (`roblox-polish`).

explore widely early and narrow before making content at volume: a hundred items made while the loop still changes are a hundred items to remake. when unsure which stage the game is in, ask "if I spent the next four hours on one question about this game, what would it be?". the question names the stage.

## 5. present the plan

show the user the plan before anything is dispatched, short enough to read in two minutes:
- the core loop or the system in three lines, the pillars and constraints for a whole game, and what is out of scope.
- the style brief's theme, palette and one memorable thing, with the references.
- the pieces table, the tracer bullet or slice, and what the user will be asked to play first.
- every assumed decision, as numbered lines the user can overrule.

done when the user agrees, or changes it and the notes are updated to match. building starts from the notes, never from the chat.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/reference-sheet.md](artifacts/reference-sheet.md): the reference sheet template, with a worked ice sword: expansion, good and bad, the delta, the one-paragraph spec
- [artifacts/reference-examples/](artifacts/reference-examples/): twenty-nine worked expansions, `imageN.png` with its sheet in `imageN.txt`, listed in [references.md](references.md): renders and diagrams, game and tool ui, scenes and biomes, mesh topology, triangulation and collision cost, lighting before and after, building detail, floor plans with diagonal and curved walls, a cutaway concept, the design order
- [artifacts/plan-example.md](artifacts/plan-example.md): a finished plan for a door system: decisions, lenses, pieces, tracer bullet
