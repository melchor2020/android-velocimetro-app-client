# android-velocimetro-app-client

[![Delphi 12 CE](https://img.shields.io/badge/Delphi%2012%20CE-FireMonkey%20Android-E62431?style=for-the-badge)](#)
[![Android Studio](https://img.shields.io/badge/Android%20Studio-Kotlin%20SDK-3DDC84?style=for-the-badge&logo=android&logoColor=white)](#)
[![JSON](https://img.shields.io/badge/Telemetry-JSON%20Stats-0A66C2?style=for-the-badge)](#)

**Author/Autor:** Melchor Armando Morales Garcia

**EN:** Android GPS speedometer built primarily in **Delphi 12 Community Edition (FireMonkey)** with red typography, integer-only current speed, trip reset on close, persistent JSON statistics (`telemetry_stats.json`), and API temperature lookup (**AccuWeather** / **Open-Meteo**), plus an `AndroidStudio/` SDK test mirror.

**ES:** Aplicación de velocímetro GPS para Android desarrollada principalmente en **Delphi 12 Community Edition (FireMonkey)**, con tipografía roja, velocidad actual entera, reinicio de viaje al cerrar, estadísticas persistentes en JSON (`telemetry_stats.json`) y consulta de temperatura vía API (**AccuWeather** / **Open-Meteo**). Incluye carpeta `AndroidStudio/` como referencia de prueba con el SDK.  

---

## Arquitectura / Architecture

```mermaid
flowchart LR
    GPS[Android Location / GPS] --> APP[Delphi 12 FMX App]
    APP -->|Trip Reset on Close| RESET[Session = 0 km]
    APP -->|Read / Update| JSON[(telemetry_stats.json)]
    APP -->|HTTP GET| API[AccuWeather / Open-Meteo API]
    SDK[AndroidStudio/ Mirror] -.->|SDK Parity Test| GPS
```

## Included Components / Componentes incluidos

| Component / Componente | Stack | Purpose / Propósito | File / Archivo |
| :--- | :--- | :--- | :--- |
| **Delphi Telemetry Storage** | Delphi 12 / JSON | Reads and updates `telemetry_stats.json` (total distance, max/min/avg speed) | `delphi-12-ce/uTelemetryStorage.pas` |
| **Speedometer Logic** | Delphi 12 FMX | GPS speed (integer), trip distance reset on close, red UI, weather API | `delphi-12-ce/uMainSpeedometer.pas` |
| **Delphi Form Layout** | FireMonkey (`.fmx`) | Visual layout with red labels for speed, distance, stats, and temperature | `delphi-12-ce/uMainSpeedometer.fmx` |
| **Android Studio Activity** | Kotlin + Location SDK | Reference Android app mirroring speed, JSON stats, reset, and weather | `AndroidStudio/app/src/main/java/com/melchor2020/speedometer/MainActivity.kt` |
| **Android Studio Layout** | XML (`activity_main.xml`) | Equivalent Android layout with red
