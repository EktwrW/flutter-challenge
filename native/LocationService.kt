// Android side of the `city.bikeshare/location` method channel.
//
// Registered from MainActivity.configureFlutterEngine(); MainActivity forwards the permission result.

package city.bikeshare.app

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.pm.PackageManager
import android.location.Location
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.android.gms.location.FusedLocationProviderClient
import com.google.android.gms.location.LocationServices
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class LocationService(private val activity: Activity, messenger: BinaryMessenger) {

    private val client: FusedLocationProviderClient =
        LocationServices.getFusedLocationProviderClient(activity)

    // Calls waiting for the rider to answer the permission prompt.
    private val pending = mutableListOf<MethodChannel.Result>()

    private val channel = MethodChannel(messenger, CHANNEL).apply {
        setMethodCallHandler { call, result -> onMethodCall(call, result) }
    }

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getLocation" -> getLocation(result)
            else -> result.notImplemented()
        }
    }

    // The manifest entry alone grants nothing since Android 6: the rider has to be asked.
    private fun getLocation(result: MethodChannel.Result) {
        if (hasPermission()) {
            reply(result)
            return
        }
        pending += result
        if (pending.size == 1) {
            ActivityCompat.requestPermissions(activity, PERMISSIONS, REQUEST_CODE)
        }
    }

    /** Called from MainActivity.onRequestPermissionsResult; true when the result was ours. */
    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val waiting = pending.toList()
        pending.clear()
        waiting.forEach { if (hasPermission()) reply(it) else deny(it) }
        return true
    }

    private fun hasPermission() = PERMISSIONS.any {
        ContextCompat.checkSelfPermission(activity, it) == PackageManager.PERMISSION_GRANTED
    }

    @SuppressLint("MissingPermission") // Only reached once hasPermission() is true.
    private fun reply(result: MethodChannel.Result) {
        // A complete listener also fires for a cancelled task, so every call gets its one reply.
        client.lastLocation.addOnCompleteListener { task ->
            if (task.isSuccessful) {
                result.success(task.result?.toMap())
            } else {
                result.error("LOCATION_UNAVAILABLE", task.exception?.message, null)
            }
        }
    }

    private fun deny(result: MethodChannel.Result) =
        result.error("PERMISSION_DENIED", "Location permission is not granted", null)

    private fun Location.toMap() = mapOf("latitude" to latitude, "longitude" to longitude)

    fun dispose() {
        channel.setMethodCallHandler(null)
    }

    companion object {
        private const val CHANNEL = "city.bikeshare/location"
        private const val REQUEST_CODE = 7301

        // Android 12+ ignores FINE unless COARSE is requested with it.
        private val PERMISSIONS = arrayOf(
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION,
        )
    }
}
