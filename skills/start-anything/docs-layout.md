# docs layout

how a repo's documents for agents are laid out and kept true. read when a repo has no agent guide, when the user asks to set one up, or when adding, moving or retiring a doc. follow the repo's own layout where it has one; this is the default.

## the agent guide

- one root guide, `AGENTS.md`. `CLAUDE.md` holds one line pointing at it, plus any rule that must never be missed. one source of truth, never two guides that drift.
- the root guide is policy: the hard rules, a numbered read-first list, where the commands live, how work is reported. it is short enough to read every session.
- every major folder carries its own `AGENTS.md` with that folder's invariants: what it owns, what it may depend on, the rules that catch real mistakes there. read the folder's guide before changing anything in it.
- some files are protected: the guides and rule docs change only when the user asks or approves. nothing gets dumped into them.

## rule docs

split by question, so each is read when its question comes up:

| doc | answers |
|---|---|
| `docs/CODE_FORMAT.md` | how the code looks: naming, layout, comments, what the formatter cannot catch |
| `docs/CODE_DOCUMENTING.md` | where comments go and what tags exist |
| `docs/CODE_QUALITY.md` | the review checklist, written as questions ("did you think about it"), short enough to finish in a few minutes |
| `docs/CODE_BAD_PRACTICES.md` | anti-patterns, each with why and the better way, and the tool that finds them |
| `docs/CODE_ARCH.md` | the map: layers, dependency rules, where a new thing goes, and the decisions with their reasons |
| `RUNNING.md` | every command: build, run, test tiers, tools. read before inventing a command line |

a game project adds its game notes (`docs/game/`, from `roblox-orchestrate`): style brief, words, systems, pieces, decisions and standing rules, backlog, feedback, references, explorations.

## planning docs

| doc | holds | rules |
|---|---|---|
| `ROADMAP.md` | versions, each a checkbox list of work | the current version is marked. a partly done item is split: the done part checked, the rest a new unchecked item. a version stays open until its checks pass or the user agrees to defer |
| `docs/DEFERRED.md` | work that needs systems that do not exist yet | numbered items (`D00001`), newest first, never reused. closed items are removed, not marked; the decision goes in the commit. anything doable now is done, never deferred |
| `docs/system-plans/` | one design plan per system before it is built | presented to the user, changed until approved, then built |
| `docs/future-work/` | ideas and plans not yet scheduled | promoted to the roadmap only with the user |
| `docs/<area>/` | reference docs for systems that exist | updated in the same change as the code |
| `docs/retired/` | closed registers and superseded plans | kept for history, never read as current |

the planning loop: plan, present to the user, change, repeat until the user is happy, build once told. on completion, prune: fold the plan into the reference docs and retire it.

## skills and commands in the repo

- `.claude/` (or the agent's equivalent) holds checked-in skills and commands, with a README listing each.
- a skill is a way of working, reusable across tasks. a command is a procedure for a task the repo does often.
- both say why, not only what: a step with no reason gets skipped when it is inconvenient.
- both sit under the guide's rules. a skill changes how work is approached, never whether the rules apply.

## keeping docs true

- a doc changes in the same change as the code it describes. a doc that names something that no longer exists is wrong.
- a rule the build does not check is written as a convention in the relevant guide, or the build is made to check it. no rules that live only in memory.
- docs describe the current state. "next" or "planned" in a reference doc goes stale the day it ships.
- report honestly: what was run, what was skipped, what could not be checked. never silently reduce scope; finish the rest and name the gap.
- prefer the environment as the source (the task runner, `--help`, config files). a doc restating a one-command lookup goes stale; a doc explaining why does not.
