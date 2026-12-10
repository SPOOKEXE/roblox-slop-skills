# working with the user

read when starting a build session with a person steering, when the user's asks start to sprawl, or when several sessions share one place.

these are soft guidelines from watching people build Roblox games with agents. they are defaults, not laws: when the user knowingly picks otherwise, say the cost once and follow them.

## what tends to go wrong

- the world comes before the game. hours of map, cars, biomes and weather, and the core loop is first asked for at the end. nothing can be judged without a loop, so feedback stays cosmetic and the scope keeps growing.
- one prompt asks for everything. size cuts, new vehicles, terrain, a volcano, more trees and "make it alive" in one message touch every system at once, and nothing gets finished.
- ideas go straight into live work. every idea from the user, chat or a viewer becomes a new task mid-build. the project grows when the person meant to shrink it.
- scale is set five times. the world is resized up and down across the session, and every resize throws away placed work.
- the agent fills empty space. unrequested buildings, props, currencies and systems appear because the brief left gaps. a swarm multiplies this: each agent adds its own filler.
- the agent rebuilds everything each pass instead of changing the named area. accepted work is lost.
- the same note is given three times. feedback lives only in one chat, so other sessions never see it and nobody closes it.
- hard rules said in passing ("always dark here", "do not hold the player's hand") are forgotten, because they were never written down.
- a fresh session has no design context and guesses, or stalls asking "what is the core loop?".
- the agent says something about the world it never checked ("the car falls off past the last road"). the world was not measured.
- several sessions fight over one Studio: a playtest started while another agent edits, an edit mid-playtest, two agents resizing and dressing the same island.
- settings, effort and model are changed mid-task, or set to max everywhere. cost climbs fastest while direction is still unsettled, and most of that spend is later scrapped.
- metaphors are read literally ("roads shaped like a palm tree" produced palm trees).

## what tends to work

- one small slice, end to end, before anything wide: one plot, one zone, fifteen houses, one enemy, one verb (plant, harvest, spend). play it, then widen.
- the core loop and its numbers written first: what the player does each minute, each session, each week, the target playtime, the player count. map size, plot count and pacing all come from these.
- greybox and spacing before detail. how many buildings, how big, how far apart, how long the drive is. quality of each building matters less than the layout.
- a sketch with a legend for anything spatial. a top-down drawing with a color key (orange is the shop, red is roads) beats paragraphs, and is the clearest way to get "exactly what I wanted".
- numbers for changes: "houses 2x bigger, density -50%, island -40%". easy to do and easy to check.
- one object, one reference, one place: "one police car, like this real model but unbranded, the one in front of the station". keepable output comes from narrow asks.
- one example plus a bounded count: "a palm that spits coconuts, then come up with two more". room to be creative inside a frame.
- the purpose of a feature, not only its look: "side paths too rough for the car, to reward exploring on foot". the agent can then make the right tradeoffs.
- player-view rules: "imagine walking and driving here; is the road too thin?". judge spaces from the player, not from above.
- asking for advice with no edits when lost: "don't change anything, tell me what we should do next".
- a narrated playthrough as the bug report: the person plays and talks, the orchestrator splits the notes into fix lists per owner. dense and cheap.
- small clarifying questions on design forks ("should evolving swap to the next model?"). one question with a recommended answer beats a guess.
- staging a risky variant without applying it ("prepare a 10x version, don't put it in") so it can be compared.

## the agent's side

- when an ask sprawls, propose the smallest slice that tests the idea, and say what is parked.
- park new ideas in `backlog.md` in the game notes, with who asked and why. read the backlog back at the end of each slice, not mid-build.
- write every hard rule into `decisions.md` under standing rules the moment it is said, and check new work against them.
- log each feedback item in `feedback.md` with an owner, and close it only with evidence. a fix report names the items it closes.
- change only what was named. when a change needs a wider rebuild, say what else moves and ask first.
- every structure, currency and system traces to the plan or a user ask. no new game nouns that are not in `words.md`.
- when the agent cannot tell what is wanted, it asks. pushing through confusion builds the wrong thing at full cost.
- report status honestly with the `roblox-verify` status words: "every fix is in and compiles, none has been played" is a good report.
- narrate long work: what is being planned, what each agent owns, when a playtest is running and when it is safe for the person to press Play.
- give feel checks the agent is bad at (driving, movement, camera, difficulty) to the person, with what to try.
- when context gets high, write the state into the game notes and suggest a fresh session for the next big change. a fresh session that reads the notes beats a long one that forgets.

## sessions and the shared Studio

- one Studio, many writers is the main source of collisions. give each session an owned area: a world region, a service (Lighting, Terrain), a folder of scripts. the same rule as one owner per save key.
- the playtest is a lock. one session holds it at a time; others pause writes while it runs. before a person playtests, every writer holds.
- name each session by what it owns and keep the owner column in `pieces.md` current. "who was doing the trees?" has one answer.
- serialize work on the same region or transform: resize first, dress after. a resize under a dressing pass redoes the dressing.
- build dependencies before the work that needs them (biome zones before per-biome trees).
- idle sessions mean the backlog is empty or unclear. queue the next frontier pieces before a session finishes.
- more agents are not faster on one place file. parallelize across owned areas, never inside one.

## cost and effort

- light effort and cheap models for rough layout and greybox; heavy effort for the pieces that survive (`picking models` in SKILL.md).
- change model, effort or speed settings between tasks, not during one.
- surface spend at each slice boundary. a large spend on work that is then scrapped is the usual pattern of an unsettled plan, not of a weak model.
- a first pass is a throwaway prototype. price it as one.
