---
name: roblox-audio
description: Design and mix sound for Roblox games. Use when adding sound effects, ambience, music or ui sounds to a Roblox game, or reviewing how a Roblox game sounds.
---

# roblox-audio

sound is half of polish and the cheapest kind of juice. engine rules (SoundGroups, client vs server playback) are in `roblox-engine`.

a reference image, game or named asset from the user is expanded into a **reference sheet** before any work (`roblox-plan` references.md): layers, tone, pitch, envelope, space. a sound reference is listened to in its context, not alone.

## principles

- depth layers: sfx (actions, hits, ui), ambience (wind, crowd, machinery, birds), music (mood and pacing). each layer is a SoundGroup with its own volume slider.
- one focal point: one lead sound per event. other layers support it and duck under it.
- leading lines: sound cues lead the player: footsteps behind them, a distant alarm toward the objective, a rising sound before danger.
- rhythm: music tempo and intensity follow pacing (calm while exploring, driving in combat).
- music and ambience per zone and per context (home calm, deep forest dread, boss arena, intermission), keyed by zone name and switched by the zone watcher (`roblox-gameplay` zones). crossfade 1 to 2 s; never restart the same track on re-entry.
- every light has a source: every sound comes from something in the world or an action. positional sounds sit on the part that makes them (buzzing lights, dripping water).
- warm against cool: loud against quiet. silence before a big moment makes it hit harder.
- landmark ring: a main event brings its layers (impact, body, tail, debris) and variations so it never repeats exactly.
- edges hold detail: fade in and out, ducking, overlap limits (never 40 copies of one sound at once), mute and unmute, sounds cut on respawn.
- clusters of mixed size: a mix of big and small sounds, and 3+ pitch/volume variations for every frequently played sound.
- nature rules: sounds react to rules: reverb by room size, muffling behind walls, volume by distance, pitch by speed.
- level of development locks facts: the list of events that need sounds is locked before mixing starts.

## sound that carries meaning

- pitch tells the player something: each combo step raises the swing pitch, heavy hits play lower, and every hit gets about ±8% random pitch. a meter's tap pitch rises with its fill (0.95 to 1.45).
- one-shot impacts play on an attachment at the hit point and are destroyed after their TimeLength.
- timing: a swing whoosh starts 1 to 2 frames before the swing peaks. the impact sound plays on the same frame as the impact flash and hitstop (`roblox-vfx` choreography.md).

## ui sounds and volume

- one-shot ui sounds are cloned per play (`sound-player.luau`) or played with `SoundService:PlayLocalSound`. one shared Sound that every button calls `:Play()` on cuts itself off on rapid clicks.
- fades are tweens on Volume, never a RenderStepped loop.
- mute and volume settings go through the SoundGroup's Volume. never overwrite a sound's own Volume to mute it: unmuting then has nothing to restore.

## done

done = every event on the sound list has its sound, checked in a playtest with the mix balanced across SoundGroups: nothing too loud, nothing missing, no stacking, volume sliders work.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/sound-player.luau](artifacts/sound-player.luau): variations, overlap cap and SoundGroup routing
