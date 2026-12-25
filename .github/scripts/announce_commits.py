"""Send bounded Discord push notifications using only the Python standard library.

DISCORD_COMMITS_WEBHOOK accepts one URL or newline/comma-separated URLs.
Resume a partial multi-destination delivery with --destination N --start-part M.
"""

import argparse
import json
import math
import os
from pathlib import Path
import re
import time
from urllib.error import HTTPError, URLError
from urllib.parse import parse_qsl, quote, urlencode, urlsplit, urlunsplit
from urllib.request import Request, urlopen


BANNER = "https://media.forgecdn.net/attachments/302/107/sle_banner_v2.png"
ACCENT = 0x9482C9
TEXT_LIMIT = 3800  # Leave room below Discord's aggregate Components V2 text limit.
COMMITS_PER_PART = 5
MAX_RETRIES = 3
MAX_RETRY_WAIT = 30


def units(value):
    return len(value.encode("utf-16-le")) // 2


def shorten(value, limit):
    if units(value) <= limit:
        return value
    return value.encode("utf-16-le")[:(limit - 1) * 2].decode("utf-16-le", errors="ignore").rstrip() + "…"


def display(value, limit):
    value = str(value or "").replace("@", "@\u200b")
    value = re.sub(r"[\x00-\x08\x0b-\x1f\x7f]", "", value)
    value = re.sub(r"([\\`*_{}\[\]()<>#|~])", r"\\\1", value)
    return shorten(value, limit)


def build_payloads(event, addon_name, message_format="v2", run_url=None):
    if message_format not in ("v2", "embed"):
        raise ValueError("Commit announcement format must be v2 or embed.")
    if event.get("deleted") or not event.get("ref", "").startswith("refs/heads/"):
        return []
    commits = event.get("commits", [])
    if not commits:
        return []
    repository = event["repository"]["full_name"]
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repository):
        raise ValueError("Invalid GitHub repository name.")
    repo_url = "https://github.com/" + repository
    branch = event["ref"].removeprefix("refs/heads/")
    branch_url = repo_url + "/tree/" + quote(branch, safe="")
    sender = event.get("sender", {}).get("login") or event.get("pusher", {}).get("name") or "GitHub"
    name = display(addon_name, 100)
    heading = f"## {name}\n**{display(branch, 100)}** · **{len(commits)} commits** · {display(sender, 60)}"
    if len(commits) == 1:
        heading = heading.replace("**1 commits**", "**1 commit**")
    # Construct links from validated repository and SHA values rather than commit prose.
    before, after = event.get("before", ""), event.get("after", "")
    valid_sha = lambda value: isinstance(value, str) and re.fullmatch(r"[a-fA-F0-9]{40,64}", value)
    compare = repo_url + "/commits/" + quote(branch, safe="")
    if valid_sha(before) and valid_sha(after) and set(before) != {"0"}:
        compare = repo_url + "/compare/" + before + "..." + after
    links = f"[Branch](<{branch_url}>) · [Compare Push](<{compare}>)"
    if run_url:
        parsed = urlsplit(run_url)
        if parsed.scheme != "https" or parsed.netloc != "github.com" or not parsed.path.startswith("/" + repository + "/actions/runs/"):
            raise ValueError("Invalid GitHub Actions run URL.")
        links += f" · [Build](<{run_url}>)"
    links += " · [S&L Discord](<https://discord.gg/zspjRWp>)"
    footer = "Shadow & Light"
    blocks = []
    for commit in commits:
        sha = commit["id"]
        if not valid_sha(sha):
            raise ValueError("Invalid commit SHA in push event.")
        lines = str(commit.get("message") or "Commit").strip().splitlines()
        title = display(lines[0] if lines else "Commit", 180)
        body = display("\n".join(lines[1:]).strip(), 500)
        author = display(commit.get("author", {}).get("name") or "Unknown author", 80)
        block = f"**[{sha[:7]}](<{repo_url}/commit/{sha}>) {title}**\n-# {author}"
        if body:
            block += "\n" + body
        blocks.append(block)
    # Reserve the longest part label before splitting, so both formats share boundaries.
    reserve = heading + "\n\n" + links + "\n" + footer + " · Part 999999/999999"
    pages, page = [], []
    for block in blocks:
        candidate = [*page, block]
        if page and (len(candidate) > COMMITS_PER_PART or units(reserve + "\n\n".join(candidate)) > TEXT_LIMIT):
            pages.append(page)
            page = []
        if units(reserve + block) > TEXT_LIMIT:
            raise ValueError("Commit notification metadata exceeds Discord's text budget.")
        page.append(block)
    if page:
        pages.append(page)
    payloads = []
    for number, page in enumerate(pages, 1):
        label = footer + (f" · Part {number}/{len(pages)}" if len(pages) > 1 else "")
        if message_format == "v2":
            components = [{"type": 10, "content": heading}, {"type": 14, "divider": True, "spacing": 1}]
            components.extend({"type": 10, "content": block} for block in page)
            components.extend([
                {"type": 14, "divider": True, "spacing": 1},
                {"type": 10, "content": links + "\n-# " + label},
            ])
            if number == len(pages):
                components.append({"type": 12, "items": [{"media": {"url": BANNER}}]})
            payload = {"allowed_mentions": {"parse": []}, "flags": 32768,
                       "components": [{"type": 17, "accent_color": ACCENT, "components": components}]}
        else:
            embed = {"title": shorten(str(addon_name), 100) + " — Development push", "url": branch_url,
                     "color": ACCENT, "description": heading + "\n\n" + "\n\n".join(page) + "\n\n" + links,
                     "footer": {"text": label}}
            if number == len(pages):
                embed["image"] = {"url": BANNER}
            payload = {"allowed_mentions": {"parse": []}, "embeds": [embed]}
        payloads.append(payload)
    return payloads


