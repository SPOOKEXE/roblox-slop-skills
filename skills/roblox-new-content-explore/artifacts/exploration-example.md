# explore: mid-game progression

an example exploration doc, as it would sit in `docs/game/explore/mid-game.md` for a cave mining game.

## 1. the game

- loop: mine ore with a pickaxe, fill the bag, sell at the surface, buy better pickaxes and bags, go deeper.
- layers: swing and break nodes (minute) / a dig trip down and a sell trip up (repeated set) / pickaxe and bag tiers, depth zones, rebirth (progression).
- motivations: power, completion, discovery, community.
- theme: cozy caves, lanterns, crystal light. memorable thing: every zone has its own glow color.
- kinds: zone kind (depth, node table, light preset), node kind, tool kind with tiers, event kind (clock-derived), collection index.

## 2. the gap

progression. D7 is below the genre median, and the curve test shows the step from pickaxe 3 to pickaxe 4 takes 26 minutes while every other step takes 2 to 6. feedback F07, F11 and F14: "nothing to do between pickaxe 3 and 4". the user agreed on 2026-12-11.

## 3. research

| source | strength | idea worth taking |
|---|---|---|
| this game's funnel | strong | 41% of players who reach pickaxe 3 never buy pickaxe 4 |
| teardown, four top mining games | medium | table stakes: depth zones, bag limits, rebirth. the twist in one: ores combine into alloys worth more than their parts |
| theme mining: caves | medium | canaries, mine carts, underground lakes, echoes, cave-ins, lantern oil, crystal geodes |
| new player watched (2 sessions) | medium | both stopped at the zone 3 edge because it looked the same as zone 2 |
| board games | weak | push your luck: keep drawing for more, lose it all on a bust |

## 4. remix (16)

- [kind+field] zone 3.5 "the dark seam": no light without a lantern upgrade
- [kind+field] node + "geode": cracks open into a random crystal
- [loop: sell] alloy furnace: mix ores, the mix ratio sets the alloy grade
- [loop: carry] mine cart: hauls 3x a bag on rails, but only on the rail line
- [loop: progress] pickaxe 3.5 "tempered": a mid-tier bought with alloys
- [motivation: discovery] echo caves: hidden rooms you find by sound
- [motivation: community] cave-in rescue: co-op event, dig out a trapped npc together
- [verb x noun] dig + underground lake: fishing for lost ore
- [twist: risk] deep dive: push your luck below the floor, lose the bag on a cave-in
- [twist: time] crystal bloom at night: zone 3 nodes glow and pay double
- [twist: invert] the mine fights back: walking nodes that flee
- [event] canary alarm: a server event, gas rises, everyone races to the surface
- [tiers] lantern line: five lanterns, each lights further and changes color
- [story] "my friend and I found a geode room behind a waterfall"
- [content kind: companion] a mole that auto-mines one node at a time
- [content kind: collection] crystal index with set bonuses

## 5. fit check (top rows)

| idea | gates | learnable | 1st reward | readable | device | friendly | new+vet | ui | econ | build | long | social | total | verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| alloy furnace | pass | 3 | 4 | 4 | 4 | 5 | 4 | 4 | 4 | 3 | 5 | 3 | 43 | keep |
| dark seam + lantern line | pass | 5 | 4 | 5 | 5 | 4 | 4 | 5 | 4 | 4 | 4 | 3 | 47 | keep |
| crystal bloom at night | pass | 5 | 5 | 4 | 5 | 5 | 4 | 5 | 4 | 5 | 3 | 3 | 48 | keep (cheap) |
| deep dive | pass | 4 | 4 | 4 | 4 | 1 | 3 | 4 | 3 | 4 | 4 | 3 | cut | loses the whole bag: friendly 1 |
| mole companion | fail: free loop | | | | | | | | | | | | | cut: planned as a pass that automates the core verb |
| mine fights back | fail: theme | | | | | | | | | | | | | cut: aggressive nodes break the cozy theme |
| canary alarm | pass | 5 | 3 | 4 | 5 | 2 | 3 | 3 | 3 | 4 | 2 | 4 | 38 | backlog: punishes players mid-trip |

## 6. cards

### dark seam and lantern line

