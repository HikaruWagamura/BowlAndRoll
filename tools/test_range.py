#!/usr/bin/env python3
"""The Range: a wide floodlit arena of targets, gates, gold jacks and water."""

from __future__ import annotations

import math
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def read(name: str) -> str:
    return (ROOT / name).read_text(encoding="utf-8")


LAYOUT = read("scripts/range_layout.gd")
GREEN = read("scripts/range_green.gd")
MATCH = read("scripts/range_match.gd")
HUD = read("scripts/premium/range_hud.gd")
MENU = read("scripts/flickdisc_menu.gd")
MAIN = read("scripts/main.gd")
PROFILE = read("scripts/flickdisc_profile.gd")
DISC = read("scripts/disc_controller.gd")
SCENE = read("scenes/Range.tscn")


def const(source: str, name: str) -> float:
    match = re.search(rf"const {name} := (-?\d+(?:\.\d+)?)", source)
    if not match:
        raise AssertionError(f"missing const {name}")
    return float(match.group(1))


def targets() -> list[tuple[str, int, float, float, float]]:
    found = [
        (m[1], int(m[2]), float(m[3]), float(m[4]), float(m[5]))
        for m in re.finditer(
            r'_add\(t, rng, flip, "([^"]+)", "\w+", (-?\d+), \w+, (-?[\d.]+), ([\d.]+), ([\d.]+)\)', LAYOUT
        )
    ]
    grand = re.search(r'"gold": 1000.*?_at\(([-\d.]+), ([\d.]+)\), "radius": ([\d.]+)', LAYOUT)
    found.append(("Grand gold", 1000, float(grand[1]), float(grand[2]), float(grand[3])))
    return found


class RangeTests(unittest.TestCase):
    def test_it_is_wider_and_longer_than_the_lawn(self) -> None:
        self.assertGreaterEqual(const(LAYOUT, "LENGTH"), 78.0)
        self.assertGreaterEqual(const(LAYOUT, "HALF_WIDTH"), 20.0)
        self.assertEqual(const(LAYOUT, "BOWLS"), 5)

    def test_plenty_to_aim_at_and_the_far_ones_pay_more(self) -> None:
        rows = targets()
        self.assertGreaterEqual(len(rows), 20)
        good = [r for r in rows if r[1] > 0]
        near = [r[1] for r in good if r[3] < 20]
        far = [r[1] for r in good if r[3] > 50]
        self.assertLess(max(near), min(far))
        self.assertTrue(any(r[1] < 0 for r in rows))

    def test_targets_stay_on_the_green_and_never_touch(self) -> None:
        # Each can shift 0.35 across and 0.5 out. The Runner sweeps 3.4.
        rows = targets()
        half = const(LAYOUT, "HALF_WIDTH")
        for i, (name, _gold, x, out, radius) in enumerate(rows):
            sweep = 3.4 if name == "Runner" else 0.0
            self.assertLess(abs(x) + radius + sweep + 0.35, half, name)
            self.assertLess(out + radius + 0.5, const(LAYOUT, "REACH"), name)
            for other in rows[i + 1:]:
                across = max(0.0, abs(x - other[2]) - sweep - (3.4 if other[0] == "Runner" else 0.0))
                gap = math.hypot(across, out - other[3]) - radius - other[4]
                self.assertGreater(gap, 0.0, (name, other[0]))

    def test_water_and_sand_keep_clear_of_the_targets(self) -> None:
        # Each side can be mirrored, so look at both.
        spots = [
            (m[1] == "", float(m[2]) if m[2] else 0.0, float(m[3]), float(m[4]), float(m[5] or m[4]))
            for m in re.finditer(
                r'_at\((?=[^)]*\))()(-?[\d.]+)(?: \* flip)?, ([\d.]+)\), "radius": ([\d.]+)(?:, "rx": ([\d.]+))?', LAYOUT
            )
        ]
        self.assertGreaterEqual(len(spots), 5)
        for name, _gold, x, out, radius in targets():
            if name == "Grand gold":
                continue
            for _ok, px, pout, _r, wide in spots:
                if pout == 65.5:
                    continue
                across = abs(x - px) - (3.4 if name == "Runner" else 0.0)
                gap = math.hypot(max(across, 0.0), out - pout) - radius - wide
                self.assertGreater(gap, -0.2, (name, out, px, pout))

    def test_a_near_miss_still_pays_a_little(self) -> None:
        self.assertGreater(const(LAYOUT, "CLOSE"), 1.0)
        self.assertLess(const(LAYOUT, "CLOSE_PAY"), 50)

    def test_the_climb_is_only_for_the_eye(self) -> None:
        self.assertIn("disc.set_course(Callable(),", MATCH)
        self.assertIn('disc.ground_show = Callable(green, "height_at")', MATCH)
        self.assertIn("var ground_show: Callable = Callable()", DISC)

    def test_the_lawn_keeps_its_own_pull(self) -> None:
        self.assertIn("var even_reach := 0.0", DISC)
        for name in ("lawn_match.gd", "crokinole_match.gd"):
            self.assertNotIn("even_reach", read(f"scripts/{name}"))

    def test_same_last_picture_step_as_the_lawn(self) -> None:
        self.assertIn("env.adjustment_enabled = true", GREEN)
        self.assertIn("Pace.watch(self)", GREEN)

    def test_home_opens_it_and_it_can_be_left(self) -> None:
        self.assertIn('"Range"', MENU)
        self.assertIn('"rink": "range"', MENU)
        self.assertIn("RANGE_SCENE", MAIN)
        self.assertIn("range_match.gd", SCENE)
        self.assertIn("leave_requested.emit", MATCH)
        self.assertIn("signal again", HUD)

    def test_points_score_and_the_purse_pays_by_its_own_rules(self) -> None:
        self.assertIn('pay_round(purse(), "range", ClubEconomy.range_gold(total))', PROFILE)
        self.assertIn("signal tally_range(", MATCH)
        self.assertIn("profile.round_gold", MATCH)
        self.assertNotIn("grant_gold", MATCH)
        self.assertNotIn("club_rating", MATCH)


if __name__ == "__main__":
    unittest.main()
