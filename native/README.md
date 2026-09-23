# Platform channel — `city.bikeshare/location`

The two files here are the iOS and Android implementations behind
`lib/services/location_service.dart`. They are the code that runs on a rider's phone.

They are mirrored into this folder rather than sitting in `ios/` and `android/` because this
checkout is the Dart half of the app: there is no Xcode project or Gradle build here, and
`flutter test` never compiles them. That is deliberate — the exercise runs with no simulator or
emulator anywhere.

**They are still part of the codebase and still in scope.** Read them, and if you change them,
commit the change like any other. A diff is reviewed as a diff; it does not need to compile here.

## Contract

| | |
|---|---|
| Channel | `city.bikeshare/location` |
| Method | `getLocation`, no arguments |
| Success | `{"latitude": Double, "longitude": Double}`, or `null` when the platform has no fix |
| Failure | `PlatformException`; `PERMISSION_DENIED` when the rider has not granted location, `LOCATION_UNAVAILABLE` when the platform can't answer |

Every call gets exactly one reply on both platforms. If a call arrives while the permission prompt is
on screen, it waits and is answered together with the first one.

## Android wiring

`LocationService` needs the `Activity` to ask for the permission, and the answer comes back to the
activity, so `MainActivity` hands it on:

```kotlin
class MainActivity : FlutterActivity() {
    private var location: LocationService? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        location = LocationService(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        location?.onRequestPermissionsResult(requestCode)
    }
}
```

## Manifest and Info.plist

Both are already declared, and are not part of the exercise:

- `AndroidManifest.xml` — `<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />`
- `Info.plist` — `NSLocationWhenInUseUsageDescription`

One addition is needed when this lands in the Gradle project: Android 12+ ignores a request for
`ACCESS_FINE_LOCATION` unless `ACCESS_COARSE_LOCATION` is requested with it. `LocationService.kt`
requests both, so the manifest must declare `ACCESS_COARSE_LOCATION` too.
