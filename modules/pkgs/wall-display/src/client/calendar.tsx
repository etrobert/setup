/** @jsxImportSource preact */
import { render } from "preact";
import { useEffect, useState } from "preact/hooks";
import type { Occurrence } from "../calendar.js";

type Wire = Omit<Occurrence, "start" | "end"> & { start: string; end: string };

const parse = (json: string): Occurrence[] =>
  (JSON.parse(json) as Wire[]).map((event) => ({
    ...event,
    start: new Date(event.start),
    end: new Date(event.end),
  }));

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

const Calendar = () => {
  const [events, setEvents] = useState<Occurrence[]>();
  const [error, setError] = useState<string>();

  useEffect(() => {
    fetch("/calendar.json")
      .then(async (response) => {
        if (!response.ok) throw new Error(await response.text());
        setEvents(parse(await response.text()));
      })
      .catch((error) => setError(String(error)));
    const source = new EventSource("/changes");
    source.addEventListener("calendar", (message) => {
      setEvents(parse(message.data));
      setError(undefined);
    });
    return () => source.close();
  }, []);

  if (error) return <>{error}</>;
  if (!events) return null;

  const byDay = Map.groupBy(events, (event) => {
    const day = new Date(Math.max(event.start.getTime(), Date.now()));
    day.setHours(0, 0, 0, 0);
    return day.getTime();
  });

  return (
    <>
      {byDay.size === 0 && (
        <div class="caption">Nothing in the next 7 days</div>
      )}
      {[...byDay].map(([day, events]) => (
        <div class="day" key={day}>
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
    </>
  );
};

render(<Calendar />, document.querySelector(".calendar")!);
