# audio rubric

a critic cannot hear. score from the sound list, the playtest log, the audio audit line, the peak loudness table and the user's listening notes (`roblox-audio`, checking a mix without ears). a metric only ears can judge, with no listening notes in the evidence, is "not shown".

| metric | what it checks |
|---|---|
| coverage | every event on the sound list fires its sound in the log; silence is a written choice, never a gap |
| meaning | one sound per meaning, good and bad told apart by pitch and tone, off-screen danger heard before it is seen |
| mix | every sound in a group, the player's own actions lead, music and ambience sit under them and duck for stingers |
| variation and fatigue | frequent sounds short, quiet, 3+ takes with pitch spread, overlap caps hold with ten actions in a second |
| space | positional sounds on the part that makes them, falloff set per sound, only the meant sources audible from each shot list position |
| loops and transitions | loops seamless, zone music crossfades and keeps playing on re-entry, intensity changes by layers |
| sync | sound, flash and damage on the same frame, checked from log frame numbers |
| settings | sliders per layer move their layer, mute then unmute restores the mix |

## common mistakes

- one sound stacking dozens of times, with no overlap cap
- the same sample with no variation on a frequent event
- a positional sound left on default falloff, heard from across the map
- sounds with no SoundGroup, so no slider reaches them
- one shared button Sound cut off by rapid clicks
- volume fades run in a RenderStepped loop, or mute done by setting a sound's Volume to 0
- a refused action that plays the success sound, or two meanings sharing one sound
- everything at one level: no quiet stretch, music as loud as the hits
- a short music loop that never rests, or a track that restarts on every zone re-entry
- an asset that fails to load (not owned by or granted to the experience) and plays silence
- a loop with a click or gap at its seam
- a mix reported as done that only the agent checked: wired and measured, never listened to
