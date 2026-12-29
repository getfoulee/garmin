#!/usr/bin/env python3
"""Writes source/ContractTest.mc from contract/cases/*.json.

    tools/render_contract_tests.py           # write the file
    tools/render_contract_tests.py --check   # fail when it is out of date

Monkey C cannot read a JSON file in a test without shipping it in the app, so
the cases become test code. `./build.sh validate` runs the check: a case changed
without its test fails there.
"""

from __future__ import annotations

import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CASES = "contract/cases"
OUTPUT = "source/ContractTest.mc"

HEADER = """// Written by tools/render_contract_tests.py from contract/cases. Do not edit.
import Toybox.Lang;
import Toybox.Test;

(:test)
module ContractCheck {
    function same(actual as Object?, expected as Object?) as Boolean {
        if (actual == null || expected == null) {
            return actual == null && expected == null;
        }
        if (expected instanceof Lang.Dictionary) {
            return actual instanceof Lang.Dictionary && sameKeys(actual as Dictionary, expected as Dictionary);
        }
        if (expected instanceof Lang.Array) {
            return actual instanceof Lang.Array && sameItems(actual as Array, expected as Array);
        }
        return expected.equals(actual);
    }

    function sameKeys(actual as Dictionary, expected as Dictionary) as Boolean {
        var keys = expected.keys();
        for (var i = 0; i < keys.size(); i += 1) {
            var key = keys[i] as Object;
            if (!same(actual.get(key) as Object?, expected.get(key) as Object?)) {
                return false;
            }
        }
        return actual.size() == expected.size();
    }

    function sameItems(actual as Array, expected as Array) as Boolean {
        if (actual.size() != expected.size()) {
            return false;
        }
        for (var i = 0; i < expected.size(); i += 1) {
            if (!same(actual[i] as Object?, expected[i] as Object?)) {
                return false;
            }
        }
        return true;
    }
}
"""


def load(name: str) -> dict:
    with open(os.path.join(ROOT, CASES, f"{name}.json"), encoding="utf-8") as handle:
        return json.load(handle)


def literal(value: object) -> str:
    """`value` as Monkey C source."""
    if value is None:
        return "null"
    if isinstance(value, dict):
        return "{" + ", ".join(f"{literal(key)} => {literal(item)}" for key, item in value.items()) + "}"
    if isinstance(value, list):
        return "[" + ", ".join(literal(item) for item in value) + "]"
    return json.dumps(value, ensure_ascii=False)


def numbers(values: list) -> str:
    return f"{literal(values)} as Array<Number>"


def function(title: str, checks: list[tuple[str, str, str]]) -> str:
    """One test: each check is a case's name, what the app gives, what is expected."""
    name = "contract" + "".join(word.capitalize() for word in re.split(r"\W+", title))
    lines = [f"\n(:test)\nfunction {name}(logger as Logger) as Boolean {{"]
    for case, actual, expected in checks:
        lines.append(
            f"    Test.assertMessage(ContractCheck.same(\n"
            f"        {actual},\n"
            f"        {expected}\n"
            f"    ), {literal(case)});"
        )
    lines.append(f'    logger.debug("cases: {len(checks)}");\n    return true;\n}}\n')
    return "\n".join(lines)


def written(name: str) -> list[dict]:
    return [case for case in load(name)["cases"] if case.get("writtenByWatch")]


def sport_index() -> dict[tuple[int, int], int]:
    """The catalogue's index of each pair: the cases follow its order."""
    return {(case["sport"], case["subSport"]): index for index, case in enumerate(written("sports"))}


def snapshot(message: dict) -> str:
    metrics = [message[key] for key in ("steps", "distanceCm", "activeMinutes", "activeMinutesVigorous", "calories")]
    return f"DailySnapshot.makePayload({numbers(metrics)}, {message['ts']}, {message['day']}, {message['gen']})"


def session(message: dict) -> str:
    recorded = {
        "startedAt": message["sent"] - message["elapsed"],
        "endedAt": message["sent"],
        "seconds": message["elapsed"],
        "meters": message["distanceM"],
        "steps": message["steps"],
        "heartRate": message["hr"],
        "sport": sport_index()[message["sport"], message["subSport"]],
    }
    return f"SessionMessage.state({symbols(recorded)}, {literal(message['paused'] == 1)}, {literal(message['ended'] == 1)})"


def summary(message: dict) -> str:
    recorded = {
        "startedAt": message["start"],
        "endedAt": message["end"],
        "seconds": message["duration"],
        "meters": message["distanceM"],
        "ascent": message["ascentM"],
        "descent": message["descentM"],
        "steps": message["steps"],
        "sport": sport_index()[message["sport"], message["subSport"]],
    }
    return f"SessionMessage.summary({symbols(recorded)}, {numbers(message['route'])})"


def water(message: dict) -> str:
    nonce = message["id"].rpartition("-")[2]
    return f"WaterMessage.glass({message['at']}, {message['ml']}, {nonce})"


def symbols(values: dict[str, int]) -> str:
    return "{" + ", ".join(f":{key} => {value}" for key, value in values.items()) + "}"


def render() -> str:
    parts = [HEADER]
    for name, build in (("snapshot", snapshot), ("session", session), ("summary", summary), ("water", water)):
        parts.append(function(
            f"writes {name}",
            [(case["name"], build(case["message"]), literal(case["message"])) for case in written(name)],
        ))
    parts.append(function("reads sync", [
        (case["name"], f"PhoneSync.decode({literal(case['message'])})", literal(case["expected"]))
        for case in load("sync")["cases"]
    ]))
    parts.append(function("reads command", [
        (case["name"], f"SessionCommand.isStop({literal(case['message'])})", literal(case["expected"] == "stop"))
        for case in load("command")["cases"]
    ]))
    parts.append(function("names sports", [
        (
            case["name"],
            f"[SportCatalog.IDS[{index}], SportCatalog.activitySport({index}), SportCatalog.activitySubSport({index})]",
            literal([case["expected"], case["sport"], case["subSport"]]),
        )
        for index, case in enumerate(written("sports"))
    ] + [("every sport has its case", "SportCatalog.COUNT", literal(len(written("sports"))))]))
    return "".join(parts)


def is_current() -> bool:
    path = os.path.join(ROOT, OUTPUT)
    if not os.path.exists(path):
        return False
    with open(path, encoding="utf-8") as handle:
        return handle.read() == render()


def main() -> int:
    if "--check" in sys.argv[1:]:
        if is_current():
            return 0
        print(f"{OUTPUT} is out of date: run tools/render_contract_tests.py")
        return 1
    with open(os.path.join(ROOT, OUTPUT), "w", encoding="utf-8") as handle:
        handle.write(render())
    print(OUTPUT)
    return 0


if __name__ == "__main__":
    sys.exit(main())
