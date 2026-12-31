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
        self.assertGreaterEqual(const_float(LAYOUT, "LENGTH"), 68.0)
        self.assertGreaterEqual(const_float(LAYOUT, "HALF_WIDTH"), 12.0)
        self.assertEqual(const_float(LAYOUT, "NEAR_Z"), 6.0)
        self.assertEqual(const_int(LAYOUT, "BOWLS"), 5)

    def test_rings_pay_like_topgolf(self) -> None:
        for gold in (50, 100, 150, 200, 250, 300, 400, 500, 750, 1000):
            self.assertIn(str(gold), LAYOUT)
        self.assertIn("BONUS x2", LAYOUT)
        self.assertIn(', "bonus")', LAYOUT)
        self.assertIn('"kind": "super"', LAYOUT)
        self.assertIn("func score_at(", LAYOUT)
        self.assertIn("func score_rest(", LAYOUT)

    def test_zero_boxes_are_gone_and_minus_still_hurts(self) -> None:
        self.assertNotIn(', "dead")', LAYOUT)
        self.assertNotIn("_circle(\"0\"", LAYOUT)
        self.assertNotIn("_rect(\"0\"", LAYOUT)
        self.assertNotIn("½", LAYOUT)
        self.assertIn("kind = \"minus\"", LAYOUT)
        self.assertIn("GAP := 0.55", LAYOUT)
        self.assertIn("func _fits(", LAYOUT)
        self.assertIn("func _fill_board(", LAYOUT)
        self.assertIn("BONUS x2", LAYOUT)
        self.assertIn('kind == "minus"', UI)
        self.assertGreaterEqual(LAYOUT.count("_try_add("), 4)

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
        self.assertIn("func _follow_pos(", GREEN)
        self.assertIn("FOLLOW_BACK := 2.45", GREEN)
        self.assertIn("FOLLOW_AHEAD := 7.2", GREEN)
        self.assertIn("FOLLOW_FOV := 48.0", GREEN)
        self.assertIn("FOLLOW_Y := 0.92", GREEN)
        self.assertIn("drop_fast", GREEN)
        self.assertIn("PAINT_THICK := 0.01", GREEN)
        self.assertIn("green.chase = false", MATCH)
        self.assertIn("func _reveal_follow(", MATCH)
        self.assertIn("create_timer(0.38)", MATCH)
        self.assertIn("green.drop_fast = true", MATCH)
        self.assertIn("_dump(\"range_full_pull\")", MATCH)
        self.assertNotIn("chat_box", UI)
        self.assertNotIn("Say something", UI)
        self.assertIn("emoji_box.visible = false", UI)
        self.assertNotIn("emoji_box.visible = enabled", UI)
        self.assertIn("/ 5.0", UI)
        self.assertIn("_layout_top_bar(", UI)
        self.assertIn("show_range_camera(true)", UI)
        self.assertIn("OVERVIEW", MATCH)
        self.assertIn("FOLLOW", MATCH)
        self.assertIn("_dump(\"range_overhead\")", MATCH)
        self.assertIn("STOP ON A COLOUR TO SCORE", UI)

    def test_patches_mix_shapes_and_minus_zones(self) -> None:
        self.assertIn('"shape": "oval"', LAYOUT)
        self.assertIn('"shape": "rect"', LAYOUT)
        self.assertIn("kind = \"minus\"", LAYOUT)
        self.assertIn('kind == "minus"', UI)
        self.assertIn("func _paint_oval(", GREEN)
        self.assertIn("func _paint_rect(", GREEN)
        self.assertIn("GAP := 0.55", LAYOUT)
        self.assertIn('"yaw"', LAYOUT)
        self.assertIn("-LENGTH + 7.2", LAYOUT)
        self.assertIn("randi_range", LAYOUT)
        self.assertIn("PAINT_THICK", GREEN)

    def test_hub_opens_range_from_home_not_play(self) -> None:
        self.assertIn('"RANGE"', MENU)
        self.assertIn("Five bowls · gold zones", MENU)
        self.assertNotIn("Six bowls · gold zones", MENU)
        self.assertIn("func _range_table(", MATCH)
        self.assertIn("disc.obstacles = _range_table()", MATCH)
        self.assertIn("fastest * delta / 0.10", DISC)
        self.assertIn('a.get("frozen") == true', DISC)
        self.assertNotIn('bool(a.get("frozen"))', DISC)
        self.assertIn("FIVE BOWLS ON THE LONG GREEN", UI)
        self.assertIn("var bowls_left := 5", MATCH)
        self.assertIn("func _launch_range(", MENU)
        self.assertIn('"rink": "range"', MENU)
        self.assertIn("RANGE_SCENE", MAIN)
        self.assertIn("--rangetest", MAIN)
        self.assertIn("func _on_range(", MAIN)
        self.assertNotIn(
            '_home_card(page, Rect2(28, 584, 236, 136), "PRACTICE"',
            MENU,
        )
        self.assertNotIn('_rink_card("RANGE"', MENU)
        self.assertNotIn("▶  PLAY RANGE", MENU)
        self.assertIn("Range is a hub tab, not a PLAY table.", MENU)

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
