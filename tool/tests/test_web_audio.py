"""tool/web/audio.js, run by Node with a fake browser."""

import json
import pathlib
import shutil
import subprocess
import unittest

SCRIPT = pathlib.Path(__file__).parents[1] / "web" / "audio.js"

BROWSER = """
const listeners = {};
const log = [];
const track = () => ({ stop() {}, addEventListener(type, f) { this.end = f; } });
const context = (state) => ({
  state,
  async suspend() { log.push(state + ' suspend'); },
  async resume() { log.push(state + ' resume'); },
});
let answer = async () => ({ getTracks: () => tracks });
let tracks = [track()];
const session = {};
const define = (name, value) =>
  Object.defineProperty(globalThis, name, { value, configurable: true });
define('window', globalThis);
define('document', { addEventListener: (type, f) => (listeners[type] = f) });
define('navigator', {
  audioSession: WITH_SESSION ? session : undefined,
  mediaDevices: { getUserMedia: (c) => answer(c) },
});
"""


@unittest.skipUnless(shutil.which("node"), "needs Node")
class WebAudio(unittest.TestCase):
    def run_js(self, scenario, session=True):
        code = (
            f"const WITH_SESSION = {json.dumps(session)};"
            + BROWSER
            + SCRIPT.read_text(encoding="utf-8")
            + "(async () => { const result = await (async () => {"
            + scenario
            + "})(); console.log(JSON.stringify(result)); })();"
        )
        done = subprocess.run(
            ["node", "-e", code], capture_output=True, text=True, check=True
        )
        return json.loads(done.stdout)

    def test_session_follows_the_microphone(self):
        self.assertEqual(
            self.run_js("""
              const types = [session.type];
              const stream = await navigator.mediaDevices.getUserMedia({});
              types.push(session.type);
              const [t] = stream.getTracks();
              t.stop();
              t.stop();
              types.push(session.type);
              tracks = [track()];
              await navigator.mediaDevices.getUserMedia({});
              types.push(session.type);
              tracks[0].end();
              types.push(session.type);
              return types;
            """),
            ["playback", "play-and-record", "playback", "play-and-record", "playback"],
        )

    def test_refused_microphone(self):
        self.assertEqual(
            self.run_js("""
              answer = async () => { throw new Error('NotAllowedError'); };
              let message;
              try { await navigator.mediaDevices.getUserMedia({}); }
              catch (error) { message = error.message; }
              return [message, session.type];
            """),
            ["NotAllowedError", "playback"],
        )

    def test_a_tap_wakes_the_sound(self):
        self.assertEqual(
            self.run_js("""
              listeners.click();
              const device = (state, webaudio) => ({ state, webaudio: context(webaudio) });
              window.miniaudio = {
                device_state: { stopped: 1, started: 2 },
                devices: [null, device(2, 'running'), device(1, 'suspended'),
                  device(2, 'interrupted'), device(2, 'suspended')],
              };
              listeners.touchend();
              return log;
            """),
            ["interrupted suspend", "interrupted resume", "suspended resume"],
        )

    def test_other_browsers(self):
        self.assertEqual(
            self.run_js(
                "await navigator.mediaDevices.getUserMedia({}); listeners.click();"
                "return session;",
                session=False,
            ),
            {},
        )


if __name__ == "__main__":
    unittest.main()
