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
HONOURS = (ROOT / "scripts" / "honours.gd").read_text(encoding="utf-8")
PROFILE = (ROOT / "scripts" / "flickdisc_profile.gd").read_text(encoding="utf-8")
LIVE_NET = (ROOT / "scripts" / "live_net.gd").read_text(encoding="utf-8")


class CareerWeatherTests(unittest.TestCase):
    def test_home_board_tile_is_career(self) -> None:
        self.assertIn('"CAREER"', MENU)
        self.assertIn("52 weeks · cups · weather", MENU)
        self.assertIn('"career"', MENU)
        self.assertNotIn('"THE BOARD", "Wins · ends · runs"', MENU)

    def test_practice_lives_inside_career(self) -> None:
        self.assertIn('_back_on(page, "career")', MENU)
        self.assertIn("func _build_career()", MENU)
        self.assertIn("PLAY THIS WEEK", MENU)
        self.assertIn("CONTINUE WEEK", MENU)
        self.assertIn("NEXT FIXTURE", MENU)
        self.assertIn("YOUR SEASON JOURNEY", MENU)
        self.assertIn("LEAGUE STANDINGS", MENU)
        self.assertIn("func _fill_career_table(", MENU)
        self.assertIn('"SF"', MENU)
        self.assertIn('"SA"', MENU)
        self.assertIn('"Pts"', MENU)
        self.assertIn("PLAY MATCH", MENU)
        self.assertIn("func _build_clubhouse()", MENU)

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

    def test_unique_nickname_and_photo_setup(self) -> None:
        self.assertIn("func needs_username(", PROFILE)
        self.assertIn("func claim_name(", PROFILE)
        self.assertIn("func device_id(", PROFILE)
        self.assertIn("name_claimed", PROFILE)
        self.assertIn("func _open_identity_sheet(", MENU)
        self.assertIn("func _enter_hub(", MENU)
        self.assertIn("CHANGE NAME", MENU)
        self.assertIn("UPLOAD A PHOTO", MENU)
        self.assertIn("func check_name(", LIVE_NET)
        self.assertIn("func send_face(", LIVE_NET)
        self.assertIn('"device": device_id', LIVE_NET)
        self.assertIn("profile_search_box", MENU)

    def test_friend_challenge_waits_then_starts(self) -> None:
        self.assertIn('if live_mode == "host" or live_mode == "join":', MENU)
        self.assertIn("THEY'RE IN", MENU)
        self.assertIn('var play := _button("PLAY", 13)', MENU)
        self.assertIn("You both wait until the other connects.", MENU)
        self.assertIn("Pick your unique nickname first.", MENU)
        self.assertIn("HOLDING THE RINK", MENU)
        self.assertIn("The rink is held for", MENU)
        self.assertIn("Leave the rink", MENU)
        self.assertIn("func _open_friend_hold(", MENU)
        self.assertIn("AAA LISTED MATCH", MENU)
        self.assertIn("grass/lawn_cut.jpg", MENU)
        self.assertIn("quick_bowl_red.png", MENU)
        self.assertIn("quick_bowl_blue.png", MENU)
        self.assertIn("func _dress_live_stage(", MENU)
        self.assertIn("func _you_rating_line(", MENU)
        self.assertIn("live_you_rating", MENU)
        self.assertIn('live_you_name.add_theme_font_size_override("font_size", 42)', MENU)
        self.assertNotIn(
            'live_hold.add_theme_stylebox_override("panel", _chrome(Color(0.05, 0.10, 0.22, 0.92)',
            MENU,
        )
        self.assertNotIn(
            'func _on_live_found(hosting: bool, peer_name: String) -> void:\n\tif live_mode != "open":\n\t\treturn',
            MENU,
        )

    def test_weather_caps_at_thirteen_and_flickers(self) -> None:
        self.assertIn("const MPH_MAX := 13.0", WEATHER)
        self.assertIn("_gust", WEATHER)
        self.assertIn("_wobble", WEATHER)
        self.assertIn("RAIN_HEAVY", WEATHER)
        self.assertIn("ultimate", WEATHER)
        self.assertIn("func apply_week(", WEATHER)
        self.assertIn("func push_name(", WEATHER)
        self.assertIn("WHITE RAIN", WEATHER)

    def test_wind_holds_for_the_shot(self) -> None:
        disc = (ROOT / "scripts" / "disc_controller.gd").read_text(encoding="utf-8")
        rink = (ROOT / "scripts" / "rink_view.gd").read_text(encoding="utf-8")
        self.assertIn("func hold_for_shot(", WEATHER)
        self.assertIn("func release_shot(", WEATHER)
        self.assertIn("hold_for_shot", disc)
        self.assertIn("release_shot", disc)
        self.assertIn("return 0.32", WEATHER)
        self.assertIn("return 0.12", WEATHER)
        self.assertNotIn("return 0.88", WEATHER)
        self.assertIn("_rain.amount = 180 if wet < 0.7 else 360", rink)

    def test_first_bowl_opens_the_match(self) -> None:
        self.assertIn('feel.rib("start_of_match", true)', LAWN)
        self.assertIn('feel.rib("end_open", true)', LAWN)
        self.assertIn("if throw_index == 0:", LAWN)
        self.assertIn('feel.rib("start_of_match", true) != ""', LAWN)

    def test_match_complete_uses_end_of_match_clips(self) -> None:
        self.assertIn('return "end_of_match"', LAWN)
        self.assertNotIn("Match-over clips are not recorded yet", LAWN)
        feel = (ROOT / "scripts" / "feel.gd").read_text(encoding="utf-8")
        self.assertIn('"you_win_match", "they_win_match"', feel)
        self.assertIn('return "end_of_match"', feel)

    def test_compass_is_navy_gold_without_rain_pip(self) -> None:
        compass = (ROOT / "scripts" / "weather_compass.gd").read_text(encoding="utf-8")
        self.assertIn('"N"', compass)
        self.assertIn("No rain pip", compass)
        self.assertNotIn("#C45A3A", compass)
        self.assertIn("#5CFFF2", compass)
        self.assertIn("#F5C84B", compass)
        self.assertIn("Vector2(104, 104)", MENU)
        self.assertIn("Vector2(36, 36)", MENU)
        self.assertIn("_bowl_crest(fill)", MENU)

    def test_match_applies_weather(self) -> None:
        self.assertIn("func _boot_weather()", LAWN)
        self.assertIn("disc.weather = weather", LAWN)
        self.assertIn("rink.apply_weather(weather)", LAWN)
        self.assertIn("ui.show_weather(weather)", LAWN)
        self.assertIn("func show_weather(", UI)
        self.assertIn("_green_mat", (ROOT / "scripts" / "rink_view.gd").read_text(encoding="utf-8"))

    def test_career_is_a_fifty_two_week_year(self) -> None:
        self.assertIn("const WEEKS := 52", CAREER)
        self.assertIn("const LEAGUE_NIGHTS := 14", CAREER)
        self.assertIn("func _points_of(", CAREER)
        self.assertIn('"drawn": 0', CAREER)
        self.assertIn("func table_rows(", CAREER)
        self.assertIn("KIND_CUP", CAREER)
        self.assertIn("KIND_COUNTY", CAREER)
        self.assertIn("KIND_NATIONALS", CAREER)
        self.assertIn("KIND_COUNTRY", CAREER)
        self.assertIn("func path_state(", CAREER)
        self.assertIn("career_club", HONOURS)
        self.assertIn("career_country", HONOURS)
        self.assertIn("_grant_career_honours", PROFILE)
        self.assertNotIn("for pass in", CAREER)
        self.assertIn("for tour in 2:", CAREER)
        self.assertIn("const MODES: PackedStringArray =", CAREER)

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

    def test_year_layout_has_cups_and_league(self) -> None:
        reserved = {11, 12, 13, 24, 25, 26, 36, 37, 38, 47, 48, 49, 50, 51}
        self.assertEqual(len(reserved), 14)
        open_weeks = [w for w in range(52) if w not in reserved]
        self.assertEqual(len(open_weeks), 38)
        used: set[int] = set()
        picks: list[int] = []
        for i in range(14):
            idx = min(int(i * len(open_weeks) / 14), len(open_weeks) - 1)
            while idx in used:
                idx = (idx + 1) % len(open_weeks)
            used.add(idx)
            picks.append(open_weeks[idx])
        self.assertEqual(len(set(picks)), 14)
        self.assertTrue(set(picks).isdisjoint(reserved))


if __name__ == "__main__":
    unittest.main()
