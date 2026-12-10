# levels: spawns, wayfinding, flow and round-based levels

read when placing spawns, laying out routes players must find their way through, building an arena or a round-based level, or putting text and displays in the world. path sizes and the metrics table are in SKILL.md under playable space.

## the spawn view

the first frame after spawning is the most seen shot in the game. compose it like any main view.
- the character spawns facing the focal landmark or the first goal, framed with the three depth layers. turn the SpawnLocation until a playtest shot shows it. a spawn facing a wall or the map edge wastes the shot.
- the first thing to do is in view from spawn, or one leading line away (a lit path, a row of banners, an npc waving).
- the spawn pad and the first 20 studs in front of it stay clear of props, scatter and other spawns. vehicle spawns are sized for the vehicle.
- spawns sit out of sight and out of reach of danger: no enemy spawn, hazard or pvp sightline onto a spawn pad.

done when the spawn shot is in the **shot list** and shows the landmark, the first goal or its leading line, and clear ground.

## wayfinding

players find their way without a map when the world tells them where they are and where each route goes.
- every district has a landmark tall enough to see over its roofs, and each landmark has its own silhouette. from any street a player sees at least one and can name where they are.
- districts differ in three things at once: ground material, light color and silhouette. a screenshot with no ui still says which district it is.
- main routes are wider and lit, side routes narrower and darker. players read "lit and wide" as "this way".
- every junction shows where each branch leads: a sightline to a landmark, a sign, a light, a change of ground material.
- a dead end pays off (a chest, a view, a story spot) or is cut. main routes loop back to a hub, so nobody walks the same road twice to return.
- one cue color means "go here" across the whole game (the repeated accent color from composition), and nothing else uses it.

done when an eye-height shot at every junction on the main routes shows the next landmark or a cue for each branch. a junction shot with no cue gets one.

## flow

- key places (spawn, shop, sell point, the loop's work area) sit within the travel times in the plan. the trip made most often is the shortest.
- bends, height changes and buildings break long sightlines. a view across the whole map draws the whole map, and streams it in (`roblox-engine` streaming.md).
- a locked area is seen before it can be entered: a gate with the goal visible behind it gives the player a reason to come back.
- arenas and combat spaces: cover within a few seconds' run of any open ground, two or more exits per room, and height that gives a view without giving a safe spot nobody can reach.
- difficulty rises with distance from spawn, and the look says so before the first enemy does: darker light, thicker fog, denser growth (`roblox-gameplay` zones).

## round-based levels

- swap the level behind a wall: during the podium or countdown the round seed already points at the next round (`roblox-gameplay` events.md), so the next course is built behind a "next round" wall and players never see it change.
- a gate keeps its rule in code and its collision constant. only the signage changes (open, closed, countdown), so nobody is left inside collision that turned back on.

## text and displays in the world

- world-space text (countdowns on walls, signs, scoreboards) uses a fixed pixels per stud (`SurfaceGui.SizingMode = PixelsPerStud`, about 50), so it keeps its size on any wall scale.
- a live display at a shop counter: a model with its root anchored, turning slowly (about 20 degrees per second) while an animation plays on its limbs. client only.
