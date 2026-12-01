"""Checks for the todo command, the status line and the installer, in a temporary HOME.

Run: python3 -m unittest discover -s tests
"""

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

KIT = Path(__file__).resolve().parent.parent
TODO = KIT / "bin" / "todo"
LINE = KIT / "bin" / "todo-statusline"


class TodoTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name)
        self.project = self.home / "project"
        self.project.mkdir()
        self.env = {"HOME": str(self.home), "PATH": os.environ["PATH"]}

    def tearDown(self):
        self.tmp.cleanup()

    def run_cmd(self, *args, stdin=None, check=True):
        return subprocess.run([str(a) for a in args], cwd=self.project, env=self.env,
                              input=stdin, capture_output=True, text=True, check=check)

    def test_flow_and_statusline(self):
        self.run_cmd(TODO, "add", "Write tests", "Fix CI")
        self.run_cmd(TODO, "add", "Deploy", "--after", "2")
        self.run_cmd(TODO, "start", "1", "--form", "writing tests")
        self.assertEqual(self.run_cmd(TODO, "line").stdout.strip(), "todo 0/3 > writing tests")

        # A blocked task cannot start; a cycle is refused.
        self.assertNotEqual(self.run_cmd(TODO, "start", "3", check=False).returncode, 0)
        self.assertNotEqual(self.run_cmd(TODO, "block", "2", "--on", "3", check=False).returncode, 0)

        # Starting another task moves the first back to pending: one in progress at a time.
        self.run_cmd(TODO, "start", "2")
        tasks = json.loads(self.run_cmd(TODO, "list", "--json").stdout)["tasks"]
        self.assertEqual([t["status"] for t in tasks], ["pending", "in_progress", "pending"])

        for i in ("1", "2", "3"):
            self.run_cmd(TODO, "done", i)
        payload = json.dumps({"cwd": str(self.project)})
        out = subprocess.run([str(LINE)], cwd=self.home, env=self.env, input=payload,
                             capture_output=True, text=True, check=True).stdout
        self.assertIn("todo 3/3", out)
        self.assertIn("all done", out)

    def test_statusline_never_fails(self):
        for stdin in ("", "not json", "{}"):
            r = subprocess.run([str(LINE)], cwd=self.home, env=self.env, input=stdin,
                               capture_output=True, text=True)
            self.assertEqual(r.returncode, 0)
            self.assertEqual(r.stderr, "")

    def test_install_keeps_settings(self):
        settings = self.home / ".copilot" / "settings.json"
        settings.parent.mkdir()
        settings.write_text('{"model": "x"}')
        self.run_cmd("bash", KIT / "install.sh")
        data = json.loads(settings.read_text())
        self.assertEqual(data["model"], "x")
        self.assertTrue(data["statusLine"]["command"].endswith("todo-statusline"))
        self.run_cmd("bash", KIT / "install.sh", "--uninstall")
        self.assertEqual(json.loads(settings.read_text()), {"model": "x"})


if __name__ == "__main__":
    unittest.main()
