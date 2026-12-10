# fit check

how to judge ideas. read before the fit check step. gates first: one failed gate cuts the idea. then the scorecard ranks what survives.

## gates

| gate | passes when |
|---|---|
| gap | it fills the gap named in step 2 |
| theme | it fits the style brief so well a player could guess it belongs. its names fit `words.md` |
| standing rules | it breaks none of the user's standing rules in `decisions.md` |
| pillars | it serves at least one **pillar** in `decisions.md` and breaks none |
| loop | it attaches to one named loop step and feeds one loop layer. a feature that supports nothing is cut |
| free loop | a free player can use and finish it. paid items attach to it, never complete it |
| compliance | no paid random item without the server policy check and shown odds, no fake scarcity or countdowns that restart, no real brands, people or other games' content, text players write is filtered, fit for the game's age rating (`roblox-platform` compliance.md) |
| not already rejected | it is not a rejected row in `backlog.md`, or something has changed since that reason |

## scorecard

score each 1 to 5. a 1 on any line cuts the idea; fix or drop it.

| line | 5 looks like | 1 looks like |
|---|---|---|
| learnable | understood in about 10 seconds from what is on screen, no text needed | needs a tutorial screen or a wiki |
| first reward | first reward within about a minute of first contact | first reward after a long grind |
| readable | the player sees what it does, why they failed and what it cost; feedback in two or more channels (vfx, sound, ui, motion) | effects with no visible cause, silent failures |
| every device | works on a phone (thumb reach, no hover, big targets), gamepad and keyboard | mouse-only, tiny targets, hover tooltips |
| friendly | no lost progress, no unfair one-shots, waits come with a choice, losing leaves something | a death wipes an hour, a timer with nothing to do |
| new and veteran | a new player can reach it in sight of a goal, and a veteran still wants it | only one of the two ever touches it |
| ui fit | it lives where the player already looks; scoped to its zone or phase; adds no popup at join (`roblox-ui` flows.md prompt arbitration) | another hud panel, another join popup, a button that shows everywhere |
| economy | sized in minutes of current earning, survives the curve test, has a sink that scales with it | a flat reward that breaks the curve, power creep that makes old content worthless |
| buildable | config or an existing kind plus a field; few pieces; within the performance budgets (`roblox-verify`) | a new system per idea, heavy per-frame cost, a new exploit surface with no owner |
| longevity | something to chase for weeks: depth, mastery, sets, rotation, other players | done in an afternoon, never touched again |
| social | better with others, or other players make it new each time | splits friends into separate copies of the world |

rank by total. keep the top three, and keep at least one cheap card (config-only or a small event) among them, so something ships soon whatever the bigger cards cost.

## kill rules

an idea is cut, whatever its total, when:
- it needs a new currency without a job no current currency does (`roblox-gameplay` currency-loop.md).
- it only works with a full server, and the game's servers are often near empty.
- it is a whole new system inside a content drop. ship the system early behind a flag, then fill it.
- it is fun to describe and nobody can say what the player does in the first 30 seconds.
- it would make most players finish the drop on the first day.

## common traps

- the pileup: every idea becomes a new system. most good drops are new nouns on old verbs.
- the trend copy: a whole popular game bolted onto this one. take the twist, in this theme.
- the developer's favourite: an idea only the team finds fun. the kill test decides, not the pitch.
- the clutter: each feature brings a panel, a currency and a popup. the hud fills and nothing reads.
- the lie: "limited" content that returns next week, odds that differ from what is shown.
- the island: content only veterans reach, so new players never see the update they joined for.
- power creep: each drop out-numbers the last, so old content dies. new content opens a new choice, or reuses old items in a new way (seasons that rotate multipliers).

## the table

write the result as one row per idea:

| idea | generator | gates | learnable | first reward | readable | device | friendly | new+vet | ui | economy | build | longevity | social | total | verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
