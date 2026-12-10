# art styles

read when writing the style brief and no style is fixed yet, or when the user names a style ("cel-shaded", "low poly", "realistic"). pick one family, then write its rules into the style brief, so every model, effect and ui screen follows the same rules.

an art style is a set of rules, not a mood: shape language, palette, light, surface detail, edges and proportions. it also carries meaning: a muted, near-monochrome palette says stealth or dread, a saturated one says play. the traits below are general practice, not from one source.

| family | shapes and proportions | palette and light | surface and edges | suits | Roblox notes |
|---|---|---|---|---|---|
| pixel and voxel | blocky, grid-locked, chunky proportions | limited palette, flat or simple light | no smoothing, hard edges, textures at low resolution with nearest filtering | nostalgia, building games, cheap content | parts and cubes are native; keep every texture on the same pixel grid |
| low poly | big flat facets, simplified silhouettes | flat colors or gradients per face, soft global light | no textures, hard faceted edges | casual, exploration, large worlds on phones | cheapest to make and run; facet size consistent across assets |
| stylised (toy, cartoon) | rounded, exaggerated proportions (big heads, chunky hands, thick props) | saturated, warm light, soft shadows | smooth bevels, few textures, simple materials | most Roblox genres, all ages | the default fit for Roblox avatars and phones |
| cel-shaded | clean shapes with strong silhouettes | flat bands of light and shadow, bold colors | outlines (inverted hull or highlight), little texture | action, comics, bright adventure | outlines need meshes or highlight effects; check the cost on phones |
| hand-painted | soft, organic shapes | painted light and shadow baked into textures, rich palettes | brush texture on every surface, few hard edges | fantasy, cozy, storybook | texture memory and consistent painting across artists are the cost |
| anime | slim, tall characters, large eyes, sharp hair shapes | clean, bright, high-key light | cel shading, thin outlines, flat skin | story-heavy, character-driven games | avatar proportions fight it; best for npcs and custom rigs |
| stylised realism | real proportions, pushed shapes and colors | physically based light, graded color | pbr materials with art-directed wear | adventure, open worlds, older audiences | SurfaceAppearance and `LightingStyle` Realistic; budgets matter |
| realism | true proportions and scale | physically based, neutral grading | high texture detail, pbr everything | horror, simulation, immersive | the most expensive; phones struggle; check device budgets first |
| noir and monochrome | strong silhouettes, deep shadows | one or two hues, high contrast, hard light | grain, fog, strong value design | crime, stealth, horror | ColorCorrection and lighting do most of the work cheaply |

## choosing

- the audience and devices first: a phone-heavy, young audience rules out costly realism.
- the core loop second: lots of on-screen items or enemies favours simpler surfaces that read at a glance.
- the team third: a style the builders cannot keep consistent is worse than a simpler one done well.
- write the chosen family's rules (each column above) into the style brief, with one reference sheet per reference image (`references.md`).

## consistency

- the ui follows the art style: shapes, stroke weight, corner radius and color temperature match the world (`roblox-ui` theme).
- effects follow it too: a cel-shaded world gets flat, banded effects; a realistic one gets soft particles.
- one off-style asset breaks the whole scene. the critic checks every piece against the style rules.
