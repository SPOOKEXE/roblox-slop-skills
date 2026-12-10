# capture steps with the studio mcp

tool names change. list the server's tools first, and match these steps to what exists.

1. `get_studio_state`: confirm the right place is open, note the `studio_id`.
2. read `docs/game/shot-list.md` for this scene's camera rows.
3. set the game's real lighting (the scene's time of day and post effects) if edit mode differs from play.
4. for each row: `screen_capture` with the row's camera position and look-at target. save it as `<shot name>-<piece>-step<n>-round<n>.png`.
5. for motion (animations, vfx, ui transitions): start a playtest with `start_stop_play`, trigger the action with the keyboard and mouse input tools / `character_navigation` or `execute_luau`, and capture a frame strip (several captures, or a short video when supported).
6. run `perf-snapshot.luau` with `execute_luau` on Server and Client during the playtest, and save both lines.
7. run `playtest-check.luau` with `execute_luau` on Server and Client, and read the console output tool (`get_console_output` or `console_output`) for errors and warnings.
8. stop the playtest, then put each screenshot next to its reference image for the critic.
