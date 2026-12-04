import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import ICAL from "ical.js";
import type { Occurrence } from "./calendar.js";

// Apple stores a birthday saved without its year as 1604.
const unknownYear = 1604;

export const birthdays = async (root: string, from: Date, to: Date) => {
  const found: Occurrence[] = [];
  for (const entry of await readdir(root, { recursive: true })) {
    if (!entry.endsWith(".vcf")) continue;
    const card = new ICAL.Component(
      ICAL.parse(await readFile(join(root, entry), "utf8")),
    );
    const birthday = card.getFirstPropertyValue("bday");
    if (!(birthday instanceof ICAL.VCardTime)) continue;
    const name = String(card.getFirstPropertyValue("fn"));

    for (let year = from.getFullYear(); year <= to.getFullYear(); year++) {
      const start = new Date(year, birthday.month - 1, birthday.day);
      const end = new Date(year, birthday.month - 1, birthday.day + 1);
      if (end <= from || start >= to) continue;
      found.push({
        start,
        end,
        allDay: true,
        birthday: true,
        title:
          birthday.year === unknownYear
            ? `${name}'s birthday`
            : `${name} turns ${year - birthday.year}`,
      });
    }
  }
  return found;
};
