# Architecture

## Shape

- **`DockController`** (a `ChangeNotifier`) is the single source of dock state for both screens. The app owns
  it (`main.dart`). Screens rebuild through `AnimatedBuilder`, and each one balances `listen()` with
  `stopListening()` for the pushed-updates stream.
- **`ApiClient`** (HTTP plus the pushed stream) and **`LocationService`** (a method channel) are injected.
  Tests replace both with `test/fakes.dart`, so nothing needs a device or the network.
- **`native/`** holds the Kotlin and Swift sides of `city.bikeshare/location`; the contract is in
  `native/README.md`.

## Decisions

| Problem | Decision |
|---|---|
| Hold shown ≠ hold applied (#1) | One source: `Config.holdMinutes`. The drifted `DockController.holdMinutes = 20` is gone. No client path sent 20; the only divergence was unparseable input sent as `0`. |
| Hold validation (#2) | `parseHoldMinutes` accepts whole minutes in `holdMin..holdMax` only, parsing with radix 10 (without it `0x10` reads as 16). No `digitsOnly` formatter: it would turn `1.5` into `15`. The controller rejects bad values too. |
| Double reservation (#3) | A per-dock in-flight set: the button is disabled and repeats return `inFlight`. The local +1 applies only if the row is the same object as before the round trip (`identical`); if a push or refresh replaced it, the server's view wins. `reserve` returns a `ReservationOutcome` that the screen turns into a message. |
| Android shows no docks (#4) | The list never waits for location: docks are notified first, and location is best effort (10 s timeout). Android asks for FINE + COARSE at runtime and replies `PERMISSION_DENIED` per the contract. On both platforms every call gets exactly one reply. |
| Lifecycle (#5) | The stream is ref-counted per screen and released with the last one. `notifyListeners` is a no-op after `dispose`. The controller disposes only a client it created. The `ScaffoldMessenger` is taken before the await, so an outcome still reaches a rider who left the screen. The list refreshes when the app resumes. |
| Failures (#5) | An error view with retry, a banner over stale docks, and an empty state. Timeouts: fetch 15 s, reserve 30 s. A reservation timeout is `unconfirmed`, not `failed`: the rider is told to check, and the list refreshes. Only `Exception` is caught, so programming errors surface. |
| Scale (#16) | `ListView.builder`. Station pressure in O(n) and sort in O(n log n) with a stable tie-break (station, bay). Memoized on the identity of the `docks` list, so frames without new data do no sorting. |
| Toolchain (#7) | Flutter 3.47.5 / Dart 3.13: the template's lockfile pins exactly what that SDK ships. CI runs analyze and test on every PR. |

## Trade-offs

- **`ChangeNotifier`, not a state-management package.** Two screens share one object, and no dependencies
  were added. It also keeps the original public API (paths, class names, constructors, widget keys) for any
  test written against it. Every API change is additive: `reserve` returns a value, and `reserving` became a
  getter.
- **Optimistic +1 vs server authority.** The +1 never double-counts. If a refresh races the POST, the count
  can read one low until the next push corrects it; that is the safe direction.
- **A reservation timeout (30 s) is longer than the fetch timeout (15 s),** because only the reservation's
  outcome is ambiguous when it times out.
- **Late notifications are dropped after `dispose`** on purpose: loads and reservations outlive screens.

## Deliberately not done

- **Feature-first restructure.** There are eight files and one feature. Moving them changes every import,
  including those of tests we cannot see, for no behavioural gain. When a second feature arrives, the target
  is `lib/core/` (config, HTTP) plus `lib/features/docks/{data,domain,presentation}/` and
  `lib/features/location/`, done as a single move-only PR.
- **An idempotency key on `POST /reservations`.** It would make a retry after a timeout safe, but it needs
  the API. Until then a timeout is reported as unconfirmed rather than retried.
- **Versioned pushes.** A slow fetch can still overwrite a newer push. Fixing it needs a version or timestamp
  per dock from the API.
- **Distance ordering.** The README says the list is ordered by distance, but `Dock` has no coordinates; the
  code orders by station pressure and keeps the location for when the API provides them.
- **Server-side paging.** `Config.pageSize` stays unused: `GET /docks` has no paging contract, and a few
  hundred docks is a small payload once rows are built lazily.
- **One-shot location fixes** (`requestLocation` on iOS, `getCurrentLocation` on Android) for when no cached
  fix exists. `null` is valid per the contract, and nothing uses the position yet.
- **The `ACCESS_COARSE_LOCATION` manifest entry.** It lives outside this checkout, so it is documented in
  `native/README.md`.
- **Golden tests.** Rendering differs between macOS and a Linux CI, which would turn `flutter test` red on the
  reviewer's machine.

## Next

1. Idempotency key plus versioned pushes, agreed with the API team.
2. Coordinates on `Dock` to enable distance ordering, then paging if payloads grow.
3. The feature-first move, once a second feature lands.
4. Device tests for the location channel on both platforms: the fresh-install path, permission denied, and
   "don't ask again".
