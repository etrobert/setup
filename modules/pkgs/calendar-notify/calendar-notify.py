"""Notify the other person about changes to Famille in the last commit of Radicale's history."""

import os
import subprocess
from datetime import datetime, time, timedelta
from zoneinfo import ZoneInfo

import icalendar

FAMILLE = "collection-root/soft/famille/*.ics"
BERLIN = ZoneInfo("Europe/Berlin")
# Each author's name, and the ntfy topic of the other person.
AUTHORS = {"soft": ("Étienne", "amilcar"), "amilcar": ("Amílcar", "home")}
# calshow: counts seconds from 2001-01-01 UTC.
APPLE_EPOCH = 978307200


def git(*args):
    return subprocess.run(
        ["git", *args], check=True, stdout=subprocess.PIPE, text=True
    ).stdout


def events(commit, path):
    """The file's events: the main one under None, edited occurrences under their date."""
    calendar = icalendar.Calendar.from_ical(git("show", f"{commit}:{path}"))
    return {e.decoded("RECURRENCE-ID", None): e for e in calendar.walk("VEVENT")}


def when(event):
    start, end = event.start, event.end
    if not isinstance(start, datetime):
        # An all-day event's end is the day after its last one.
        last = end - timedelta(days=1)
        return f"{start:%a %-d %b}" + (f" – {last:%a %-d %b}" if last > start else "")
    start, end = start.astimezone(BERLIN), end.astimezone(BERLIN)
    if start.date() == end.date():
        return f"{start:%a %-d %b, %H:%M}–{end:%H:%M}"
    return f"{start:%a %-d %b, %H:%M} – {end:%a %-d %b, %H:%M}"


def calendar_link(event):
    """Opens Apple Calendar on the event's day: iOS has no link to the event itself."""
    start = event.start
    if not isinstance(start, datetime):
        start = datetime.combine(start, time.min, BERLIN)
    return f"calshow:{start.timestamp() - APPLE_EPOCH:.0f}"


def changes(old, new):
    lines = []
    if old.get("SUMMARY") != new.get("SUMMARY"):
        lines.append(f"Was called {old.get('SUMMARY')}")
    if when(old) != when(new):
        lines.append(f"{when(old)} → {when(new)}")
    if old.get("LOCATION") != new.get("LOCATION"):
        lines.append(f"Location: {new.get('LOCATION', 'removed')}")
    if old.get("DESCRIPTION") != new.get("DESCRIPTION"):
        lines.append("Description changed")
    if old.get("RRULE") != new.get("RRULE"):
        lines.append("Repetition changed")
    if old.get("EXDATE") != new.get("EXDATE"):
        lines.append("Some dates cancelled")
    return lines


def notify(verb, event, lines):
    author = git("log", "-1", "--format=%an").strip()
    name, topic = AUTHORS[author]
    title = f"{name} {verb} an event"
    message = "\n".join([event.get("SUMMARY", "Untitled"), *lines])
    subprocess.run(
        [
            "ntfy",
            "publish",
            "--quiet",
            "--tags=calendar",
            f"--click={calendar_link(event)}",
            f"--title={title}",
            "--",
            message,
        ],
        check=True,
        env=os.environ | {"NTFY_TOPIC": f"{os.environ['NTFY_URL']}/{topic}"},
        # Radicale blocks every calendar request until this returns.
        timeout=10,
    )


def main():
    diff = git("diff", "--name-status", "--no-renames", "HEAD~", "HEAD", "--", FAMILLE)
    for line in diff.splitlines():
        status, path = line.split("\t")
        if status == "A":
            event = events("HEAD", path)[None]
            notify("added", event, [when(event)])
        elif status == "D":
            event = events("HEAD~", path)[None]
            notify("deleted", event, [when(event)])
        else:
            old, new = events("HEAD~", path), events("HEAD", path)
            for occurrence, event in new.items():
                if occurrence not in old:
                    notify("changed", event, [when(event)])
                elif lines := changes(old[occurrence], event):
                    notify("changed", event, lines)


main()
