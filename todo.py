"""Local CLI. Set TODO_ENGINE to rattle, rust or python to select an engine."""
import argparse
import fcntl
import os
from pathlib import Path
import subprocess
import tempfile


def decode(data):
    lines = data.split("\n")
    if lines.pop() != "":
        raise ValueError("保存データが途中で切れています")
    counter, *rows = lines
    if not counter.isascii() or not counter.isdecimal() or not 1 <= int(counter) < 2**64:
        raise ValueError("IDカウンターが不正です")
    tasks = {}
    previous = 0
    for row in rows:
        key, state, title = row.split("\t")
        if not previous < int(key) < int(counter) or str(int(key)) != key:
            raise ValueError("IDが不正です")
        if state not in ("0", "1") or not valid_title(title):
            raise ValueError("タスクが不正です")
        tasks[key] = (state, title)
        previous = int(key)
    return int(counter), tasks


def valid_title(title):
    return bool(title.strip()) and len(title) <= 240 and all(
        ord(c) >= 32 and not 127 <= ord(c) <= 159 for c in title
    )


def reference(counter, tasks, cmd, arg):
    if cmd == "list":
        rows = [f"[{'x' if s == '1' else ' '}] #{i} {t}\n"
                for i, (s, t) in tasks.items()]
        left = sum(s == "0" for s, _ in tasks.values())
        return "".join(rows) + f"残り {left} / {len(tasks)} 件\n"
    if cmd == "add":
        tasks[str(counter)] = ("0", arg)
        counter += 1
    elif cmd == "delete":
        del tasks[arg]
    else:
        tasks[arg] = ("1" if cmd == "done" else "0", tasks[arg][1])
    return f"{counter}\n" + "".join(
        f"{i}\t{s}\t{t}\n" for i, (s, t) in tasks.items()
    )


def run():
    parser = argparse.ArgumentParser(description="ローカル TODO")
    commands = parser.add_subparsers(dest="cmd", required=True)
    commands.add_parser("list")
    for name in ("add", "done", "undo", "delete"):
        commands.add_parser(name).add_argument("value", metavar="TITLE" if name == "add" else "ID")
    args = parser.parse_args()
    cmd, arg = args.cmd, getattr(args, "value", "").strip()
    if cmd == "add" and not valid_title(arg):
        parser.error("タイトルは改行を含まない1〜240文字で指定してください")
    here = Path(__file__).resolve().parent
    engine = os.getenv("TODO_ENGINE", "rattle" if (here / "todo-rattle").is_file() else "python")
    if engine not in ("python", "rattle", "rust"):
        parser.error("TODO_ENGINE must be python, rattle or rust")
    path = Path(os.getenv("TODO_FILE", Path.home() / ".local/share/rattle-todo/tasks.tsv")).absolute()
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    with open(str(path) + ".lock", "a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        data = path.read_bytes().decode() if path.exists() else "1\n"
        counter, tasks = decode(data)
        if cmd not in ("list", "add") and arg not in tasks:
            parser.error("指定されたIDがありません")
        if cmd == "add" and counter == 2**64 - 1:
            parser.error("IDの上限です")
        with tempfile.TemporaryDirectory(dir=path.parent) as folder:
            tmp = Path(folder) / "state"
            if engine == "python":
                result = reference(counter, tasks, cmd, arg)
            else:
                tmp.write_bytes(data.encode())
                result = subprocess.check_output(
                    [here / ("todo-" + engine), tmp, cmd, arg]
                ).decode()
            if cmd == "list":
                print(result, end="")
                return
            decode(result)
            tmp.write_bytes(result.encode())
            tmp.chmod(0o600)
            os.replace(tmp, path)
            print(f"{cmd} #{counter if cmd == 'add' else arg}")


if __name__ == "__main__":
    try:
        run()
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"エラー: {error}")
