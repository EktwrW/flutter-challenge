// Android side of the `city.bikeshare/location` method channel.
//
// Registered from MainActivity.configureFlutterEngine().

package city.bikeshare.app

import android.annotation.SuppressLint
import android.content.Context
import com.google.android.gms.location.FusedLocationProviderClient
import com.google.android.gms.location.LocationServices
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class LocationService(context: Context, messenger: BinaryMessenger) {

    private val client: FusedLocationProviderClient =
        LocationServices.getFusedLocationProviderClient(context)

    private val channel = MethodChannel(messenger, CHANNEL).apply {
        setMethodCallHandler { call, result -> onMethodCall(call, result) }
    }

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getLocation" -> getLocation(result)
            else -> result.notImplemented()
        }
    }

    // ACCESS_FINE_LOCATION is declared in AndroidManifest.xml.
    @SuppressLint("MissingPermission")
    private fun getLocation(result: MethodChannel.Result) {
        client.lastLocation
            .addOnSuccessListener { location ->
                if (location == null) {
                    result.success(null)
                } else {
                    result.success(
                        mapOf(
                            "latitude" to location.latitude,
                            "longitude" to location.longitude,
                        )
                    )
                }
            }
            .addOnFailureListener { error ->
                result.error("LOCATION_UNAVAILABLE", error.message, null)
            }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }

    companion object {
        private const val CHANNEL = "city.bikeshare/location"
    }
}
