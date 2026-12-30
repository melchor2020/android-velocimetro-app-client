# Weather API Integration / Integración de API de Clima

**Author / Autor:** Melchor Armando Morales García  

**Focus / Enfoque:** AccuWeather primary lookup with Open-Meteo fallback / Consulta en AccuWeather con respaldo en Open-Meteo

- **AccuWeather:** Uses `currentconditions/v1/{locationKey}` with `metric=true` and API key from local config. / Consulta condiciones actuales en °C con clave local.
- **Open-Meteo Fallback:** Used automatically if no AccuWeather key is configured, keeping UI resilient. / Respaldo gratuito sin clave si no hay API key configurada.
