# ui rubric

judge strategy (does the screen solve the right problem), then structure (flow, hierarchy, tap count), then style. every finding is observation, impact, fix, with a number where one exists (px, contrast ratio, seconds, presses).

| metric | what it checks |
|---|---|
| hierarchy | one focal point per screen that does its job, three levels at most, passes the blur and five-second tests |
| readability | body 14 px+ on phone and about 24 px on TV, 4.5:1 contrast over the real scene behind it (3:1 for large text and icons) |
| usability | main actions in 3 taps or presses or fewer, no dead ends, clear back and close everywhere, B closes on gamepad |
| states | every state designed (hover, selected, pressed, disabled with reason, empty, loading, error, first-time, not enough currency) |
| feedback and juice | every press answers within 0.1s, motion has a job and the right easing, rewards scale with their size |
| hud data | the right form per value (bar, number, pips, cooldown wipe), damage and deltas readable at a glance, the action center clear |
| screen space | every element in its zone, no overlaps in the worst case, notices through one queue, one meaning shown once |
| cross-platform | phone, tablet, desktop and TV layouts, safe insets, touch targets 44 px+, full gamepad navigation, prompts follow the active input |
| accessibility | player text size, background transparency and reduced motion honored, nothing relies on color or sound alone |
| onboarding | a new player understands what to do without reading a wall of text |
| ui code | state apart from view, shared components, theme tokens used, one menu stack, no per-update instance creation |

## common mistakes

- a generic look that ignores the theme
- everything emphasised: several bright accents, bold everywhere, no clear focal point
- equal-sized cards with no featured item, or random gaps off the spacing scale
- text too small on phone, or TextScaled labels each at a different size
- text over the world with no stroke, backing panel or shadow, unreadable over sky or snow
- state or a warning carried by sound alone, missed with the game muted
- open menus, drafts or hud state lost on respawn
- rarity or status shown by color alone
- buttons under the thumb zones, the jump button or the top bar, or under 44 px on phone
- broken or missing gamepad navigation: selection escapes the menu, starts nowhere, or is lost on close
- input prompts that show keyboard keys to gamepad or touch players
- no feedback on press, or motion with no job (looping glows, pulsing icons, endless spinners)
- slow or wrong easing: menus that take over 0.4s to open, exits slower than entries
- hud covering the action, or showing everything all the time
- offset-only sizing that breaks on other screens, or Scale panels with no aspect constraint stretching on ultrawide
- interactive ui with ScreenInsets None, hidden behind a notch or the top bar
- player text size or reduced motion settings ignored
- blank empty, loading or error states, or errors that do not say what to do
- numbers on screen that do not come from server state
- phone layouts made by walking descendants and stripping constraints instead of building a phone layout
- two separate optimistic-update mechanisms in one project
- data updates that create new gui instances instead of updating existing ones
- menus that leave gameplay or touch controls usable underneath, or leave a held action stuck
- a modal with no full-screen backing, so clicks fall through to buttons or the world behind it
- CanvasGroup wrapped around the whole hud, or its Size animated
- Color3, font or DisplayOrder literals outside the theme, or DisplayOrders escalating into a layering arms race
- one giant ui module that requires and inits every screen, or a screen module far past 500 lines
- two ui building styles mixed (code-built with literals beside authored templates)
- UDim2 helpers that rebuild with fromScale and silently drop Offset
- decorative loops that never stop, or a per-frame loop re-querying tags and walking ancestors
- polling loops that run while the screen is closed, or waits with no bound
- typewriter text paced by a wait per glyph, so speed follows frame rate
- reduced motion never read anywhere in ui code, or no PreferredInput handling at all
- a loading screen with no watchdog, a bar that fills and then waits, or post-join popups stacked on top of it
- several popups at join (daily reward, offer, update notes) shown at once instead of one at a time, the rest left as badges
- a badge dot that is always on, or that stays after the thing was seen or claimed
- emoji used as icons, or icons from mixed sets (different grid, stroke weight or light direction)
- prompts that each draw their own banner, flicker from one to the next, or keep showing after the player did the thing
- tapping a shop tile buys it instead of selecting it
- a shop preview or reward preview that does not come from the real asset or the server's payout function
- reveals, wheel spins and toast queues that cannot be skipped or cancelled, or announce a result twice
- each surface with its own rarity colors instead of one resolver
- a store icon made by padding wide art with blurred copies: cropped logo, tiny hero, small text
- pass icons as dark in-world renders that vanish at 64 px, or objects outside the circle crop
- pass names truncated before the benefit, or wasting width on "Gamepass"
- purchase modals stacked on each other, or on a loading screen
- Robux prices typed into the ui instead of read from Roblox
- a cluttered hud: many panels, fonts and colors fighting, where one small cue (a few stars for difficulty) would do
- a non-critical panel in the center of the screen, over the action or a world prompt
- two elements drawn in one slot (a warning pill over the zone banner)
- one warning shown twice in two styles ("turn back" as a banner and as a center panel)
- toasts and warnings from many systems with no shared queue, so they stack and overlap
- edge lists (timers, quests, buffs) with no spacing and no limit
