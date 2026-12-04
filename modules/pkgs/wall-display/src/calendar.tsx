import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import ICAL from "ical.js";
import { birthdays } from "./birthdays.js";

export type Occurrence = {
  start: Date;
  end: Date;
  allDay: boolean;
  birthday: boolean;
  title: string;
};

const days = 7;

const occurrences = (ics: string, from: Date, to: Date): Occurrence[] => {
  const calendar = new ICAL.Component(ICAL.parse(ics));
  for (const zone of calendar.getAllSubcomponents("vtimezone"))
    ICAL.TimezoneService.register(zone);

  const [main, ...exceptions] = calendar
    .getAllSubcomponents("vevent")
    .sort(
      (a, b) =>
        Number(a.hasProperty("recurrence-id")) -
        Number(b.hasProperty("recurrence-id")),
    );
  if (!main) return [];
  const event = new ICAL.Event(main);
  for (const exception of exceptions) event.relateException(exception);

  const make = (start: ICAL.Time, end: ICAL.Time, item: ICAL.Event) => ({
    start: start.toJSDate(),
    end: end.toJSDate(),
    allDay: start.isDate,
    birthday: false,
    title: item.summary,
  });

  if (!event.isRecurring()) {
    const one = make(event.startDate, event.endDate, event);
    return one.end > from && one.start < to ? [one] : [];
  }

  const found = [];
  const iterator = event.iterator();
  for (
    let next = iterator.next();
    next && next.toJSDate() < to;
    next = iterator.next()
  ) {
    const details = event.getOccurrenceDetails(next);
    const one = make(details.startDate, details.endDate, details.item);
    if (one.end > from) found.push(one);
  }
  return found;
};

const upcoming = async (calendars: string, contacts: string) => {
  const from = new Date();
  const to = new Date(from);
  to.setHours(0, 0, 0, 0);
  to.setDate(to.getDate() + days);

  const all = await birthdays(contacts, from, to);
  for (const entry of await readdir(calendars, { recursive: true }))
    if (entry.endsWith(".ics"))
      all.push(
        ...occurrences(
          await readFile(join(calendars, entry), "utf8"),
          from,
          to,
        ),
      );
  return all.sort((a, b) => a.start.getTime() - b.start.getTime());
};

const dayLabel = (date: Date) => {
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  const offset = Math.round((date.getTime() - today.getTime()) / 86_400_000);
  if (offset <= 0) return "Today";
  if (offset === 1) return "Tomorrow";
  return date.toLocaleDateString("en-GB", {
    weekday: "long",
    day: "numeric",
    month: "long",
  });
};

const time = (event: Occurrence) =>
  event.allDay
    ? "All day"
    : event.start.toLocaleTimeString("en-GB", {
        hour: "2-digit",
        minute: "2-digit",
      });

// Lucide's cake icon, https://lucide.dev/icons/cake
const Cake = () => (
  <svg
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    stroke-width="2"
    stroke-linecap="round"
    stroke-linejoin="round"
  >
    <path d="M20 21v-8a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8" />
    <path d="M4 16s.5-1 2-1 2.5 2 4 2 2.5-2 4-2 2.5 2 4 2 2-1 2-1" />
    <path d="M2 21h20" />
    <path d="M7 8v3" />
    <path d="M12 8v3" />
    <path d="M17 8v3" />
    <path d="M7 4h.01" />
    <path d="M12 4h.01" />
    <path d="M17 4h.01" />
  </svg>
);

export const Calendar = async ({
  calendars,
  contacts,
}: {
  calendars: string;
  contacts: string;
}) => {
  const events = await upcoming(calendars, contacts);
  const byDay = Map.groupBy(events, (event) => {
    const day = new Date(Math.max(event.start.getTime(), Date.now()));
    day.setHours(0, 0, 0, 0);
    return day.getTime();
  });

  return (
    <section class="calendar">
      {byDay.size === 0 && (
        <div class="caption">Nothing in the next {days} days</div>
      )}
      {[...byDay].map(([day, events]) => (
        <div class="day">
          <div class="caption">{dayLabel(new Date(day))}</div>
          {events.map((event) => (
            <div class={event.birthday ? "event birthday" : "event"}>
              <span class="time">
                {event.birthday ? <Cake /> : time(event)}
              </span>
              <span>{event.title}</span>
            </div>
          ))}
        </div>
      ))}
    </section>
  );
};
