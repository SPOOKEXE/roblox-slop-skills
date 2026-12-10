---
name: roblox-audio
description: Roblox sound design and mix - sound effects, ambience, music, ui sounds, footsteps and 3d audio that carry meaning and never fatigue. Use when adding, sourcing, positioning, mixing, ducking, looping or reviewing sound in a Roblox game, when building a sound list for a feature, or when sounds stack, repeat, cut off, play from across the map, or fail to play.
---

# roblox-audio

sound is half of polish and the cheapest kind of juice. it tells the player what happened when their eyes are elsewhere. engine rules (SoundGroups, client vs server playback) are in `roblox-engine`.

a reference image, game or named asset from the user is expanded into a **reference sheet** before any work (`roblox-plan` references.md): layers, tone, pitch, envelope, space. a sound reference is listened to in its context, not alone.

- [playback.md](playback.md): read when finding or uploading audio, wiring playback code, placing a positional sound, building a loop or footsteps, or when a sound fails to play, cuts off, or is heard from across the map. assets and permissions, the Sound path and the audio api side by side, who plays a sound, 3d falloff numbers, loop seams, preloading, footsteps.

## order of work

1. the sound list: every event that needs a sound, one row each: event, layer (sfx, ambience, music, ui), 2d or 3d, how often it fires, variations, max overlap, the asset or "needed". done when every action, reward, hit, state change, zone and ui press in the piece has a row, and silence is a choice written down, never a gap.
2. source: an asset per row ([playback.md](playback.md)). done when no row says "needed" without the user knowing.
3. wire: each sound plays from its event, through the sounds table, into its group. done when the audit line is clean ([artifacts/audio-audit.luau](artifacts/audio-audit.luau)).
4. mix: levels, ducking, falloff, in a playtest. done per the done section.

a sound thought of later goes on the list first, then through the same steps.

## principles

- depth layers: sfx (actions, hits, ui), ambience (wind, crowd, machinery, birds), music (mood and pacing). each layer is a SoundGroup with its own volume slider.
- one focal point: one lead sound per event. other layers support it and duck under it.
- leading lines: sound cues lead the player: footsteps behind them, a distant alarm toward the objective, a rising sound before danger.
- rhythm: music tempo and intensity follow pacing (calm while exploring, driving in combat).
- every light has a source: every sound comes from something in the world or an action. positional sounds sit on the part that makes them (buzzing lights, dripping water).
- warm against cool: loud against quiet. silence before a big moment makes it hit harder.
- landmark ring: a main event brings its layers (impact, body, tail, debris) and variations so it never repeats exactly.
- edges hold detail: fade in and out, ducking, overlap limits (never 40 copies of one sound at once), mute and unmute, sounds cut on respawn.
- clusters of mixed size: a mix of big and small sounds, and 3+ pitch/volume variations for every frequently played sound.
- nature rules: sounds react to rules: reverb by room size, muffling behind walls, volume by distance, pitch by speed.
- level of development locks facts: the list of events that need sounds is locked before mixing starts.

## sound that carries meaning

- pitch tells the player something: each combo step raises the swing pitch, heavy hits play lower, and every hit gets about ±8% random pitch. a meter's tap pitch rises with its fill (0.95 to 1.45).
- good and bad sound different without looking: gains rise in pitch and are bright, losses and refusals fall and are dull. a refused purchase never plays the purchase sound.
- one sound per meaning across the game: the same pickup tone for every pickup of that kind, the same refusal for every refusal. a new sound means a new thing happened.
- one-shot impacts play on an attachment at the hit point and are destroyed after their TimeLength.
- timing: a swing whoosh starts 1 to 2 frames before the swing peaks. the impact sound plays on the same frame as the impact flash and hitstop (`roblox-vfx` choreography.md).
- what the player cannot see gets a sound first: an enemy behind them, an off-screen telegraph, a timer running out. it is 3d, so the direction is the message.

## the mix

starting levels with every group at volume 1. roblox does not level assets, so each asset is trimmed to its role, then the table is tuned by ear in a playtest.

| role | group | starting volume | notes |
|---|---|---|---|
| the player's own actions (attack, hit confirm, pickup) | sfx | 0.6 to 0.8 | the lead. always audible over everything below |
| stingers (level up, big reward, round won) | sfx | 0.8 to 1 | rare, long, allowed to be loud |
| other players' and npc actions | sfx | 0.4 to 0.6 | positional, so distance does the rest |
| ui presses and toasts | ui | 0.3 to 0.5 | short and dry. they fire the most |
| ambience bed | ambience | 0.15 to 0.3 | felt when removed, not noticed when present |
| music | music | 0.2 to 0.35 | under the sfx. up to 0.5 in menus with no sfx |

