"""tools/select_tests.py の選び方を、小さな作り物と本物の構成で確かめる。"""

import subprocess
import unittest

import select_tests
from select_tests import CATALOG, ROOT, Sources, select, shard_count

FAKE = {
    CATALOG: 'class_name StageCatalog\nconst FORT_ID := "fort"\n\t"fort": Garden.fort,\n\t"hill": Meadow.hill,\n',
    "src/stages/garden.gd": "class_name Garden\n",
    "src/stages/section.gd": 'class_name Section\nconst S := {"hill": 1}\n',
    "src/ui/hud.gd": "class_name Hud\n",
    "src/ui/lonely.gd": "class_name Lonely\n",
    "tests/integration/walk.gd": "class_name Walk\n",
    "tests/integration/test_fort.gd": "extends Walk\nStageCatalog.FORT_ID\n",
    "tests/integration/test_hill.gd": 'extends Walk\n"hill"\n',
    "tests/unit/test_hud.gd": "Hud.new()  # Lonely\n",
}


class SelectTests(unittest.TestCase):
    def setUp(self) -> None:
        self.sources = Sources(FAKE)

    def pick(self, *changed: str) -> list[str]:
        return [t.split("/")[-1] for t in select(list(changed), self.sources)[0]]

    def test_documents_need_no_tests(self) -> None:
        self.assertEqual(self.pick("docs/a.md", "README.md", "art/scripts/x.py", "tools/capture_ui.gd", "export_presets.cfg"), [])

    def test_a_script_runs_the_tests_that_use_it(self) -> None:
        self.assertEqual(self.pick("src/ui/hud.gd"), ["test_hud.gd"])

    def test_a_layout_runs_the_tests_of_its_stages(self) -> None:
        self.assertEqual(self.pick("src/stages/garden.gd"), ["test_fort.gd"])
        self.assertEqual(self.pick("src/stages/section.gd"), ["test_hill.gd"])

    def test_test_files_and_helpers(self) -> None:
        self.assertEqual(self.pick("tests/unit/test_hud.gd"), ["test_hud.gd"])
        self.assertEqual(self.pick("tests/integration/walk.gd"), ["test_fort.gd", "test_hill.gd"])

    def test_unknown_or_shared_files_run_everything(self) -> None:
        for path in ("src/ui/lonely.gd", "src/gone.gd", "project.godot", ".github/workflows/ci.yml", "assets/a.glb"):
            self.assertEqual(len(self.pick("docs/a.md", path)), 3, path)

    def test_shard_count_follows_the_weight(self) -> None:
        every = [f"t{i}" for i in range(16)]
        timings = {t: 10 for t in every}
        self.assertEqual(shard_count([], every, timings), 0)
        self.assertEqual(shard_count(every[:1], every, timings), 1)
        self.assertEqual(shard_count(every[:4], every, timings), 2)
        self.assertEqual(shard_count(every, every, timings), select_tests.MAX_SHARDS)

    def test_real_stage_files_reach_their_playthroughs(self) -> None:
        """変えたステージのファイルから、そのステージを通しで遊ぶテストを選べる（迷路のファイルは全部でもよい）。"""
        paths = subprocess.check_output(["git", "ls-files", "*.gd"], cwd=ROOT, text=True).splitlines()
        real = Sources({p: (ROOT / p).read_text(encoding="utf-8") for p in paths if (ROOT / p).is_file()})
        for played in ("test_maze_ruined_fort.gd", "test_world5_stages.gd"):
            self.assertIn(f"tests/integration/{played}", select(["src/stages/spatial_w5.gd"], real)[0])
        self.assertIn("tests/integration/test_meadow_progression_coop.gd", select(["src/stages/meadow_layouts.gd"], real)[0])
        for maze in (ROOT / "src/stages/mazes").glob("*.gd"):
            picked = select([maze.relative_to(ROOT).as_posix()], real)[0]
            self.assertIn(f"tests/integration/test_maze_{maze.stem}.gd", picked)


if __name__ == "__main__":
    unittest.main()
