# routes

tables for picking a route. a skill named here may not be installed: check the session's skill list, and leave out what is missing.

## environment signals

| environment | signals |
|---|---|
| Roblox | `*.project.json` (Rojo), `wally.toml`, `rokit.toml` or `aftman.toml`, `.luau` files, `selene.toml`, `.rbxl` / `.rbxlx`, Studio MCP tools in the session, `docs/game/` notes |
| Blender | `.blend` files, Blender MCP tools, asks about meshes, rigs, uvs, modifiers, bakes |
| custom engine | `CMakeLists.txt` or similar, engine module folders each with their own `AGENTS.md`, a roadmap with versions |
| Unity / Godot / Unreal | `Assets/` and `ProjectSettings/` / `project.godot` / `.uproject` |
| web | `package.json` with a ui framework, `index.html`, a dev server script |
| docs and skills | `skills/*/SKILL.md`, a glossary, mostly markdown |
| design only | no code yet: a pitch, a design doc, a question about a game idea |

several can be true at once: a Roblox game with Blender models is both. route the environment the current piece lives in.

## Roblox: by stage

| stage | primary | supporting |
|---|---|---|
| explore | `roblox-new-content-explore` | `roblox-gameplay` (replayability.md), `roblox-platform` (growth.md) |
| plan | `roblox-plan` (references.md when a reference is given, art-styles.md when no style is fixed) | grilling, `roblox-gameplay` for loops and balance targets |
| build | the domain skill (table below) | `roblox-scripting` for any code, `roblox-polish` for the ladder step |
| verify | `roblox-verify` (playtest.md, the checklists.md sections for the piece) | the domain skill's done section |
| critique | `roblox-critic` | its rubric for the domain |
| polish | `roblox-polish` (feel.md for anything the player triggers) | the domain skill |
| ship and live | `roblox-platform` | `roblox-verify` (backend checks) |

a whole game, or work spanning several domains: `roblox-orchestrate` is primary, and its "picking skills" list maps each piece's domain to skills.

## Roblox: by domain (build stage)

| domain | primary | reference on demand |
|---|---|---|
| code, systems | `roblox-scripting` | `roblox-engine` |
| gameplay systems, numbers | `roblox-gameplay` (balance.md for any number a player feels) | `roblox-scripting`, `roblox-engine` |
| combat, enemies | `roblox-gameplay` (combat.md) | `roblox-polish` (feel.md), `roblox-vfx`, `roblox-animation` |
| stats, levels, gear, status effects, abilities, loot tables | `roblox-gameplay` (progression.md, with balance.md) | `roblox-platform` (data.md), `roblox-ui` (flows.md) |
| saving, selling, teleports, live-ops | `roblox-platform` | `roblox-engine` |
| maps, terrain, lighting | `roblox-environment` (terrain.md, levels.md) | `roblox-engine` (streaming.md, performance.md) |
| buildings, interiors | `roblox-environment` (buildings.md) | `roblox-plan` reference-examples |
| models | `roblox-environment` (the blender section, modeling.md) | `roblox-engine` (meshes) |
| ui, store art | `roblox-ui` | `roblox-vfx` (ui-effects.md) |
| effects | `roblox-vfx` | `roblox-animation`, `roblox-audio` |
| animation | `roblox-animation` (authoring.md to make or publish a clip) | `roblox-engine` |
| sound | `roblox-audio` (playback.md) | `roblox-engine` |

## general skills by stage

for any environment, when installed:

| stage | skills |
|---|---|
| explore | research, prototype |
| plan | grilling, domain-modeling, codebase-design |
| build | tdd; diagnosing-bugs when something is broken or slow |
| verify | the repo's own test and check commands |
| critique | code-review, security-review |
| ship | pr |
| docs and skills | writing-for-agents, domain-modeling (glossary) |

## borrowing across environments

the Roblox skills hold much that is not about Roblox. keep the rules about players, eyes, ears, code design and process. drop the rules that exist because of a Roblox api, limit or policy.

| the work | borrow | focus line |
|---|---|---|
| a Blender model for any engine | `roblox-environment`, `roblox-polish`, `roblox-critic`, `roblox-plan` references.md | the blender section, modeling.md, the polish ladder, the modeling rubric, reference sheets. skip Studio, terrain and Roblox import limits, unless the model goes to Roblox |
| gameplay in another engine | `roblox-gameplay`, `roblox-new-content-explore` | principles, the first minute, combat.md, progression.md, balance.md, zones and context, currency-loop.md, replayability.md. skip remotes, Luau and the Roblox server model |
| effects in another engine | `roblox-vfx` | beat sheets, choreography.md, layering and budgets. skip ParticleEmitter properties |
| animation in another engine | `roblox-animation` | order of work, poses, timing, loops, layering. skip Animator, priorities and authoring.md |
| sound in another engine | `roblox-audio` | the sound list, meaning, the mix table, variations, music by zone. skip SoundGroup api and playback.md |
| a web or engine ui | `roblox-ui` | design.md, accessibility.md, flows.md, screen-space.md, the states list. skip UDim2, layout objects, Roblox safe areas and CoreGui |
| level art in another engine | `roblox-environment`, `roblox-verify` | order of work, composition, lighting, landmark rings, playable space, buildings.md, levels.md, the shot list and the world audit's checks. skip terrain voxels and the MCP |
| a custom engine that mirrors Roblox's object model | `roblox-engine` | what a class, property or service means and how it behaves. skip the MCP, platform services and Studio steps |
| game design with no code | `roblox-new-content-explore`, `roblox-gameplay`, `roblox-plan` | gaps, generators, fit check, loops, motivations, progression.md, balance.md, the design lenses. `roblox-platform` monetization.md and growth.md for economics, skipping api sections |
| process on any project | `roblox-orchestrate` process.md, `roblox-verify`, `roblox-critic` | slices, backlog, feedback ledger, status words, what counts as evidence, scoring honestly. skip Studio-specific locks |

## when nothing fits

no skill covers the work: say so in the route, use the repo's docs and the general skills, and note the gap for the user. a gap seen twice is a candidate for a new skill.
