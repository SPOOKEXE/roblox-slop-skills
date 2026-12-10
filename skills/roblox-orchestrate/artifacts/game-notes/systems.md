# systems

one row per system. every agent that adds, moves or removes a system updates its row in the same change.
owns: the top-level save keys only this system writes. other systems call its entry points.

| system | does | owns | entry points | folder |
|---|---|---|---|---|
| Wallet | holds and changes currency | Coins, Gems | Grant, Spend, GetBalance | src/server/Systems/Wallet |
| Doors | opens and closes doors, owner and friend locks | none | HandleState, remote DoorAction | src/server/Systems/Doors |
