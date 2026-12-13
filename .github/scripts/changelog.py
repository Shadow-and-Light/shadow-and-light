"""Generate player-facing build notes from conventional commit subjects."""

import argparse
import os
from pathlib import Path
import re
import subprocess


PREFIX = re.compile(r"^(feat|fix|perf)(?:\(([^)]+)\))?(!)?:\s+(.+)$")
VERSION = re.compile(r"^v?\d+(?:\.\d+)*(?:[-+][0-9A-Za-z.-]+)?$")
SECTIONS = {"feat": "Added", "fix": "Fixed", "perf": "Improved"}


def git(*args, check=True):
    return subprocess.run(
        ["git", *args], check=check, capture_output=True, text=True, encoding="utf-8"
    )


def previous_tag(tagged):
    # Exclude the current release commit when finding the previous version.
    start = "HEAD^" if tagged else "HEAD"
    if git("rev-parse", "--verify", start, check=False).returncode:
        return None
    tags = git("tag", "--merged", start).stdout.splitlines()
    matches = [f"--match={tag}" for tag in tags if VERSION.fullmatch(tag)]
    if not matches:
        return None
    return git("describe", "--tags", "--abbrev=0", *matches, start).stdout.strip()


def notes_from_subjects(subjects):
    grouped = {kind: [] for kind in SECTIONS}
    seen = set()
    for subject in subjects:
        match = PREFIX.fullmatch(subject.strip())
        if not match:
            continue
        kind, scope, breaking, text = match.groups()
        if scope and scope.lower() == "internal":
            continue
        text = ("**Breaking change:** " if breaking else "") + text
        if text not in seen:
            grouped[kind].append(text)
            seen.add(text)
    sections = [
        f"### {SECTIONS[kind]}\n" + "\n".join(f"- {text}" for text in items)
        for kind, items in grouped.items() if items
    ]
    return "\n\n".join(sections) or "Maintenance release."



def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=Path("CHANGELOG.md"))
    args = parser.parse_args()
    if git("rev-parse", "--is-shallow-repository").stdout.strip() == "true":
        raise SystemExit("Changelog requires full history. Use fetch-depth: 0.")
    tagged = os.environ.get("GITHUB_REF_TYPE") == "tag"
    tag = os.environ.get("GITHUB_REF_NAME", "") if tagged else ""
    if tagged and not VERSION.fullmatch(tag):
        raise SystemExit("Release tags must be version numbers, such as 0.1.0 or v0.1.0-beta.1.")
    previous = previous_tag(tagged)
    revision_range = f"{previous}..HEAD" if previous else "HEAD"
    subjects = git("log", "--no-merges", "--reverse", "--format=%s", revision_range).stdout.splitlines()
    notes = notes_from_subjects(subjects)
    version = tag or f"Development ({git('rev-parse', '--short', 'HEAD').stdout.strip()})"
    args.output.write_text(f"## {version}\n\n{notes}\n", encoding="utf-8")
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as handle:
            handle.write(args.output.read_text(encoding="utf-8"))
    print(f"Generated {args.output} from {revision_range}")


if __name__ == "__main__":
    main()
