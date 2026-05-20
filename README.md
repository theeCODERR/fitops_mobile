# FitOps Mobile

Native **Flutter** app (Android-first) for [FitOps](https://github.com/theeCODERR/GYM_Management) gym management — same Firebase backend as the web console.

## Design

- **Light, mobile-first UI** (indigo/violet gradient, Plus Jakarta Sans) — intentionally different from the web’s dark console.
- Bottom nav: **Home · Members · Billing · More** + drawer for full menu.

## Features

| Area | Mobile |
|------|--------|
| Dashboard | KPIs, expiring members, recent check-ins, quick actions |
| Members | List, search, filters, add, detail, check-in |
| Plans | CRUD |
| Billing | Invoice list, create, record payment |
| Attendance | Manual check-in, QR scan |
| Leads | Pipeline, stages |
| Classes | Weekly schedule |
| Staff | View team (provision login on web) |
| Reports | Revenue chart, membership stats |
| Modules | View enabled add-ons |
| Settings | Edit gym profile, sign out |
| Help / Learn / Report bug | FAQ, support message, guides |
| Member portal | Profile, invoices, QR check-in |

**Web-only:** Founder console, full POS/cafe/inventory UIs, staff auth provisioning, onboarding/register (use web for first-time gym setup).

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (SDK `>=3.5.0`)
- Android Studio / SDK for device builds
- Firebase project access (same as FitOps web)

## Run on Android

```bash
flutter pub get
flutter run
```

Release APK:

```bash
flutter build apk --release
```

Firebase is preconfigured for project `fitops-754ff` (same as the web app). Override with `--dart-define=FIREBASE_API_KEY=...` if needed.

Generate local `lib/firebase_options.dart` with [FlutterFire CLI](https://firebase.flutter.dev/docs/cli/) if you use a different Firebase project.

## Staff login

Use the same email/password as the web app. Optional **Gym ID** for staff tablets. Members use **Member portal** from the login screen (phone + password).

## Related repos

- **Web console:** [theeCODERR/GYM_Management](https://github.com/theeCODERR/GYM_Management) (`artifacts/fitops`)

## License

Proprietary — same terms as the FitOps product unless otherwise agreed.
