import argparse
import json
import subprocess
import urllib.parse
import urllib.request
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path

import recurring_ical_events
from icalendar import Calendar, Event

CALENDARS = Path.home() / ".local/share/calendars"
TRAVEL_DIR = Path.home() / "sync/travel"
# Transitous' usage policy asks every client to identify itself.
USER_AGENT = "travel/1.0 (+https://github.com/etrobert/setup)"


def transitous(endpoint, params):
    url = f"https://api.transitous.org/api/{endpoint}?"
    url += urllib.parse.urlencode(params)
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def geocode(address):
    results = transitous("v1/geocode", {"text": address})
    if not results:
        raise SystemExit(f"travel: address not found: {address}")
    return f"{results[0]['lat']},{results[0]['lon']}"


def upcoming_events(search):
    now = datetime.now(timezone.utc)
    events = []
    for path in CALENDARS.glob("*/*.ics"):
        calendar = Calendar.from_ical(path.read_bytes())
        window = recurring_ical_events.of(calendar).between(
            now, now + timedelta(days=60)
        )
        for event in window:
            start = event["DTSTART"].dt
            # All-day events have no time to arrive by.
            if not isinstance(start, datetime) or "LOCATION" not in event:
                continue
            if search.lower() in str(event["SUMMARY"]).lower():
                events.append(
                    {
                        "title": str(event["SUMMARY"]),
                        "start": start.astimezone(),
                        "location": str(event["LOCATION"]),
                        "collection": path.parent,
                    }
                )
    return sorted(events, key=lambda event: event["start"])


def local_time(iso):
    return datetime.fromisoformat(iso).astimezone()


def line(leg):
    return leg.get("routeShortName") or leg["mode"].lower()


def option(itinerary):
    rides = [leg for leg in itinerary["legs"] if leg["mode"] != "WALK"]
    return {
        "mode": " + ".join(line(leg) for leg in rides),
        "leave": local_time(itinerary["startTime"]),
        "arrive": local_time(itinerary["endTime"]),
        "minutes": round(itinerary["duration"] / 60),
        "transfers": itinerary.get("transfers", 0),
        "legs": [
            f"{line(leg)} "
            f"{leg['from']['name']} {local_time(leg['startTime']):%H:%M}"
            f" → {leg['to']['name']} {local_time(leg['endTime']):%H:%M}"
            for leg in rides
            if "routeShortName" in leg
        ],
    }


def pick(labels):
    lines = [f"{i}\t{label}" for i, label in enumerate(labels)]
    result = subprocess.run(
        ["fzf", "--delimiter=\t", "--with-nth=2..", "--no-sort"],
        input="\n".join(lines),
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise SystemExit(0)
    return int(result.stdout.split("\t")[0])


def write_event(collection, title, choice):
    event = Event()
    uid = str(uuid.uuid4())
    event.add("UID", uid)
    event.add("DTSTAMP", datetime.now(timezone.utc))
    # In UTC: a local offset would need a VTIMEZONE block.
    event.add("DTSTART", choice["leave"].astimezone(timezone.utc))
    event.add("DTEND", choice["arrive"].astimezone(timezone.utc))
    event.add("SUMMARY", f"{choice['mode']} to {title}")
    if choice["legs"]:
        event.add("DESCRIPTION", "\n".join(choice["legs"]))
    calendar = Calendar()
    calendar.add("VERSION", "2.0")
    calendar.add("PRODID", "-//etrobert//travel//EN")
    calendar.add_component(event)
    (collection / f"{uid}.ics").write_bytes(calendar.to_ical())


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("search")
    parser.add_argument("--from", dest="origin")
    parser.add_argument("--early", type=int, default=15, help="minutes")
    args = parser.parse_args()

    events = upcoming_events(args.search)
    if not events:
        raise SystemExit(f"travel: no upcoming event matches {args.search}")
    event = events[0]
    if len(events) > 1:
        event = events[
            pick([f"{e['start']:%a %d %b %H:%M}  {e['title']}" for e in events])
        ]

    origin = args.origin or (TRAVEL_DIR / "home").read_text().strip()
    arrive_by = event["start"] - timedelta(minutes=args.early)
    plan = transitous(
        "v5/plan",
        {
            "fromPlace": geocode(origin),
            "toPlace": geocode(event["location"]),
            "time": arrive_by.astimezone(timezone.utc).isoformat(),
            "arriveBy": "true",
            "directModes": "BIKE",
        },
    )
    options = [option(i) for i in plan["direct"] + plan["itineraries"]]
    if not options:
        raise SystemExit("travel: no route found")

    choice = options[
        pick(
            [
                f"{o['mode']:<12} {o['leave']:%H:%M}→{o['arrive']:%H:%M}"
                f"  {o['minutes']:>3} min  {o['transfers']} transfers"
                for o in options
            ]
        )
    ]
    write_event(event["collection"], event["title"], choice)

    log = {
        "logged_at": datetime.now().astimezone().isoformat(),
        "event": {
            "title": event["title"],
            "start": event["start"].isoformat(),
            "location": event["location"],
        },
        "from": origin,
        "early_minutes": args.early,
        "options": [
            {
                "mode": o["mode"],
                "leave": o["leave"].isoformat(),
                "arrive": o["arrive"].isoformat(),
                "minutes": o["minutes"],
                "transfers": o["transfers"],
            }
            for o in options
        ],
        "chosen": options.index(choice),
    }
    with open(TRAVEL_DIR / "choices.jsonl", "a") as file:
        file.write(json.dumps(log, ensure_ascii=False) + "\n")
    print(f"{choice['mode']} {choice['leave']:%H:%M}→{choice['arrive']:%H:%M}")


main()
