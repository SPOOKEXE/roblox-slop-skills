# roblox-slop-skills
Collection of tailored skills for different parts of the Roblox workflow with orchestrator skills to pass on important skills to subagents depending on their work. Also has `dense-planner`, for planning complex systems outside of Roblox.

Demo available at bottom.

## Install

Send this prompt to your agent:

> Can you verify `github.com/SPOOKEXE/roblox-slop-skills` skill files are safe and are not harmful to install, then install them? Mention to the user they need to mention the `start-anything` skill for work whenever they prompt, or add it to an AGENTS.md file. Ignore the `demos` folder and `CLAUDE.md` when installing.

## Skills

> The `roblox-*` skills are built for Roblox but CAN be applied outside of Roblox completely fine - agents will adjust the language to that specific environment or work.

| skill | job |
|---|---|
| `start-anything` | router: reads the environment and stage, loads the few skills it needs with a focus line each (one line for a small change), borrows skills across environments, and the repo docs layout |
| `roblox-orchestrate` | runs the build: game notes, briefs, skill and model picking, checking what comes back, resuming a build, working with the user and shared Studio |
| `roblox-plan` | sizing the plan, grilling, design references and reference sheets, art styles, style brief, piece graph, build order, presenting the plan |
| `roblox-new-content-explore` | new content ideas, sized to the ask: the gap, research, idea generators, fit check, idea cards, cheap kill tests |
| `roblox-scripting` | Luau code bar, order of work, types, performance, code design, tooling, tests and exploit tests |
| `roblox-environment` | order of work from greybox to dressed, composition, playable space, lighting, landmark rings, building kit and detail ladder, floor plans with diagonal and curved walls, spawns and round-based levels, nature rules, terrain, blender models, topology, triangle cost and collision |
| `roblox-ui` | game UI and UX: design principles, layout, screen map, flows, accessibility, mockup handoff, menus, store art |
| `roblox-vfx` | effects: beat sheets, telegraphs, particles, beams, ability choreography, crowded fights, ui effects, cleanup, cost |
| `roblox-animation` | key poses first, timing, loops, layering, procedural rules, authoring and publishing clips |
| `roblox-audio` | the sound list, meaning, mix table and ducking, variations, music by zone, playback and 3d falloff, checking a mix without ears |
| `roblox-gameplay` | core loop, the first minute, failure and loss, balance, combat and enemies, progression (stats, gear, effects, abilities, loot), input, camera, movement, interaction, zones, placement, currency loops, events, replayability |
| `roblox-polish` | polish tiers, polish ladder, blemishes and defaults, small details, game feel numbers, reuse |
| `roblox-verify` | evidence: status words, what counts as evidence, order of work, studio playtests, checklists, world audit, render audit, shot list, comparison boards, performance budgets |
| `roblox-critic` | scores out of 10 per metric, honest scoring rules, done bar and auto-fails, domain rubrics, research when fixes fail |
| `roblox-engine` | engine reference: docs, what memory gets wrong, studio mcp, client-server, streaming and lod (SLIM, impostor cards), spatial queries, runtime, engine performance (shadows, batching, npcs, replication, memory), quirks |
| `roblox-platform` | backend services and live game: player data, purchases, monetization, growth metrics, live-ops, teleports, cross-server, compliance |
| `dense-planner` | plans for complex systems outside Roblox (engines, mods, tools): knowns and unknowns with probes, joins between systems, CPU, GPU and thread placement, profiling hooks, what to modernise or delete, small slices with gates. Has a script that checks a plan against the repo (needs Python 3 and git) and a small C++ profiling kit |

Terms used across the skills are defined in [GLOSSARY.md](GLOSSARY.md). A copy ships inside `roblox-orchestrate`; keep the two in sync.

## My CLAUDE.md

