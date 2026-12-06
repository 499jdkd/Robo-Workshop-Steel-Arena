"""Octopus preview controls use real game events without changing player progress."""
from copy import deepcopy
import json
from pathlib import Path
import sys
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
import flet as ft
from game_animation import animated_scene
from game_session import GameSession
from gameplay import GameState
from robot_preview import preview_controls
from test_robot_ui import render_controls

class OctopusPreviewTests(unittest.IsolatedAsyncioTestCase):
    async def test_ten_owned_and_locked_octopus_preview_buttons_never_change_progress(self):
        expected = {"attack", "special", "ultimate", "guard", "quick", "dodge", "charge", "dance", "victory", "defeat"}
        for owned in (False, True):
            with self.subTest(owned=owned):
                session = GameSession.preview()
                session.state = GameState(
                    level=10, coin=1234, food=32,
                    robot_levels={"spark": 3, **({"octopus": 4} if owned else {})},
                    active_robot="octopus" if owned else "spark", egg_id="",
                    weapon_levels={"laser": 2}, loadouts={"octopus" if owned else "spark": ["laser"]},
                )
                session.persist()
                before, saved = session.state.to_dict(), deepcopy(session.store.load())
                try:
                    controls = render_controls(preview_controls(session, "octopus"))
                    buttons = {control.key.removeprefix("preview-").removesuffix("-octopus"): control
                               for control in controls if isinstance(control, ft.Button)
                               and str(control.key).startswith("preview-")}
                    self.assertEqual(set(buttons), expected)
                    previous_event = session.preview_event
                    for action, button in buttons.items():
                        self.assertFalse(button.disabled)
                        await button.on_click(None)
                        payload = json.loads(animated_scene(session, identity="octopus").payload)
                        self.assertEqual(payload["robot"], "octopus")
                        self.assertTrue(payload["demonstration"])
                        self.assertEqual(payload["combatAction"], action)
                        self.assertEqual(session.preview_event, previous_event + 1)
                        previous_event += 1
                        self.assertEqual(session.state.to_dict(), before)
                        self.assertEqual(session.store.load(), saved)
                finally:
                    await session.close()

    async def test_eight_extra_interactions_are_transient(self):
        session=GameSession.preview()
        session.persist()
        before,saved=session.state.to_dict(),deepcopy(session.store.load())
        try:
            for action in ["joy","jump","surprise","anger","inspect","wave","playful","dance"]:
                self.assertTrue(session.preview_robot("octopus",action))
                payload=json.loads(animated_scene(session,identity="octopus").payload)
                self.assertEqual(payload["combatAction"],action)
                self.assertEqual(payload["robot"],"octopus")
            self.assertEqual(session.state.to_dict(),before)
            self.assertEqual(session.store.load(),saved)
        finally:
            await session.close()
