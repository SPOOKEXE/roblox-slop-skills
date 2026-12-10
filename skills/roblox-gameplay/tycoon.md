# tycoon

the tycoon loop as a gameplay pattern: earn, buy, earn faster, rebirth. read when designing a tycoon or any plot-based unlock game. saving progress and paid items go through `roblox-platform`.

## the loop

- moment: droppers make items, conveyors carry them, a collector turns them into cash. every few seconds something visible pays.
- session: buy buttons unlock the next piece. the next button costs about 1 to 3 minutes of current income, so there is always a goal within reach.
- long term: rebirth resets the plot for a permanent income bonus (about 10% per rebirth) and unlocks items gated behind rebirth counts.
- the plot grows from an empty base to a finished building. the visual growth is the reward as much as the cash.

## unlock tree as data

- every item is config: cost, requirements, rebirths needed, income, multiplier (artifact). buttons are generated from the tree, not placed by hand.
- validate the tree in a test: no unknown requirements and no cycles, so every item is reachable.
- a button appears when its requirements are owned. the server checks requirements again at buy time, not only when the button showed.
- buying is idempotent: buying something already owned does nothing, so a double tap or replayed remote never charges twice.
- items are saved as owned ids. on join, rebuild the plot from the ids, a few per frame, so a full plot does not hitch.

## production

- income is computed from owned items on the server on a fixed tick (1 s), not from physical drops. dropped parts are presentation only, spawned on the client or capped at about 30 per plot and cleaned when they reach the collector.
- touch-to-buy pads and collectors debounce per player and check plot ownership. prefer a ProximityPrompt with a hold for anything costly.
- upgraders multiply income. show the multiplier on the item so the player sees why the number jumped.

## plots

- one owner per plot. claim on join (first free plot) or by touching a claim pad. release and reset on leave.
- the owner's plot is the only one their buys can change. every buy checks `plot owner == player`.
- guide new players to the cheapest available button with the objective beam until their first few buys.
- show other players' plots (social proof), but never let them press another owner's buttons.

## edges

- a new player with 0 cash has a free first dropper.
- a rejoining player gets the plot rebuilt before they can buy.
- a maxed player sees the rebirth offer and what it unlocks.
- leaving mid-buy finishes or refunds the purchase, never half-applies.
