#!/usr/bin/env python3
"""Bowl Range: Topgolf-style rings, banks, water, clubhouse, gold."""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAYOUT = (ROOT / "scripts" / "range_layout.gd").read_text(encoding="utf-8")
GREEN = (ROOT / "scripts" / "range_green.gd").read_text(encoding="utf-8")
MATCH = (ROOT / "scripts" / "range_match.gd").read_text(encoding="utf-8")
MENU = (ROOT / "scripts" / "flickdisc_menu.gd").read_text(encoding="utf-8")
MAIN = (ROOT / "scripts" / "main.gd").read_text(encoding="utf-8")
UI = (ROOT / "scripts" / "ui_manager.gd").read_text(encoding="utf-8")
PROFILE = (ROOT / "scripts" / "flickdisc_profile.gd").read_text(encoding="utf-8")
DISC = (ROOT / "scripts" / "disc_controller.gd").read_text(encoding="utf-8")
SCENE = (ROOT / "scenes" / "Range.tscn").read_text(encoding="utf-8")


def const_float(source: str, name: str) -> float:
    match = re.search(rf"const {name} := (-?\d+(?:\.\d+)?)", source)
    if not match:
        raise AssertionError(f"missing const {name}")
    return float(match.group(1))


def const_int(source: str, name: str) -> int:
    match = re.search(rf"const {name} := (-?\d+)", source)
    if not match:
        raise AssertionError(f"missing const {name}")
    return int(match.group(1))


class RangeTests(unittest.TestCase):
    def test_board_is_a_wide_readable_range(self) -> None:
        self.assertGreaterEqual(const_float(LAYOUT, "LENGTH"), 48.0)
        self.assertGreaterEqual(const_float(LAYOUT, "HALF_WIDTH"), 12.0)
        self.assertEqual(const_int(LAYOUT, "BOWLS"), 6)

    def test_rings_pay_like_topgolf(self) -> None:
        for gold in (50, 100, 150, 200, 250, 300, 400, 500, 750, 1000):
            self.assertIn(str(gold), LAYOUT)
        self.assertIn("BONUS x2", LAYOUT)
        self.assertIn(', "bonus")', LAYOUT)
        self.assertIn('kind = "super"', LAYOUT)
        self.assertIn("func score_at(", LAYOUT)
        self.assertIn("func score_rest(", LAYOUT)

    def test_half_and_dead_rings_cut_the_score(self) -> None:
        self.assertIn(', "half")', LAYOUT)
        self.assertIn(', "dead")', LAYOUT)
        self.assertIn("½", LAYOUT)
        self.assertIn("int(gold * 0.5)", LAYOUT)
        self.assertIn('kind == "dead"', UI)
        self.assertIn('kind == "half"', UI)

    def test_water_bunkers_and_banks_are_on_the_board(self) -> None:
        self.assertIn('"label": "WATER"', LAYOUT)
        self.assertIn('"label": "BUNKER"', LAYOUT)
        self.assertIn("func _build_banks(", GREEN)
        self.assertIn("func _build_water(", GREEN)
        self.assertIn("func _build_sand(", GREEN)
        self.assertIn("func _build_clubhouse(", GREEN)
        self.assertIn("BOWL & ROLL", GREEN)
        self.assertIn("in_sand", DISC)
        self.assertIn("func _in_sand(", DISC)
        self.assertNotIn("func _ramps(", LAYOUT)
        self.assertNotIn("func _ramp_height(", GREEN)
        self.assertNotIn("func _build_ramps(", GREEN)
        self.assertNotIn("HIGH JUMP", GREEN)

    def test_default_view_is_behind_the_bowl(self) -> None:
        self.assertIn("var chase := true", GREEN)
        self.assertIn("func _overview_pos(", GREEN)
        self.assertIn("green.chase = true", MATCH)
        self.assertIn("0.96", GREEN)
        self.assertIn("2.55", GREEN)
        self.assertEqual(float(re.search(r"goal_fov := (\d+(?:\.\d+)?)", GREEN).group(1)), 42.0)
        self.assertIn("show_range_camera(true)", UI)
        self.assertIn("OVERVIEW", MATCH)
        self.assertIn("FOLLOW", MATCH)
        self.assertIn("_dump(\"range_overhead\")", MATCH)
        self.assertIn("green.chase = false", MATCH)

    def test_patches_mix_shapes_and_minus_zones(self) -> None:
        self.assertIn('"shape": "oval"', LAYOUT)
        self.assertIn('"shape": "rect"', LAYOUT)
        self.assertIn(', "minus")', LAYOUT)
        self.assertIn('kind == "minus"', UI)
        self.assertIn("func _paint_oval(", GREEN)
        self.assertIn("func _paint_rect(", GREEN)
        self.assertNotIn("Vector3(-8.1, 0.0, -27.5)", LAYOUT)
        self.assertIn("Vector3(-9.6, 0.0, -24.0)", LAYOUT)

    def test_hub_opens_range_from_home_and_play_sheet(self) -> None:
        self.assertIn('"RANGE"', MENU)
        self.assertIn("Six bowls · gold zones", MENU)
        self.assertIn("func _launch_range(", MENU)
        self.assertIn('"rink": "range"', MENU)
        self.assertIn("▶  PLAY RANGE", MENU)
        self.assertIn('rink = "range"', MENU)
        self.assertIn("RANGE_SCENE", MAIN)
        self.assertIn("--rangetest", MAIN)
        self.assertIn("func _on_range(", MAIN)
        self.assertNotIn(
            '_home_card(page, Rect2(28, 584, 236, 136), "PRACTICE"',
            MENU,
        )

    def test_gold_lands_on_the_existing_wallet(self) -> None:
        self.assertIn("func note_range(", PROFILE)
        self.assertIn("func note_range_round(", PROFILE)
        self.assertIn('grant_gold(purse(), gold, "range")', PROFILE)
        self.assertIn("func show_range_prompt(", UI)
        self.assertIn("func show_range_done(", UI)
        self.assertIn("range_match.gd", SCENE)
        self.assertIn("signal tally_range", MATCH)
        self.assertIn("Elo never reads this", MATCH)
        self.assertNotIn("club_rating", MATCH)


if __name__ == "__main__":
    unittest.main()
