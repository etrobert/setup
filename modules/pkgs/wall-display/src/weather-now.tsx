import * as z from "zod";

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

// A typographic minus: the hyphen reads as a dash at this size.
const degrees = (temperature: number) =>
  `${Math.round(temperature)}°`.replace("-", "−");

export const WeatherNow = async () => {
  const response = await fetch(forecastUrl);
  if (!response.ok) throw new Error(`Open-Meteo: HTTP ${response.status}`);
  const { current } = ForecastSchema.parse(await response.json());
  return (
    <section class="now">
      <div class="reading">
        <img
          src={`/icons/${iconName(current.weather_code, current.is_day)}.svg`}
        />
        <div class="temperature">{degrees(current.temperature_2m)}</div>
      </div>
      <div class="caption">{describe(current.weather_code)}</div>
    </section>
  );
};
