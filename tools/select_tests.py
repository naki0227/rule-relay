#!/usr/bin/env python3
"""PR の CI で流すテストファイルと組の数を決める（main では必ず全部流す）。

    python3 tools/select_tests.py --base HEAD^1        変わったファイルから選び、結果を JSON で出す
    python3 tools/select_tests.py --all                全部
    python3 tools/select_tests.py --base HEAD^1 --github-output "$GITHUB_OUTPUT"

選び方（迷ったら全部。選び漏れは、マージ後の main の全件と、それを必須にしているリリースで止まる）:
- 文書・3D の元データ・撮影用の道具・書き出しの版（静的検査が見る）だけ → テストなし（静的検査は流れる）
- テストファイル → それ自身。テストの共通部品 → それを使うテスト
- src のスクリプト → その名前を直接使うテストと、そのファイルが作るステージの id を使うテスト
- どのテストからも直接使われていない src、消えたファイル、そのほか（シーン・素材・設定・CI）→ 全部
"""

from __future__ import annotations

import argparse
import json
import math
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAX_SHARDS = 8
CATALOG = "src/stages/stage_catalog.gd"
## 変わってもテストの結果が変わらないもの
NO_TESTS = re.compile(
    r"^(docs/|art/|\.claude/|[^/]+\.(md|txt)$|\.gitignore$|export_presets\.cfg$|tools/(capture_[^/]+|[^/]+\.js|biome_contact_sheet\.py)$)"
)
TEST_FILE = re.compile(r"^tests/(unit|integration)/test_\w+\.gd$")


class Sources:
    """スクリプトの中身と、名前・ステージ id の対応。"""

    def __init__(self, texts: dict[str, str]) -> None:
        self.code = {p: re.sub(r"(?m)#.*$", "", t) for p, t in texts.items()}
        self.words = {p: set(re.findall(r"\w+", t)) for p, t in self.code.items()}
        self.tests = sorted(p for p in texts if TEST_FILE.match(p))
        self.name_of = {}
        for path, text in self.code.items():
            if m := re.search(r"(?m)^class_name (\w+)", text):
                self.name_of[path] = m[1]
        self.ids = set(re.findall(r'(?m)^\t"(\w+)": \w+\.\w+,', self.code.get(CATALOG, "")))
        self.sides = {t: self._test_side(t) for t in self.tests}

    def uses(self, user: str, path: str) -> bool:
        return self.name_of.get(path, "\0") in self.words[user] or f"res://{path}" in self.code[user]

    def _test_side(self, test: str) -> set[str]:
        """テストと、それが使うテストの共通部品（継承元も含む）。"""
        helpers = [p for p in self.code if p.startswith("tests/") and p not in self.tests]
        side, queue = {test}, [test]
        while queue:
            user = queue.pop()
            for helper in helpers:
                if helper not in side and self.uses(user, helper):
                    side.add(helper)
                    queue.append(helper)
        return side

    def stage_ids(self, path: str) -> set[str]:
        """そのファイルに書かれたステージと、カタログがそのクラスで作るステージ。"""
        found = self.ids & set(re.findall(r'"(\w+)"', self.code[path]))
        if name := self.name_of.get(path):
            found |= set(re.findall(rf'(?m)^\t"(\w+)": {name}\.', self.code.get(CATALOG, "")))
        return found

    def id_users(self, ids: set[str]) -> set[str]:
        """ステージ id を、文字のままか定数（StageCatalog.FORT_ID など）で使うテスト。"""
        if not ids:
            return set()
        either = "|".join(sorted(ids))
        literal = re.compile(rf'"({either})"')
        constants = []
        for path, text in self.code.items():
            if name := self.name_of.get(path):
                for const in re.findall(rf'(?m)^const (\w+)(?:: \w+)? :?= "(?:{either})"', text):
                    constants.append(rf"\b{name}\.{const}\b")
        by_constant = re.compile("|".join(constants)) if constants else None
        return {
            test
            for test, side in self.sides.items()
            if any(literal.search(self.code[p]) or (by_constant and by_constant.search(self.code[p])) for p in side)
        }

    def users(self, path: str) -> set[str]:
        found = {t for t, side in self.sides.items() if path in side or any(self.uses(p, path) for p in side)}
        if path.startswith("src/stages/") and path != CATALOG:
            found |= self.id_users(self.stage_ids(path))
        return found


def select(changed: list[str], sources: Sources) -> tuple[list[str], str]:
    """(流すテスト, 理由)。"""
    picked: set[str] = set()
    for path in changed:
        path = path.removesuffix(".uid")
        if NO_TESTS.match(path):
            continue
        if path not in sources.code or not path.startswith(("src/", "tests/")) or path.startswith("tests/framework/"):
            return sources.tests, f"{path} は全体に関わるので全部"
        found = sources.users(path)
        if not found:
            return sources.tests, f"{path} を直接使うテストが無いので全部"
        picked |= found
    return sorted(picked), f"変わった {len(changed)} ファイルに関係するテスト"


def shard_count(tests: list[str], every: list[str], timings: dict[str, int]) -> int:
    """全部のときの 1 組と同じくらいの重さになる組の数。"""
    if not tests:
        return 0
    mean = sum(timings.values()) / max(len(timings), 1) or 1.0
    weigh = lambda files: sum(timings.get(f, mean) for f in files)  # noqa: E731
    return max(1, min(MAX_SHARDS, len(tests), math.ceil(weigh(tests) / weigh(every) * MAX_SHARDS)))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--base")
    group.add_argument("--all", action="store_true")
    parser.add_argument("--github-output", type=Path)
    args = parser.parse_args()

    git = lambda *a: subprocess.check_output(["git", "-c", "core.quotePath=false", *a], cwd=ROOT, text=True)  # noqa: E731
    paths = [p for p in git("ls-files", "-co", "--exclude-standard", "*.gd").splitlines() if (ROOT / p).is_file()]
    sources = Sources({p: (ROOT / p).read_text(encoding="utf-8") for p in paths})
    if args.all:
        tests, reason = sources.tests, "main では全部"
    else:
        tests, reason = select(git("diff", "--name-only", "--no-renames", args.base).splitlines(), sources)
    timings = json.loads((ROOT / "tests/test_timings.json").read_text(encoding="utf-8"))["files"]
    count = shard_count(tests, sources.tests, timings)
    everything = tests == sources.tests
    print(f"{reason}: {len(tests)}/{len(sources.tests)} ファイル、{count} 組")
    if not everything:
        print("\n".join(f"  {t}" for t in tests))
    if args.github_output:
        with args.github_output.open("a", encoding="utf-8") as out:
            out.write(f"count={count}\n")
            out.write(f"shards={json.dumps(list(range(1, count + 1)))}\n")
            out.write(f"files={'' if everything else ','.join(tests)}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
