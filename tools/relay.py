#!/usr/bin/env python3
"""Run reproducible Rule Relay scenarios. stdout is one JSON document."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TUTORIAL = """intro wait:190 look:0:-15 hold:move_right:24 hold:move_forward:35 tap:jump
hold:move_forward:55 wait:20 look:0:-48 wait:6 tap:slot_5 tap:lend_single hold:move_forward:21
look:0:-15 wait:5 tap:jump wait:18 hold:move_forward:48 wait:20""".split()
AUDIT = """snap:title room snap:friends settings snap:settings back hub
map:w1 snap:map tap:ui_right tap:ui_accept snap:locked tap:ui_left tap:ui_accept
wait:210 snap:stage tap:inventory snap:inventory tap:inventory pause snap:pause""".split()


def measure(data):
    samples = data["samples"]
    stable = samples[16:]
    summary = {}
    for key in ("x", "y", "width", "height", "slot_y"):
        values = [row[key] for row in stable]
        summary[key + "_drift"] = max(values) - min(values)
    summary["scroll_resets"] = sum(row["scroll"] != 420 for row in samples[28:48])
    summary["stable"] = all(v < 0.5 for v in summary.values())
    summary["exercise_ok"] = len(samples) == 72 and all(row["rows"] == 4 and
                             row["holding"] == (row["frame"] >= 48) for row in stable)
    summary["peak_action_us"] = max(row["action_us"] for row in stable)
    data["summary"] = summary
    data["ok"] = summary["stable"] and summary["exercise_ok"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("catalog", "run", "audit", "inventory", "tutorial"))
    parser.add_argument("steps", nargs="*", help="e.g. intro wait:190 hold:move_forward:30 snap:walk")
    parser.add_argument("--godot", default=os.getenv("GODOT") or (str(Path.home() / "godot/godot")
                        if (Path.home() / "godot/godot").is_file() else "godot"))
    parser.add_argument("--capture", type=Path, help="render PNGs to a new directory (requires display)")
    parser.add_argument("--size", default="1280x720", help="width x height")
    parser.add_argument("--output", type=Path, help="also write result JSON to this file")
    parser.add_argument("--scale", type=int, choices=range(4), default=1)
    parser.add_argument("--timeout", type=int, default=300)
    args = parser.parse_intermixed_args()
    if args.steps and args.command != "run":
        raise ValueError("steps require run")
    if not re.fullmatch(r"[1-9]\d{2,3}x[1-9]\d{2,3}", args.size):
        raise ValueError("invalid size")
    output = ""
    if args.capture:
        args.capture.mkdir(parents=True, exist_ok=False)
        output = str(args.capture.resolve())
    with tempfile.TemporaryDirectory(prefix="relay-") as temp:
        env = dict(os.environ, XDG_DATA_HOME=temp, APPDATA=temp)
        if sys.platform == "darwin":
            env["HOME"] = temp
        config = {"command": args.command, "capture": output, "scale": args.scale,
                  "profile": "Relay",
                  "steps": {"audit": AUDIT, "tutorial": TUTORIAL}.get(args.command, args.steps)}
        request = Path(temp) / "scenario.json"
        request.write_text(json.dumps(config), encoding="utf-8")
        cmd = [args.godot, "--path", str(ROOT), "--audio-driver", "Dummy",
               "--fixed-fps", "60", "--resolution", args.size]
        if not args.capture:
            cmd.append("--headless")
        if args.command == "inventory":
            cmd += ["-s", "res://tools/inventory_probe.gd", "--", output or "-", str(args.scale)]
        else:
            cmd += ["-s", "res://tools/relay_runner.gd", "--", str(request)]
        result = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, timeout=args.timeout,
                                encoding="utf-8", errors="replace", check=False)
        messages = [line[13:] for line in result.stdout.splitlines() if line.startswith("RELAY_RESULT ")]
        if not messages or result.returncode or re.search(r"^(SCRIPT ERROR|ERROR):", result.stderr, re.M):
            raise RuntimeError((result.stderr or result.stdout or "No result from Godot")[-3000:])
        data = json.loads(messages[-1])
    if args.command == "inventory":
        measure(data)
    if args.command == "audit" and data["ok"]:
        screens = dict(title="title", friends="room", settings="settings", map="map",
                       locked="map", stage="world", inventory="inventory", pause="pause")
        shots = {row["step"][5:]: row for row in data["history"] if row["step"].startswith("snap:")}
        checks = {name: shots.get(name, {}).get("screen") == screen for name, screen in screens.items()}
        checks["initial"] = shots.get("map", {}).get("open") is True
        checks["blocked"] = shots.get("locked", {}).get("open") is False and bool(shots["locked"]["lock"])
        checks["entered"] = shots.get("stage", {}).get("stage") == "intro_jump_lend"
        data["checks"] = checks
        data["ok"] = all(checks.values())
        if not data["ok"]:
            data["error"] = "failed: " + ", ".join(k for k, ok in checks.items() if not ok)
    if args.command == "tutorial" and data["ok"]:
        history = data["history"]
        last = history[-1]
        checks = {
            "question": any("この台に、何を貸そう？" in row["actions"] for row in history),
            "loan": last["loan_count"] == 1,
            "ride": any("岩棚へ進む" in row["actions"] for row in history),
            "landing": last["grounded"] and last["stage"] == "intro_jump_lend",
            "clear": bool(last["clear"]),
        }
        data["checks"] = checks
        data["ok"] = all(checks.values())
        if not data["ok"]:
            data["error"] = "failed: " + ", ".join(k for k, ok in checks.items() if not ok)
    report = json.dumps(data, ensure_ascii=False, indent=2)
    if args.output:
        args.output.write_text(report + "\n", encoding="utf-8")
    print(report)
    return 0 if data["ok"] else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (ValueError, RuntimeError, OSError, subprocess.TimeoutExpired) as exc:
        print(json.dumps({"ok": False, "error": str(exc)}, ensure_ascii=False))
        sys.exit(2)
