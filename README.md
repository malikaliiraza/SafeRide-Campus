# SafeRide Campus

> **v0.8.0** (December 2026). A Flutter app for safe university transport in Pakistan: the transport office posts delay alerts and notices that students see in an in-app feed with unread counts; it predicts campus-bus delays before students leave home, tracks the trip live on GPS, shows the bus on a live map, alerts parents the moment their child arrives safely, keeps the semester bus fee record and digital bus pass on the phone, and works offline with a QR ticket when there is no signal. The transport office now manages its buses, drivers and students from an admin dashboard on the same phone, and the driver marks who boarded each route — by tapping the list or scanning the student's pass QR — from driver mode. A big red SOS button on the home screen raises an emergency alert with the reason, route and the phone's GPS position — or "Location unavailable" when GPS fails — and the alert stays active on the home screen until it is resolved or cancelled.

## What is built now — v0.8.0

- **Announcements and delay alerts:** the transport office posts announcements from the admin dashboard — the megaphone action opens a form for the title, message, type (General notice, Delay alert, Route change, Urgent alert) and route (one route, or all routes). Students see them in an "Announcements" feed from the home screen, newest first, with a coloured chip per type, the route when one was picked, and a relative time ("Just now", "5m ago", "Yesterday"). Unread announcements show a bold title with an amber dot, and the home screen's Announcements card shows the unread count with the latest headline ("2 unread — latest: …"). Tapping an announcement marks it read and expands its full text; "Mark all read" clears the rest; each announcement can be deleted after a confirmation. On the first run the feed is seeded with exactly two clearly labelled samples — a sample delay alert for a sample route and a sample general notice — so the feed is not empty before the office posts anything. Everything is on this device only: the office posts on this phone and students read them here. Sending announcements to students' own phones needs a backend and is roadmap, not built yet.

**What makes it different:** most bus apps show a live map. SafeRide Campus is built for Pakistani universities, where campus buses run on fixed routes, mobile signal drops on the road, and parents worry until their child is home. It predicts the delay, not just the location — from trips actually recorded on the phone — and it keeps working offline: the ticket is a QR code stored on the phone, the conductor can scan and validate it with no network, and the safe-arrival alert fires as a notification on the phone.

## What is built now — v0.7.0

- **Live map tracking:** "Live map" on the home screen opens an OpenStreetMap map (flutter_map) showing the phone's own GPS position, labelled "You — on the bus", with the trail of real GPS fixes collected while the screen is open drawn as a line with dot markers. Zoom in/out buttons, a "Centre on me" button and a follow-me toggle sit on the map. The home screen's Live map card shows the GPS status live (available/unavailable) — it only checks, it never asks for permission, so opening the home screen does not pop a location prompt. Honest scope, stated on the screen: the map shows this phone's GPS because the phone is on the bus — there is no backend tracking other buses, and sharing the bus location with parents is still on the roadmap. Recorded trips store no coordinates, so the path is the live trail of this session's real fixes only; it starts empty and is never seeded. When there is no GPS fix the map does not render at all — the screen shows "Location unavailable — turn on location to see your bus on the map" with a Try again button instead.

## What is built now — v0.6.0

- **SOS emergency button:** a big red "SOS — Emergency" button sits near the top of the home screen. Tapping it opens a confirm sheet — the student picks what is happening (Accident, Bus breakdown, Medical, Harassment, Other), optionally a route and a name, and sends. The phone's GPS position is captured best-effort at that moment: when GPS is unavailable the alert still goes out, with "Location unavailable" shown honestly instead of an invented position, and the SOS is never left waiting on a GPS fix (it gives up after 10 seconds). While an alert is active the SOS screen shows it with its reason, route, time, location and elapsed time, plus Cancel (which asks first, for false alarms) and Resolve (help arrived); a red "SOS alert active — tap to view" banner sits at the top of the home screen until the alert is closed. Below is the full alert history, newest first, with Active / Resolved / Cancelled chips. Only one alert can be active at a time — raising another SOS while one is open returns the existing alert instead of a duplicate. The alert is recorded on this device and shown as a local notification on this phone (new `saferide_sos` channel, high importance). Sending it to the university or a parent's own phone needs a backend — that is roadmap, not built yet, and the screen says so.

## What is built now — v0.5.0

- **Driver mode with QR boarding attendance:** "Driver mode" on the home screen opens the driver's screen — it shows today's date and a live "X of Y boarded" summary, a route picker, and the students the transport office recorded for that route (name, student ID, semester fee paid/unpaid). The driver taps a row to mark a student boarded — the row turns into a green check with the boarding time — and taps a boarded row again to remove the record after a confirmation, so a mistaken tap can be undone. The "Scan pass QR" button reads the student's pass QR with the camera (or the student ID / pass serial typed by hand) and marks them boarded when the code matches a student recorded on this device — by student ID, or by the pass serial when the office recorded one on the student (an optional "Pass serial" field in the Transport office student form). A code that matches nobody marks nobody and says so honestly: "Not recognised — mark the student manually from the list." One student can only be boarded once per route per day — scanning or tapping again shows the existing boarding instead of a duplicate. When the office has recorded no students for a route, the screen says so and points at the Transport office dashboard instead of inventing a list. The home screen's Driver mode card shows a live count of students boarded today. Attendance is recorded on this device only — there is no driver login yet (anyone holding the phone can open driver mode) and no sync to another phone; both are roadmap, not built yet.

