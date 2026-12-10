# plan example: door system for a city rp game

sized as one system in a planned game: its own grilling, the existing style brief, its pieces, one tracer bullet.

## decisions (from grilling)

- door kinds: single and double, more later as config rows. (user)
- state: server owns it, written as attributes on the door model. (assumed: attributes stream in with the door)
- features: IsLocked (owner only) and FriendsOnly, because the game is city rp. (user)
- interaction: ProximityPrompt, since it covers keyboard, gamepad and touch. (assumed)
- out of scope this pass: keys as items, breaking doors down. both slot in later as config fields on the door kind.
- riskiest unknown: a door streaming out mid-swing and back in. the tracer bullet walks away and back during a tween.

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

tracer bullet: one single door, prompt -> server flip -> attribute -> client tween, played with a stream out and in mid-swing, before D04 to D06.

presented to the user as: the two door kinds, the lock rules, the six pieces, "you will open one grey door first", and the two assumed decisions to overrule.
