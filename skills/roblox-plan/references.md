# references

read whenever the user gives a reference: an image, a video, a game, a named asset in a game, a mockup, or a named style ("like X", "in the style of Y"). also read when you gather references yourself.

a reference is a compressed request. "a cool sword like this" holds dozens of decisions the user made by picking that image: shape, proportions, materials, colors, glow, wear, style. left compressed, each builder unpacks it differently and every round drifts. expanded into a written **reference sheet**, every builder and critic works from the same list of details, so the result is consistent with the reference and repeatable across pieces. the expansion is the most important step of working from a reference: every build from a reference starts from its sheet.

size the sheet to the **polish tier**. a hero piece gets every field. a background prop gets silhouette, palette, two signature details and the delta.

## 1. read the ask

split the user's words into what to keep from the reference and what to change.
- "like this": keep the design, rebuild it in this game's style.
- "like this but more detailed / darker / cuter / bigger": keep the design, apply the change. the change is the delta.
- "the color of this", "the feel of this": take only that trait.
- a named game or asset: take its traits, never its exact model, names, logos or look as a whole.

if it is unclear which parts the user likes, ask one question with your reading as the default ("I read this as: keep the shape and the glow, swap the gold for dark iron. right?").

done when the reading (keep, change) is written at the top of the sheet, confirmed or marked as assumed.

## 2. research the reference

- an image: look at it at full size, then crop into each region (blade, guard, grip; or header, cards, buttons). small details hide at thumbnail size.
- a named game or asset: search for it. collect several images from different angles and in its real context (in a hand, in play, in its menu), and a video when motion, effects or feel matter. never describe it from memory.
- note what the reference cannot show (the back side, the idle motion, the sound) and fill those from the style brief, marked as your choice.

done when every region has been looked at cropped, and a named game or asset has at least three images in its real context.

## 3. expand into the reference sheet

write the sheet from [artifacts/reference-sheet.md](artifacts/reference-sheet.md). work from big to small, and name concrete, checkable details, never mood words alone:
- subject and purpose: what it is and what it does in the game.
- silhouette and proportions: the outline at gameplay distance, ratios between parts (blade 70% of the length), scale next to a standard character.
- parts, big to small: each part's shape, material, surface and color. a sword: blade, fuller, edge, guard, grip, wrap, pommel, inlays.
- palette: 3 to 6 colors with hex values and where each sits. value structure: what is dark, what is light, where the brightest point is.
- light and effects: what glows, its color and strength, particles, auras, trails, and where they come from.
- motion and sound: idle motion, use motion, sounds, for anything that moves or makes noise.
- wear and story: chips, frost, rust, scratches, and why they are there.
- style rules: stylised or realistic, edge treatment (sharp, bevelled, outlined), flat color or textured, detail density, how much is modeled vs painted. these rules carry over to every later piece in the same style.
- signature details: the 2 to 4 things that make it recognisable. if these are right the piece reads as "like the reference" even when everything else is simplified.

then check the sheet back against the image, line by line. every line points at something visible; a detail you inferred or cannot find again is marked as your choice or removed. a sheet written from a glance invents details.

done when a builder who never saw the image could build the piece from the sheet alone, and every field holds a concrete detail (a ratio, a hex value, a named part).

## 4. judge it: good and bad

a reference is a starting point, not a target to copy. list what to keep and what to fix, each with a reason:
- good: what makes it work. its focal point, a clear silhouette, strong value contrast, a striking accent color, a memorable signature detail.
- bad: what fails. noise that blurs the silhouette, detail that vanishes at gameplay distance, colors that fight the focal point, effects that hide the shape, proportions that break in a character's hand.
- roblox fit: what will not survive the platform: triangle and texture limits, phone performance, readability at 64 px (icons) or at camera distance (world), clashes with the style brief.

done when every trait in the expansion has a row in the judgement table: good or bad, why, and the action.

## 5. apply the delta

combine the user's change with the judgement into one list:
- keep: the good traits and every signature detail.
- change: the user's delta, placed where it serves the focal point ("more detail" goes on the edges, the guard and the inlay, not evenly everywhere).
- fix: the bad traits.
- add: what the reference could not show, from the style brief.
- remove: what fails on Roblox or fights the game's style.

done when the one-paragraph spec is written: the whole piece after the delta, in this game's style, complete enough to open a builder's brief.

## 6. use the sheet

- the sheet is the spec. the builder's brief carries it, alongside the image.
- the critic turns every line into a checklist item and scores the reference first (`roblox-critic`). each signature detail missing is a major finding.
- `roblox-verify` puts the reference and the shots side by side, from the same angles.
- the style rules join the style brief, so the next sword, shield and ui frame match this one.
- several references: write one sheet each, then a shared list of the traits they agree on. where they disagree, ask which one wins.

