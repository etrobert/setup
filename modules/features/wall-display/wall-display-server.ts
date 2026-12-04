import { readFileSync } from "node:fs";
import { createServer } from "node:http";
import * as z from "zod";

const env = z
  .object({
    PORT: z.coerce.number().int(),
    ICONS: z.string(),
    FONT: z.string(),
  })
  .parse(process.env);

const ForecastSchema = z.object({
  current: z.object({
    temperature_2m: z.number(),
    weather_code: z.number(),
    is_day: z.number(),
  }),
});

const forecastUrl =
  "https://api.open-meteo.com/v1/forecast?latitude=52.48&longitude=13.44" +
  "&current=temperature_2m,weather_code,is_day";

// WMO weather interpretation codes, as listed on https://open-meteo.com/en/docs
const describe = (code: number) => {
  if (code === 0) return "Clear";
  if (code <= 2) return "Partly cloudy";
  if (code === 3) return "Overcast";
  if (code <= 48) return "Fog";
  if (code <= 55) return "Drizzle";
  if (code <= 57) return "Freezing drizzle";
  if (code <= 65) return "Rain";
  if (code <= 67) return "Freezing rain";
  if (code <= 77) return "Snow";
  if (code <= 82) return "Showers";
  if (code <= 86) return "Snow showers";
  return "Thunderstorm";
};

const iconName = (code: number, isDay: number) => {
  const time = isDay ? "day" : "night";
  if (code === 0) return `clear-${time}`;
  if (code === 1) return `mostly-clear-${time}`;
  if (code === 2) return `partly-cloudy-${time}`;
  if (code === 3) return "overcast";
  if (code <= 48) return `fog-${time}`;
  if (code <= 55) return "drizzle";
  if (code <= 57) return "sleet";
  if (code <= 65) return "rain";
  if (code <= 67) return "sleet";
  if (code <= 77) return "snow";
  if (code <= 82) return `partly-cloudy-${time}-rain`;
  if (code <= 86) return `partly-cloudy-${time}-snow`;
  if (code === 95) return `thunderstorms-${time}`;
  return `thunderstorms-${time}-hail`;
};

const icon = (code: number, isDay: number) => {
  const svg = readFileSync(`${env.ICONS}/${iconName(code, isDay)}.svg`);
  return `<img src="data:image/svg+xml;base64,${svg.toString("base64")}" />`;
};

// A typographic minus: the hyphen reads as a dash at this size.
const degrees = (temperature: number) =>
  `${Math.round(temperature)}°`.replace("-", "−");

const weatherNow = async () => {
  const response = await fetch(forecastUrl);
  if (!response.ok) throw new Error(`Open-Meteo: HTTP ${response.status}`);
  const { current } = ForecastSchema.parse(await response.json());
  return `
    <div class="reading">
      ${icon(current.weather_code, current.is_day)}
      <div class="temperature">${degrees(current.temperature_2m)}</div>
    </div>
    <div class="condition">${describe(current.weather_code)}</div>`;
};

const page = (now: string) => /* html */ `<!doctype html>
<html>
  <head>
    <meta charset="utf-8" />
    <style>
      @font-face {
        font-family: Inter;
        src: url(/inter.ttf);
      }
      body {
        margin: 0;
        height: 100vh;
        box-sizing: border-box;
        padding: 1.5vw;
        display: grid;
        grid-template-columns: repeat(12, minmax(0, 1fr));
        grid-template-rows: repeat(8, minmax(0, 1fr));
        gap: 1vw;
        background: #24273a;
        color: #cad3f5;
        font-family: Inter, sans-serif;
        font-size: 2vw;
        line-height: 1.15;
        cursor: none;
      }
      section {
        padding: 0.4em 0.5em;
        display: flex;
        flex-direction: column;
        justify-content: flex-end;
      }
      .clock {
        grid-area: 1 / 1 / span 3 / span 5;
      }
      #time {
        font-size: 6em;
        font-weight: 600;
        line-height: 0.95;
        letter-spacing: -0.04em;
        font-variant-numeric: tabular-nums;
        /* The digits' side bearing, which at this size pushes them right of the date. */
        margin-left: -0.05em;
      }
      #date,
      .condition {
        color: #a5adcb;
        white-space: nowrap;
      }
      .now {
        grid-area: 1 / 6 / span 3 / span 3;
      }
      .reading {
        display: flex;
        align-items: center;
        gap: 0.3em;
      }
      .now img {
        width: 5em;
        /* Meteocons draw inside a padded square; this trims it to the drawing. */
        margin: -1em -0.5em -1em -0.9em;
      }
      .temperature {
        font-size: 4.5em;
        font-weight: 300;
        line-height: 0.95;
      }
    </style>
  </head>
  <body>
    <section class="clock">
      <div id="time"></div>
      <div id="date"></div>
    </section>
    <section class="now">${now}</section>
    <script>
      const tick = () => {
        const now = new Date();
        time.textContent = now.toLocaleTimeString("en-GB", {
          hour: "2-digit",
          minute: "2-digit",
        });
        date.textContent = now.toLocaleDateString("en-GB", {
          weekday: "long",
          day: "numeric",
          month: "long",
        });
      };
      tick();
      setInterval(tick, 1000);
    </script>
  </body>
</html>`;

createServer(async (request, response) => {
  if (request.url === "/inter.ttf") {
    response.setHeader("Content-Type", "font/ttf");
    response.end(readFileSync(env.FONT));
    return;
  }

  // Reloads the weather; on an error page too, so the screen recovers.
  response.setHeader("Refresh", "900");
  response.setHeader("Content-Type", "text/html; charset=utf-8");
  try {
    response.end(page(await weatherNow()));
  } catch (error) {
    console.error(error);
    response.statusCode = 500;
    response.end(page(`<div>${String(error)}</div>`));
  }
}).listen(env.PORT);
