"""Exercise the real owned/locked inspection buttons and verify save isolation."""
from copy import deepcopy
import json
from pathlib import Path
import sys
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'src'))
import flet as ft
from game_animation import animated_scene
from game_session import GameSession
from gameplay import GameState
from robot_catalog import ROBOTS
from robot_preview import preview_controls
from test_robot_ui import render_controls


class ShowroomIntegrationTests(unittest.IsolatedAsyncioTestCase):
    async def test_all_owned_and_locked_showrooms_use_local_finishers_without_save_changes(self):
        for owned in (False, True):
            session = GameSession.preview()
            session.state = GameState(level=10, coin=1234, food=32,
                robot_levels={r.id: 4 for r in ROBOTS} if owned else {'spark': 3},
                active_robot='spark', egg_id='', weapon_levels={'laser': 2},
                loadouts={'spark': ['laser']})
            session.persist()
            before, saved = session.state.to_dict(), deepcopy(session.store.load())
            try:
                for robot in ROBOTS:
                    controls = render_controls(preview_controls(session, robot.id))
                    buttons = [c for c in controls if isinstance(c, ft.Button)
                               and str(c.key).startswith('preview-')]
                    self.assertGreaterEqual(len(buttons), 4)
                    for button in buttons:
                        await button.on_click(None)
                        payload = json.loads(animated_scene(session, identity=robot.id).payload)
                        self.assertTrue(payload['showroomFinishers'])
                        self.assertTrue(payload['demonstration'])
                        self.assertFalse(payload['arena'])
                    self.assertEqual(session.state.to_dict(), before)
                    self.assertEqual(session.store.load(), saved)
                self.assertFalse(json.loads(animated_scene(session).payload)['showroomFinishers'])
            finally:
                await session.close()
