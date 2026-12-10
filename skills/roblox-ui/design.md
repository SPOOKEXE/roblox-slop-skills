# game ui design

design principles for game screens. players glance at ui mid-action, on a phone in sunlight, a monitor at arm's length or a TV across the room. every rule here is judged against that.

## hierarchy

- name the screen's one job in a sentence before designing ("pick a weapon and get back in the round"). the element that does the job is the focal point: biggest, highest contrast, nearest where the eye lands.
- rank the rest: one primary, two to four secondary, everything else tertiary. three visible levels is enough. more reads as noise.
- one primary (accent) button per view. a second accent button takes the meaning from the first. confirm and cancel keep the same sides on every dialog in the game.
- emphasis tools, cheapest first: position, size, weight, contrast, then color, then motion. color and motion are the loudest and the first to be overused. if everything is bold, nothing is.
- group by proximity before containers. related things sit close, unrelated groups get a bigger gap instead of a border.
- reading order: a Z on sparse screens (title, menus), an F on dense lists (shop, inventory). the title goes top left or top center, the main action at the end of the scan (bottom right or bottom center).
- the hud is placed by job on the **screen map** ([screen-space.md](screen-space.md)), each element always in the same spot so the eye learns it.
- show ui contextually. a category appears in the flow that needs it, not all the time.
- checks: blur or squint (the focal point still wins), grayscale (hierarchy survives without color), five seconds (a fresh player names the screen's job and main action).

## choosing a design

- start from how the player looks at the screen: glancing mid-action (thin edge hud), reading while playing (a docked side panel with the world visible), or comparing many records (dense tables with pinned rows). [screen-space.md](screen-space.md) lists the patterns.
- study two or three references from games whose players look the same way, and write a reference sheet for each (`roblox-plan` references.md). take patterns, not looks: worked ui examples are image7 (what to fix), image8 and image9 (what to take) in `roblox-plan` artifacts/reference-examples.
- the ui follows the art style's shapes, strokes and color temperature (`roblox-plan` art-styles.md).
- map each flow from the player's side before any screen: who they are (the motivations in the game notes), what they want here, every step and decision, where they could get lost.

## grid and spacing

- 4 px base, one scale: 4, 8, 12, 16, 24, 32, 48, 64. padding inside components 8 to 16, gaps between groups 24 to 48. a value off the scale needs a reason.
- design at two reference frames side by side: 1920x1080 and a phone landscape frame (e.g. 844x390). the phone frame is the hard one, so start there.
- edge margins inside the safe area: at least 16 px on a phone, 32 to 48 px on desktop, about 5% of the screen on a TV.
- a landscape phone is short: the top bar and safe insets leave little height. a panel is laid out for that height first, with the title and main action pinned and the body scrolling between them.
- menus use columns (12 on desktop, 4 to 6 on a phone, gutter one step of the spacing scale). the hud needs no grid, it needs a fixed anchor per corner.
- white space is a feature. a dense screen with clear groups beats a sparse one with random gaps.
- mixed sizes: one large featured item (best value, new, equipped) with smaller ones around it reads better than equal tiles.
- paragraphs stay under about 60 characters per line.

## typography

- one family that fits the theme, plus at most a second for display text or numbers: two families is the limit. judge fonts with real glyphs: digits, currency symbols, the longest item name, all caps labels.
- only fonts in roblox's font library or Creator Store fonts can ship. pick them at mockup time.
- a fixed type scale. ratio 1.25 for dense ui, about 1.33 for punchy game ui (12, 14, 18, 24, 32, 42). name sizes by role: caption, label, body, heading, title, display.
- minimums at phone scale: body 14 px, labels 12 px, never below 9 px. on a TV, body around 24 px at 1080p.
- rank with size and weight before color. all caps only for short labels. roblox has no letter spacing control, so pick a font that reads well in caps.
- LineHeight near 1 for labels, 1.1 to 1.2 for paragraphs.
- even-width digits for anything that ticks (timers, currency, damage, counters). a mono or tabular display font stops the number jittering.
- copy: a button names what happens ("Buy 50 Coins", not "OK"). one name per action across the game (button "Equip", toast "Equipped"). one number format (999, 1.2K, 34.5K, 1.2M) with the exact value in a tooltip, and one time format (0:45, 12:05, then 2h 10m).
- mockups carry the real copy at its real length. lorem ipsum hides overflow.

## color

- start from jobs, not swatches: background, panel, raised panel, text, muted text, accent, danger, success, warning, disabled, rarity tiers. each job is a semantic token in the theme.
- build the palette from the **style brief**: one base hue, neutrals tinted toward it, one saturated accent. analogous palettes read calm, a complementary accent reads energetic, a rainbow reads cheap.
- the accent marks only interactable and important things. danger red is kept for danger.
- everything that tells the player what to do shares one instruction look, its own `Instruct` token group ([flows.md](flows.md)).
- contrast against what is actually behind the text: 4.5:1 for body text, 3:1 for large text (24 px, or 19 px bold) and for icons, meaningful borders and selection highlights. 7:1 is the high-contrast option.
- ui over the 3D world has no fixed background: give text a backing panel (60% opacity or more), a 1 to 2 px UIStroke, or a shadowed panel.
- saturated text on a saturated background vibrates. keep one of the two muted.
- near-black panels and near-white text (not pure #000 and #FFF on large areas) sit better with game lighting. dark panels let item colors stay vivid.
- hue always travels with a second signal: rarity and status also get an icon, shape or label (common circle, rare diamond, legendary star). red/green pairs fail most often. check with deuteranopia, protanopia and tritanopia simulation.

## motion

- motion has a job: show where something came from, confirm an action, or pull the eye to a change. it answers events. looping decoration costs frames and attention.
- durations: press 0.06 to 0.1s, hover 0.1 to 0.15s, small element in or out 0.15 to 0.2s, panel or modal 0.2 to 0.3s, full screen 0.3 to 0.4s. toast: 0.3s in and out, shown for its reading time ([screen-space.md](screen-space.md)). exits run 20 to 30% faster than entries.
- easing: Out (Quad or Cubic) for entering, In for leaving, InOut for things crossing the screen, Linear only for time-driven bars. Back Out (small overshoot) for playful pops, skipped in serious themes.
- stagger 0.02 to 0.05s per item, capped: animate the first 6 to 8 items so the last lands within about 0.3s, and show the rest at once.
- direction tells the story: a panel slides from the button that opened it (with no opener, from the screen edge nearest the panel's on-screen centre), a reward flies to its counter, a closing modal goes back where it came from.
- an interrupted transition reverses from its current pose. a close during an open tweens back from where the panel is, never snaps to the start.
- idle attention motion goes on one thing at a time: the next thing to press (one pulse) or one featured item (the best offer, the next upgrade) with a wiggle and rest (1.5s wiggle, 2s still) or slow spinning rays behind it. every other tile is still, and it is off with reduced motion.
- one change at a time. two things animating at once split attention, so sequence them.
- counting numbers run 0.4 to 0.8s with Out easing, longer for bigger changes.
- nothing flashes more than 3 times per second.
- with reduced motion on, slides become fades or snaps, and shakes, bounces and parallax drop. feedback (color, sound) stays.

## interaction states and feedback

- every interactive element: idle, hover (mouse), selected (gamepad), pressed, disabled (with the reason on hover or tap), plus focused for text input.
- map each interaction as trigger, rule, feedback, new state, with timings. this is the spec the code follows.
- response time: under 0.1s feels instant. under 1s show nothing extra (optimistic update). 1 to 10s show progress or a skeleton of the final layout. over 10s show progress, what is happening, and a cancel.
- prefer determinate progress with step text ("Loading map 2/3") to an endless spinner. a spinner, if used, runs only while waiting.
- errors sit next to what caused them and say what happened and what to do, worded from the server's reason code ("Need 120 more coins"). a red flash alone says neither.
- empty states say what goes here, why it is empty, and the next action as a button ("No pets yet. Hatch an egg").
- destructive actions (sell, delete, reset) get a confirm or a hold-to-confirm (0.6 to 1s), placed away from where the main action usually sits, plus undo where possible.
- a badge dot counts something the player can act on now (claimable, new, affordable) and clears when it is seen or claimed. a dot that is always on teaches the player to ignore every dot.
- hidden gestures always have a visible alternative (a swipe-to-close panel also has a close button).

## hud data display

- pick the form by the question:
  - how much of a resource: bar
  - the exact value matters: number, or bar plus number
  - discrete counts (ammo, lives, charges): pips or segments
  - cooldown: a wipe over the ability icon, plus seconds under about 5s
  - direction: edge arrow or compass
  - position: minimap
- length reads faster than angle, area or color. a health bar beats a health orb. use an orb only when the theme demands it, and add the number.
- bars start at zero with a fixed full width. a bigger max (level up) animates the bar's scale, not its meaning.
- damage chunk: on a hit the fill drops at once, a lighter trailing fill holds 0.3 to 0.5s then drains, so the player sees what they lost. heals fill forward in a different color.
- thresholds by shape and color together: crossing low health (25 to 30%) fires one pulse, an icon or a vignette. it does not start a loop.
- floating deltas (+50, -12) appear near what changed, then the counter updates. a gain chip pops with overshoot over its source, hangs a beat, then flies to the counter shrinking. the counter punches and counts up when it lands, not before.
- meters are heard and seen: a tap's pitch rises with the fill (0.95 to 1.45), an animated sprite speeds up with it (4 to 22 fps).
- races and shared goals: one progress bar showing every participant's headshot, the local player marked with an arrow. watching rivals is the social hook.
- personal gauges use the player's own best as the max, so the bar means "beat yourself". a display value can keep growing past a movement cap, so the number still climbs when speed cannot.
- label directly: icon next to its number, in place of a legend. units where they are ambiguous.
- several simple bars beat one combined meter.
- anything updating every frame (timers, speed) sits away from the focal point and uses even-width digits.

## design system and tokens

- tokens in three layers: primitive (Gray900, Gold500), semantic (Panel, Text, Accent, Danger), component (ButtonPrimaryBackground). screens read semantic or component tokens, never primitives or raw Color3 values.
- set up high contrast, reduced motion and the player's background transparency from day one. adding them later costs many times more.
- each component has its anatomy, every state, size rules for phone and TV, and when to use it and when not (button for actions, tabs for switching views). few props: compose small components instead of one with 30 options.
- about 80% of every screen is shared components. the rest is bespoke with a stated reason, usually the signature element from the style brief.
- names match between figma and code ("Button/Primary/Pressed" is the Button component, Primary variant, Pressed state).
- icons are one set: one grid, one stroke weight, one light direction (export sizes in [handoff.md](handoff.md)). an emoji used as an icon ignores all three.

## prototyping and playtests

- grey box before color: shapes, real copy and the flow.
- map each flow (buy, equip, join a round) as screens and choices, including errors, empty states and back. the happy path alone hides most problems.
- count taps and gamepad presses to the main actions. more than 3 to reach a frequent action is a smell.
- playtest with 3 to 5 fresh players per question. give a task, stay silent, and write down where they hesitate or misclick. hesitation is the finding. with no players at hand, a fresh agent given only the screenshot and the task stands in for the five-second check, not for feel.
- change one variable per iteration (layout, then color, then motion) so you know what helped.

## critique

- set the brief first: the screen's job, the player, the device, the stage (grey box or final).
- three levels, in order: strategic (does the screen solve the right problem), structural (flow, hierarchy, grouping, tap count), stylistic (color, type, spacing). pixels are polished only once the flow works.
- every finding is observation, impact, fix: "currency text is 11 px on phone and 2.8:1 over the sky, players miss their balance, use 14 px with a 1.5 px stroke", not "text is hard to read".
- separate taste from quality. a note that cannot be tied to the brief, a number or a principle is preference.
- scores and the done bar live in `roblox-critic` ([rubrics/ui.md](../roblox-critic/rubrics/ui.md)).