## examples

worked expansions in [artifacts/reference-examples/](artifacts/reference-examples/), each an image with its sheet in the matching `.txt`. read the one closest to the reference in hand before writing a new sheet. a before and after or good and bad reference is expanded as what changed between the two, with everything that stayed the same named, so the lesson is clear.

| example | kind | what it shows |
|---|---|---|
| image1 | lighting and materials | a render's noise is the renderer, not the look; a focal point by size; density thinned for phones |
| image2 | model from a diagram | a technical drawing turned into a stylised model; separate layers become upgrade tiers |
| image3 | tool and editor ui | a cluttered plugin turned into readable overlays driven by the game's config |
| image4 | game ui | a desktop-only tooltip rebuilt for touch and gamepad; color never the only signal |
| image5 | scene composition | complementary colors and framing kept; an empty field given its landmark ring |
| image6 | biome | haze and the overgrowth rule kept; paths, species sets and budgets added |
| image7 | hud, what to fix | overlapping slots, a center warning, a duplicated message, moved into a screen map and a queue |
| image8 | hud and shop, what to take | the frame around a clear center, a docked list shop, tooltips beside the list |
| image9 | dense menus, what to take | a pinned comparison row, fixed sortable columns, row anchors, the world kept visible |
| image10 | topology, curved surface | loops that follow the curve, a quad ring around a boss; too many and too few loops both fail |
| image11 | topology, face | quads in loops around eyes and mouth for a face that deforms; triangulation creases |
| image12 | topology, swept shape | a spiral as a sweep with one segment count, not a remeshed blob |
| image13 | lighting, before and after | same camera: low side sun, pooled haze, lit clouds, three-height ground cover |
| image14 | lighting, then and now | backlit mist at the trail's end, foliage fading by distance, the goal kept visible |
| image15 | lighting, off and on | lava as the light source from below, pools and dark gaps, faked bounce on roblox |
| image16 | scene, before and after | a default scene turned into a place: landmark, leading fence, three depth layers |
| image17 | building detail ladder | proportions, detail, depth, texture, personality, surroundings, in that order |
| image18 | house, before and after | breaking the box: wings, a chimney tower, varied roofs, frame over plaster |
| image19 | details and palettes | a band at each floor line; a 3 to 5 material swatch picked first |
| image20 | side-view house | stacked rooms by function, a foundation on the slope, a light per room |
| image21 | interior plan, diagonal | a diagonal stair splitting a hall, a curved counter, rugs marking zones |
| image22 | floor plan, L shape | rooms by function, posts at junctions, window light, a hall into a choice |
| image23 | floor plan, diagonal and bay | a diagonal wall cutting a nook, a three-sided bay; no dead triangles |
| image24 | floor plan, curved wall | a quarter-circle inner corner, story in the layout (a ward of loose cots) |
| image25 | one-room plan | work zones on walls, the brightest source deepest in |
| image26 | cutaway concept | labelled rooms plus an exterior view: layout and silhouette in one sheet |
| image27 | process reference | the design order: foundation, frame, rooms, wiring, paint; narrowing variance |
| image28 | good/bad, collision | one tree with four collision fidelities, least to most costly; collision matched to what players touch |
| image29 | good/bad, render cost | one circle triangulated three ways; fat max-area triangles beat fans and strips at the same count |

## domains

the same steps, with the parts that matter per domain:

| domain | parts to expand | signature details tend to be |
|---|---|---|
| models | silhouette, parts, materials, palette, wear, scale | one odd shape, an inlay, a material contrast |
| buildings and places | layout, landmark, depth layers, light sources, palette, density | the landmark, the light color, one repeated accent |
| interiors and floor plans | footprint shape, rooms by function, walking spine, wall angles and curves, light per room | the odd-shaped room, the brightest source, the centerpiece |
| topology and shading | loop direction, density, rings around features, smoothing | the edge flow around the hardest feature, the highlight |
| render cost and collision | on-screen triangle size, slivers, cap triangulation, collision fidelity, distance swaps | the triangle size at play distance, the collision shape |
| lighting before and after | sun angle, sky, haze, grade, ground cover, what stayed the same | the light direction, the haze color, the brightest point |
| ui | layout grid, type, color tokens, shapes, states, motion | the frame shape, the accent color, the button style |
| vfx | beat sheet, shapes, colors over time, timing, sound | the color pair, the shape language, the impact timing |
| animation | key poses, timing, weight, arcs, overlap | the anticipation pose, the follow-through, the idle |
| audio | layers, tone, pitch, envelope, space | the transient, the tail, the tonal color |
| gameplay | the loop, the first minute, the controls, the feedback | the moment players talk about |
