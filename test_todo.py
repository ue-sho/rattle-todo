from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


class TodoTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.path = Path(tmp.name) / "test.tsv"

    def cli(self, *args, fail=False):
        result = subprocess.run(
            [sys.executable, str(Path(__file__).with_name("todo.py")), *args],
            env=dict(os.environ, TODO_FILE=str(self.path)), capture_output=True, text=True,
        )
        self.assertEqual(result.returncode == 0, not fail, result.stderr)
        return result.stdout

    def test_lifecycle(self):
        self.assertEqual(self.cli("list"), "残り 0 / 0 件\n")
        self.cli("add", "牛乳を買う 🥛")
        self.cli("add", "read book")
        self.cli("done", "1")
        self.cli("done", "1")
        self.assertEqual(self.cli("list"), "[x] #1 牛乳を買う 🥛\n[ ] #2 read book\n残り 1 / 2 件\n")
        self.cli("undo", "1")
        self.assertIn("[ ] #1", self.cli("list"))
        self.cli("delete", "2")
        self.assertEqual(self.cli("add", "new"), "add #3\n")
        self.assertNotIn("#2", self.cli("list"))

    def test_bad_input(self):
        self.cli("add", "keep")
        before = self.path.read_bytes()
        for cmd, value in [("add", "  "), ("add", "x\ny"), ("add", "a"*241),
                           ("done", "0"), ("undo", "-1"), ("delete", "2")]:
            self.cli(cmd, value, fail=True)
        self.assertEqual(before, self.path.read_bytes())

    def test_corruption(self):
        self.path.write_bytes(b"3\n1\t0\tpartial")
        self.cli("add", "x", fail=True)
        self.assertEqual(self.path.read_bytes(), b"3\n1\t0\tpartial")

    def test_parallel(self):
        with ThreadPoolExecutor(4) as pool:
            list(pool.map(lambda i: self.cli("add", f"task-{i}"), range(12)))
        rows = self.cli("list").splitlines()
        self.assertEqual(rows[-1], "残り 12 / 12 件")
        self.assertEqual({r.split()[-1] for r in rows[:-1]}, {f"task-{i}" for i in range(12)})


if __name__ == "__main__":
    unittest.main()