- one line: a pitch-black seam between zones 3 and 4, lit only by the lantern you carry, with ore worth the trip.
- gap: progression (the 26-minute step). loop: sink and progression engine. motivation: power, discovery. theme: lanterns and glow colors are the game's identity.
- discovery: the zone 3 edge has a dark opening with a glowing sign "Bring a lantern" and faint ore sparkle inside.
- first 30 seconds: walk in without a lantern, see a few meters, hear dripping water, spot one sparkling node, mine it, see its price.
- learning: the light radius is the teaching; the shop shows the lantern's radius next to the current one.
- first reward: the first node inside, under 30 s.
- feedback: light radius grows per tier, lantern color changes per tier, a chime and a glow pulse on purchase.
- devices: no new controls.
- new / veteran: new players see the seam as a goal; veterans buy higher lanterns to reach rarer pockets.
- when it goes wrong: nothing is lost; without a lantern you mine slowly in the dark.
- landmark ring: lantern shop rows, light presets per tier, seam ambience and music, a badge for the first full-dark trip, analytics on seam entry and lantern buys.
- reuses: zone kind (dark field, light preset), tool kind (lantern tiers), shop rows from config. new: none.
- new words: Lantern, the Seam.
- context: zone light preset and music from the zone watcher; lantern light is the player's own.
- numbers: lanterns at 3, 5, 8, 12, 18 minutes of current earning, splitting the 26-minute step into five goals.
- economy: seam ore sells 1.6x zone 3 ore, so lanterns are a sink that pays back.
- paid attachment: none needed; the existing x2 ore pass applies.
- performance: one PointLight per player lantern, shadows off on others' lanterns.
- exploit surface: seam ore payouts go through the existing node rewards and the server's distance checks.
- rough pieces: seam greybox with one lantern tier (slice), lantern line config, light presets, audio, badge.
- kill test: greybox seam plus one lantern, five testers. keep if 4 of 5 go back in after buying the lantern. kill if testers find the dark frustrating rather than exciting.
- result: keep. 5 of 5 went back in; two asked for a brighter lantern.

### alloy furnace

- one line: drop mixed ores in a furnace at the surface; the mix sets the alloy grade, worth more than the ores sold alone.
- gap: progression (a second sink and a reason to mine every node). loop: sell step. motivation: power, completion. theme: a cozy forge in the surface town.
- discovery: an npc at the sell pad says "try the furnace" after the first sell with 3+ ore kinds.
- first 30 seconds: walk up, the bag's ores fill the furnace slots automatically, a grade preview shows, press Smelt, an ingot pops out.
- learning: the preview shows the grade before smelting; a hint names the mix that would raise it.
- first reward: the first ingot, in seconds.
- feedback: furnace glow color by grade, a hammer sound per grade, the ingot shines more at higher grades.
- devices: one prompt, no new controls.
- new / veteran: new players get a bonus for selling; veterans chase perfect grades for the alloy pickaxe.
- when it goes wrong: a poor mix makes a low grade ingot, still worth at least the ores' sell price.
- landmark ring: furnace model, grade table, ingot items, alloy index, quest "make a gold-grade ingot", analytics on grades.
- reuses: interaction prompt, item kind, collection index. new: a mix-grading function, a pure module with tests.
- new words: Alloy, Ingot, Grade.
- context: furnace at the surface only; the server refuses smelting elsewhere.
- numbers: grades pay 1.0x to 1.8x the ores' value; the tempered pickaxe costs 6 gold-grade ingots (about 12 minutes).
- economy: a sink (the tempered pickaxe) that scales with depth, since deeper ores make better alloys.
- paid attachment: none at launch.
- performance: one model, short vfx on smelt.
- exploit surface: smelting is server-side from the saved bag; one smelt per request, rate limited.
- rough pieces: grading module with tests (slice), furnace prompt and ui, ingot items, tempered pickaxe row.
- kill test: paper walkthrough with the user plus the grading module behind a debug command. keep if players change what they mine to improve a grade. kill if they smelt whatever they have.
- result: change. the grade preview needed to show which ore to add; kept after the change.

### crystal bloom at night (cheap)

- one line: at night, zone 3 crystals glow and pay double for ten minutes.
- gap: progression, cheaply (time-limited boosts inside the 26-minute step). loop: earn. motivation: discovery, community. theme: glow colors.
- discovery: a server message and the zone 3 light shift when night starts.
- first 30 seconds: crystals start pulsing, mining one shows a "x2 Bloom" tag on the payout.
- learning: the tag on the payout is the lesson.
- first reward: immediate.
- feedback: crystal glow pulse, a soft bell at bloom start and end, the x2 tag.
- devices: no new controls.
- new / veteran: everyone in zone 3 or past it benefits; new players see a reason to reach zone 3.
- when it goes wrong: nothing to lose.
- landmark ring: bloom light preset, bell sounds, server announcement, analytics on bloom participation.
- reuses: event kind from the clock, zone light presets, payout multipliers. new: none, config only.
- new words: Bloom.
- context: zone 3 during the bloom window, decided by the clock on every server.
- numbers: 10 minutes every in-game night, x2 on crystal nodes only.
- economy: shortens the step by about 4 minutes for an active player; included in the curve test.
- paid attachment: none.
- performance: a light preset swap and a pulse on existing node lights.
- exploit surface: the multiplier is applied in the server's grant, from the clock.
- rough pieces: one config row, one light preset, two sounds.
- kill test: ship behind a live config to half the servers for a week. keep if zone 3 time rises at night without hurting D7. kill if players idle for bloom and stop mining between.
- result: keep; zone 3 play during bloom rose, D7 unchanged in the test week.

## 8. hand off

- recommended order: crystal bloom (ships this week), dark seam (next slice), alloy furnace (after the seam).
- accepted: all three, sent to roblox-plan.
- parked in backlog: canary alarm (punishes mid-trip; revisit as a co-op event with no loss).
- rejected in backlog: mole companion (paid automation of the core verb), mine fights back (breaks the cozy theme), deep dive (losing the whole bag).
