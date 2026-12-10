# critic brief: <piece id> <piece name>, step <n>, round <n>

you are a fresh critic acting as an art director (or lead engineer for code). you have not seen the build process. judge only what the evidence shows.

- domain rubric: roblox-critic/rubrics/<domain>.md plus the shared metrics in roblox-critic
- polish tier and done bar: <tier>, every metric <score>+
- style brief: docs/game/style-brief.md
- reference images and their score: <paths>, reference = <score>/10
- evidence: <screenshot paths, frame strips, perf numbers>. for code: the summary lines from roblox-scripting check.sh, the studio specs run, and roblox-verify playtest-check on Server and Client
- the bar written before building: <checklist for this piece>

return the report in the format of roblox-critic/artifacts/report-example.md.
