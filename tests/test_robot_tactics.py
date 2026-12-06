from copy import deepcopy
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
from combat_info import action_info
from combat_rules import fighter
from robot_designs import DESIGNS
from robot_tactics import tactic, matchup_hint


class RobotTacticsTests(unittest.TestCase):
    def test_each_robot_has_named_counterplay_and_known_opponents(self):
        for identity in DESIGNS:
            info = tactic(identity)
            self.assertTrue(info["plan"])
            self.assertTrue(info["counterplay"])
            self.assertTrue(info["threats"])
            self.assertNotIn(identity, info["threats"])
            self.assertTrue(set(info["threats"]) <= DESIGNS.keys())
            self.assertTrue(set(info["good_against"]) <= DESIGNS.keys())

    def test_tooltip_recovery_agrees_with_shared_cobra_rules(self):
        for identity, expected in [("cobra", 2), ("titan", 3), ("volt", 3)]:
            a = fighter(identity)
            before = deepcopy(a)
            self.assertEqual(action_info(a, "dodge")["cooldown"], expected)
            self.assertEqual(a, before)

    def test_hints_respect_status_and_available_equipment(self):
        a, b = fighter("cobra", "laser"), fighter("phantom")
        a["root"] = 1
        self.assertIn("запрещает", matchup_hint(a, b))
        a["root"] = 0
        b["dodge"] = True
        self.assertIn("следующие", matchup_hint(a, b))
        a["robot"], a["weapon"] = "spark", "plasma"
        self.assertNotIn("используй серию", matchup_hint(a, b).lower())
        b["dodge"], b["guard"] = False, True
        self.assertNotIn("используй пробитие", matchup_hint(a, b).lower())


if __name__ == "__main__":
    unittest.main()
