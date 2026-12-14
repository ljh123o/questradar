#!/usr/bin/env python3
"""Run ClaimCheck tests against a local matching Gno checkout, with no live RPC."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import re

ROOT = Path(__file__).resolve().parents[1]
GNO = shutil.which(os.environ.get("GNO", "gno"))
SRC = Path(os.environ.get("GNOROOT", "")).resolve()
if not GNO or not (SRC / "gnovm" / "stdlibs").is_dir():
    raise SystemExit("Set GNO to the gno binary and GNOROOT to its matching source tree.")
p = argparse.ArgumentParser()
p.add_argument("--format", action="store_true", help="write gno fmt to the development files")
p.add_argument("--record", action="store_true", help="rebuild the offline view from Gno test receipts")
p.add_argument("--only", help="only run Gno tests matching an expression")
args = p.parse_args()
if args.only and args.record:
    p.error("cannot update snapshots from a partial run")
with tempfile.TemporaryDirectory(prefix="qr-") as tmp:
    d = Path(tmp)
    mod = (ROOT / "realm" / "gnomod.toml").read_text(encoding="utf-8")
    name = re.search(r'^module\s*=\s*"(gno\.land/r/[a-z0-9]+/[a-z0-9_]+(?:/[a-z0-9_]+)*)"', mod, re.M)
    if not name:
        raise SystemExit("Expected a Gno realm module path in gnomod.toml")
    r = d / name[1]
    shutil.copytree(ROOT / "realm", r)
    env = dict(os.environ, GNOROOT=str(SRC), GNOHOME=str(d / "home"))
    # Prefer source release examples, never a remote dependency fetch.
    (d / "gnowork.toml").touch()
    for pkg in ("gno.land/p/nt/avl/v0", "gno.land/p/nt/testutils/v0"):
        shutil.copytree(SRC / "examples" / pkg, d / pkg)
    def run(*argv):
        out = subprocess.run([GNO, *argv], cwd=r, env=env,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        for line in out.stdout.splitlines():
            if "QR_EVENT " not in line:
                print(line, flush=True)
        if out.returncode:
            raise SystemExit(out.returncode)
        return out.stdout
    run("version")
    if args.format:
        run("fmt", "-imports=false", "-w", ".")
        for g in r.glob("*.gno"):
            shutil.copy2(g, ROOT / "realm" / g.name)
    log = run("test", "-v", *(["-run", args.only] if args.only else []), ".")
    if args.only:
        raise SystemExit(0)
    run("lint", ".")
    run("fmt", "-imports=false", "-diff", ".")
    print("✓ Gno test, lint and format")
    # An isolated replay always starts with an empty board. Other test IDs
    # need not be stable across file ordering or toolchain versions.
    log = run("test", "-v", "-run", "TestReceiptReplay", ".")
    rows = [json.loads(line.split("QR_EVENT ", 1)[1]) for line in log.splitlines() if "QR_EVENT " in line]
    if not rows:
        raise SystemExit("No receipt snapshots captured")
    from replay import validate, build
    validate(rows)
    src = hashlib.sha256()
    for f in sorted(r.glob("*.gno")):
        if not f.name.endswith("_test.gno"):
            src.update(f.name.encode() + b"\0" + f.read_bytes())
    content = build(rows, src.hexdigest())
    out = ROOT / "ClaimCheck.html"
    if args.record:
        out.write_text(content, encoding="utf-8")
    elif not out.exists() or out.read_text(encoding="utf-8") != content:
        raise SystemExit("Snapshot does not match fresh VM output. Inspect changes before --record.")
    print("✓ Replayed", len(rows), "machine receipts, verified offline view and source fingerprint.")
