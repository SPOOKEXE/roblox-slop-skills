"""python3 -m unittest discover -s scripts (from the skill folder)."""
import subprocess
import tempfile
import unittest
from pathlib import Path

import plan_check

GOOD = """# X plan
## Goal
Crates open in 16 ms. [U]
## Decisions for you
None.
## Known
`src/store.cpp:2` holds `CrateStore`. [C]
## Unknown
| # | question | probe | settles |
|---|---|---|---|
| U1 | how many repeat? | count by hash | under 30 %: drop S2 |
## Joins
None.
## Model
One rule.
## Placement
No hot path.
## Instruments
`CrateProbe` (new) counts opens. `CrateProbe` is read late.
## Goes away
New area.
## Slices
| id | what | done when | command | stop when |
|---|---|---|---|---|
| S1 | probe | P1: 100 opens counted as 100 | `just crates` | over 1 ms |
## Not doing
Trading.
"""


class PlanCheck(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.repo = Path(folder.name).resolve()
        (self.repo / "src").mkdir()
        (self.repo / "src/store.cpp").write_text("// store\nstruct CrateStore {};\n")
        (self.repo / "justfile").write_text("preset := 'dev'\ncrates COUNT='1': build\n\techo\n@build:\n\techo\n")
        (self.repo / "src/flags.cpp").write_text('read("GAME_FAST_OPEN");\n')
        (self.repo / "notes.md").write_text("MaterialService would own these.\n")
        subprocess.run(["git", "init", "-q", str(self.repo)], check=True)

    def run_on(self, text):
        plan = self.repo / "plan.md"
        plan.write_text(text)
        return plan_check.check(plan, self.repo)

    def test_a_sound_plan_passes(self):
        self.assertEqual(self.run_on(GOOD), ([], []))
        # Short switch names, settings before a recipe, chained recipes, proposed recipes and removed names all pass.
        extra = "`FAST_OPEN`, `just preset=release crates 5 && just build`, `just lab` (new), `just lab 3`, `OldVault` (gone)."
        self.assertEqual(self.run_on(GOOD.replace("Trading.", extra)), ([], []))

    def test_each_fault_is_named(self):
        faults = {
            ("CrateStore", "CrateVault"): "name not in the repo: `CrateVault`",
            ("src/store.cpp:2", "src/vault.cpp:2"): "path not in the repo: `src/vault.cpp:2`",
            ("| count by hash |", "| |"): "unknown U1: no probe",
            ("| `just crates` |", "| |"): "slice S1: no command",
            ("P1: 100 opens counted as 100", ""): "slice S1: no gate",
            ("Trading.", "`SLOW_OPEN`"): "name not in the repo: `SLOW_OPEN`",
            ("Trading.", "`just build && just crate`"): "no such recipe: `just crate`",
            ("Trading.", "`python3 tools/census.py --all`"): "missing script: `tools/census.py`",
            ("Trading.", "`CrateStore` (gone)"): "marked (gone) but still there",
            ("Trading.", "`src/vault.cpp` (gone)"): "history never had it",
            ("Trading.", "TBD"): "placeholder",
            ("Trading.", "Trading \u2014 later."): "em dash",
            ("## Joins\nNone.\n", ""): "section missing: Joins",
        }
        for (old, new), expected in faults.items():
            with self.subTest(expected):
                errors, _ = self.run_on(GOOD.replace(old, new))
                self.assertEqual(len(errors), 1, errors)
                self.assertIn(expected, errors[0])

    def test_a_names_block_is_counted_and_looked_up(self):
        def with_block(block):
            return self.run_on(GOOD.replace("Trading.", f"```names {block}\n```"))[0]

        self.assertEqual(with_block("2\nFAST_OPEN CrateStore"), [])
        self.assertEqual(with_block("3\nFAST_OPEN CrateStore FAST_OPEN SLOW_OPEN notes"),
                         ["names block says 3, holds 4", "names block has `FAST_OPEN` twice",
                          "names block: no code has `SLOW_OPEN`", "names block: no code has `notes`"])

    def test_doubtful_things_are_warnings(self):
        doubts = {
            ("P1: 100 opens counted as 100", "it works well"): "can anyone fail this gate",
            ("CrateStore", "MaterialService"): "only documents mention",
            ("store.cpp:2", "store.cpp:90"): "the file has 2 lines",
        }
        for (old, new), expected in doubts.items():
            with self.subTest(expected):
                errors, warnings = self.run_on(GOOD.replace(old, new))
                self.assertEqual(errors, [])
                self.assertIn(expected, " ".join(warnings))


if __name__ == "__main__":
    unittest.main()
