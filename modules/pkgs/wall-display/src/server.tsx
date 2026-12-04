import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { serve } from "@hono/node-server";
import { serveStatic } from "@hono/node-server/serve-static";
import { Hono } from "hono";
import { jsxRenderer } from "hono/jsx-renderer";
import * as z from "zod";
import { Clock } from "./clock.js";
import { WeatherNow } from "./weather-now.js";

const env = z.object({ PORT: z.coerce.number().int() }).parse(process.env);

const resolve = (specifier: string) =>
  fileURLToPath(import.meta.resolve(specifier));

const app = new Hono();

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
  "/",
  jsxRenderer(
    ({ children }) => (
      <html>
        <head>
          <meta charset="utf-8" />
          <link rel="stylesheet" href="/public/style.css" />
        </head>
        <body>{children}</body>
      </html>
    ),
    { docType: true },
  ),
);

app.get("/", async (c) => {
  // Reloads the weather; on an error page too, so the screen recovers.
  c.header("Refresh", "900");
  try {
    return c.render(
      <>
        <Clock />
        {await WeatherNow()}
      </>,
    );
  } catch (error) {
    console.error(error);
    c.status(500);
    return c.render(
      <>
        <Clock />
        <section class="now">{String(error)}</section>
      </>,
    );
  }
});

serve({ fetch: app.fetch, port: env.PORT });
