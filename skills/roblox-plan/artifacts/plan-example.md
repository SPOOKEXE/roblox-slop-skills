# plan example: door system for a city rp game

## decisions (from grilling)

- door kinds: single and double, more later as config rows.
- state: server owns it, written as attributes on the door model.
- features: IsLocked (owner only) and FriendsOnly, because the game is city rp.
- interaction: ProximityPrompt, since it covers keyboard, gamepad and touch.

## lenses

- focal point: one public call per side (`PlayerAttemptInteraction` on the server, `HandleState` on the client).
- landmark ring: lock ui billboard, door sounds (open, close, locked rattle), owner management in the property system, admin unlock command.
- edges: door streaming in and out, spam interaction, player leaving while holding a door, two players opening at once.
- nature rules: door kinds and their angles and speeds come from DoorsConfigs.

## pieces

| id | piece | domain | tier | blocked by |
|---|---|---|---|---|
| D01 | door chassis standard (hinge part, pivot, angle config) | building | common | none |
| D02 | DoorsConfigs + server module | scripting | common | D01 |
| D03 | client handlers and tweens | scripting | common | D01, D02 |
| D04 | door sounds | audio | common | D03 |
| D05 | locked billboard ui | ui | common | D02 |
| D06 | door models (wood, metal, glass) on the chassis | modeling | common | D01 |

tracer bullet: one single door, prompt -> server flip -> attribute -> client tween, before D04 to D06.
