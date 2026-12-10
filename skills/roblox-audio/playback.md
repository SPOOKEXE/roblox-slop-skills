# playback: assets, the two audio apis, 3d falloff, loops, footsteps

read when finding or uploading audio, wiring playback code, placing a positional sound, building a loop or footsteps, or when a sound fails to play, cuts off, or is heard from across the map. what the mix should sound like is in SKILL.md.

## assets and permissions

- first choice: the Creator Store audio library (licensed sound effects and music, free to use in experiences). with the studio mcp, `search_asset` filtered to audio finds them and `insert_asset` inserts by id.
- own audio: only files the user has the rights to. no rips from games, songs or videos. mp3, ogg, wav or flac, one track, under 20 MB and 7 minutes, 48 kHz or lower. uploads pass moderation and count against a monthly quota, so batch them and ask the user before spending it.
- an uploaded sound is private to its owner: it plays in the owner's own experiences, and anywhere else only after the owner grants that experience permission. a group game's sounds are uploaded under the group or granted to the experience.
- a sound with no permission, a moderated sound and a wrong id all fail the same way: silence, `IsLoaded` false, `TimeLength` 0, and a failed-load line in the output. check those three before debugging playback code.
- ask the user for a sound, never fake one: a missing sound is listed in the sound list as "needed" with a description (length, tone, a reference), and a placeholder id is marked as a placeholder.
- asset ids live in one sounds table ([artifacts/sound-player.luau](artifacts/sound-player.luau)), never scattered through scripts.

## two audio apis

both run today. roblox's docs steer new work to the audio api and mark Sound, SoundGroup and SoundEffect as discouraged. pick one per project in the plan and keep to it: mixing rules are the same on both.

| job | Sound path | audio api path |
|---|---|---|
| play a file | `Sound` with `SoundId` | `AudioPlayer` with `Asset` |
| 2d sound | a Sound outside any part or attachment | a `Wire` from the AudioPlayer to an `AudioDeviceOutput` |
| 3d sound | a Sound under a part or attachment, falloff by `RollOff*` | a Wire from the AudioPlayer to an `AudioEmitter` parented to the part or attachment, heard by the `AudioListener` (one is created by default, see `SoundService.DefaultListenerLocation`), falloff by the emitter's `DistanceAttenuation` curve |
| mix bus and slider | `SoundGroup.Volume` | `AudioFader.Volume` |
| ducking | `CompressorSoundEffect` on the ducked group, `SideChain` set to the lead group | `AudioCompressor` in the ducked chain, the lead wired to its `Sidechain` pin |
| muffle, reverb | `EqualizerSoundEffect`, `ReverbSoundEffect` on a group, or `SoundService.AmbientReverb` | `AudioEqualizer` or `AudioFilter`, `AudioReverb` in the chain |
| walls and rooms | scripted by hand (a raycast, then an equalizer) | built in: `AcousticSimulationEnabled` on emitters and listeners gives occlusion, diffraction and reverb from the geometry |
| measure level | `Sound.PlaybackLoudness` (0 to 1000) | `AudioAnalyzer` `PeakLevel` and `RmsLevel` |

- Sound path: a game with simple needs or existing Sound code. the artifacts here use it.
- audio api: sound that should muffle behind walls and echo in rooms without scripted fakes, several listeners, voice, or effect chains per source. one AudioPlayer can feed several emitters.

## who plays it

- gameplay sounds play on each client, from the same replicated event that draws the effect (`roblox-vfx` where effects run). the acting player hears their own action at once on input.
- a LocalScript's `Play` is heard only by that client (`SoundService.RespectFilteringEnabled` is on by default). a Sound played by the server is heard by everyone, late by the network delay, so the server plays only sounds that are world state (a siren that is on, a music box).
- `SoundService:PlayLocalSound(sound)` plays a copy for this client only. the copy keeps Volume, PlaybackSpeed and group effects, and ignores `Looped`.

## 3d falloff

a positional Sound on engine defaults uses `Inverse` falloff with a very large max distance, so it is still heard across most of a map. set all three on every positional sound.

| source | RollOffMode | min distance | max distance |
|---|---|---|---|
| small prop (buzzing light, drip, campfire) | InverseTapered | 5 to 10 | 40 to 80 |
| other players' footsteps and foley | InverseTapered | 5 | 50 to 70 |
| weapons, impacts, explosions | InverseTapered | 15 to 30 | 200 to 400 |
| big landmark (waterfall, machinery, crowd) | InverseTapered | 30 to 60 | 250 or more |

- `RollOffMinDistance` is the radius of full volume, `RollOffMaxDistance` where it reaches silence. InverseTapered falls like real sound up close and still reaches zero at the max. Inverse and Linear with a short max cut off audibly at the edge.
- a wide source (a river, a crowd, a wall of rain) is a Sound in a Part (a plain Part, not a MeshPart) that covers the area, with `SoundService.VolumetricAudio` on: it plays from the whole volume, and from all around while the listener is inside. a point source in the middle of a river is loud at one rock and silent along the bank.
- the listener is the camera by default. in a top-down or far third-person game that puts the ears far from the character, so set the listener to the character (`SoundService:SetListener`) and re-tune distances.
- tune distances from the **shot list** positions: stand where the player stands, note which sources are audible, and compare against the sound list.

## loops

- a loop clicks or gaps at the seam when the file has silence at its ends. export loops as ogg or wav (mp3 encoding pads the ends), cut on a zero crossing, and listen across the seam three times.
- a seam in an asset that cannot be re-exported is trimmed in the engine: `PlaybackRegionsEnabled` on, then `LoopRegion` set inside the clean part of the file.
- ambience beds run 30 seconds or longer, so the ear cannot learn the loop. two beds of different lengths layered (a 40 s wind and a 55 s birdsong) never line up the same way twice.
- a looped sound that stops is faded (0.2 to 0.5 s), then stopped. a hard stop on a loop is a click.

## preloading

- `TimeLength` is 0 and `IsLoaded` false until the asset arrives. code that waits on a sound's length checks `IsLoaded` first, then `Loaded:Wait()`.
- the first play of an unloaded sound is late or silent. preload the sounds the first minute needs (ui, the core action, the first reward) with `ContentProvider:PreloadAsync` behind the loading screen, and let the rest load on demand.

## footsteps

- the surface comes from `Humanoid.FloorMaterial` (Air while airborne), or from a downward raycast's `Material` for terrain and custom floors. one set of 4 or more takes per surface family (hard, wood, metal, grass and dirt, sand and snow, water).
- steps fire from the walk and run clips' foot-contact markers, so sound and foot agree at every speed. a timer or a distance counter is the fallback when clips have no markers.
- the local player's steps are quiet (they are heard thousands of times). other players' steps are louder, positional, and carry gameplay: they say someone is near.
- landing plays a heavier take scaled by fall speed. a jump start plays a light one. silence in the air.
