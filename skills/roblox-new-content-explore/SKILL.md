---
name: roblox-new-content-explore
description: New content ideas for a Roblox game (features, items, zones, enemies, bosses, modes, events, quests, cosmetics, mechanics), researched, fit-checked against its theme and loop, and written as idea cards with a cheap kill test. Use when the user asks for ideas, what to add next, an update or content drop, or a new mechanic, or when a game has a retention gap, a progression stall or a content drought.
---

# roblox-new-content-explore

turns "what should we add?" into a few **idea cards** that fit the game, are friendly to players and can be built on systems the game already has. it ends before building: accepted cards go to `roblox-plan` as pieces.

ideas are cheap and building is not. most of this skill is cutting: many ideas in, three cards out, one cheap test before any real build.

## size the exploration

| the ask | run |
|---|---|
| an open question ("what should we add next?", "plan the next update", a gap with no cause known) | every step |
| a scoped ask ("five boss ideas", "a new item for the shop") | step 1, take the kind as given and name the gap it should serve in one line, then steps 4 and 5 inside that kind (8 or more ideas, two generators), and answer with the survivors as one-liners plus your pick. cards and kill tests only for what the user accepts |
| one idea the user already has ("should we add fishing?") | step 1, then steps 5 to 7 on that idea: the gates, the scorecard, a card, its kill test |

at every size the gates in step 5 run in full. an idea that breaks a standing rule, the theme or compliance is cut whoever proposed it, with the reason said plainly.

## 1. read the game

read the game notes (`docs/game/`): the core loop, motivations, style brief, `words.md`, standing rules in `decisions.md`, `backlog.md` (including rejected rows), `feedback.md`, and `scores.md`. for a live game, read the dashboard numbers too (`roblox-platform` growth.md).

done when you can write, in the exploration doc:
- the loop in one sentence, and its three layers: minute action, repeated action set, progression engine (`roblox-gameplay` replayability.md).
- the 3 to 5 motivations the game serves.
- the theme in five words, and the one memorable thing from the style brief.
- which systems exist as reusable kinds (zone kind, enemy kind, item kind, event kind).

if the notes cannot answer these, the game needs `roblox-plan` first. new content on an unclear loop makes the pileup worse.

## 2. name the gap

every exploration serves one **gap**. ideas with no gap are decoration.

| gap | sign | content that tends to fill it |
|---|---|---|
| first session | players leave in the first minutes, D1 low | a clearer first goal, a faster first reward, a moment of joy at the end of onboarding |
| progression | D7 low, players stall at one stage, the curve test shows a long wait | a new source or sink, a new tier, a mid-goal between two big ones |
| drought | veterans finish everything, D30 low | a new zone, endgame mode, rotation, a season |
| motivation | a motivation in the notes has no feature | a feature from the motivation table |
| loop step | one step is thin (nothing to spend on, one way to earn) | a source, a sink or a choice at that step |
| social | players play alone on a shared server | co-op goals, trading, gifting, contested spaces |
| feedback | a repeated complaint in `feedback.md` | a fix first; content only if the fix is content |

done when the gap is written with its evidence (a number, a feedback row, a missing motivation) and the user agrees it is the gap worth filling.

## 3. research

look outward before inventing. read [sources.md](sources.md) before researching: theme mining, teardowns of games in the genre, player signals, platform features, and how far to trust each.

- borrow mechanics and structures, never a game's names, characters, art, levels or look.
- for each reference, name why it works with the design lenses (`roblox-plan`): its focal point, its rhythm, its landmark ring.
- a specific feature, item or zone from a reference game that an idea builds on gets a reference sheet (`roblox-plan` references.md): its details, what is good and bad about it, and what changes in this game.

done when the doc lists at least five references or theme sources, each with its strength (strong, medium, weak) and the one idea worth taking from it.

## 4. remix

generate wide before judging. read [generators.md](generators.md) for the generators: loop-step attach, motivation fill, verb by noun, existing kind plus a field, twists, theme mining, context and zone variants.

done when there are at least 15 one-line ideas from at least four generators and at least four content kinds, each tagged with its generator, none of them judged yet. a list from one generator is one idea written fifteen ways.

## 5. fit check

run every idea through [fit-check.md](fit-check.md): the hard gates first (theme, standing rules, compliance, the loop), then the scorecard (player-friendly, readable, buildable, economy, longevity). cut anything that fails a gate. keep the top three by score, and keep one cheap idea among them.

done when every idea has a verdict, and every cut has a one-line reason.

## 6. write the idea cards

one card per survivor, from [artifacts/idea-card.md](artifacts/idea-card.md). a card describes the content as the player meets it, then as the team builds it:
- the first 30 seconds: how the player finds it, learns it and gets the first reward.
- the loop attachment, the motivation it serves, and the gap it fills.
- the landmark ring: everything it brings (ui, audio, vfx, rewards, edge cases).
- the systems it reuses and the new ones it needs. new nouns go to `words.md` on acceptance.
- draft numbers in minutes of the player's current earning, and where they land on the curve.
- the kill test: the cheapest thing that shows whether it is fun, and what result kills it.

done when every card answers every field. an empty field is an unexamined risk.

## 7. test cheaply

before any real build, run each card's kill test: a greybox in one zone, a config-only variant on an existing kind, or a paper walkthrough with the user ("you join, you see X, you press Y"). use the `prototype` skill when it is available.

done when each card has a result: keep, change, or kill, with what was seen. a test nobody ran is written as "not run", and its card goes to the user as untested.

## 8. hand off

- show the user the cards with your recommended pick and why, and what each costs to build next to what it is expected to move (the gap's number).
- accepted cards go to `roblox-plan`, which breaks them into pieces in `pieces.md`. the first piece is a **slice** of the content, played before it widens.
- rejected and parked ideas go to `backlog.md` with the reason, so the same idea is not pitched again next week.
- the exploration doc stays in `docs/game/explore/<topic>.md`.

## rules of taste

- the content is for players: a feature that is fun to build and confusing to play gets cut.
- one new verb per drop at most. most content is new nouns on old verbs (new items, zones and enemies on systems players already know).
- fit the theme so well a player could guess it existed. surprise comes from twists, not from content that belongs to another game.
- every new thing is reachable by a new player in sight of a goal, and still worth something to a veteran.
- free players get the whole loop. paid items attach to a loop step (`roblox-platform` monetization.md); they never complete it.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/idea-card.md](artifacts/idea-card.md): the idea card template
- [artifacts/exploration-example.md](artifacts/exploration-example.md): a finished exploration for a mining game's progression gap, from gap to three cards
