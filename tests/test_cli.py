"""Black-box tests: each call starts the built executable in a new process."""
import os
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import random
import subprocess
import tempfile
import unittest

BIN = Path(__file__).resolve().parents[1] / "todo"
MAX = 2**64 - 1


class Reference:
    def __init__(self):
        self.next = 1
        self.rows = {}

    def apply(self, cmd, arg, *rest):
        if cmd == "add":
            self.rows[self.next] = (False, arg)
            self.next += 1
        elif cmd == "delete":
            del self.rows[arg]
        elif cmd == "edit":
            self.rows[arg] = (self.rows[arg][0], rest[0])
        else:
            self.rows[arg] = (cmd == "done", self.rows[arg][1])

    def snapshot(self):
        return f"{self.next}\n" + "".join(
            f"{i}\t{int(done)}\t{name}\n" for i, (done, name) in self.rows.items()
        )

    def render(self, flag=None):
        rows = [
            f"[{'x' if done else ' '}] #{i} {name}\n"
            for i, (done, name) in self.rows.items()
            if flag is None or done == (flag == "--completed")
        ]
        left = sum(not done for done, _ in self.rows.values())
        return "".join(rows) + f"残り {left} / {len(self.rows)} 件\n"


class CLI(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.db = Path(tmp.name) / "tasks.tsv"

    def call(self, *args, error=False):
        if error:
            before = self.db.read_bytes() if self.db.exists() else None
        result = subprocess.run(
            [BIN, *map(str, args)], env=dict(os.environ, TODO_FILE=str(self.db)),
            capture_output=True, timeout=10,
        )
        self.assertEqual(result.returncode, int(error), (args, result.stderr))
        if error:
            self.assertTrue(result.stderr)
            self.assertEqual(before, self.db.read_bytes() if self.db.exists() else None)
        return result.stdout.decode()

    def test_restart(self):
        self.assertEqual(self.call("list"), "残り 0 / 0 件\n")
        self.call("add", "英語を勉強する")
        self.call("add", "5km走る")
        self.call("done", 1)
        self.call("edit", 1, "英語を30分勉強する")
        self.assertEqual(self.call("list", "--completed"), "[x] #1 英語を30分勉強する\n残り 1 / 2 件\n")
        self.call("undo", 1)
        self.call("delete", 2)
        self.call("add", "🏃 e\u0301")
        self.assertEqual(self.call("list"), "[ ] #1 英語を30分勉強する\n[ ] #3 🏃 e\u0301\n残り 2 / 2 件\n")

    def test_invalid(self):
        self.call("add", "語" * 240)
        for args in [(), ("show",), ("add",), ("edit", 1), ("list", "bad"),
                     ("delete", 9), ("undo", 0), ("done", "+1"), ("done", "01"),
                     ("delete", MAX + 1), ("edit", 1, ""), ("add", "　"),
                     ("add", "語" * 241), ("add", "a\nb"), ("add", "a\tb"),
                     ("add", "\x7f"), ("add", "\x85")]:
            self.call(*args, error=True)

    def test_corruption(self):
        for data in [b"", b"1", b"0\n", b"2\n1\t0\t\xff\n", b"2\n1\t1\ta",
                     b"2\n1\t0\ta\n1\t0\tb\n", b"1\n1\t0\ta\n", b"2\n1\t2\ta\n",
                     b"3\n2\t0\ta\n1\t0\tb\n", b"2\n1\t1\ta\tb\n"]:
            self.db.write_bytes(data)
            self.call("add", "new", error=True)

    def test_exhaustion(self):
        self.db.write_text(f"{MAX - 1}\n")
        self.call("add", "last")
        self.call("delete", MAX - 1)
        self.call("add", "overflow", error=True)
        self.assertEqual(self.db.read_text(), f"{MAX}\n")

    def test_concurrent(self):
        with ThreadPoolExecutor(4) as pool:
            list(pool.map(lambda i: self.call("add", f"t{i}"), range(20)))
        counter, *rows = self.db.read_text().splitlines()
        self.assertEqual(counter, "21")
        self.assertEqual([int(r.split()[0]) for r in rows], list(range(1, 21)))
        self.assertEqual({r.split()[2] for r in rows}, {f"t{i}" for i in range(20)})

    def test_differential(self):
        rng = random.Random(202612)
        ref = Reference()
        for step in range(200):
            op = rng.choice(["add", "done", "undo", "edit", "delete"]) if ref.rows else "add"
            name = f"仕事 🐈 {step}"
            args = [op, name if op == "add" else rng.choice(list(ref.rows))]
            if op == "edit":
                args.append(name)
            ref.apply(*args)
            self.call(*args)
            self.assertEqual(self.db.read_text(), ref.snapshot(), args)
            flag = rng.choice([None, "--completed", "--pending"])
            self.assertEqual(self.call("list", *([flag] if flag else [])), ref.render(flag))


if __name__ == "__main__":
    unittest.main()
