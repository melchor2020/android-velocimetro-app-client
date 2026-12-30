package com.melchor2020.speedometer

import android.Manifest
import android.annotation.SuppressLint
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.widget.Button
import android.widget.TextView
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread
import kotlin.math.roundToInt

class MainActivity : AppCompatActivity() {

    private lateinit var tvSpeed: TextView
    private lateinit var tvTripDistance: TextView
    private lateinit var tvStats: TextView
    private lateinit var tvTemp: TextView
    private lateinit var locationManager: LocationManager

    private var tripDistanceKm = 0.0
    private var lastLocation: Location? = null

    private var totalDistanceKm = 0.0
    private var maxSpeedKmh = 0
    private var minSpeedKmh = 0
    private var speedSum = 0L
    private var sampleCount = 0L

    private val locationListener = object : LocationListener {
        override fun onLocationChanged(location: Location) {
            var deltaKm = 0.0
            lastLocation?.let { prev ->
                val d = prev.distanceTo(location) / 1000.0
                if (d >= 0.002) {
                    deltaKm = d
                    tripDistanceKm += d
                }
            }
            lastLocation = location

            val speedKmh = if (location.hasSpeed() && location.speed > 0f) {
                (location.speed * 3.6f).roundToInt()
            } else 0

            if (speedKmh > 0) {
                sampleCount++
                speedSum += speedKmh
                if (speedKmh > maxSpeedKmh) maxSpeedKmh = speedKmh
                if (minSpeedKmh == 0 || speedKmh < minSpeedKmh) minSpeedKmh = speedKmh
            }
            totalDistanceKm += deltaKm
            updateUi(speedKmh)
        }
    }

    private val permissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { startLocationUpdates() }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        tvSpeed = findViewById(R.id.tvSpeed)
        tvTripDistance = findViewById(R.id.tvTripDistance)
        tvStats = findViewById(R.id.tvStats)
        tvTemp = findViewById(R.id.tvTemp)

        loadStatsJson()
        tripDistanceKm = 0.0
        updateUi(0)
        fetchTemperature()

        findViewById<Button>(R.id.btnRefreshTemp).setOnClickListener { fetchTemperature() }

        locationManager = getSystemService(LOCATION_SERVICE) as LocationManager
        ensureLocationPermission()
    }

    private fun ensureLocationPermission() {
        val granted = ContextCompat.checkSelfPermission(
            this, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) startLocationUpdates()
        else permissionLauncher.launch(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION))
    }

    @SuppressLint("MissingPermission")
    private fun startLocationUpdates() {
        if (locationManager.allProviders.contains(LocationManager.GPS_PROVIDER)) {
            locationManager.requestLocationUpdates(LocationManager.GPS_PROVIDER, 1000L, 1f, locationListener)
        }
    }

    private fun updateUi(currentSpeedKmh: Int) {
        val avg = if (sampleCount > 0) (speedSum.toDouble() / sampleCount).roundToInt() else 0
        tvSpeed.text = currentSpeedKmh.toString()
        tvTripDistance.text = String.format("Viaje: %.2f km", tripDistanceKm)
        tvStats.text = String.format(
            "Total: %.2f km | Max: %d | Min: %d | Prom: %d km/h",
            totalDistanceKm, maxSpeedKmh, minSpeedKmh, avg
        )
    }

    private fun statsFile(): File = File(filesDir, "telemetry_stats.json")

    private fun loadStatsJson() {
        val f = statsFile()
        if (!f.exists()) return
        val obj = JSONObject(f.readText())
        totalDistanceKm = obj.optDouble("total_distance_km", 0.0)
        maxSpeedKmh = obj.optInt("max_speed_kmh", 0)
        minSpeedKmh = obj.optInt("min_speed_kmh", 0)
        speedSum = obj.optLong("speed_sum", 0L)
        sampleCount = obj.optLong("sample_count", 0L)
    }

    private fun saveStatsJson() {
        val obj = JSONObject().apply {
            put("total_distance_km", totalDistanceKm)
            put("max_speed_kmh", maxSpeedKmh)
            put("min_speed_kmh", minSpeedKmh)
            put("speed_sum", speedSum)
            put("sample_count", sampleCount)
        }
        statsFile().writeText(obj.toString(2))
    }

    private fun fetchTemperature() {
        thread {
            try {
                val url = URL("https://api.open-meteo.com/v1/forecast?latitude=-16.5000&longitude=-68.1500&current=temperature_2m")
                val conn = (url.openConnection() as HttpURLConnection).apply { connectTimeout = 8000; readTimeout = 8000 }
                val body = conn.inputStream.bufferedReader().readText()
                val temp = JSONObject(body).getJSONObject("current").getDouble("temperature_2m")
                runOnUiThread { tvTemp.text = String.format("Temp (Open-Meteo): %.1f °C", temp) }
            } catch (_: Exception) {
                runOnUiThread { tvTemp.text = "Temp: N/D" }
            }
        }
    }

    override fun onStop() {
        super.onStop()
        locationManager.removeUpdates(locationListener)
        tripDistanceKm = 0.0
        saveStatsJson()
    }
}