def webhook_url(value, components):
    parsed = urlsplit(value)
    if (parsed.scheme != "https" or parsed.hostname not in ("discord.com", "discordapp.com")
            or parsed.netloc != parsed.hostname
            or not re.fullmatch(r"/api/(?:v[0-9]+/)?webhooks/[0-9]+/[A-Za-z0-9_.-]+", parsed.path)):
        raise ValueError("DISCORD_COMMITS_WEBHOOK must be a Discord webhook URL without /github.")
    query = dict(parse_qsl(parsed.query))
    query["wait"] = "true"
    if components:
        query["with_components"] = "true"
    return urlunsplit((parsed.scheme, parsed.netloc, parsed.path, urlencode(query), ""))


def parse_webhooks(value):
    if not isinstance(value, str):
        raise ValueError("DISCORD_COMMITS_WEBHOOK must contain at least one Discord webhook URL.")
    webhooks, seen = [], set()
    entries = [entry.strip() for entry in re.split(r"[\r\n,]+", value) if entry.strip()]
    if not entries:
        raise ValueError("DISCORD_COMMITS_WEBHOOK must contain at least one Discord webhook URL.")
    for number, entry in enumerate(entries, 1):
        try:
            parsed = urlsplit(webhook_url(entry, False))
            query = dict(parse_qsl(parsed.query))
            # Delivery controls depend on the payload, not the destination identity.
            query.pop("with_components", None)
            normalized = urlunsplit((parsed.scheme, parsed.netloc, parsed.path,
                                     urlencode(sorted(query.items())), ""))
        except ValueError:
            raise ValueError(f"Webhook entry {number} must be a Discord webhook URL without /github.") from None
        if normalized not in seen:
            seen.add(normalized)
            webhooks.append(normalized)
    return webhooks


def retry_delay(error):
    try:
        body = json.loads(error.read())
        delay = float(body.get("retry_after", error.headers.get("Retry-After", "nan")))
    except (ValueError, TypeError, AttributeError):
        raise RuntimeError("Discord rate limit returned no valid retry delay.") from None
    if not math.isfinite(delay) or delay < 0 or delay > MAX_RETRY_WAIT:
        raise RuntimeError("Discord rate limit requires a longer wait; retry the unsent part later.")
    return delay


def post_webhook(webhook, payload, sleep=time.sleep):
    url = webhook_url(webhook, "components" in payload)
    for attempt in range(MAX_RETRIES + 1):
        request = Request(url, data=json.dumps(payload).encode("utf-8"), method="POST",
                          headers={"Content-Type": "application/json", "User-Agent": "ElvUI_ShadowLight-Commits/1.0"})
        try:
            with urlopen(request, timeout=30) as response:
                result = json.load(response)
            message_id = str(result["id"])
            if not message_id.isdecimal():
                raise ValueError("Invalid message ID")
            return message_id
        except HTTPError as error:
            with error:
                if error.code == 429 and attempt < MAX_RETRIES:
                    sleep(retry_delay(error))
                    continue
                # No response bodies, webhook URLs, headers, or chained tracebacks in logs.
                raise RuntimeError(f"Discord rejected commit notification (HTTP {error.code}).") from None
        except (URLError, OSError):
            raise RuntimeError("Discord connection failed; check channel before retrying this part to avoid duplicates.") from None
        except (ValueError, KeyError, TypeError):
            raise RuntimeError("Discord response could not confirm delivery; check channel before retrying this part.") from None


