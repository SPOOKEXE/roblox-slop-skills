# tooling

code lives in git and syncs into Studio. the place file holds the world (maps, models, lighting).

## where to edit

- a repo with a `*.project.json`: the files on disk are the source. edit them with file tools. the Studio script editor and the studio mcp script edit tools (`multi_edit`) write to the synced copy, which the next sync overwrites and git never sees. use the mcp to read the place, run luau, playtest and capture.
- a place with no project file: the scripts live in the place, so they are edited through the mcp. say so in the report, since there is no diff to review and no check script to run.
- after editing on disk, confirm `rojo serve` is connected before a playtest. a playtest of a stale sync tests the old code.

## toolchain

- pin every tool in `rokit.toml` (rojo, luau-lsp, selene, stylua, lune, wally or pesde) with `rokit add <owner>/<tool>`. `rokit install` fetches them on a new machine, `rokit install --no-trust-check` in ci. a tool the docs or scripts use but the toolchain does not pin is a broken setup.
- one check script runs everything the bar needs, locally and in ci: [artifacts/check.sh](artifacts/check.sh) (format check, lint, type check, lune tests, rojo build).

## rojo layout

```
default.project.json   game tree, ships
test.project.json      game tree plus tests/, never ships
src/shared/            ReplicatedStorage.Shared: rules, configs, enums, types
src/server/            ServerScriptService.Server: one bootstrap Script, Systems/<Feature>/
src/client/            StarterPlayer.StarterPlayerScripts.Client: one bootstrap LocalScript, Systems/<Feature>/
tests/                 ServerScriptService.Tests: studio specs (test project only)
lune/                  lune tests and build scripts, not synced
```

- file names map to instances: `Name.server.luau` is a Script, `Name.client.luau` a LocalScript, `Name.luau` a ModuleScript. `init.luau` (or `init.server.luau`, `init.client.luau`) turns its folder into that script with the other files as children.
- `Name.meta.json` sets properties on a sibling (or on a folder via `init.meta.json`). `Name.model.json` describes a small instance tree in json.
- services in the project file need `$className`. a folder mapped with `$path` replaces the instance's children unless `$ignoreUnknownInstances` is true, which keeps Studio-made children (maps, models) alive.
- no spaces in file names. one extension (`.luau`) everywhere.
- one entry script per side. every other file is a ModuleScript the loader or a sibling requires. a loose LocalScript beside the bootstrap is a second entry point with its own boot order.
- a feature with private helpers is a folder with `init.luau` (the system) and its helpers as children, so the loader still sees one ModuleScript per system.
- server-only code never goes under ReplicatedStorage or ReplicatedFirst. clients download everything there.
- `rojo serve` plus the Studio plugin for live sync. `rojo build default.project.json -o build.rbxl` in ci proves the tree is valid.

## luau-lsp and types

- `rojo sourcemap --watch default.project.json -o sourcemap.json` keeps a sourcemap for luau-lsp, so `ReplicatedStorage.Shared.Rules` and string requires resolve to real files and types. regenerate it after moving files, or types silently become `any`. add `--include-non-scripts` when code indexes folders or models the project file maps, so those paths resolve too.
- `.luaurc` at the root: `{ "languageMode": "strict" }` makes strict the default for every file the tools see.
- ci type check: `luau-lsp analyze --sourcemap sourcemap.json --definitions=globalTypes.d.luau src`. zero errors is the bar.
- `globalTypes.d.luau` is the roblox api as types, from `scripts/globalTypes.d.luau` in the luau-lsp repo. `analyze` does not download it: fetch the current one in the check script or ci, since an old copy misses new apis and reports them as errors.
- one solver everywhere. the new type solver is `--flag:LuauSolverV2=true` on `analyze` and `luau-lsp.fflags.enableNewSolver` in the editor. the editor, the check script and Studio run the same one, or an error shows in one and not the others.
- wally's generated link modules hide package types from luau-lsp. after every install: `rojo sourcemap default.project.json -o sourcemap.json`, then `wally-package-types --sourcemap sourcemap.json Packages/`.

## lint and format

- selene with `std = "roblox"` in `selene.toml`. report the real warning count. zero warnings is the bar; an allow is a one-line comment saying why.
- stylua with a committed `.stylua.toml` (tabs, `column_width = 120`). `stylua --check src` in ci, `stylua src` to fix. formatting is the tool's job: run it instead of hand-formatting.
- syntax newer than the pinned stylua or selene fails the format or lint step as a parse error. bump the pin, or keep that syntax out until the tools read it.

## packages

- wally (`wally.toml`, `wally install`) or pesde. pick one per project.
- shared packages map into ReplicatedStorage, server-only packages into ServerScriptService or ServerStorage.
- the generated `Packages/` folder is not committed. the lockfile is.
- pin exact versions. every dependency is code you now own; prefer a 50-line module of your own over a package for small jobs.
- one library per job, unused packages removed, no forwarding wrappers: [design.md](design.md), dependencies. a vendored or renamed copy of a package is still that package: it is not committed, and it counts as the one library for its job.

## lune

- lune runs luau outside Roblox: pure-module tests, build and asset scripts, data migrations against exported files.
- `lune run lune/tests/<name>.test.luau`. see [testing.md](testing.md) and [artifacts/lune/harness.luau](artifacts/lune/harness.luau).
- lune has no instances, no `game` and no engine. anything needing them is tested in Studio.
- `lune setup` writes the type definitions that let the editor resolve `@lune/fs` and the other builtins.
