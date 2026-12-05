import * as z from "zod";

const CurrentWeatherSchema = z.object({
  weather: z.object({
    temperature: z.number(),
    icon: z.enum([
      "clear-day",
      "clear-night",
      "partly-cloudy-day",
      "partly-cloudy-night",
      "cloudy",
      "fog",
      "wind",
      "rain",
      "sleet",
      "snow",
      "hail",
      "thunderstorm",
    ]),
  }),
});

// Observations from the nearest DWD station, https://brightsky.dev/docs
const currentWeatherUrl =
  "https://api.brightsky.dev/current_weather?lat=52.48&lon=13.44";

// A typographic minus: the hyphen reads as a dash at this size.
const degrees = (temperature: number) =>
  `${Math.round(temperature)}°`.replace("-", "−");

export const WeatherNow = async () => {
  const response = await fetch(currentWeatherUrl);
  if (!response.ok) throw new Error(`Bright Sky: HTTP ${response.status}`);
  const { weather } = CurrentWeatherSchema.parse(await response.json());
  // Meteocons names it in the plural.
  const icon = weather.icon === "thunderstorm" ? "thunderstorms" : weather.icon;
  return (
    <section class="now">
      <div class="reading">
        <img src={`/icons/${icon}.svg`} />
        <div class="temperature">{degrees(weather.temperature)}</div>
      </div>
    </section>
  );
};
