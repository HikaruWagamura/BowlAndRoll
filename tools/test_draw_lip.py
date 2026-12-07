#!/usr/bin/env python3
"""Last ten feet of a long rink must sit on 90–95% of the bar, not over the ditch."""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DISC = (ROOT / "scripts" / "disc_controller.gd").read_text(encoding="utf-8")
LAWN = (ROOT / "scripts" / "lawn_match.gd").read_text(encoding="utf-8")
MAIN = (ROOT / "scripts" / "main.gd").read_text(encoding="utf-8")
RINK = (ROOT / "scripts" / "rink_view.gd").read_text(encoding="utf-8")


def _const(name: str, src: str = DISC) -> float:
    match = re.search(rf"(?:const|var) {name} := (-?[0-9.]+)", src)
    if match is None:
        raise AssertionError(f"missing {name}")
    return float(match.group(1))


def _launch(power: float) -> float:
    mn = _const("MIN_SPEED")
    cruise = _const("CRUISE_SPEED")
    lip = _const("LIP_SPEED")
    fire = _const("FIRE_SPEED")
    draw_end = _const("DRAW_END")
    lip_end = _const("LIP_END")
    p = min(max(power, 0.0), 1.0)
    if p <= draw_end:
        return mn + (cruise - mn) * (p / draw_end)
    if p <= lip_end:
        return cruise + (lip - cruise) * ((p - draw_end) / (lip_end - draw_end))
    return lip + (fire - lip) * ((p - lip_end) / (1.0 - lip_end))


def _reach(power: float) -> float:
    speed = _launch(power)
    return speed * speed / (2.0 * _const("DECEL"))


class DrawLipTests(unittest.TestCase):
    def test_lip_sits_between_draw_and_fire(self) -> None:
        self.assertIn("const LIP_SPEED :=", DISC)
        self.assertIn("const DRAW_END := 0.86", DISC)
        self.assertIn("const LIP_END := 0.96", DISC)
        self.assertLess(_const("CRUISE_SPEED"), _const("LIP_SPEED"))
        self.assertLess(_const("LIP_SPEED"), _const("FIRE_SPEED"))
        self.assertIn("func _reachtest()", LAWN)
        self.assertIn("--reachtest", MAIN)
        self.assertIn("last ten feet", DISC)

    def test_ninety_and_ninety_five_share_the_last_ten_feet(self) -> None:
        mat = abs(_const("DISC_Z", RINK) - 2.4)
        length = _const("LENGTH", RINK)
        tee_from_ditch = _const("TEE_FROM_DITCH", RINK)
        last10 = 3.05
        tee_travel = length - tee_from_ditch - mat
        last10_start = length - last10 - mat
        ditch_travel = length - mat
        cruise = _reach(0.86)
        ninety = _reach(0.90)
        ninety_five = _reach(0.95)
        fire = _reach(1.0)
        self.assertGreaterEqual(cruise, tee_travel - 1.0)
        self.assertLess(cruise, last10_start + 0.6)
        self.assertGreaterEqual(ninety, last10_start - 0.6)
        self.assertLess(ninety, ditch_travel - 0.8)
        self.assertGreaterEqual(ninety_five, last10_start)
        self.assertLess(ninety_five, ditch_travel)
        self.assertLess(ninety_five - ninety, 3.2)
        self.assertGreater(fire, ditch_travel + 20.0)


if __name__ == "__main__":
    unittest.main()