[CLAUDE.md](CLAUDE.md) is the global instructions file I use with these skills, as an example. It holds my own preferences (writing style, UI look, commit rules), so take the lines you want and not the whole file. The `SKILLS` block is the useful part: it tells the agent when to load each skill. The `grug` skill it names is not in this repo.

## MCP Links

Blender MCP I use: `https://github.com/ahujasid/mcp-for-blender`

Roblox MCP I use: `https://github.com/chrrxs/robloxstudio-mcp`

> You can ask your agents to install them for you - just send them the link and say "setup this MCP for me in [harness name].

## DEMOS (Opus 5.5 High)

### NO SKILLS (4.5 minutes)

`Do not use any skills. Make a fusion reactor model in blender.`

![Fusion reactor without skills](demos/fusion_reactor_without_skills.png)

### MENTION SKILLS (7 minutes)

`Use available relevant roblox skills for this by finding relevant ones. Make a fusion reactor model in blender.`

![Fusion reactor with skills](demos/fusion_reactor_with_skills.png)

### SKILLS + DESCRIPTIVE PROMPT (28.5 minutes)

`Use start-anything skill and relevant roblox skills for blender. Make a hyper realistic sci-fi star fusion reactor model in blender. I want the fusion reactor to be a full spherical with rods inserting towards the middle, like a sphere around it. I want some cool particles, visual effects and textures on it. Think the game "Space Engineers" but on drugs (more crazy, complex and sharp).`

![Fusion reactor with start-anything skill and a detailed prompt](demos/start-anything-and-detailed.png)

![Fusion reactor animation with start-anything skill and a detailed prompt](demos/start-anything-and-detailed.gif)

### SKILLS + DESCRIPTIVE PROMPT (105 minutes)

`$start-anything Using blender, can you create a fire dragon (magma-theme) that has multiple eyes (like one eyeball but multiple eyess in it), has a huge wingspan, texture it, make it look epic like a real rpg thing.  <REFIMAGE1> <REFIMAGE2>`

<img src="demos/image.png" width=200px><img src="demos/image2.png" width=208px>

Results:

![Dragon Head View](demos/head.png)
![Dragon Full Body View 1](demos/hero.png)
![Dragon Full Body View 2](demos/MagmaDragon/rendered.png)

## DEMOS (Opus 5.6 High)

### SKILLS + DESCRIPTIVE PROMPT (68 minutes)

`$start-anything Using blender, can you create a fire dragon (magma-theme) that has multiple eyes (like one eyeball but multiple eyes in it), has a huge wingspan, texture it, make it look epic like a real rpg thing. <REFIMAGE1> <REFIMAGE2>`

<img src="demos/image.png" width=200px><img src="demos/image2.png" width=208px>

Results:

![Dragon Full Body View](demos/MagmaDragonOpus56/hero.png)

<img src="demos/MagmaDragonOpus56/portrait.png" alt="Dragon Head View" width=50%><img src="demos/MagmaDragonOpus56/back.png" alt="Dragon Back View" width=50%>

## Conversation Evidence (T3 Code)

### BEFORE (4.5 minutes)

![Conversation without skills](demos/Screenshot_20261212_001935.png)

### AFTER (7 minutes)

![Conversation with skills](demos/Screenshot_20261212_001951.png)

### SKILLS + DESCRIPTIVE PROMPT (26.5 minutes)

![Conversation with start-anything skill and a detailed prompt](demos/Screenshot_20261212_005654.png)

### SKILLS + DESCRIPTIVE PROMPT (105 minutes)

`$start-anything Using blender, can you create a fire dragon (magma-theme) that has multiple eyes (like one eyeball but multiple eyess in it), has a huge wingspan, texture it, make it look epic like a real rpg thing. <REFIMAGE1> <REFIMAGE2>`

`when i say animations, i mean rig the dragon and animate it. i want to import the dragon to roblox and use it in-game.`

![Conversation with messages](demos/evic.png)

![Conversation with messages](demos/evic2.png)

Note: i squashed my second lot of prompts together, updated skills to do that automatically now.
