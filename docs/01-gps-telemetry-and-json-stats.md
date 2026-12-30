# GPS Telemetry & JSON Statistics / Telemetría GPS y Estadísticas en JSON

**Author / Autor:** Melchor Armando Morales García  

**Focus / Enfoque:** Integer speed, trip reset on close, persistent JSON stats / Velocidad entera, reinicio al cerrar y estadísticas en JSON

- **Current Speed / Velocidad actual:** Rounded integer (`km/h`, no fractions). / Entero redondeado sin decimales.
- **Session Reset / Reinicio de viaje:** `FTripDistanceKm` resets to `0.0` on close (`FormClose` / `onStop`). / Reinicia a `0.0` al cerrar.
- **JSON Persistence / Persistencia JSON:** `telemetry_stats.json` stores cumulative distance, max, min (non-zero), and average speed. / Guarda distancia total, máxima, mínima (no nula) y promedio.
