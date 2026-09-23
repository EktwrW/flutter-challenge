// iOS side of the `city.bikeshare/location` method channel.
//
// Registered from AppDelegate.application(_:didFinishLaunchingWithOptions:).

import CoreLocation
import Flutter

final class LocationService: NSObject {

    private static let channelName = "city.bikeshare/location"

    private let manager = CLLocationManager()
    private let channel: FlutterMethodChannel
    // Calls waiting for the rider to answer the permission prompt.
    private var pending: [FlutterResult] = []

    init(messenger: FlutterBinaryMessenger) {
        channel = FlutterMethodChannel(name: LocationService.channelName, binaryMessenger: messenger)
        super.init()
        manager.delegate = self
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self else {
                result(FlutterError(code: "LOCATION_UNAVAILABLE", message: "Location service was released", details: nil))
                return
            }
            switch call.method {
            case "getLocation":
                self.getLocation(result: result)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    private func getLocation(result: @escaping FlutterResult) {
        guard manager.authorizationStatus == .notDetermined else {
            answer(result)
            return
        }
        // Answered in locationManagerDidChangeAuthorization once the rider responds to the prompt.
        pending.append(result)
        manager.requestWhenInUseAuthorization()
    }

    private func answer(_ result: FlutterResult) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            reply(result)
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

    private func reply(_ result: FlutterResult) {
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
        // Still undecided while the prompt is on screen: wait for the next callback.
        guard manager.authorizationStatus != .notDetermined else { return }
        let waiting = pending
        pending.removeAll()
        for result in waiting {
            answer(result)
        }
    }
}
