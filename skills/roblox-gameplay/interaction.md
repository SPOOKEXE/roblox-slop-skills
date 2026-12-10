# interaction

things the player uses in the world, and pointing them at the next one. read when adding prompts, pickups, doors, npc talk, machines, or objective markers. remote validation basics are in `roblox-engine`, custom prompt UI and screen-edge arrows in `roblox-ui`.

## pick the trigger

| trigger | fits | server checks |
|---|---|---|
| ProximityPrompt | doors, chests, npcs, machines, buy buttons: anything used on purpose up close | distance, hold, state (below) |
| walk-in zone | sell pads, checkpoints, claim pads, safe zones, area triggers | overlap query on the server tick, never `Touched` alone. debounce per player |
| aim and activate | clicking ores or targets, tools, ranged use, clicker sources | the server raycasts or checks range and line of sight itself. rate cap per player |
| ClickDetector | simple click-only props in mouse-first games | the same checks as a prompt. no gamepad or touch glyphs, so pair it with a prompt on those devices |
| ui button | menus, shops, remote actions not tied to a spot | the same remote validation as any request |

most games mix them. one game-wide rule per kind of thing (all doors use prompts, all sell spots are zones) keeps players from guessing.

## prompts

- ProximityPrompt handles keyboard, gamepad and touch, and shows the right glyph per device.
- parent to an Attachment where the hand would go (handle, keypad, chest lid), not the model's centre.
- `MaxActivationDistance` 8 to 10 for most things, 6 for small pickups. `RequiresLineOfSight` on, unless the parent is inside a closed model.
- `HoldDuration` 0 for cheap or reversible actions (doors, talk), 0.5 to 1.5 for costly or irreversible ones (buy, revive, plant). taps on a buy button are how players spend by accident.
- `Exclusivity` OnePerButton (default) so two overlapping prompts on E do not both fire. give crowded stations different keys or merge them into one prompt with a menu.
- `ObjectText` names the thing, `ActionText` is the verb (Chest / Open). change `ActionText` with state (Open / Close), and disable the prompt while it cannot be used instead of letting the server reject.
- `Style = Custom` plus `ProximityPromptService.PromptShown` on the client draws themed prompts. the default style is fine until the UI pass.

## server owns the outcome

- route every prompt through one server entry point (artifact): an attribute names the handler, handlers register by name.
- `Triggered` arrives from the client, and exploits fire any prompt from anywhere at once. the server rechecks:
  - alive character, distance within `MaxActivationDistance` plus about 4 studs of slack
  - for hold prompts, that the hold really lasted `HoldDuration`, from the server-side hold events
  - per-player cooldown, one use at a time per prompt, then the handler's own state check (locked, owned, quest step)
- the client sends at most the prompt and an action enum. never a price, amount or result.

## sessions and cleanup

- an interaction that changes temporary state (locks the player, plays an animation, moves the camera, welds an item) records its cleanup before it yields.
- cleanup runs on every exit: success, denial, error, timeout, cancel, death, character removed, object destroyed, player leaving.
- keep phases apart: preview (client, free), start (server locks), commit (server mutates), present (clients draw), cleanup. a client preview never skips to commit.
- test: unknown id, too far, double trigger, trigger without a hold, cancel mid-animation, object destroyed mid-use, cooldown, error in the handler.

## guidance

- the server decides what the current objective is (quest step, next unlock, sell zone). the client decides how to show it.
- read the target from server-approved state (attributes, replicated config), never from text on a button.
- world-space: a beam from the player's feet to the target (artifact), or a floating marker over it. re-resolve the target twice a second, not every frame.
- hide the guide within about 8 studs of the target, while seated, in cutscenes and in combat. a settings toggle turns it off.
- first-time players get the guide on by default. it fades out once they have done the loop three times or so.
- destroy markers when the objective completes, the target disappears or the character respawns.
