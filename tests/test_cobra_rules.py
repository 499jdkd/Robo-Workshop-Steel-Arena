"""Cobra's agility uses the same resolver in offline battles and PvP."""
from copy import deepcopy
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
from combat_rules import action_cooldown, action_error, fighter, resolve_action
from robot_designs import DESIGNS, base_stats


class CobraRulesTests(unittest.TestCase):
    def test_cobra_recovery_is_two_turns_with_existing_energy_and_focus_costs(self):
        a, b = fighter("cobra"), fighter("titan")
        self.assertTrue(resolve_action(a, b, "dodge")["ok"])
        self.assertEqual((a["dodge_cooldown"], a["energy"], a["focus"]), (2, 10, 1))
        self.assertTrue(action_error(a, "dodge"))
        for _ in range(2):
            resolve_action(a, b, "attack")
        self.assertEqual(a["dodge_cooldown"], 0)
        self.assertEqual(action_error(a, "dodge"), "")

    def test_other_31_robots_retain_three_turn_dodge_recovery(self):
        for identity in DESIGNS:
            if identity == "cobra":
                continue
            a, b = fighter(identity), fighter("cobra")
            event = resolve_action(a, b, "dodge")
            self.assertTrue(event["ok"], identity)
            self.assertEqual((a["dodge_cooldown"], a["energy"], a["focus"]), (3, 10, 1), identity)
            self.assertEqual(action_cooldown(a, "special"), 3)

    def test_root_still_blocks_agile_cobra_and_invalid_actions_are_atomic(self):
        a, b = fighter("cobra"), fighter("spark")
        a["root"] = 2
        before = deepcopy((a, b))
        self.assertIn("Захват", action_error(a, "dodge"))
        self.assertFalse(resolve_action(a, b, "dodge")["ok"])
        self.assertEqual((a, b), before)

    def test_cobra_stays_a_low_armor_scout_without_free_damage_bonus(self):
        stats = base_stats("cobra")
        self.assertEqual((stats["health"], stats["attack"], stats["defense"], stats["speed"]), (70, 12, 4, 130))
        self.assertLess(stats["attack"], base_stats("cerberus")["attack"])
        self.assertLess(stats["health"], base_stats("titan")["health"])

    def test_level_one_counter_does_not_automatically_defeat_level_ten(self):
        def actor(identity, level):
            stats = base_stats(identity, level)
            keys = {k: v for k, v in stats.items() if k in {"health", "attack", "defense", "speed", "crit", "energy", "regen"}}
            return fighter(identity, DESIGNS[identity]["weapon"], **keys)
        for seed in range(24):
            a, b = actor("cobra", 1), actor("titan", 10)
            for _ in range(60):
                move = "dodge" if not action_error(a, "dodge") else "quick" if not action_error(a, "quick") else "guard"
                resolve_action(a, b, move, seed=seed)
                if not b["hp"]:
                    break
                move = "attack" if not action_error(b, "attack") else "guard"
                resolve_action(b, a, move, seed=seed)
                if not a["hp"]:
                    break
            self.assertEqual(a["hp"], 0, seed)
            self.assertGreater(b["hp"], 0, seed)

    def test_docker_copy_contains_all_server_catalog_dependencies(self):
        with tempfile.TemporaryDirectory(prefix="cobra-server-") as directory:
            root = Path(directory)
            shutil.copytree(ROOT / "server", root / "server", ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
            (root / "src").mkdir()
            copied = next(line for line in (ROOT / "server/Dockerfile").read_text().splitlines() if line.startswith("COPY src/")).split()[1:-1]
            allowed = (ROOT / '.dockerignore').read_text().splitlines()
            for name in copied:
                self.assertIn('!' + name, allowed, f'{name} must be included in the Docker build context')
                shutil.copy2(ROOT / name, root / name)
            env = dict(os.environ)
            env.pop("CLICKER_ARENA_DATABASE_URL", None)
            env["CLICKER_ARENA_DB"] = str(root / "test.sqlite3")
            code = "import sys;sys.path.insert(0,sys.argv[1]);from server.rules import arena_actor,resolve_action;from server.app import health;a=arena_actor('cobra','laser');b=arena_actor('titan','plasma');assert resolve_action(a,b,'dodge')['ok'];assert a['dodge_cooldown']==2;assert health()['rules_version']==3;assert health()['balance_revision']=='cobra-evasion-1'"
            result = subprocess.run([sys.executable, "-I", "-c", code, str(root)], env=env, capture_output=True, text=True, timeout=30)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