def send_payloads(payloads, webhook, start_part=1, post=post_webhook, destination=None):
    if start_part < 1 or start_part > max(1, len(payloads)):
        raise ValueError("Start part must identify an existing notification part.")
    sent = []
    prefix = f"Destination {destination}: " if destination is not None else ""
    for index in range(start_part - 1, len(payloads)):
        try:
            message_id = post(webhook, payloads[index])
        except (RuntimeError, ValueError) as error:
            resume = f"--start-part {index + 1}"
            if destination is not None:
                resume = f"--destination {destination} " + resume
            raise RuntimeError(f"{prefix}Part {index + 1}/{len(payloads)} failed after {len(sent)} sent this attempt: {error} "
                               f"Resume with {resume} using the same push event; do not resend successful parts.") from None
        sent.append(message_id)
        line = f"{prefix}Commit notification part {index + 1}/{len(payloads)} sent: message {message_id}."
        print(line)
        summary = os.environ.get("GITHUB_STEP_SUMMARY")
        if summary:
            with open(summary, "a", encoding="utf-8") as handle:
                handle.write(line + "\n\n")
    return sent


def send_destinations(payloads, webhook_value, start_part=1, destination=None, post=post_webhook):
    # Validate the entire configuration before the first network request.
    webhooks = parse_webhooks(webhook_value)
    if start_part < 1 or start_part > max(1, len(payloads)):
        raise ValueError("Start part must identify an existing notification part.")
    if destination is not None and not 1 <= destination <= len(webhooks):
        raise ValueError("Destination must identify an existing webhook in the configured order.")
    if len(webhooks) > 1 and start_part != 1 and destination is None:
        raise ValueError("With multiple webhooks, resume using --destination N and --start-part M.")
    targets = [(destination, webhooks[destination - 1])] if destination is not None else list(enumerate(webhooks, 1))
    sent, failures = {}, []
    for number, webhook in targets:
        try:
            sent[number] = send_payloads(payloads, webhook, start_part, post=post, destination=number)
        except (RuntimeError, ValueError) as error:
            failures.append(str(error))
    if failures:
        raise RuntimeError(f"{len(failures)} webhook destination(s) failed. " + " ".join(failures)) from None
    return sent


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--event", type=Path, default=os.environ.get("GITHUB_EVENT_PATH"))
    parser.add_argument("--addon-name", default=os.environ.get("GITHUB_REPOSITORY", "Addon").split("/")[-1])
    parser.add_argument("--format", choices=("v2", "embed"), default=os.environ.get("DISCORD_COMMITS_FORMAT", "v2"))
    parser.add_argument("--start-part", type=int, default=1)
    parser.add_argument("--destination", type=int, help="Send only to this 1-based destination after deduplication; use with --start-part to resume.")
    parser.add_argument("--dry-run", action="store_true", help="Print payloads without network requests or secrets.")
    args = parser.parse_args()
    if not args.event:
        parser.error("--event or GITHUB_EVENT_PATH is required.")
    try:
        event = args.event.read_text(encoding="utf-8")
        repository = os.environ.get("GITHUB_REPOSITORY")
        run = os.environ.get("GITHUB_RUN_ID")
        run_url = f"https://github.com/{repository}/actions/runs/{run}" if repository and run else None
        payloads = build_payloads(json.loads(event), args.addon_name, args.format, run_url)
        if args.dry_run:
            print(json.dumps(payloads, indent=2, ensure_ascii=True))
            return
        if not payloads:
            print("No branch commits to announce.")
            return
        webhook = os.environ.get("DISCORD_COMMITS_WEBHOOK")
        if not webhook:
            raise ValueError("DISCORD_COMMITS_WEBHOOK is required unless using --dry-run.")
        send_destinations(payloads, webhook, args.start_part, args.destination)
    except (RuntimeError, ValueError, KeyError, OSError) as error:
        # Input failures are generic; filesystem errors must not reveal credentials either.
        if isinstance(error, (KeyError, OSError)):
            raise SystemExit("Unable to read a valid GitHub push event.") from None
        raise SystemExit(str(error)) from None


if __name__ == "__main__":
    main()
