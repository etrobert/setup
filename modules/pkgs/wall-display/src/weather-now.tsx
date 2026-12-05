import * as z from "zod";

// Bright Sky's icon values, with the caption each one shows.
const captions = {
  "clear-day": "Clear",
  "clear-night": "Clear",
  "partly-cloudy-day": "Partly cloudy",
  "partly-cloudy-night": "Partly cloudy",
  cloudy: "Cloudy",
  fog: "Fog",
  wind: "Windy",
  rain: "Rain",
  sleet: "Sleet",
  snow: "Snow",
  hail: "Hail",
  thunderstorm: "Thunderstorm",
};

const CurrentWeatherSchema = z.object({
  weather: z.object({
    temperature: z.number(),
    icon: z.enum(Object.keys(captions) as [keyof typeof captions]),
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
      <div class="caption">{captions[weather.icon]}</div>
    </section>
  );
};
