# systems

one row per system. every agent that adds, moves or removes a system updates its row in the same change.
owns: the top-level save keys only this system writes. other systems call its entry points.

opens at: what unlocks the system for the player and about which minute of play that is.

| system | does | opens at | owns | entry points | folder |
|---|---|---|---|---|---|
| Wallet | holds and changes currency | the start | Coins, Gems | Grant, Spend, GetBalance | src/server/Systems/Wallet |
| Doors | opens and closes doors, owner and friend locks | first plot bought, about minute 5 | none | HandleState, remote DoorAction | src/server/Systems/Doors |
