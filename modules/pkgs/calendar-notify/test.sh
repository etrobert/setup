# Changes a calendar the way Radicale's hook commits it, with an ntfy that prints its topic, link, title and message.

export NTFY_URL=test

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

commit() {
  git add --all
  git -c user.name="$1" -c user.email= commit --quiet --allow-empty --message test
}

# Commits as $1 and expects the notification on stdin.
expect() {
  commit "$1"
  calendar-notify > ../sent
  diff - ../sent
}

commit soft

utc=(DTSTART:20261224T180000Z DTEND:20261224T220000Z)
later=("DTSTART;TZID=Europe/Berlin:20261224T200000" "DTEND;TZID=Europe/Berlin:20261224T230000")

echo "added, in Berlin time"
calendar "$(event SUMMARY:Dîner "${utc[@]}")"
expect amilcar << 'EOF'
test/home
--click=calshow:819828000
--title=Amílcar added an event
Dîner
Thu 24 Dec, 19:00–23:00
EOF

echo "moved to a later time"
calendar "$(event SUMMARY:Dîner "${later[@]}")"
expect amilcar << 'EOF'
test/home
--click=calshow:819831600
--title=Amílcar changed an event
Dîner
Thu 24 Dec, 19:00–23:00 → Thu 24 Dec, 20:00–23:00
EOF

echo "only an alarm added"
calendar "$(event SUMMARY:Dîner "${later[@]}" BEGIN:VALARM ACTION:DISPLAY DESCRIPTION:r TRIGGER:-PT1H END:VALARM)"
expect amilcar < /dev/null

echo "renamed by the other person"
calendar "$(event SUMMARY:Apéro "${later[@]}")"
expect soft << 'EOF'
test/amilcar
--click=calshow:819831600
--title=Étienne changed an event
Apéro
Was called Dîner
EOF

echo "one occurrence moved"
weekly=(SUMMARY:Danse RRULE:FREQ=WEEKLY DTSTART:20261201T170000Z DTEND:20261201T180000Z)
calendar "$(event "${weekly[@]}")"
commit soft
calendar "$(event "${weekly[@]}")" \
  "$(event SUMMARY:Danse RECURRENCE-ID:20261208T170000Z DTSTART:20261208T190000Z DTEND:20261208T200000Z)"
expect amilcar << 'EOF'
test/home
--click=calshow:818449200
--title=Amílcar changed an event
Danse
Tue 8 Dec, 20:00–21:00
EOF

echo "several days deleted"
calendar "$(event "SUMMARY:Les chats" "DTSTART;VALUE=DATE:20261211" "DTEND;VALUE=DATE:20261217")"
commit soft
rm $famille/1.ics
expect amilcar << 'EOF'
test/home
--click=calshow:818636400
--title=Amílcar deleted an event
Les chats
Fri 11 Dec – Wed 16 Dec
EOF
