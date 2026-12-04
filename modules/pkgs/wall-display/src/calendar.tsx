import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import ICAL from "ical.js";
import { birthdays } from "./birthdays.js";

export type Occurrence = {
  start: Date;
  end: Date;
  allDay: boolean;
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
            <div class="event">
              <span class="time">{time(event)}</span>
              <span>{event.title}</span>
            </div>
          ))}
        </div>
      ))}
    </section>
  );
};
