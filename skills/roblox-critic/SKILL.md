---
name: roblox-critic
description: Score Roblox work out of 10 per metric with fresh critic agents, and turn the scores into ranked, concrete fixes. Use after roblox-verify collects evidence for a piece or ladder step, when asked to review or rate Roblox work, or when work stops improving round after round.
---

# roblox-critic

the **critic** judges finished work inside its own domain, scores it, and says exactly how to make it better. repeating "make it better" with no plan improves fast, then stalls into turning the same knobs back and forth. a bar set before building, scores per part, and research when a fix fails beat many blind rounds.

## the round

1. set the bar before building (below). done when the piece's checklist is written and the reference is scored.
2. brief fresh critics with [artifacts/critic-brief-template.md](artifacts/critic-brief-template.md) (who critiques, below). done when each has the evidence, the **style brief**, the reference sheet, the rubric and the bar, and nothing from the builder.
3. each critic scores and reports (scoring honestly, report). done when every metric holds a score with its evidence, an n/a with its reason, or "not shown".
4. check the **done bar**. met: the piece climbs. not met: the builder fixes the lowest part and every major finding, `roblox-verify` re-captures from the same **shot list**, and a fresh critic scores the new round.
5. append the score table to `scores.md` in the game notes, and run the stall checks on it.

## set the bar before building

- for every part of the piece (shell, light, haze, water; or hud, shop, inventory), write down what good looks like. real-world reference for realism, the style brief and references for stylised work.
- build that description into a checklist. example, a zombie apocalypse street:
  - story: every area answers "what happened here"
  - wear: grime, broken windows, rust, cracks, overgrowth, scorch marks
  - density: no empty patches the player walks through
  - repetition: no prop recognisable twice in one shot
  - scale: doors, cars and stairs right next to a standard character
- score each part out of 10 against it before the first fix.
- a piece built from a reference: every line of its reference sheet is a checklist item, and a missing signature detail is a major finding.
- score the reference too (e.g. the reference = 8.5). this calibrates the critic, so scores mean the same every round.
- fix the lowest scoring part first. the weakest part drags the whole piece down most.

## who critiques

- hero pieces: two fresh critic subagents, one on a heavy model, one on a standard model (see `roblox-orchestrate`). where they disagree by 2+ points on a metric, the lower score stands until the next round.
- common and background pieces: one fresh critic on a standard model.
- critics act as art directors (or lead engineers for code). they get the evidence from `roblox-verify`, the style brief, the reference and the rubric. the builder's notes, reasons and effort stay with the builder: a critic who knows how hard a thing was to make scores the effort.
- a gut check runs with the scores: "would a player call this cheap, unfinished or an asset flip?" for realistic work: "would a stranger call this CG?"

## scoring honestly

critics drift generous. these rules hold the scale still.
- every score cites its evidence: the shot, frame, test line or number. a metric the evidence does not show is "not shown", which fails the bar until the shot or number exists. the report asks for it by name ("a grayscale shot of the shop", "the 2-client playtest block").
- a metric that cannot apply to the piece (variety on one button, theme fit on a data module) is n/a with a one-line reason.
- between two scores, the lower one. an 8 or above names the specific thing a player would notice or screenshot; without that sentence it is a 7.
- read each image at full size, then crop into each region. defects hide at thumbnail size.
- judge from the player's camera and distance for the tier. hero pieces get a close-up pass too.
- judge change from the **comparison board** (`roblox-verify`): this round next to the last, same camera. a score goes up only for a difference visible on the board.
- code is scored from the diff and the evidence lines. a behaviour claimed with no test, log line or playtest block behind it counts as missing.
- the piece is scored as it stands. "will be fixed later" and "placeholder" change nothing.

## score anchors

- 1-3: placeholder, broken, or clearly wrong.
- 4-5: works, but generic. looks like a default or a free model.
- 6-7: solid. fits in a released, decent roblox game.
- 8-9: front-page quality. players notice and screenshot it.
- 10: genre-defining. people copy it.

## done bar

