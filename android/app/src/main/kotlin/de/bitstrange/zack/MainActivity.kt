package de.bitstrange.zack

import android.Manifest
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts the project-owned `de.bitstrange.zack/location` MethodChannel that the
 * geo-tag ON capture path acquires a fix through.
 *
 * Uses ONLY `android.location.*` framework APIs — zero play-services /
 * firebase — so the geo seam never pulls gms onto the release classpath
 * (R009/D037). It is proven on-device at milestone UAT, not by VM tests.
 */
class MainActivity : FlutterActivity() {
    private val locationChannelName = "de.bitstrange.zack/location"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, locationChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCurrentFix" -> getCurrentFix(result)
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Replies with the last-known fix as {lat, lon, accuracy, timestampMs}, or
     * a typed error code the Dart adapter maps to a typed exception / null:
     *   - PERMISSION_DENIED   when ACCESS_FINE_LOCATION is not granted
     *   - NO_FIX              when no provider has a last-known location
     *
     * Runtime permission requesting is intentionally left to UAT wiring: if the
     * permission is missing we return PERMISSION_DENIED so the Dart side sees a
     * typed outcome and the controller soft-falls-back to an un-tagged write.
     */
    private fun getCurrentFix(result: MethodChannel.Result) {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION,
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) {
            result.error("PERMISSION_DENIED", "ACCESS_FINE_LOCATION not granted", null)
            return
        }

        val manager = getSystemService(LOCATION_SERVICE) as LocationManager?
        if (manager == null) {
            result.error("NO_FIX", "LocationManager unavailable", null)
            return
        }

        // Prefer the most recent last-known fix across the framework providers.
        var best: Location? = null
        for (provider in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)) {
            val candidate = try {
                manager.getLastKnownLocation(provider)
            } catch (_: SecurityException) {
                null
            }
            if (candidate != null && (best == null || candidate.time > best!!.time)) {
                best = candidate
            }
        }

        val fix = best
        if (fix == null) {
            result.error("NO_FIX", "No last-known location from any provider", null)
            return
        }

        result.success(
            mapOf(
                "lat" to fix.latitude,
                "lon" to fix.longitude,
                "accuracy" to if (fix.hasAccuracy()) fix.accuracy.toDouble() else null,
                "timestampMs" to fix.time,
            ),
        )
    }
}
