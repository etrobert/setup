# Changes a calendar the way Radicale's hook commits it, with an ntfy that prints its title and message.
set -o errexit -o nounset -o pipefail

git init --quiet repo
cd repo
famille=collection-root/soft/famille
mkdir --parents $famille

event() {
  printf '%s\n' BEGIN:VEVENT UID:1 DTSTAMP:20261220T100000Z "$@" END:VEVENT
}

calendar() {
  printf '%s\n' BEGIN:VCALENDAR VERSION:2.0 PRODID:test "$@" END:VCALENDAR > $famille/1.ics
}

# Commits as $1 and expects the notification on stdin.
expect() {
  git add --all
  git -c user.name="$1" -c user.email= commit --quiet --allow-empty --message test
  calendar-notify > ../sent
  diff - ../sent
}

git -c user.name=test -c user.email= commit --quiet --allow-empty --message start

utc=(DTSTART:20261224T180000Z DTEND:20261224T220000Z)
later=("DTSTART;TZID=Europe/Berlin:20261224T200000" "DTEND;TZID=Europe/Berlin:20261224T230000")

echo "added, in Berlin time"
calendar "$(event SUMMARY:Dîner "${utc[@]}")"
expect amilcar << 'EOF'
--title=Famille: Amilcar added an event
Dîner
Thu 24 Dec, 19:00–23:00
EOF

echo "moved to a later time"
calendar "$(event SUMMARY:Dîner "${later[@]}")"
expect amilcar << 'EOF'
--title=Famille: Amilcar changed an event
Dîner
Thu 24 Dec, 19:00–23:00 → Thu 24 Dec, 20:00–23:00
EOF

echo "only an alarm added"
calendar "$(event SUMMARY:Dîner "${later[@]}" BEGIN:VALARM ACTION:DISPLAY DESCRIPTION:r TRIGGER:-PT1H END:VALARM)"
expect amilcar < /dev/null

echo "changed by someone else"
calendar "$(event SUMMARY:Apéro "${later[@]}")"
expect soft < /dev/null

echo "one occurrence moved"
weekly=(SUMMARY:Danse RRULE:FREQ=WEEKLY DTSTART:20261201T170000Z DTEND:20261201T180000Z)
calendar "$(event "${weekly[@]}")"
expect soft < /dev/null
calendar "$(event "${weekly[@]}")" \
  "$(event SUMMARY:Danse RECURRENCE-ID:20261208T170000Z DTSTART:20261208T190000Z DTEND:20261208T200000Z)"
expect amilcar << 'EOF'
--title=Famille: Amilcar changed an event
Danse
Tue 8 Dec, 20:00–21:00
EOF

echo "several days deleted"
calendar "$(event "SUMMARY:Les chats" "DTSTART;VALUE=DATE:20261211" "DTEND;VALUE=DATE:20261217")"
expect soft < /dev/null
rm $famille/1.ics
expect amilcar << 'EOF'
--title=Famille: Amilcar deleted an event
Les chats
Fri 11 Dec – Wed 16 Dec
EOF