## What is built now — v0.4.0

- **Admin dashboard for the transport office:** "Transport office" on the home screen opens the dashboard. It shows live counts of buses, drivers, students and routes, and three tabs — Buses, Drivers, Students — where the office adds, edits and deletes its own records: a bus (plate number, capacity, route, active/inactive), a driver (name, phone, licence number, assigned bus), a student (name, student ID, phone, route, semester fee paid or unpaid). Below the tabs, a read-only Routes section shows each route with its student count and departure time. The lists start empty — the app never bundles real buses, drivers or students — and every record stays on this device, with no account or backend. Multi-device sync and role-based login for office staff are roadmap, not built yet.
- **Routes are still the app's sample routes for now:** the dashboard says so honestly — custom routes the office can define itself are coming soon.

## What is built now — v0.3.0

- **Semester bus fee + digital bus pass:** "My bus pass" on the home screen opens the student's pass. Set it up once — name, student ID, route, semester (Fall/Spring/Summer is suggested from the date), and the semester fee, which starts at a sample Rs. 12,000 because the university sets the real fee — then record the fee as paid (cash at the transport office, bank transfer, JazzCash or EasyPaisa) and the pass becomes active for one semester (180 days) from the payment date, with the validity dates and days left shown on the pass. The pass is a QR code of its serial, so a conductor can check it with no network, and the fee record lives only on the phone — no account or backend. Recording a payment here does not move money; the student pays the university first and records it here.
- **Custom launcher icon, matching the theme:** the default Flutter icon is gone. The new icon is a pearl bus front with a teal windshield on the app's deep teal (#0C4444), with an amber check badge for safe arrival. It is wired in as the Android launcher icon (all five mipmap densities), the web app icons (192/512, plus maskable versions with a full-bleed background and the artwork inside the safe zone) and the favicon. The web manifest now also carries the real app name ("SafeRide Campus"), the teal theme colour and a proper description instead of the Flutter template defaults. The display name was already "SafeRide Campus" in the Android manifest, verified in the built APK.
- **Android platform support:** the `android/` folder is now part of the repo, so the app can be built for Android from a fresh clone (`flutter build apk`). It uses the app's package name `com.malikaliiraza.saferide_campus`, the permissions the features need (fine/coarse location, camera, notifications), and the custom launcher icon above. The Gradle wrapper is pinned to the standard `services.gradle.org` distribution; the release build is signed with the debug keys for now, as in the template.
- **Delay predictor (heuristic, v0.2):** predicts each route's delay in minutes from its recent observed delays, weighted toward the most recent ones, with a confidence label. Since v0.2 the history comes from trips actually recorded on this device — when a trip ends, its delay is saved and the next prediction learns from it. Routes with no recorded trips yet still use the bundled sample history, clearly marked. A machine-learning model trained on traffic and weather is on the roadmap — the current predictor is a transparent heuristic, not AI.
- **Live GPS trip tracking:** the "Start trip" button opens a live screen that streams the phone's GPS (distance travelled, GPS fixes, elapsed time) and, on "I've arrived", records the trip — delay vs the scheduled departure, arrival time — and fires the parent alert. No destination coordinates are bundled, so arrival is marked by the student rather than a geofence around an invented place. If GPS is unavailable the trip is still recorded in manual mode.
- **Parent safe-arrival alerts:** when a trip ends with alerts on, the alert is composed, recorded locally, and shown as a real local notification on the phone (Android/iOS; on web it is composed and recorded in-app). Delivery to a parent's own phone over SMS/push needs a backend and parent consent, so it is roadmap, not built yet.
- **Offline QR ticket, end to end:** "Show my ticket" issues a ticket with a unique code and stores it on the phone; the conductor's "Scan ticket" screen reads the QR with the camera (or the code typed by hand) and validates it — valid, already used, or unknown — marking a valid ticket used so it cannot be scanned twice. No network needed. Cross-device validation needs a shared backend and is roadmap.
- **Home screen:** sample routes with predicted-delay chips (marked when the prediction comes from recorded trips), ticket view, live-trip start, ticket scan, alerts toggle, bus pass card with the pass status, driver mode card with the day's boarding count, and a count of trips recorded on this device. Sample data only — no real university timetable is bundled.

## Roadmap

- Announcements delivered to students' own phones (needs a backend).
- Live bus location shared with parents (needs a backend feed).
- SOS alerts delivered to the transport office and parents' own phones (needs a backend).
- Delay predictor v2 — learned model using time of day, weekday, and weather.
- Real parent alerts via SMS/push, with opt-in consent per student.
- Cross-device ticket validation through a shared backend.
- University onboarding: real timetables per campus, starting with universities in Punjab.
- Urdu interface alongside English.

## Architecture

Clean Architecture, feature-first, following the Flutter playbook: `lib/core` holds the theme and constants; each feature under `lib/features/<feature>/` separates data (models, repositories), domain (predictor, alert service), and presentation (screens). State is `ChangeNotifier` + `provider`, the same approach as the author's Hisaab Kitaab app. Pure logic (delay math, geography, ticket validation, trip history) is unit-tested; plugin calls (GPS, notifications, camera) degrade gracefully when unavailable.

## Run it

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Requires Flutter 3.x and Dart 3.x. No account, backend, or API key is needed — everything runs on the device with sample data. On a phone, location permission is requested when a trip starts and notification permission when the app starts.

## License

MIT — see [LICENSE](LICENSE).
