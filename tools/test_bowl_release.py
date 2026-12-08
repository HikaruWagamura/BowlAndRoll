#!/usr/bin/env python3
"""Checks for the OTA compatibility gate. Run from anywhere: python3 tools/test_bowl_release.py"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import bowl_release  # noqa: E402


class ReleaseTests(unittest.TestCase):
    def test_repo_matches_recorded_binary(self) -> None:
        record = bowl_release.check_repo(ROOT)
        self.assertEqual(record["version"], "1.5.57")
        self.assertEqual(record["version_code"], 66)
        self.assertEqual(record["store_package"], "com.hikarutech.bowlandroll")
        self.assertEqual(record["sideload_package"], "com.hikarutech.flickdisc")
        self.assertEqual(record["fingerprint"], bowl_release.fingerprint(ROOT))

    def test_surface_hash_changes_when_loader_changes(self) -> None:
        original = bowl_release.surface_bytes(ROOT)
        changed = original.replace(b"user://update.pck", b"user://update-other.pck", 1)
        self.assertNotEqual(original, changed)
        self.assertNotEqual(
            bowl_release.hashlib.sha256(original).hexdigest(),
            bowl_release.hashlib.sha256(changed).hexdigest(),
        )

    def test_client_refuses_a_pack_that_needs_a_newer_binary(self) -> None:
        manifest = {
            "version": "1.6.0",
            "version_code": 70,
            "min_apk": 62,
            "pck_url": "https://bowl-roll-club.fly.dev/packs/BowlAndRoll-1.6.0.pck",
            "pck_sha256": "ab" * 32,
        }
        self.assertEqual(bowl_release.client_decision(61, manifest), "need_binary")

    def test_client_downloads_a_newer_compatible_pack(self) -> None:
        manifest = {
            "version": "1.5.53",
            "version_code": 62,
            "min_apk": 61,
            "pck_url": "https://bowl-roll-club.fly.dev/packs/BowlAndRoll-1.5.53.pck",
            "pck_sha256": "ab" * 32,
        }
        self.assertEqual(bowl_release.client_decision(61, manifest), "download")
        self.assertEqual(bowl_release.client_decision(61, manifest, applied_code=62), "up_to_date")

    def test_client_ignores_the_same_code_and_a_missing_url(self) -> None:
        same = {"version_code": 61, "min_apk": 61, "pck_url": "https://example.invalid/a.pck"}
        self.assertEqual(bowl_release.client_decision(61, same), "up_to_date")
        empty = {"version_code": 62, "min_apk": 61, "pck_url": ""}
        self.assertEqual(bowl_release.client_decision(61, empty), "up_to_date")
        self.assertEqual(bowl_release.client_decision(61, {"version_code": 0}), "bad_list")

    def test_manifest_sets_min_apk_from_the_binary_not_the_pack(self) -> None:
        sha = "cd" * 32
        manifest = bowl_release.build_manifest(ROOT, "1.5.58", 67, sha, "A small rules tweak")
        self.assertEqual(manifest["min_apk"], 66)
        self.assertEqual(manifest["version_code"], 67)
        self.assertEqual(manifest["binary_version_code"], 66)
        self.assertTrue(manifest["pck_url"].endswith("/packs/BowlAndRoll-1.5.58.pck"))
        self.assertEqual(bowl_release.client_decision(66, manifest), "download")
        self.assertEqual(bowl_release.client_decision(61, manifest), "need_binary")

    def test_manifest_rejects_a_pack_that_is_not_newer(self) -> None:
        with self.assertRaises(bowl_release.ReleaseError):
            bowl_release.build_manifest(ROOT, "1.5.57", 66, "ab" * 32, "nope")

    def test_manifest_rejects_a_missing_hash(self) -> None:
        with self.assertRaises(bowl_release.ReleaseError):
            bowl_release.validate_pack_version("1.5.53", 62, 61, "", "notes")

    def test_stamp_refuses_a_binary_change_without_a_version_bump(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for relative in (
                "scripts/boot.gd",
                "scripts/ota.gd",
                "project.godot",
                "export_presets.cfg",
                "ota/binary_compat.json",
            ):
                source = ROOT / relative
                dest = root / relative
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(source.read_bytes())
            boot = (root / "scripts" / "boot.gd").read_text(encoding="utf-8")
            (root / "scripts" / "boot.gd").write_text(boot + "\n# binary change\n", encoding="utf-8")
            with self.assertRaises(bowl_release.ReleaseError) as caught:
                bowl_release.stamp(root)
            self.assertIn("VERSION_CODE", str(caught.exception))

    def test_firebase_config_is_optional_and_must_match_the_store_app(self) -> None:
        missing = ROOT / "native" / "firebase" / "google-services.json"
        self.assertEqual(bowl_release.check_firebase_config(missing, "bowl-roll"), [])
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "google-services.json"
            path.write_text(
                json.dumps(
                    {
                        "project_info": {"project_id": "other-project", "project_number": "1"},
                        "client": [
                            {
                                "client_info": {
                                    "mobilesdk_app_id": "1:1:android:abc",
                                    "android_client_info": {"package_name": "com.example.other"},
                                }
                            }
                        ],
                    }
                ),
                encoding="utf-8",
            )
            problems = bowl_release.check_firebase_config(path, "bowl-roll")
            self.assertTrue(any("FIREBASE_PROJECT_ID" in item for item in problems))
            self.assertTrue(any("com.hikarutech.bowlandroll" in item for item in problems))

    def test_workflows_stay_off_production_and_app_review(self) -> None:
        android = (ROOT / ".github/workflows/store-android.yml").read_text(encoding="utf-8")
        ios = (ROOT / ".github/workflows/store-ios.yml").read_text(encoding="utf-8")
        fastfile = (ROOT / "fastlane/Fastfile").read_text(encoding="utf-8")
        ota = (ROOT / ".github/workflows/publish-ota.yml").read_text(encoding="utf-8")
        self.assertIn("track: internal", android)
        self.assertNotIn("track: production", android)
        self.assertIn("GOOGLE_SERVICES_JSON", android)
        self.assertIn("GOOGLE_SERVICE_INFO_PLIST", ios)
        self.assertIn("ios_push_xcode.py", ios)
        self.assertIn("push_notification", fastfile)
        self.assertIn("changesNotSentForReview: true", android)
        self.assertIn("submit_beta_review: false", fastfile)
        self.assertNotIn("deliver(", ios)
        self.assertNotIn("deliver(", fastfile)
        self.assertIn("fastlane ios upload", ios)
        self.assertIn("min_apk", ota)
        self.assertIn("assert-pack", ota)

    def test_announcer_bank_lists_all_750_and_scott_is_gone(self) -> None:
        bank = json.loads((ROOT / "assets/audio/announcer/bank.json").read_text(encoding="utf-8"))
        files = bank["files"]
        self.assertEqual(len(files), 750)
        self.assertEqual(len(set(files)), 750)
        self.assertTrue(any(name.startswith("match/") for name in files))
        self.assertTrue(any(name.startswith("random/") for name in files))
        self.assertTrue(any(name.startswith("end_of_end/") for name in files))
        self.assertTrue(any(name.startswith("start_of_match/") for name in files))
        self.assertTrue(any(name.startswith("end_of_match/") for name in files))
        self.assertEqual(sum(1 for name in files if name.startswith("start_of_match/")), 50)
        self.assertEqual(sum(1 for name in files if name.startswith("end_of_end/")), 100)
        self.assertEqual(sum(1 for name in files if name.startswith("end_of_match/")), 50)
        self.assertEqual(sum(1 for name in files if name.startswith("random/")), 150)
        compiled = (ROOT / "scripts" / "announcer_bank.gd").read_text(encoding="utf-8")
        for name in files:
            self.assertIn(f'"{name}"', compiled)
        self.assertIn('"finish":', compiled)
        self.assertIn('"ahead":', compiled)
        self.assertIn('"behind":', compiled)
        self.assertIn('"lead_1":', compiled)
        self.assertIn('"trail_2":', compiled)
        self.assertIn('"start_of_match":', compiled)
        self.assertIn('"end_of_match":', compiled)
        self.assertIn('"end_open":', compiled)
        self.assertIn('"last_bowl":', compiled)
        self.assertIn('"match_point":', compiled)
        self.assertIn('"pressure":', compiled)
        self.assertIn('"banter":', compiled)
        self.assertIn('"end_win":', compiled)
        self.assertIn('"end_lose":', compiled)
        self.assertIn('"end_close":', compiled)
        self.assertIn('"end_early":', compiled)
        self.assertIn('"end_business":', compiled)
        self.assertIn('"end_general":', compiled)
        self.assertEqual(len(bank["pools"]["start_of_match"]), 50)
        self.assertEqual(len(bank["pools"]["end_of_match"]), 50)
        self.assertEqual(len(bank["pools"]["end_open"]), 16)
        self.assertEqual(len(bank["pools"]["end_win"]), 15)
        self.assertEqual(len(bank["pools"]["end_lose"]), 15)
        self.assertEqual(len(bank["pools"]["end_close"]), 9)
        self.assertEqual(len(bank["pools"]["end_early"]), 4)
        self.assertEqual(len(bank["pools"]["end_business"]), 5)
        self.assertEqual(len(bank["pools"]["end_general"]), 50)
        self.assertIn("thats_the_end_of_that_one_the_next_end_could", bank["pools"]["end_general"])
        self.assertIn("thats_another_set_of_bowls_accounted_for_lets_see_what", bank["pools"]["end_general"])
        self.assertIn("its_been_nip_and_tuck_throughout_but_theyve_managed_to", bank["pools"]["end_of_match"])
        held_out = json.dumps(bank["pools"])
        for stem in (
            "hes_got_some_catching_up_to_do",
            "i_wonder_how_many_people_are_currently_pretending_to_understand",
            "you_wouldnt_want_to_call_this_one_just_yet",
            "plenty_of_ends_remain_and_theres_a_lot_of_bowls",
        ):
            self.assertNotIn(stem, held_out)
        self.assertIn("static func files()", compiled)
        self.assertIn("static func pools()", compiled)
        commentary = ROOT / "assets" / "audio" / "commentary"
        leftover = [
            path.name
            for path in commentary.iterdir()
            if path.suffix.lower() in {".wav", ".ogg", ".mp3"} or path.name.endswith(".wav.import")
        ]
        self.assertEqual(leftover, [])
        ship = (ROOT / ".github/workflows/ship-ota-16578.yml").read_text(encoding="utf-8")
        self.assertIn("rm -f /data/packs/*.pck", ship)
        self.assertIn("1.5.78", ship)
        presets = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
        self.assertIn("assets/audio/announcer/match/*.ogg", presets)
        self.assertIn("assets/audio/announcer/random/*.ogg", presets)
        self.assertIn("assets/audio/announcer/end_of_end/*.ogg", presets)
        self.assertIn("assets/audio/announcer/start_of_match/*.ogg", presets)
        self.assertIn("assets/audio/announcer/end_of_match/*.ogg", presets)
        start_dir = ROOT / "assets" / "audio" / "announcer" / "start_of_match"
        on_disk = sorted(path.name for path in start_dir.glob("*.ogg"))
        listed = [Path(name).name for name in files if name.startswith("start_of_match/")]
        self.assertEqual(on_disk, sorted(listed))
        self.assertEqual(len(on_disk), 50)
        for stem in bank["pools"]["start_of_match"]:
            self.assertTrue((start_dir / f"{stem}.ogg").is_file(), stem)
        eoe_dir = ROOT / "assets" / "audio" / "announcer" / "end_of_end"
        eoe_on_disk = sorted(path.name for path in eoe_dir.glob("*.ogg"))
        eoe_listed = [Path(name).name for name in files if name.startswith("end_of_end/")]
        self.assertEqual(eoe_on_disk, sorted(eoe_listed))
        self.assertEqual(len(eoe_on_disk), 100)
        eom_dir = ROOT / "assets" / "audio" / "announcer" / "end_of_match"
        eom_on_disk = sorted(path.name for path in eom_dir.glob("*.ogg"))
        eom_listed = [Path(name).name for name in files if name.startswith("end_of_match/")]
        self.assertEqual(eom_on_disk, sorted(eom_listed))
        self.assertEqual(len(eom_on_disk), 50)
        for stem in bank["pools"]["end_of_match"]:
            self.assertTrue((eom_dir / f"{stem}.ogg").is_file(), stem)
        random_dir = ROOT / "assets" / "audio" / "announcer" / "random"
        random_on_disk = sorted(path.name for path in random_dir.glob("*.ogg"))
        random_listed = [Path(name).name for name in files if name.startswith("random/")]
        self.assertEqual(random_on_disk, sorted(random_listed))
        self.assertEqual(len(random_on_disk), 150)
        self.assertEqual(len(bank["pools"]["banter"]), 150)
        for stem in bank["pools"]["banter"]:
            self.assertTrue((random_dir / f"{stem}.ogg").is_file(), stem)
        self.assertIn("ive_just_remembered_something_important_i_cant_remember_what_it", bank["pools"]["banter"])
        self.assertIn("theres_nothing_quite_like_a_biscuit_when_you_werent_expecting", bank["pools"]["banter"])
        self.assertIn("i_think_we_should_all_be_allowed_one_day_a", bank["pools"]["banter"])
        self.assertIn("ive_just_googled_how_to_become_a_millionaire_apparently_step", bank["pools"]["banter"])

    def test_short_bowl_is_not_called_dreadful(self) -> None:
        bank = json.loads((ROOT / "assets/audio/announcer/bank.json").read_text(encoding="utf-8"))
        compiled = (ROOT / "scripts" / "announcer_bank.gd").read_text(encoding="utf-8")
        retired = (
            "that_is_absolutely_dreadful_ive_seen_better_shots_from_a",
            "well_hes_certainly_made_a_statement_unfortunately_its_a_statement",
            "that_was_ambitious_stupid_but_ambitious",
            "oh_dear_hes_bowled_that_like_hes_never_seen_a",
            "hes_bowled_that_with_all_the_precision_of_a_blindfolded",
            "oh_thats_a_shocker_an_absolute_unmitigated_shocker",
            "hes_missed_the_jack_by_approximately_the_length_of_the",
            "i_think_the_jack_was_safer_before_he_started_playing",
            "hes_managed_to_find_a_completely_different_game_of_bowls",
            "i_wouldnt_trust_him_to_bowl_a_ball_into_a",
            "hes_playing_with_the_confidence_of_someone_who_has_absolutely",
            "if_confidence_won_games_hed_be_world_champion_unfortunately_theres",
            "hes_released_that_bowl_with_the_confidence_of_a_man",
            "hes_managed_to_miss_the_jack_the_head_and_the",
            "this_is_becoming_less_of_a_sporting_contest_and_more",
            "im_not_sure_whether_to_applaud_or_ask_for_a",
            "the_pressure_is_enormous_hes_either_going_to_be_a",
            "this_is_where_champions_are_made_and_where_ordinary_players",
        )
        held = json.dumps(bank["pools"])
        for stem in retired:
            self.assertNotIn(stem, held)
            self.assertIn(f"{stem}.ogg", bank["files"])
        for pool_name in ("short", "heavy", "miss", "near", "ditch"):
            self.assertGreater(len(bank["pools"][pool_name]), 0)
            self.assertIn(f'"{pool_name}":', compiled)
        self.assertIn("thats_a_good_line_just_needs_a_little_more_weight", bank["pools"]["short"])
        self.assertIn('"thats_a_good_line_just_needs_a_little_more_weight"', compiled)
        self.assertIn("oh_just_a_touch_too_much_weight_weve_all_been", bank["pools"]["heavy"])
        self.assertNotIn("that_is_absolutely_dreadful_ive_seen_better_shots_from_a", bank["pools"]["miss"])
        lawn = (ROOT / "scripts" / "lawn_match.gd").read_text(encoding="utf-8")
        self.assertIn('return "short"', lawn)
        self.assertIn('return "heavy"', lawn)

    def test_exported_pack_leaves_the_loader_in_the_app(self) -> None:
        pack = Path("/tmp/ota-out/test.pck")
        if not pack.is_file():
            self.skipTest("local pack export is not present")
        names = bowl_release.list_pck(pack)
        self.assertGreater(len(names), 10)
        bowl_release.assert_pack(pack)
        self.assertTrue(any(name.endswith("main.gdc") for name in names))


class WorkflowCommandTests(unittest.TestCase):
    def test_check_command_exits_clean(self) -> None:
        result = subprocess.run(
            [sys.executable, str(ROOT / "tools" / "bowl_release.py"), "check"],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        payload = json.loads(result.stdout)
        self.assertEqual(payload["version_code"], 66)


if __name__ == "__main__":
    unittest.main()
