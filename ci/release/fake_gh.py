#!/usr/bin/env python3
"""A pretend GitHub for test_release_scripts.sh: one release, one tag.

It understands only the commands that the release scripts use, keeps its state
in $FAKE_GITHUB, and fails on purpose where $FAIL says so.
"""

import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(os.environ["FAKE_GITHUB"])
FILES = ROOT / "files"
STATE = ROOT / "state.json"
FAIL = os.environ.get("FAIL", "")


def stop(message):
    print(message, file=sys.stderr)
    sys.exit(1)


def load():
    return json.loads(STATE.read_text())


def save(state, change=None):
    if change:
        state["changes"].append(change)
    STATE.write_text(json.dumps(state))


def add(state, name):
    state["last_id"] += 1
    state["assets"].append({"id": state["last_id"], "name": name})


def answer(data, args):
    """Prints data the way `gh api --jq` does."""
    text = json.dumps(data)
    if "--jq" in args:
        query = args[args.index("--jq") + 1]
        done = subprocess.run(["jq", "-r", query], input=text, text=True, capture_output=True)
        if done.returncode:
            stop(done.stderr)
        text = done.stdout.rstrip("\n")
    if text:
        print(text)


def fields(args):
    pairs = [args[i + 1] for i, a in enumerate(args) if a in ("-f", "-F")]
    return dict(pair.split("=", 1) for pair in pairs)


def fake(args):
    command, *rest = args
    if command == "reset":
        FILES.mkdir(parents=True)
        (FILES / "HalalPal.apk").write_text(rest[1])
        state = {"title": rest[0], "tag": "sha0", "assets": [], "changes": [], "last_id": 0}
        add(state, "HalalPal.apk")
        save(state)
    elif command == "adopt":  # a file that the test put there by hand
        state = load()
        if rest[0].startswith("HalalPal-old-"):
            state["assets"] = []
        add(state, rest[0])
        save(state)
    elif command == "files":
        print(" ".join(sorted(p.name for p in FILES.iterdir())))
    elif command == "changes":
        print(" ".join(load()["changes"]))
    else:
        print(load()[command])


def api(args):
    method = args[args.index("-X") + 1] if "-X" in args else "GET"
    path = next(a for a in args if a.startswith("repos/")).split("/", 3)[3]
    state = load()
    if method == "GET" and path == "releases/tags/latest":
        if FAIL == "read":
            stop("gh: Server Error (HTTP 502)")
        assets = []
        for asset in state["assets"]:
            digest = hashlib.sha256((FILES / asset["name"]).read_bytes()).hexdigest()
            assets.append({**asset, "digest": f"sha256:{digest}"})
        answer({"id": 7, "name": state["title"], "assets": assets}, args)
    elif path.startswith("releases/assets/"):
        asset = next(a for a in state["assets"] if a["id"] == int(path.rsplit("/", 1)[1]))
        if method == "DELETE":
            (FILES / asset["name"]).unlink()
            state["assets"].remove(asset)
            save(state, "delete")
            return
        name = fields(args)["name"]
        if FAIL == "rename-new" and asset["name"].startswith("HalalPal-new-"):
            stop("gh: Server Error (HTTP 502)")
        if (FILES / name).exists():
            stop("gh: Validation Failed: already_exists (HTTP 422)")
        (FILES / asset["name"]).rename(FILES / name)
        asset["name"] = name
        save(state, "rename")
        answer(asset, args)
    elif method == "PATCH" and path == "releases/7":
        if FAIL == "title":
            stop("gh: Server Error (HTTP 502)")
        state["title"] = fields(args)["name"]
        save(state, "title")
        answer({"name": state["title"]}, args)
    elif method == "PATCH" and path == "git/refs/tags/latest":
        if FAIL == "tag" or fields(args)["force"] != "false":
            stop("gh: Resource not accessible by integration (HTTP 403)")
        state["tag"] = fields(args)["sha"]
        save(state, "tag")
        answer({"object": {"sha": state["tag"]}}, args)
    else:
        stop(f"fake gh does not know: {args}")


def upload(args):
    source = Path(args[1])
    if FAIL == "upload":
        stop("HTTP 500: upload failed")
    data = source.read_bytes()
    (FILES / source.name).write_bytes(data[:-1] if FAIL == "corrupt" else data)
    state = load()
    add(state, source.name)
    save(state, "upload")


def main():
    command, *args = sys.argv[1:]
    if command == "fake":
        fake(args)
    elif command == "api":
        api(args)
    elif command == "release" and args[0] == "upload":
        upload(args[1:])
    else:
        stop(f"fake gh does not know: {sys.argv[1:]}")


main()
