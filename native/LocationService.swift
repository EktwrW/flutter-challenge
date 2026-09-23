// iOS side of the `city.bikeshare/location` method channel.
//
// Registered from AppDelegate.application(_:didFinishLaunchingWithOptions:).

import CoreLocation
import Flutter

final class LocationService: NSObject {

    private static let channelName = "city.bikeshare/location"

    private let manager = CLLocationManager()
    private let channel: FlutterMethodChannel
    private var pending: FlutterResult?

    init(messenger: FlutterBinaryMessenger) {
        channel = FlutterMethodChannel(name: LocationService.channelName, binaryMessenger: messenger)
        super.init()
        manager.delegate = self
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else { return }
            switch call.method {
            case "getLocation":
                self.getLocation(result: result)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    private func getLocation(result: @escaping FlutterResult) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            reply(result)
        case .notDetermined:
            // Resolved in locationManagerDidChangeAuthorization once the rider answers the prompt.
            pending = result
            manager.requestWhenInUseAuthorization()
        default:
            result(
                FlutterError(
                    code: "PERMISSION_DENIED",
                    message: "Location permission is not granted",
                    details: nil
                )
            )
        }
    }

    private func reply(_ result: @escaping FlutterResult) {
        guard let fix = manager.location else {
            result(nil)
            return
        }
        result([
            "latitude": fix.coordinate.latitude,
            "longitude": fix.coordinate.longitude,
        ])
    }
}

extension LocationService: CLLocationManagerDelegate {

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard let result = pending else { return }
        pending = nil

        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            reply(result)
        case .notDetermined:
            // Still undecided: the prompt is on screen. Put it back and wait for the next callback.
            pending = result
        default:
            result(
                FlutterError(
                    code: "PERMISSION_DENIED",
                    message: "Location permission is not granted",
                    details: nil
                )
            )
        }
    }
}
