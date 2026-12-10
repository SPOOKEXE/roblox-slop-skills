# mockup to roblox handoff

the approved mockup is the reference, and the port must match it side by side. most port bugs are things the mockup never specified.

## what the mockup specifies

- every state from SKILL.md, at the phone frame and the desktop frame, plus a TV frame when console is supported.
- tokens by name, not value: "Panel, Space16, Heading", not "#222, 16px, 24px".
- interactions as if-then rules with timing: "on press, the button scales to 0.94 in 0.08s Quad Out. on release it opens Shop from the right in 0.25s Cubic Out".
- edge cases: the longest item name, a 7-digit balance, an empty inventory, 200 items, translated text 40% longer, the largest player text size, the smallest phone.
- reading order and gamepad selection order (numbered on the frame), and what B does on every screen.
- a label for every icon-only button, shown as a tooltip on hover or selection.

## figma structure

- frames built with auto layout and components, with a variant per state.
- layer and component names match the code: "Button/Primary/Pressed", "ShopItem/Rare". consistent names let a converter or an agent map them. "button v3 final" does not.
- tokens as figma variables, exported as json into the theme module, so no value is retyped from a screenshot.
- only fonts that exist in roblox. a font with no roblox match blocks the port.
- review the mockup with whoever ports it before building: can every part be made from existing components? list what is missing.

## generated mockups

when an image model or html generator makes the mockup:
- lock layout, hierarchy and copy first. then change one variable per round (accent, density, style lane), so each round shows what that change did.
- put a constraints card in every prompt: font, palette with one accent, spacing scale, dark or light, the exact copy lines, and what not to add (no extra text, no logos).
- generated text is untrusted. set the real copy in figma or html afterwards.
- keep a local folder of reference shots from the **style brief** and point every prompt at it, instead of hoping the model remembers the style.

## property map

| design | roblox |
|---|---|
| auto layout frame | Frame + UIListLayout (FillDirection, Padding = gap) + UIPadding |
| hug contents | AutomaticSize on that axis |
| fill container | UIFlexItem FlexMode Fill, or the layout's HorizontalFlex / VerticalFlex Fill |
| space between | UIListLayout HorizontalFlex SpaceBetween |
| wrap | UIListLayout.Wraps |
| fixed width | Offset under the root UIScale |
| min / max width | UISizeConstraint |
| grid of equal cards | UIGridLayout + UIAspectRatioConstraint inside it |
| constraints (left, center, right, scale) | AnchorPoint + Position Scale 0 / 0.5 / 1, or Scale size |
| corner radius | UICorner |
| stroke inside / center / outside | UIStroke BorderStrokePosition Inner / Center / Outer |
| drop shadow | UIShadow (Mode Text for a text shadow) |
| inner shadow | UIShadow with Inset on |
| background blur | not available on ui. bake it into an image, or blur the world with a Lighting BlurEffect behind a scrim |
| linear gradient | UIGradient (Rotation, Color and Transparency sequences) |
| radial or angular gradient | UIGradient Type Radial, Elliptical or Conical |
| layer opacity on a group | CanvasGroup GroupTransparency (static panels only) |
| text style | FontFace + TextSize token + LineHeight |
| letter spacing | none. pick a font that does not need it |
| ornate frame or textured panel | ImageLabel with 9-slice |
| component variants and states | component state in code, or StyleRule ":Hover" / ":Press" / ":NonInteractable" |
| hover and press transitions | tweens from the theme's motion tokens, or StyleRule:SetPropertyTransition |
| key or button hint | InputActionLabel bound to the action |
| player avatar | ImageLabel with an `rbxthumb://type=AvatarHeadShot` url |
| 3D item preview | ViewportFrame with its own camera |
| prototype links | menu stack open, close and back calls |

## assets

- export at 2x the largest on-screen size, as png.
- 9-slice frames: write each SliceCenter rect (in pixels) next to the asset id.
- icons export on one grid (e.g. 64 px with 4 px padding), white on transparent where they are tinted in code with ImageColor3.
- sprite sheets keep 2 px transparent gutters between cells.
- keep every asset id in one assets module, never inline in screens.

## port order

1. tokens into the theme module (and the stylesheet, if used).
2. shared components (button, panel, list item, modal, toast), each checked alone at phone, desktop and TV size.
3. screens composed from components. one-offs need a reason.
4. side-by-side screenshots of the mockup frame and the roblox screen at the same resolution and state (`roblox-verify`).
5. a difference means fixing the port or updating the mockup. the two never drift silently.
