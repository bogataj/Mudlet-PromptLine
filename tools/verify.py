"""Rebuild and verify PromptLine locally. No upload or client downloads."""
import argparse
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = ROOT / "dist/PromptLine.mpackage"


def run(*args):
    print("+ python -X utf8", *args, flush=True)
    subprocess.run([sys.executable, "-X", "utf8", *args], cwd=ROOT, check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--clients", action="store_true", help="Include the isolated Windows client suite")
    parser.add_argument("--compact", action="store_true", help="Exercise the pinned English Toolbox menu")
    parser.add_argument("--upgrade", type=Path, help="Trusted older PromptLine archive")
    args = parser.parse_args()
    if args.upgrade:
        args.upgrade = args.upgrade.resolve()
        if not args.upgrade.is_file() or args.upgrade == PACKAGE.resolve():
            parser.error("Keep a separate copy of the previous trusted archive before rebuilding.")
    if (args.clients or args.compact or args.upgrade) and sys.platform != "win32":
        parser.error("The optional client lab requires Windows.")

    run("-m", "compileall", "-q", "tools", "tests", "assets")
    for job in ("build", "test", "check"):
        run("tools/build.py", job)
    tested = PACKAGE.read_bytes()
    if args.clients:
        for mode in ("stable", "restart", "ptb", "scripts", "host", "appearance", "editing", "ordering"):
            run("tests/lab.py", mode)
    if args.compact:
        run("tests/lab.py", "compact")
    if args.upgrade:
        run("tests/lab.py", "upgrade", args.upgrade)
    if PACKAGE.read_bytes() != tested:
        raise SystemExit("Package changed during verification. Run the tests again.")
    print("Local verification passed.", PACKAGE.with_suffix(".sha256").read_text().strip())


if __name__ == "__main__":
    main()
