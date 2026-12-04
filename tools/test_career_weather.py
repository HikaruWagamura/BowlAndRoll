#!/usr/bin/env python3
"""Career hub, weather, and gear-page wiring."""

from __future__ import annotations

import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MENU = (ROOT / "scripts" / "flickdisc_menu.gd").read_text(encoding="utf-8")
WEATHER = (ROOT / "scripts" / "weather.gd").read_text(encoding="utf-8")
CAREER = (ROOT / "scripts" / "career.gd").read_text(encoding="utf-8")
LAWN = (ROOT / "scripts" / "lawn_match.gd").read_text(encoding="utf-8")
UI = (ROOT / "scripts" / "ui_manager.gd").read_text(encoding="utf-8")
SETTINGS = MENU


class CareerWeatherTests(unittest.TestCase):
    def test_home_board_tile_is_career(self) -> None:
        self.assertIn('"CAREER"', MENU)
        self.assertIn("Season · weather · table", MENU)
        self.assertIn('"career"', MENU)
        self.assertNotIn('"THE BOARD", "Wins · ends · runs"', MENU)

    def test_practice_lives_inside_career(self) -> None:
        self.assertIn('_back_on(page, "career")', MENU)
        self.assertIn("func _build_career()", MENU)
        self.assertIn("PLAY THIS WEEK", MENU)

    def test_gear_uses_hero_and_switches_not_blue_rows(self) -> None:
        self.assertIn("func _switch_row(", MENU)
        self.assertIn("func _look_tile(", MENU)
        self.assertIn("club_backdrop.png", MENU)
        self.assertIn("Club profile and match feel", MENU)
        self.assertNotIn('box.add_child(_row_button("Game sounds on"', MENU)
        self.assertNotIn('box.add_child(_row_button("Settings"', MENU)

    def test_profile_is_the_honours_board(self) -> None:
        self.assertIn("This is the board. Cups for the wins.", MENU)
        self.assertIn("func _stat_cell(", MENU)

    def test_weather_caps_at_thirteen_and_flickers(self) -> None:
        self.assertIn("const MPH_MAX := 13.0", WEATHER)
        self.assertIn("_gust", WEATHER)
        self.assertIn("_wobble", WEATHER)
        self.assertIn("RAIN_HEAVY", WEATHER)
        self.assertIn("ultimate", WEATHER)

    def test_match_applies_weather(self) -> None:
        self.assertIn("func _boot_weather()", LAWN)
        self.assertIn("disc.weather = weather", LAWN)
        self.assertIn("rink.apply_weather(weather)", LAWN)
        self.assertIn("ui.show_weather(weather)", LAWN)
        self.assertIn("func show_weather(", UI)

    def test_career_builds_a_fourteen_night_season(self) -> None:
        self.assertIn("n - 1", CAREER)
        self.assertIn("for pass in 2:", CAREER)
        self.assertIn("standing_lines", CAREER)
        self.assertIn("mini(7, LiveFaces.RIVALS.size())", CAREER)

    def test_eight_club_circle_is_fourteen_nights(self) -> None:
        n = 8
        fixtures = 0
        week = 0
        for _pass in range(2):
            spinning = list(range(n))
            for _round in range(n - 1):
                found = 0
                for i in range(n // 2):
                    a = spinning[i]
                    b = spinning[n - 1 - i]
                    if a != 0 and b != 0:
                        continue
                    found += 1
                    fixtures += 1
                self.assertEqual(found, 1, "you play once each week")
                week += 1
                keep = spinning[0]
                last = spinning[n - 1]
                for i in range(n - 1, 1, -1):
                    spinning[i] = spinning[i - 1]
                spinning[1] = last
                spinning[0] = keep
        self.assertEqual(week, 14)
        self.assertEqual(fixtures, 14)


if __name__ == "__main__":
    unittest.main()
