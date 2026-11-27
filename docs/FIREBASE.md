# Optional Firebase telemetry

The offline demo defaults to disabled analytics and error reporting. No Firebase
credentials or generated `firebase_options.dart` are included. The entry point
initializes Flutter bindings, then awaits optional Firebase initialization before
accessing Analytics or Crashlytics instances. Failure falls back to disabled
services. Tests inject fakes; they do not prove delivery to Firebase.

The official packages are pinned together to `firebase_core 4.0.0`,
`firebase_analytics 12.0.0`, and `firebase_crashlytics 5.0.0` to match this
project's Kotlin 2.1 toolchain. Newer Analytics packages resolved to Kotlin 2.4
metadata and failed the Android build. Upgrade the FlutterFire set and native
toolchain together, rather than silently allowing incompatible SDK updates.

## Real configuration later

1. Register the real Android/iOS apps in a Firebase project and enable Analytics.
2. Follow the official FlutterFire setup for the chosen platforms. Supply the
   project's real Android `google-services.json` / Apple `GoogleService-Info.plist`
   and configure the Google Services and Crashlytics build plugins/symbol upload
   steps. These native setup steps are deliberately not enabled unconditionally:
   the unconfigured demo must build without configuration files. Apple deployment
   target is iOS 15, required by the resolved Firebase SDK.
3. Enable Dart initialization with `--dart-define=FIREBASE_ENABLED=true`.
   `initializeTelemetry(options: realOptions)` also accepts real `FirebaseOptions`
   when explicit options are needed (for example web). Do not use placeholder
   credentials. The composition root is the only place that needs those options.
4. Verify Analytics DebugView and Crashlytics delivery on a configured device,
   including symbolication. Neither has been verified in this repository.

Native collection defaults are disabled. Successful optional initialization
explicitly enables collection. This build switch is not a user consent system;
Firebase SDK collection preferences can persist across launches, so a production
consent/opt-out flow would need explicit SDK collection management.

## Event semantics and privacy

| Event | Successful dispatch point | Parameters |
| --- | --- | --- |
| `product_view` | Accepted details response, once per product per details Cubit | `product_id` |
| `product_search` | Accepted page-one response for a nonblank search, including empty results | `result_count` (page-one count, not full catalog count) |
| `favorite_add`, `favorite_remove` | Actual membership change after persistence succeeds | `product_id` |
| `cart_add` | Persisted add or quantity increment | `product_id`, `quantity` (added amount: 1) |
| `notification_received` | Local demo inbox ingestion once per app instance | `notification_id`, `notification_type` |
| `notification_open` | Accepted inbox card / preview-action navigation | `notification_id`, `notification_type` |
| `login` | Successful persisted demo login | `method=demo` |
| `logout` | Successful persisted session removal | none |

`notification_open` is a reserved mobile Firebase Analytics event. The internal
event name remains `notification_open`; only `FirebaseAnalyticsService` maps it
to the approved custom Firebase event name `demo_notification_open`. Parameters
are forwarded unchanged. Other event names and disabled/fake implementations
retain the internal contract. Tests verify this adapter mapping, not live delivery.
See the official event naming rules:
https://support.google.com/analytics/answer/13316687?hl=en

Local inbox ingestion is not a Firebase Messaging delivery. Restores, failed
operations, stale responses, pagination and widget rebuilds do not manufacture
business events. Repeated intentional searches/actions can create new events.
Search text, email, password, user profiles and notification bodies are not sent.
No user ID or custom crash keys are set. Crash reporting includes uncaught errors
and stacks; do not put sensitive values in exception messages.

Analytics dispatch is fire-and-forget with synchronous/asynchronous error
isolation. It is best effort, not a durable queue or a guarantee of delivery on
process termination. Crash handlers retain existing framework logging and the
previous asynchronous handled/unhandled decision. They report main-isolate
uncaught errors; worker isolates require their own forwarding if introduced.

Official references:
- https://firebase.google.com/docs/flutter/setup
- https://firebase.google.com/docs/analytics/flutter/events
- https://firebase.google.com/docs/crashlytics/flutter/get-started
