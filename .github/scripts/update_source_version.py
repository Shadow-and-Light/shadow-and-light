"""Keep the unpackaged -git version aligned with the latest stable release."""

import argparse
from pathlib import Path
import re
import subprocess


STABLE_VERSION = re.compile(r"^v?(\d+(?:\.\d+)*)$")
FALLBACK = re.compile(rb"^(## X-PreviousVersion:[ \t]*)[^\r\n]*", re.MULTILINE)


def git(*args):
    return subprocess.run(
        ["git", *args], check=True, capture_output=True, text=True, encoding="utf-8"
    ).stdout.strip()


def update(tag, toc):
    version = STABLE_VERSION.fullmatch(tag)
    if not version:
        print(f"Skipping source version update for non-stable tag: {tag}")
        return False

    # Use reachable tags and commit distance, not numeric sorting: historical
    # versions such as 1.19 may precede a later 1.8 release in this repository.
    stable_tags = [name for name in git("tag", "--merged", "HEAD").splitlines() if STABLE_VERSION.fullmatch(name)]
    if not stable_tags:
        print("Skipping source version update: no stable release is reachable from this branch")
        return False
    latest = git("describe", "--tags", "--abbrev=0", *(f"--match={name}" for name in stable_tags), "HEAD")
    release_commit = git("rev-parse", "--verify", f"refs/tags/{tag}^{{commit}}")
    latest_commit = git("rev-parse", "--verify", f"refs/tags/{latest}^{{commit}}")
    if release_commit != latest_commit or version[1] != STABLE_VERSION.fullmatch(latest)[1]:
        print(f"Skipping stale or unrelated release {tag}; latest stable release on this branch is {latest}")
        return False

    source = toc.read_bytes()
    if len(FALLBACK.findall(source)) != 1:
        raise ValueError(f"Expected exactly one X-PreviousVersion entry in {toc}")
    updated = FALLBACK.sub(lambda match: match[1] + version[1].encode("ascii"), source)
    if source == updated:
        print(f"Source fallback already matches {version[1]}")
        return False
    toc.write_bytes(updated)
    print(f"Updated source fallback to {version[1]}-git")
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", required=True)
    parser.add_argument("--toc", type=Path, default=Path("ElvUI_ShadowLight/ElvUI_ShadowLight.toc"))
    args = parser.parse_args()
    update(args.tag, args.toc)


if __name__ == "__main__":
    main()
