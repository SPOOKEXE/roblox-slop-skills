<!-- PREFERENCES_START -->
- Complete everything doable now; never leave TODO stubs or deferred follow-ups.
- Never add Claude co-author credits or generated footers.
- Never use em dashes in code, docs, or responses.
- Always load the `grug` skill (`/grug` also activates it).
- On `/goal` or "fully implement" requests, implement end-to-end: handle edge cases and add lightweight profiling/debug hooks where useful, without over-engineering.
- Ask concise questions when requirements are ambiguous rather than guessing.
- Only stage and commit files you modified; other agents or the user may be working in parallel.
<!-- PREFERENCES_END -->

<!-- WORKING_START -->
- Prefer comprehensive scenario tests that verify multiple behaviors in one pass over many isolated smoke tests that repeatedly reload heavy scenes.
- Comment concisely above functions, classes, and non-obvious branches to explain usage and intent. Never write changelog-style comments, and update existing comments when behavior changes.
- Keep status updates brief: list only what changed and what is next. Do not dump whole-project summaries or bloat docs unless asked.
- Use `uv` for Python package and environment management.
- Never declare a task done until typechecks, linters, and relevant scenario tests pass.
- Never use pip/poetry/npm when uv is the project standard; check lockfiles before running package commands.
- Never run destructive git commands (reset --hard, checkout --, clean -fd) without explicit approval; other agents may have uncommitted edits.
<!-- WORKING_END -->

<!-- DESIGN_START -->
- Visual baseline: dark mode, true black (`#000`) background, white (`#fff`) primary text, muted zinc/neutral grays (`#71717a` to `#a1a1aa`) only for secondary metadata, and at most one crisp accent color for active/interactive states.
- Layout & density: maximize information density with tight spacing, sharp corners (`0px` to `4px` radius), and `1px` hairline borders (`#1f1f23`) or alignment instead of padded cards, drop shadows, or pill badges.
- Typography & copy: minimal, functional copy with zero filler or section eyebrow labels. Use `font-variant-numeric: tabular-nums` and monospace for metrics, IDs, timestamps, and tables.
- Restraint: no decorative icons, gradients, glassmorphism, or empty-state illustrations.
- Performance & motion: zero continuously repainting CSS animations (no pulse, shimmer, spin, or animated blur/shadows) and no `backdrop-filter: blur()`. Limit transitions to short (`<=150ms`) `opacity` or `transform` changes triggered strictly by user input.
<!-- DESIGN_END -->

<!-- SKILLS_START -->
- `start-anything`: Run first at the start of any non-trivial task, on stage changes (explore, plan, build, verify, polish, ship), or when crossing environments (Roblox, Blender, game engines, web) to route to the right skills and docs.
- `dense-planner`: Use for moderate-to-complex architecture or multi-file implementation planning before writing code.
- `roblox-*`: Use whenever working in Roblox/Luau for engine quirks, API docs, and domain best practices.
<!-- SKILLS_END -->
