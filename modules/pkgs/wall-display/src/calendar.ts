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

export const upcoming = async (calendars: string, contacts: string) => {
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