- level by measuring, then by ear: play each asset alone on the client and read its peak `Sound.PlaybackLoudness` (0 to 1000). assets in one role are trimmed until their peaks are within about 20% of each other.
- ducking: music and ambience drop 30 to 50% under a stinger, dialogue or a boss telegraph, falling in about 0.1 s and returning over 0.5 to 1 s (a compressor with a sidechain, or a tween on the group volume).
- overlap caps per sound (`MaxOverlap` in the sounds table): 1 to 2 for ui and stingers, 3 to 6 for weapons and hits, 1 per emitter for loops. the cap drops the new copy; the mix stays readable when ten players act at once.
- frequency of play sets the budget. a sound heard every second (a click, a step, a coin) is under 0.3 s, quiet, and has 5 or more takes with ±5 to 10% pitch. a sound heard once a session can be 3 seconds and loud.
- streaks merge: twenty coins in a second play one coin sound that climbs in pitch per pickup and resets after 1 s of quiet, never twenty copies.
- dynamic range is kept on purpose: quiet stretches (exploring, a safe zone) make loud moments read. a mix where everything sits at one level is tiring within minutes.
- music loops are 90 seconds or longer and rest: a track that plays, then leaves 20 to 60 s of ambience alone before the next, wears far better than one endless loop.

## music and ambience by zone

- music and ambience per **zone** and per context (home calm, deep forest dread, boss arena, intermission), keyed by zone name and switched by the zone watcher (`roblox-gameplay` zones). crossfade 1 to 2 s; a track already playing keeps playing on re-entry.
- intensity changes within a zone are layers, not track swaps: stems of one piece (pad, rhythm, lead) cut to the same length, all started together and looped, with combat fading the rhythm and lead stems in over 0.5 to 2 s. stems that drift apart are re-aligned by setting their TimePosition together.
- ambience is a bed plus spots: one looping 2d bed per zone, and positional one-shots at random intervals (a bird every 4 to 12 s, a creak, a distant dog) from parts placed in the world, so the space never loops the same way.
- interiors change the sound: entering a building drops the outdoor bed by half and adds room tone and reverb. it is one row in the zone config.

## ui sounds and volume

- one-shot ui sounds are cloned per play (`sound-player.luau`) or played with `SoundService:PlayLocalSound`. one shared Sound that every button calls `:Play()` on cuts itself off on rapid clicks.
- a ui family shares one tone: hover, press, confirm, back, error and reward are variations of one instrument, taken from the **style brief** (soft wood for a cozy game, glass clicks for sci-fi).
- fades are tweens on Volume, never a RenderStepped loop.
- mute and volume settings go through the SoundGroup's Volume, with a slider each for music, sfx and ambience at least, saved with the player's settings. a sound's own Volume is its place in the mix and stays put: overwrite it to mute and unmuting has nothing to restore.

## checking a mix without ears

an agent cannot hear. these give evidence anyway, and the listening goes to the user.
- the sound list against the logs: fire every event in a playtest with a log line where each sound plays. every row fired, no row silent.
- load: every id loaded, zero failed-load lines in the output.
- the audit: [artifacts/audio-audit.luau](artifacts/audio-audit.luau) on the client at the worst case, summary line pasted: unloaded sounds, sounds with no group, positional sounds on default falloff, stacked copies, the loudest playing sounds.
- levels: the peak loudness table per role, from the measuring pass above.
- sync: the sound's log line and the impact's log line carry the same frame number.
- the listening pass is the user's, as a short list of what to try (`roblox-verify` status words): balance between the layers, the loop seams, five minutes of the core action for fatigue, each slider. report the mix as "wired and measured, not listened to" until they have.

## done

done = every item below, each with its evidence:
- every row on the sound list has its sound, and the playtest log shows each one firing from its event.
- zero failed loads, and the audit summary line clean at the worst case.
- every sound routed to a group, the group sliders move their layer, and mute then unmute restores the mix.
- every frequent sound has 3 or more variations and an overlap cap, checked with ten actions in one second.
- every positional sound has its falloff set, and from each **shot list** position only the sources meant to be heard are audible.
- loops fade in and out, restart nothing on zone re-entry, and stop on respawn where they should.
- the user's listening pass done, with their notes closed or logged.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/sound-player.luau](artifacts/sound-player.luau): variations, overlap cap and SoundGroup routing
- [artifacts/audio-audit.luau](artifacts/audio-audit.luau): execute_luau client snippet for a playtest: unloaded sounds, sounds with no group, default falloff, stacked copies and the loudest playing sounds, as one summary line
