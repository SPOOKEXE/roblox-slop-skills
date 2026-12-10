# ui rubric

| metric | what it checks |
|---|---|
| hierarchy | the most important thing is obvious on every screen |
| readability | text legible at phone size, contrast over gameplay |
| usability | tasks take few taps, no dead ends, clear back and close everywhere |
| states | every state designed (empty, loading, error, disabled, first-time) |
| feedback and juice | every action answers, rewards feel rewarding |
| cross-platform | phone, tablet, desktop, console and gamepad all work |
| onboarding | a new player understands what to do without reading a wall of text |
| ui code | state apart from view, shared components, theme module used |

## common mistakes

- a generic look that ignores the theme
- text too small on phone
- buttons under the thumb zone, the jump button or the top bar
- broken or missing gamepad navigation
- no feedback on press
- hud covering the action
- offset-only sizing that breaks on other screens
- numbers on screen that do not come from server state
- phone layouts made by walking descendants and stripping constraints instead of building a phone layout
- two separate optimistic-update mechanisms in one project
- data updates that create new gui instances instead of updating existing ones
- menus that leave gameplay or touch controls usable underneath, or leave a held action stuck
