# Add a travel event before a calendar event, with the route picked from Transitous.
const user_agent = "travel/1.0 (+https://github.com/etrobert/setup)"
const dir = "~/sync/travel"

def transitous [path: string, params: record] {
    http get --headers {User-Agent: $user_agent} (
        {scheme: https, host: "api.transitous.org", path: $path, params: $params} | url join
    )
}

def geocode [text: string] {
    let results = transitous "/api/v1/geocode" {text: $text}
    if ($results | is-empty) { error make --unspanned {msg: $"no place found for ($text)"} }
    $"($results.0.lat),($results.0.lon)"
}

def upcoming-events [search: string] {
    (
        khal list --once now 60d
            --json title --json start-long --json start-time --json location --json calendar
    )
    | lines
    | each { from json }
    | flatten
    | where { ($in.title | str contains --ignore-case $search) and ($in.location | is-not-empty) }
    # All-day events have no time to arrive by.
    | where start-time != ""
    | rename --column {start-long: start}
    | update start { into datetime --format "%d/%m/%y %H:%M" }
}

def label [leg: record] {
    $leg.routeShortName? | default ($leg.mode | str lowercase)
}

def to-option [route: record] {
    let transit = $route.legs | where mode not-in [WALK BIKE]
    {
        mode: (
            if ($transit | is-empty) {
                label $route.legs.0
            } else {
                $transit | each { label $in } | str join " + "
            }
        )
        leave: ($route.startTime | into datetime | date to-timezone local)
        arrive: ($route.endTime | into datetime | date to-timezone local)
        minutes: ($route.duration / 60 | math round)
        transfers: ($route.transfers? | default 0)
        legs: ($route.legs | each {|l|
            let t = {|f| $f | into datetime | date to-timezone local | format date "%H:%M" }
            $"(label $l) ($l.from.name) (do $t $l.startTime) → ($l.to.name) (do $t $l.endTime)"
        })
    }
}

def ics-text [] {
    str replace --all '\' '\\'
    | str replace --all ';' '\;'
    | str replace --all ',' '\,'
    | str replace --all "\n" '\n'
}

def ics-time [] {
    date to-timezone UTC | format date "%Y%m%dT%H%M%SZ"
}

def main [search: string, --from: string, --early: int = 15] {
    let events = upcoming-events $search
    if ($events | is-empty) {
        error make --unspanned {msg: $"no upcoming event with a location matches ($search)"}
    }
    let i = if ($events | length) == 1 {
        0
    } else {
        $events | select start title | input list --fuzzy --index
    }
    if $i == null { return }
    let event = $events | get $i

    let origin = if $from != null {
        $from
    } else {
        open ($dir | path join home | path expand) | str trim
    }
    let plan = transitous "/api/v5/plan" {
        fromPlace: (geocode $origin)
        toPlace: (geocode $event.location)
        time: (
            $event.start - ($early * 1min)
            | date to-timezone UTC
            | format date "%Y-%m-%dT%H:%M:%SZ"
        )
        arriveBy: true
        directModes: BIKE
    }
    let options = $plan.direct | append $plan.itineraries | each { to-option $in }
    if ($options | is-empty) { error make --unspanned {msg: "Transitous found no route"} }

    let n = $options
    | select mode leave arrive minutes transfers
    | update leave { format date "%H:%M" }
    | update arrive { format date "%H:%M" }
    | input list --fuzzy --index
    if $n == null { return }
    let choice = $options | get $n
    # A single leg only repeats the event's own times and ends.
    let description = if ($choice.legs | length) > 1 {
        [$"DESCRIPTION:($choice.legs | str join "\n" | ics-text)"]
    } else {
        []
    }

    [
        "BEGIN:VCALENDAR"
        "VERSION:2.0"
        "PRODID:-//etrobert//travel//EN"
        "BEGIN:VEVENT"
        $"UID:(random uuid)"
        $"DTSTAMP:(date now | ics-time)"
        $"DTSTART:($choice.leave | ics-time)"
        $"DTEND:($choice.arrive | ics-time)"
        $"SUMMARY:($'($choice.mode) to ($event.title)' | ics-text)"
        ...$description
        "END:VEVENT"
        "END:VCALENDAR"
    ] | str join "\r\n" | khal import --batch --include-calendar $event.calendar

    {
        logged_at: (date now)
        event: ($event | select title start location)
        from: $origin
        early_minutes: $early
        options: ($options | reject legs)
        chosen: $n
    } | to json --raw | $in + "\n" | save --append ($dir | path join choices.jsonl | path expand)
}
