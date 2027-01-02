#!/usr/bin/env python3
"""Gold shop, special bowls, and wallet wiring. Elo stays in club_rating."""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ECONOMY = (ROOT / "scripts" / "economy.gd").read_text(encoding="utf-8")
SPECIALS = (ROOT / "scripts" / "specials.gd").read_text(encoding="utf-8")
MENU = (ROOT / "scripts" / "flickdisc_menu.gd").read_text(encoding="utf-8")
PROFILE = (ROOT / "scripts" / "flickdisc_profile.gd").read_text(encoding="utf-8")
LAWN = (ROOT / "scripts" / "lawn_match.gd").read_text(encoding="utf-8")
UI = (ROOT / "scripts" / "ui_manager.gd").read_text(encoding="utf-8")
RATING = (ROOT / "scripts" / "club_rating.gd").read_text(encoding="utf-8")
LIVE = (ROOT / "scripts" / "live_net.gd").read_text(encoding="utf-8")
DISC = (ROOT / "scripts" / "disc_controller.gd").read_text(encoding="utf-8")
BOWL = (ROOT / "scripts" / "bowl.gd").read_text(encoding="utf-8")
RINK = (ROOT / "scripts" / "rink_view.gd").read_text(encoding="utf-8")
HALL = (ROOT / "scripts" / "premium" / "hall_scene.gd").read_text(encoding="utf-8")
SHADER = (ROOT / "shaders" / "grass.gdshader").read_text(encoding="utf-8")


def const_int(source: str, name: str) -> int:
    match = re.search(rf"const {name} := (-?\d+)", source)
    if not match:
        raise AssertionError(f"missing const {name}")
    return int(match.group(1))


