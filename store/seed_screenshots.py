#!/usr/bin/env python3
"""Fills a booted SIMULATOR with example counters for App Store screenshots.

This replaces the app's data on that simulator.

    python3 store/seed_screenshots.py <simulator-udid>
"""

import json
import random
import subprocess
import sys
import time
from datetime import datetime, timezone

BUNDLE = "thexad.counter"


def simctl(*args, check=True):
    return subprocess.run(
        ["xcrun", "simctl", *args], check=check, capture_output=True, text=True
    ).stdout.strip()


def counter(ident, label, color, group, count, total, minutes_ago, per_day=()):
    now = time.time()
    last = now - minutes_ago * 60
    history = []
    # per_day lists taps per day, most recent day first.
    # Uneven gaps look like real use; the same seed gives the same shape.
    rng = random.Random(ident)
    for days_back, taps in enumerate(per_day):
        at = last - days_back * 86400
        if days_back:
            at -= rng.randint(0, 5400)
        for _ in range(taps):
            history.append(int(at * 1000))
            at -= rng.randint(1500, 3900)
    return {
        "id": ident,
        "label": label,
        "groupId": group,
        "colorIndex": color,
        "count": count,
        "allTimeCount": total,
        "lastPressed": datetime.fromtimestamp(last, timezone.utc)
        .isoformat()
        .replace("+00:00", "Z"),
        "history": sorted(history),
    }


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    udid = sys.argv[1]

    counters = [
        counter("1", "Coffee", 1, None, 2, 418, 40,
                [2, 3, 2, 4, 1, 2, 3, 3, 2, 1, 2, 4, 2, 3]),
        counter("2", "Watered plants", 3, None, 7, 31, 3 * 24 * 60,
                [1, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0, 1]),
        counter("3", "Water", 2, "health", 6, 912, 0,
                [6, 8, 7, 5, 8, 6, 9, 7, 8, 4, 6, 8, 7, 8]),
        counter("4", "Walks", 5, "health", 5, 143, 135,
                [1, 2, 1, 0, 2, 1, 1, 3, 1, 0, 1, 2, 1, 1]),
        counter("5", "Vitamins", 6, "health", 1, 96, 6 * 60,
                [1, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 0, 1, 1]),
        counter("6", "Pages read", 0, "habits", 24, 1204, 26 * 60,
                [6, 4, 8, 3, 5, 7, 2, 6, 5, 0, 4, 9, 6, 5]),
        counter("7", "Push-ups", 7, "habits", 40, 2380, 90,
                [4, 5, 0, 5, 4, 6, 0, 5, 5, 0, 3, 6, 4, 0]),
        counter("8", "No-sugar days", 4, "habits", 12, 57, 15 * 60,
                [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1]),
    ]
    groups = [
        {"id": "health", "label": "Health"},
        {"id": "habits", "label": "Habits"},
    ]

    simctl("terminate", udid, BUNDLE, check=False)
    data = simctl("get_app_container", udid, BUNDLE, "data")
    prefs = f"{data}/Library/Preferences/{BUNDLE}"
    for key, value in (("counters", counters), ("groups", groups)):
        simctl("spawn", udid, "defaults", "write", prefs, f"flutter.{key}",
               "-string", json.dumps(value))
    # The time is left real, so that it agrees with the times in History.
    simctl("status_bar", udid, "override",
           "--batteryState", "charged", "--batteryLevel", "100")
    simctl("launch", udid, BUNDLE)


if __name__ == "__main__":
    main()
