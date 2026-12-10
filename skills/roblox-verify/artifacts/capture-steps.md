# capture steps with the studio mcp

tool names change between builds. list the server's tools first, and match these steps to what exists. every call takes the `studio_id` of the Studio it targets.

1. `list_roblox_studios` for the `studio_id`, then `get_studio_state`: confirm the right place is open.
2. read `docs/game/shot-list.md` for this scene's camera rows.
3. set the game's real lighting (the scene's time of day and post effects) if edit mode differs from play.
4. for each row: `screen_capture` with the row's camera position and look-at target. save it as `<shot name>-<piece>-step<n>-round<n>.png`.
5. for motion (animations, vfx, ui transitions): start a playtest with `start_stop_play`, trigger the action with `user_keyboard_input`, `user_mouse_input`, `character_navigation` or `execute_luau`, and capture a frame strip (several captures, or a short video when supported).
6. run `perf-snapshot.luau` with `execute_luau` on Server and Client during the playtest, and save both lines.
7. run `playtest-check.luau` with `execute_luau` on Server and Client, and read `get_console_output` for errors and warnings.
8. stop the playtest. open every capture, write its one-line note (what it shows, any defect), then put each screenshot next to its reference image and build the comparison board with `compare-board.py`.