class EconomyTests(unittest.TestCase):
    def test_two_currencies_and_starter_gold(self) -> None:
        self.assertIn("STARTER_GOLD", ECONOMY)
        self.assertEqual(const_int(ECONOMY, "STARTER_GOLD"), 25)
        self.assertIn("STARTER_DIAMONDS", ECONOMY)
        self.assertIn("GOLD_PLAY", ECONOMY)
        self.assertIn("GOLD_WIN", ECONOMY)
        self.assertIn("func note_play(", ECONOMY)
        self.assertIn("func claim_dailies(", ECONOMY)
        self.assertIn("wallet", PROFILE)
        self.assertIn("func gold()", PROFILE)
        self.assertIn("func diamonds()", PROFILE)

    def test_gold_or_diamonds_unlock_the_same_catalogue(self) -> None:
        self.assertIn('pay: String = "gold"', ECONOMY)
        self.assertIn("func spend_diamonds(", ECONOMY)
        self.assertIn("func grant_diamonds(", ECONOMY)
        self.assertIn("kind == \"iap\"", ECONOMY)
        self.assertIn("Needs the store build.", ECONOMY)
        self.assertIn("Club exchange", ECONOMY)
        self.assertIn("_buy_product.bind(ident, \"diamonds\")", MENU)
        self.assertIn("Apple and Google diamond packs wait for the store build.", MENU)
        self.assertNotIn("Diamonds need the store build.", ECONOMY)

    def test_special_packs_are_four_known_bowls(self) -> None:
        self.assertEqual(const_int(ECONOMY, "PACK_COUNT"), 4)
        self.assertEqual(const_int(ECONOMY, "STARTER_SPECIAL"), 2)
        for ident in ("explode", "precision", "speed", "phantom", "magnet", "freeze"):
            self.assertIn(f'"id": "{ident}"', ECONOMY)
            self.assertIn(f"pack_%s", ECONOMY)
        self.assertIn("kind == \"pack\"", ECONOMY)
        self.assertIn("kind == \"pack3\"", ECONOMY)
        self.assertNotIn("loot", ECONOMY.lower())
        self.assertNotIn("gacha", ECONOMY.lower())

    def test_special_abilities_are_configurable(self) -> None:
        self.assertIn("const EXPLODE_RADIUS", SPECIALS)
        self.assertIn("const SPEED_SEND", SPECIALS)
        self.assertIn("const SPEED_SEND := 8.0", SPECIALS)
        self.assertIn("const SPEED_KNOCK := 12.0", SPECIALS)
        self.assertIn("func _hold_stone(", DISC)
        self.assertIn("freeze_held", BOWL)
        self.assertIn("const PHANTOM_CURL", SPECIALS)
        self.assertIn("const MAGNET_RADIUS", SPECIALS)
        self.assertIn("const PRECISION_SHORT", SPECIALS)
        self.assertIn("func apply_send(", SPECIALS)
        self.assertIn("func clear(", SPECIALS)
        self.assertIn("var frozen := false", BOWL)
        self.assertIn("explode_armed", DISC)
        self.assertIn("func _explode_head(", DISC)
        self.assertIn("special_curl", DISC)

    def test_one_special_per_end_and_consume_on_commit(self) -> None:
        self.assertIn("var special_used := false", LAWN)
        self.assertIn("func _consume_special_if_needed()", LAWN)
        self.assertIn("take_special", LAWN)
        self.assertIn("if send and not jack and disc.shot_in_progress:", LAWN)
        self.assertIn("special_used = false", LAWN)
        self.assertIn("func show_specials(", UI)
        self.assertIn("SpecialChipScript", UI)
        self.assertIn('set_special("special"', UI)
        self.assertIn("const BOWL_RAIL_Y := 410.0", UI)
        self.assertIn("special_tray.visible = special_open", UI)
        self.assertNotIn("chip.disabled = used or n <= 0", UI)
        self.assertNotIn('ident.substr(0, 3).to_upper()', UI)
        self.assertIn("special_picked", UI)
        self.assertIn("if special_count(wallet, ident) <= 0:", ECONOMY)

    def test_precision_uses_the_real_green(self) -> None:
        self.assertIn("func _precision_delivery(", LAWN)
        self.assertIn("disc.predict_rest", LAWN)
        self.assertIn("disc.will_ditch", LAWN)
        self.assertIn("special_pick == \"precision\"", LAWN)

    def test_hub_and_play_pages_can_scroll(self) -> None:
        self.assertIn("size_flags_vertical = Control.SIZE_SHRINK_BEGIN", MENU)
        # Match setup is laid out to fit any phone, so it has nothing to scroll.
        self.assertIn("func _layout_setup(", MENU)
        self.assertTrue((ROOT / "scripts" / "touch_scroll.gd").is_file())
        self.assertIn("TouchScrollScript.new()", MENU)
        touch = (ROOT / "scripts" / "touch_scroll.gd").read_text(encoding="utf-8")
        self.assertIn("class_name TouchScroll", touch)
        self.assertIn("MOUSE_FILTER_PASS", touch)
        self.assertIn("InputEventScreenDrag", touch)
        self.assertIn("ACTION_MODE_BUTTON_RELEASE", touch)

    def test_shop_has_gold_catalogue_not_flick_coins(self) -> None:
        self.assertIn("func _purse_pill(", MENU)
        self.assertIn("func _paint_shop()", MENU)
        self.assertIn("func _buy_product(", MENU)
        self.assertIn("SPECIALS", MENU)
        self.assertIn('"specials"', ECONOMY)
        self.assertIn('"grass"', ECONOMY)
        self.assertNotIn("FLICK COINS", MENU)
        self.assertNotIn("Flick coins are not on this build.", MENU)
        self.assertIn("Elo never reads this shop", MENU)
        self.assertIn('["BOWLS", "RINKS", "COSMETICS", "PROFILES"]', ECONOMY)
        self.assertNotIn('"FEATURED"', ECONOMY)
        self.assertIn("Specials, rinks, and looks. Gold or diamonds.", MENU)

    def test_profile_shows_purse_and_titles(self) -> None:
        self.assertIn("profile_purse", MENU)
        self.assertIn("profile_title", MENU)
        self.assertIn("profile_specials", MENU)
        self.assertIn("Gold %d  ·  Diamonds %d", MENU)
        self.assertIn("Match effects", MENU)
        self.assertIn("effects_off", ECONOMY)
        self.assertIn("effects_off", MENU)

    def test_indoor_carpet_is_a_quicker_still_venue(self) -> None:
        self.assertIn('"id": "indoor"', ECONOMY)
        self.assertIn("Light blue carpet", ECONOMY)
        self.assertIn("func pace_of(", ECONOMY)
        self.assertIn('"pile": 0.70', ECONOMY)
        self.assertIn('"pile": 1.45', ECONOMY)
        self.assertIn('"pace": 1.28', ECONOMY)
        self.assertIn('"id": "gym"', ECONOMY)
        self.assertIn('"id": "carpet_felt"', ECONOMY)
        self.assertIn('"id": "carpet_plush"', ECONOMY)
        self.assertIn("func apply_arena(", RINK)
        self.assertIn("func _build_indoor_hall()", RINK)
        self.assertIn("func _build_theme_bits()", RINK)
        self.assertIn("LOOKS", HALL)
        self.assertIn("arena_indoor", LAWN)
        self.assertIn("ClubEconomy.pace_of", LAWN)
        self.assertIn("WeatherScript.roll(\"still\")", LAWN)
        self.assertIn("pattern_mode == 4", SHADER)
        self.assertIn("pattern_mode == 7", SHADER)
        self.assertIn("carpet_surface", SHADER)
        self.assertIn("Same 68 m rink", ECONOMY)

    def test_rinks_have_distinct_backdrops_and_trims(self) -> None:
        for ident in ("coastal", "garden", "stadium", "night", "alpine", "desert", "harbour", "county", "village", "gym", "expo", "night_in"):
            self.assertIn(f'"id": "{ident}"', ECONOMY)
        self.assertIn("ThemeSea", RINK)
        self.assertIn("ThemeStands", RINK)
        self.assertIn("ThemeDunes", RINK)
        self.assertIn("func _paint_clubhouse(", RINK)
        self.assertIn("func dress(", HALL)
        self.assertIn("func _paint_trim(", RINK)
        self.assertIn("COASTAL  GREEN", RINK)
        self.assertIn("VILLAGE  GREEN", RINK)
        for ident in ("indoor", "royal_in", "gym", "expo", "night_in", "glass", "deco"):
            self.assertIn(f'"id": "{ident}"', ECONOMY)
            self.assertIn(f'"{ident}": {{"lamp"', HALL)
            for part in ("bay", "end"):
                self.assertTrue((ROOT / "assets" / "premium" / "halls" / f"{ident}_{part}.webp").is_file())
        self.assertIn("live_lock", LAWN)
        self.assertIn('"id": "pine_night"', ECONOMY)
        self.assertIn('"id": "orchard"', ECONOMY)
        self.assertIn("ThemePylons", RINK)
        self.assertIn("ThemeOrchard", RINK)
        self.assertIn("PINE  NIGHT", RINK)
        self.assertIn("ORCHARD  GREEN", RINK)
        self.assertIn("func _show_crowns(", RINK)
        self.assertIn("func _set_floods(", RINK)
        self.assertIn('"half": 10.0', ECONOMY)
        self.assertIn('"half": 16.0', ECONOMY)
        self.assertIn('"half": 18.0', ECONOMY)
        self.assertIn("func half_of(", ECONOMY)
        self.assertIn("prepare_span(68.0, _home_half())", LAWN)
        self.assertIn("return 6.0", LAWN)
        self.assertIn("WIDE  MEADOW", RINK)
        self.assertIn("THE  COMMON", RINK)
        self.assertIn("SHOWGROUND", RINK)
        self.assertIn("func _build_pavilion()", RINK)
        self.assertIn("func _build_marquee()", RINK)
        self.assertIn("func look_of(", ECONOMY)
        self.assertIn("A set of four.", ECONOMY)
        self.assertIn("One each end.", ECONOMY)
        self.assertIn("pack_%s", ECONOMY)
        self.assertIn("COSMETICS", ECONOMY)
        self.assertIn("PROFILES", ECONOMY)
        self.assertIn('"gold": 120', ECONOMY)
        self.assertIn("Your rink", MENU)
        self.assertIn("RinkPoster", MENU)
        self.assertIn("hold_mat_view", RINK)
        self.assertIn("ShopArt.bowls", MENU)
        self.assertIn("ShopArt.specials", MENU)
        self.assertIn("BowlPoster", MENU)
        self.assertIn("ShopArt.coin", MENU)

    def test_specials_have_bomb_bowl_looks(self) -> None:
        self.assertIn("func look(", SPECIALS)
        self.assertIn("func apply_special_finish(", BOWL)
        self.assertIn("func paint_special(", DISC)
        self.assertIn("BowlScript.apply_special_finish", LAWN)

    def test_home_rink_looks_do_not_change_physics(self) -> None:
        self.assertIn("func apply_look(", RINK)
        self.assertIn("pattern_mode", SHADER)
        self.assertIn("func _build_floods()", RINK)
        self.assertIn("_boot_look", LAWN)
        self.assertIn("live_lock", LAWN)

    def test_live_relays_the_special_id(self) -> None:
        self.assertIn("last_special", LIVE)
        self.assertIn('"special": special', LIVE)
        self.assertIn("send_shot(px, hold.x, hold.z, aim.x, aim.z, power, bias, hand, jack, sent)", LAWN)
        self.assertIn("THEY PLAY", LAWN)

    def test_elo_file_does_not_read_the_shop(self) -> None:
        self.assertNotIn("diamond", RATING.lower())
        self.assertNotIn("gold", RATING.lower())
        self.assertNotIn("ClubEconomy", RATING)
        self.assertIn("LIVE_K", RATING)
        self.assertIn("Elo never reads this file", ECONOMY)


if __name__ == "__main__":
    unittest.main()