- hero tier: every metric 8+.
- common tier: every metric 7+.
- background tier: every metric 6+, judged from player distance.
- and no major finding left from any critic, and no metric "not shown".

a finding is major when a player would notice it in normal play, when it breaks the style brief or a signature detail of the reference, or when it is a correctness, security or data fault. everything seen only by looking for it is minor.

### auto-fail

any one of these fails the piece, whatever the scores (rules in `roblox-platform`):
- a receipt granted without a saved PurchaseId check, or PurchaseGranted returned before the grant is saved.
- a paid random item (roll, spin, pack, chest) without a server-side PolicyService check.
- displayed odds that differ from rolled odds: hidden luck, silent pity, near-miss reel fillers.
- bots presented as real people.
- currency written anywhere but the wallet owner module.
- a spend (currency, spin, daily claim) taken before a grant that can still fail.
- a player let into play, earning or saving on default data after their record failed to load.
- a value the client sent used as truth: a price, a damage number, a hit position, ownership, a datastore key.

## when a fix fails: research, then change method

- if a problem survives one fix, stop guessing. research how professionals build that thing (web search, devforum, roblox docs, blender and artist tutorials, gdc talks, games known for it), then rebuild it their way.
- change the method, not the knob. fake light rays made from glowing cards stay fake at every brightness. real light through real fog with shadows on is a different method.
- get the physically real or structurally correct version first (real light, real materials, real data flow), then design on top of it.
- stall checks, using `scores.md` in the game notes:
  - the last 3 rounds each changed only a small part of the result
  - a value went up, then down, then up again
  - a shot or piece barely changed across 3+ rounds
  - the same finding appears in two rounds

  any of the first three means rebuilding that piece from scratch with a new approach (new camera, new layout, new structure), not another tweak. the fourth sends that finding to research before its next fix.
- a piece that fails the bar twice at one **ladder step** moves to a heavy model with the findings and the shots (`roblox-orchestrate` picking models).

## metrics

every domain scores these:

| metric | what it checks |
|---|---|
| theme fit | matches the style brief and the game's theme |
| design | clear idea, strong shapes and structure, reads at a glance |
| layout | arrangement, spacing, flow, hierarchy |
| taste | restraint, nothing ugly or try-hard, feels made by someone who cares |
| detail | the small-detail layers from `roblox-polish` are present where they help |
| consistency | same style, scale and quality across the piece and its neighbours |
| variety | no visible repetition, variants used |
| technical quality | none of the domain's common mistakes (see the rubric file) |
| performance | within the budgets in `roblox-verify` |
| fun / feel | satisfying to look at, use or play. juice where it belongs |

then add the domain rubric. each lists its own metrics and that domain's common mistakes; every common mistake found in the evidence is a finding.
- [rubrics/scripting.md](rubrics/scripting.md) (also data, purchases and cross-server code from `roblox-platform`)
- [rubrics/building.md](rubrics/building.md) (environment, architecture, interiors, city layout)
- [rubrics/modeling.md](rubrics/modeling.md)
- [rubrics/animation.md](rubrics/animation.md)
- [rubrics/ui.md](rubrics/ui.md)
- [rubrics/effects.md](rubrics/effects.md) (vfx and lighting; see `roblox-vfx`)
- [rubrics/audio.md](rubrics/audio.md) (scored from logs, the audit and the user's listening notes)
- [rubrics/gameplay.md](rubrics/gameplay.md)

## report

the critic returns, in the shape of [artifacts/report-example.md](artifacts/report-example.md):
1. a score table: metric | score | evidence (which shot, frame, test or number) | top fix.
2. findings ranked major / minor. each says where (the shot, or the file and line), what is wrong, what it costs the player, and the fix with its numbers. not "make it better", but "darken the window frames to match the brick and add grime decals at the base".
3. the lowest scoring part, which the builder fixes first.
4. any finding that already survived one fix, flagged for research.
5. evidence asked for: each "not shown" metric and the shot or number that would score it.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/critic-brief-template.md](artifacts/critic-brief-template.md): the brief each fresh critic gets
- [artifacts/report-example.md](artifacts/report-example.md): a filled-in critic report
