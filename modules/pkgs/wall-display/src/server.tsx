import { EventEmitter } from "node:events";
import { watch } from "node:fs";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { serve } from "@hono/node-server";
import { serveStatic } from "@hono/node-server/serve-static";
import { Hono } from "hono";
import { jsxRenderer } from "hono/jsx-renderer";
import { streamSSE } from "hono/streaming";
import * as z from "zod";
import { Calendar } from "./calendar.js";
import { Clock } from "./clock.js";
import { WeatherNow } from "./weather-now.js";

const env = z
  .object({
    PORT: z.coerce.number().int(),
    CALENDARS: z.string(),
    CONTACTS: z.string(),
  })
  .parse(process.env);

const resolve = (specifier: string) =>
  fileURLToPath(import.meta.resolve(specifier));

const renderCalendar = () =>
  Calendar({ calendars: env.CALENDARS, contacts: env.CONTACTS });

// A sync writes several files at once: render once they settle.
const changes = new EventEmitter();
let settling: NodeJS.Timeout | undefined;
for (const folder of [env.CALENDARS, env.CONTACTS])
  watch(folder, { recursive: true }, () => {
    clearTimeout(settling);
    settling = setTimeout(async () => {
      try {
        changes.emit("calendar", String(await renderCalendar()));
      } catch (error) {
        console.error(error);
      }
    }, 500);
  });

const app = new Hono();

// Store files are dated 1970, which browsers would cache for years.
app.use(async (c, next) => {
  await next();
  c.header("Cache-Control", "no-cache");
});

app.use(
  "/public/*",
  serveStatic({ root: fileURLToPath(new URL("..", import.meta.url)) }),
);
app.use(
  "/icons/*",
  serveStatic({
    root: dirname(resolve("@meteocons/svg-static/fill/clear-day.svg")),
    rewriteRequestPath: (path) => path.replace(/^\/icons/, ""),
  }),
);
app.get(
  "/inter.woff2",
  serveStatic({
    path: resolve(
      "@fontsource-variable/inter/files/inter-latin-opsz-normal.woff2",
    ),
  }),
);

app.use(
  jsxRenderer(
    ({ children }) => (
      <html>
        <head>
          <link rel="stylesheet" href="/public/style.css" />
          <script src="/public/live.js"></script>
        </head>
        <body>{children}</body>
      </html>
    ),
    { docType: true },
  ),
);

app.get("/changes", (c) =>
  streamSSE(c, async (stream) => {
    const send = (html: string) =>
      stream.writeSSE({ event: "calendar", data: html });
    changes.on("calendar", send);
    await new Promise<void>((resolve) => stream.onAbort(resolve));
    changes.off("calendar", send);
  }),
);

app.get("/", async (c) => {
  // Reloads the widgets; after a failure too, so the screen recovers.
  c.header("Refresh", "900");
  const failed = (area: string) => (error: unknown) => {
    console.error(error);
    c.status(500);
    return <section class={area}>{String(error)}</section>;
  };
  const [now, calendar] = await Promise.all([
    WeatherNow().catch(failed("now")),
    renderCalendar().catch(failed("calendar")),
  ]);
  return c.render(
    <>
      <Clock />
      {now}
      {calendar}
    </>,
  );
});

serve({ fetch: app.fetch, port: env.PORT });
