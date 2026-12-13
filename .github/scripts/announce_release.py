"""Send an embed or Components V2 release announcement, then publish it."""

import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
from urllib.error import HTTPError, URLError
from urllib.parse import quote
from urllib.request import Request, urlopen


API = "https://discord.com/api/v10"
BANNER = "https://repository-images.githubusercontent.com/482364703/3140862c-8faf-45cd-bd5f-7f62968dbd23"
ADDON_PAGES = (
    ("CurseForge", "https://www.curseforge.com/wow/addons/elvui-shadow-light"),
    ("Wago", "https://addons.wago.io/addons/shadow-and-light"),
)
COMMUNITY = (
    ("Addon Support", "https://github.com/Shadow-and-Light/shadow-and-light/issues"),
    ("Support Repooc Reforged", "https://discord.com/servers/repooc-reforged-1162274244487561216"),
)


def units(text):
    return len(text.encode("utf-16-le")) // 2


def build_payload(version, changelog, release_url, timestamp=None, message_format="embed"):
    if message_format not in ("embed", "v2"):
        raise ValueError("Announcement format must be embed or v2.")
    # The title already carries the version; keep the description focused on changes.
    notes = re.sub(r"\A## [^\n]+\n*", "", changelog).strip()
    notes = re.sub(r"^### (.+)$", r"**\1**", notes, flags=re.MULTILINE)
    notes = notes.replace("@", "@\u200b")
    suffix = f"\n\n[Full release notes](<{release_url}>)"
    lines = []
    for line in notes.splitlines():
        # Share one note budget so switching formats preserves the displayed changes.
        if units("\n".join([*lines, line])) > 2600:
            lines.append("… More changes in the full release notes.")
            break
        lines.append(line)
    description = "\n".join(lines) or "Maintenance release."
    title = f"Shadow & Light — {version}"
    if units(title) > 256:
        raise ValueError("Release title exceeds Discord's 256-character limit.")
    timestamp = timestamp or datetime.now(timezone.utc).isoformat()
    footer = f"Repooc Reforged • {version}"
    community = "\n".join(f"[{label}]({url})" for label, url in COMMUNITY)
    if message_format == "v2":
        return {
            "allowed_mentions": {"parse": []},
            "flags": 32768,
            "components": [{
                "type": 17,
                "accent_color": 0x9482C9,
                "components": [
                    {"type": 10, "content": f"## [{title}]({release_url})"},
                    {"type": 14, "divider": True, "spacing": 1},
                    {"type": 10, "content": description},
                    {"type": 14, "divider": True, "spacing": 1},
                    {"type": 1, "components": [
                        {"type": 2, "style": 5, "label": label, "url": url}
                        for label, url in (*ADDON_PAGES, ("Release Notes", release_url))
                    ]},
                    {"type": 12, "items": [{"media": {"url": BANNER}}]},
                    {"type": 10, "content": community},
                    {"type": 10, "content": f"-# {footer} • {timestamp[:10]}"},
                ],
            }],
        }
    return {
        "allowed_mentions": {"parse": []},
        "embeds": [{
            "title": title,
            "url": release_url,
            "color": 0x9482C9,
            "description": description + suffix,
            "fields": [
                {
                    "name": "Addon Pages",
                    "value": "\n".join(f"[{label}]({url})" for label, url in ADDON_PAGES),
                    "inline": True,
                },
                {
                    "name": "Community",
                    "value": community,
                    "inline": True,
                },
            ],
            "image": {"url": BANNER},
            "footer": {"text": footer},
            "timestamp": timestamp,
        }],
    }


def discord_post(path, token, payload):
    request = Request(
        API + path,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "Authorization": f"Bot {token}",
            "Content-Type": "application/json",
            "User-Agent": "ElvUI_ShadowLight-Release/1.0",
        },
        method="POST",
    )
    try:
        with urlopen(request, timeout=30) as response:
            return json.load(response)
    except HTTPError as error:
        # Do not print request headers or credentials, including in a traceback.
        raise RuntimeError(f"Discord request failed with HTTP {error.code}.") from None
    except URLError:
        raise RuntimeError("Discord request failed. Check network access; verify channel before retrying a send.") from None


def send_and_publish(channel, token, payload, post=discord_post, message_id=None):
    if not channel.isdecimal() or (message_id is not None and not message_id.isdecimal()):
        raise ValueError("Discord channel and message IDs must be numeric.")
    if message_id is None:
        result = post(f"/channels/{channel}/messages", token, payload)
        message_id = str(result["id"])
        print(f"Posted Discord message {message_id} in channel {channel}.")
        output = os.environ.get("GITHUB_OUTPUT")
        if output:
            with open(output, "a", encoding="utf-8") as handle:
                handle.write(f"message_id={message_id}\n")
    try:
        post(f"/channels/{channel}/messages/{message_id}/crosspost", token, {})
    except RuntimeError as error:
        raise RuntimeError(
            f"Message {message_id} was posted but publishing failed: {error} "
            "Publish it manually, or retry this script with --message-id to avoid a duplicate post."
        ) from None
    print(f"Published Discord message {message_id}.")
    return message_id


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--changelog", type=Path, default=Path("CHANGELOG.md"))
    parser.add_argument("--format", choices=("embed", "v2"), default=os.environ.get("DISCORD_RELEASE_FORMAT", "embed"))
    parser.add_argument("--dry-run", action="store_true", help="Print payload without sending or publishing.")
    parser.add_argument("--message-id", help="Publish an existing message without posting again.")
    args = parser.parse_args()
    payload = None
    if not args.message_id:
        version = os.environ["GITHUB_REF_NAME"]
        repository = os.environ["GITHUB_REPOSITORY"]
        server = os.environ.get("GITHUB_SERVER_URL", "https://github.com")
        url = f"{server}/{repository}/releases/tag/{quote(version, safe='')}"
        payload = build_payload(version, args.changelog.read_text(encoding="utf-8"), url, message_format=args.format)
    if args.dry_run:
        print(json.dumps(payload or {"publish_message_id": args.message_id}, indent=2))
        return
    token = os.environ.get("ANNOUNCER_BOT_TOKEN")
    if not token:
        raise SystemExit("ANNOUNCER_BOT_TOKEN is required unless using --dry-run.")
    try:
        send_and_publish(os.environ["DISCORD_NEWS_CHANNEL_ID"], token, payload, message_id=args.message_id)
    except (RuntimeError, ValueError) as error:
        raise SystemExit(str(error)) from None


if __name__ == "__main__":
    main()
