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
FACES = (ROOT / "scripts" / "live_faces.gd").read_text(encoding="utf-8")


class CareerWeatherTests(unittest.TestCase):
    def test_home_board_tile_is_career(self) -> None:
        self.assertIn('"CAREER"', MENU)
        self.assertIn("League · cup · weather", MENU)
        self.assertIn("WEEK %d / 52", MENU)
        self.assertIn('"career"', MENU)
        self.assertNotIn('"THE BOARD", "Wins · ends · runs"', MENU)

    def test_practice_lives_inside_career(self) -> None:
        self.assertIn('_back_on(page, "career")', MENU)
        self.assertIn("func _build_career()", MENU)
        self.assertIn("PLAY THIS WEEK", MENU)
        self.assertIn("CONTINUE WEEK", MENU)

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
        self.assertIn("WELCOME TO THE CLUB", MENU)
        self.assertIn("ENTER THE CLUB", MENU)
        self.assertIn("ADD A PHOTO", MENU)
        self.assertIn("This is it. Your name on the green.", MENU)
        self.assertIn("CHOOSE A PHOTO", MENU)
        self.assertIn("FRAME YOUR PHOTO", MENU)
        self.assertIn("USE PHOTO", MENU)
        self.assertIn("BROWSE FILES", MENU)
        self.assertIn("func _open_photo_crop(", MENU)
        self.assertIn("func _accept_photo_crop(", MENU)
        self.assertIn("func load_from_path(", FACES)
        self.assertIn("func crop_rect(", FACES)
        self.assertIn("content://", FACES)
        self.assertIn("get_file_as_bytes", FACES)
        self.assertIn("AndroidRuntime", FACES)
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
        self.assertIn("_held_push", WEATHER)
        self.assertIn("_held_drag", WEATHER)
        self.assertIn("func roll_for_table(", WEATHER)
        self.assertIn("if _held:\n\t\treturn Vector2(_held_push.x, _held_push.y) * scale", WEATHER)
        self.assertIn("const LATERAL := 0.0055", WEATHER)
        self.assertIn("const DRAG_PER_MPH := 0.018", WEATHER)
        self.assertIn("hold_for_shot", disc)
        self.assertIn("hold_for_shot(Vector2(velocity.x, velocity.z))", disc)
        self.assertIn("release_shot", disc)
        self.assertIn("return 0.32", WEATHER)
        self.assertIn("return 0.12", WEATHER)
        self.assertNotIn("return 0.88", WEATHER)
        self.assertNotIn("const LATERAL := 0.0028", WEATHER)
        self.assertIn("_rain.amount = 180 if wet < 0.7 else 360", rink)
        self.assertIn("COLLISION_HIDE_ON_CONTACT", rink)
        self.assertIn("heading.normalized() * float(weather.base_mph)", rink)
        self.assertNotIn("weather.live_dir() * weather.live_mph() * 0.04", rink)
        self.assertIn("if indoor:", LAWN)
        self.assertNotIn("if indoor or live_play:", LAWN)
        self.assertNotIn("rink.tick_weather(weather)", LAWN)
        self.assertIn("WeatherScript.roll_for_table", MENU)
        self.assertIn('"weather": packed', MENU)
        self.assertIn("func compose(", WEATHER)
        self.assertIn("func apply_compose(", WEATHER)
        self.assertIn("func owns_arena(", (ROOT / "scripts" / "economy.gd").read_text(encoding="utf-8"))
        self.assertIn("WIND", MENU)
        self.assertIn("RAIN", MENU)
        self.assertIn("_kicker(\"RINK\")", MENU)
        self.assertIn("OptionButton", MENU)
        self.assertIn("_play_weather_pack", MENU)
        self.assertIn("setup[\"arena\"]", MENU)
        self.assertIn("var arena_id := \"\"", LAWN)
        self.assertNotIn('_rink_card("RANGE"', MENU)
        self.assertIn("class WindArrow", UI)
        self.assertNotIn('weather_arrow.text = "▲"', UI)
        self.assertIn("PUSH LEFT", WEATHER)
        self.assertIn("PUSH RIGHT", WEATHER)
        self.assertNotIn('return "FROM LEFT" if across > 0.0 else "FROM RIGHT"', WEATHER)
        rink = (ROOT / "scripts" / "rink_view.gd").read_text(encoding="utf-8")
        self.assertIn("hold_x := _shot_pos.x", rink)
        self.assertIn("exp(-7.5 * delta)", rink)
        self.assertNotIn("exp(-2.8 * delta)", rink)

    def test_play_sheet_has_no_range_card(self) -> None:
        self.assertNotIn('_rink_card("RANGE"', MENU)
        self.assertNotIn("▶  PLAY RANGE", MENU)
        self.assertIn("Range is a hub tab, not a PLAY table.", MENU)
        self.assertIn("Five bowls · gold zones", MENU)

    def test_mid_game_quips_are_off(self) -> None:
        self.assertNotIn("ClubEconomy.EMOJIS.slice(0, 4)", UI)
        self.assertNotIn("emoji_box.visible = enabled", UI)
        self.assertIn("emoji_box.visible = false", UI)
        self.assertNotIn('"Brilliant shot"', UI)
        self.assertNotIn('"Unbelievable"', UI)
        self.assertNotIn('"Good game"', UI)
        self.assertNotIn('"Close one"', UI)

    def test_loading_dial_sits_below_the_logo(self) -> None:
        self.assertIn("var gap := 56.0", MENU)
        self.assertIn("dial_y := mark_y + mark_h + gap", MENU)
        self.assertNotIn("dial_y := mid - dial_d * 0.5", MENU)

    def test_roll_interpolates_between_physics_ticks(self) -> None:
        disc = (ROOT / "scripts" / "disc_controller.gd").read_text(encoding="utf-8")
        rink = (ROOT / "scripts" / "rink_view.gd").read_text(encoding="utf-8")
        main = (ROOT / "scripts" / "main.gd").read_text(encoding="utf-8")
        bowl = (ROOT / "scripts" / "bowl.gd").read_text(encoding="utf-8")
        self.assertIn("physics_interpolation = true", main)
        self.assertIn("func _set_roll_smoothing(", disc)
        self.assertIn("PHYSICS_INTERPOLATION_MODE_ON", disc)
        self.assertIn("roll_basis_by(body.roll_basis, moved, body.radius)", disc)
        self.assertIn("PHYSICS_INTERPOLATION_MODE_OFF", rink)
        self.assertIn("var _follow :=", rink)
        self.assertIn("reset_physics_interpolation()", bowl)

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
        self.assertIn("No NESW", compass)
        self.assertIn("No rain pip", compass)
        self.assertNotIn("#C45A3A", compass)
        self.assertNotIn('"N"', compass)
        self.assertNotIn("func _flag(", compass)
        self.assertIn("#5CFFF2", compass)
        self.assertIn("#F5C84B", compass)
        self.assertIn("draw_colored_polygon", compass)
        self.assertIn("var compass_w := 48.0", UI)
        self.assertIn("sound_left - board_right - compass_w", UI)
        self.assertIn("Vector2(58.0, 34.0)", UI)
        self.assertIn("78.0 + top", UI)
        self.assertIn("cap_h - 8.0", UI)
        self.assertIn("match_edge + (chip_w + match_gap) * 2.0", UI)
        self.assertIn("Hikaru vs Marlow in the leftover centre", UI)
        self.assertIn("(hud_w - board_w) * 0.5", UI)
        self.assertIn("Vector2(88, 88)", MENU)
        self.assertIn("Vector2(36, 36)", MENU)

    def test_match_applies_weather(self) -> None:
        self.assertIn("func _boot_weather()", LAWN)
        self.assertIn("disc.weather = weather", LAWN)
        self.assertIn("rink.apply_weather(weather)", LAWN)
        self.assertIn("ui.show_weather(weather)", LAWN)
        self.assertIn("func show_weather(", UI)
        self.assertIn("_green_mat", (ROOT / "scripts" / "rink_view.gd").read_text(encoding="utf-8"))

    def test_rain_does_not_preprocess_a_blue_flash(self) -> None:
        rink = (ROOT / "scripts" / "rink_view.gd").read_text(encoding="utf-8")
        self.assertIn("rain.preprocess = 0.0", rink)
        self.assertIn("rain.explosiveness = 0.0", rink)
        self.assertIn("a wet match does not flash blue", rink)
        self.assertIn("first frame is the green, not a sky flash", rink)
        project = (ROOT / "project.godot").read_text(encoding="utf-8")
        self.assertIn("default_clear_color=Color(0.027, 0.063, 0.110, 1)", project)
        self.assertNotIn("Color(0.08, 0.10, 0.28, 1)", project)

    def test_jack_set_plays_the_polite_ding(self) -> None:
        jack_fn = LAWN.split("func _finish_jack")[1].split("func _tee_spot")[0]
        self.assertIn("feel.set_roll(0.0)", jack_fn)
        self.assertIn("feel.ding()", jack_fn)
        self.assertNotIn("feel.crowd_for(0)", jack_fn)
        take = LAWN.split("func _on_take_opened")[1].split("func _on_pull_cancelled")[0]
        self.assertIn("feel.ding()", take)
        self.assertNotIn("feel.tap()", take)

    def test_career_is_a_fifty_two_week_year(self) -> None:
        self.assertIn("const WEEKS := 52", CAREER)
        self.assertIn("const LEAGUE_NIGHTS := 22", CAREER)
        self.assertIn("const DIVISION_SIZE := 12", CAREER)
        self.assertIn("func roll_year(", CAREER)
        self.assertIn("func skip_idle_weeks(", CAREER)
        self.assertIn("func table_rows(", CAREER)
        self.assertIn("drawn", CAREER)
        self.assertIn("KIND_CUP", CAREER)
        self.assertIn("KIND_COUNTY", CAREER)
        self.assertIn("KIND_NATIONALS", CAREER)
        self.assertIn("KIND_COUNTRY", CAREER)
        self.assertIn("func path_state(", CAREER)
        self.assertIn("DIV 3", MENU)
        self.assertIn("func _paint_career_table(", MENU)
        self.assertIn("func _pay_career(", PROFILE)
        self.assertIn("func delivery_of(", CAREER)
        self.assertIn("func ai_touch(", CAREER)
        self.assertIn("var ai_touch := 0.45", LAWN)
        self.assertNotIn('if difficulty >= 2:\n\t\treturn {"aim": aim', LAWN)
        self.assertIn("career_club", HONOURS)
        self.assertIn("career_country", HONOURS)
        self.assertIn("_grant_career_honours", PROFILE)
        self.assertNotIn("for pass in", CAREER)
        self.assertIn("for tour in 2:", CAREER)
        self.assertIn("const MODES: PackedStringArray =", CAREER)

    def test_career_faces_settings_and_home_green(self) -> None:
        self.assertIn("func emoji_of(", CAREER)
        self.assertIn("func rink_id_of(", CAREER)
        self.assertIn("FIRST TO 11", CAREER)
        self.assertIn("First to 11", CAREER)
        self.assertIn("YOUR GREEN", MENU)
        self.assertIn('_button("SET", 14)', MENU)
        self.assertIn("func _open_career_sheet(", MENU)
        self.assertIn("RESTART CAREER", MENU)
        self.assertIn("MEND GREEN", MENU)
        self.assertIn("career_table_scroll", MENU)
        self.assertIn("fill_width", MENU)
        self.assertIn("_column_page(56, 36, false, true, 0)", MENU)
        self.assertIn("SIZE_EXPAND_FILL", MENU)
        self.assertIn("Vector2(20, 30)", MENU)
        self.assertIn("offset_top = 10.0", MENU)
        self.assertIn("offset_right = -8.0", MENU)
        self.assertIn("offset_bottom = 54.0", MENU)
        self.assertIn("TO 11", LAWN)
        self.assertIn("match_index_of", MENU)
        self.assertNotIn("Still, max wind, max rain, or ultimate override the green.", MENU)
        self.assertNotIn("_bowl_crest(GOLD)", MENU)
        faces = set()
        # CAST names in career.gd must each be handed to emoji_of.
        self.assertIn('"Sally Quinn"', CAREER)
        self.assertIn("const PEOPLE", CAREER)

    def test_twelve_club_circle_is_twenty_two_nights(self) -> None:
        n = 12
        fixtures = 0
        week = 0
        for _tour in range(2):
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
                self.assertEqual(found, 1, "you play once each round")
                week += 1
                keep = spinning[0]
                last = spinning[n - 1]
                for i in range(n - 1, 1, -1):
                    spinning[i] = spinning[i - 1]
                spinning[1] = last
                spinning[0] = keep
        self.assertEqual(week, 22)
        self.assertEqual(fixtures, 22)

    def test_year_layout_has_cups_and_league(self) -> None:
        reserved = {18, 19, 20, 21, 22, 51}
        open_weeks = [w for w in range(52) if w not in reserved]
        self.assertEqual(len(open_weeks), 46)
        used: set[int] = set()
        picks: list[int] = []
        for i in range(22):
            idx = min(int(i * len(open_weeks) / 22), len(open_weeks) - 1)
            guard = 0
            while idx in used and guard < len(open_weeks):
                idx = (idx + 1) % len(open_weeks)
                guard += 1
            used.add(idx)
            picks.append(open_weeks[idx])
        self.assertEqual(len(set(picks)), 22)
        self.assertTrue(set(picks).isdisjoint(reserved))


if __name__ == "__main__":
    unittest.main()
