# BingeVault

**Plan the binge. Track every episode – online or offline.**

BingeVault is an offline-first Flutter app for planning and tracking binge-watching
(CI6330 Coursework 2, project area 4 – *Entertainment and Lifestyle*). Users keep a vault of
series and films, log watch sessions with a mood, and create **binge plans** that turn
"90 minutes on Saturdays and Sundays" into a projected finish date. Everything works without a
connection and synchronises with a custom REST API when the device is back online.

| Part | Technology |
|------|------------|
| Mobile app | Flutter 3.50 / Dart 3.14, Material 3, Provider (MVVM), Hive CE |
| Backend API | Node.js 22, Express 5, SQLite (`node:sqlite`), JWT, bcrypt |
| Show data | TVmaze public API |

## Features

- 10 functional screens besides login/register: Dashboard, Vault list, Title detail, Title form,
  Discover, Binge planner, Plan form, Watch log, Session form, Settings + Sync Center
- Full CRUD for titles, watch sessions, binge plans and the user profile (GET/POST/PUT/DELETE)
- Offline-first: local writes, automatic push/pull sync, optimistic versioning (HTTP 409) with
  last-writer-wins conflict resolution and a visible conflict log
- TVmaze search with offline cache; posters cached on disk
- Custom components: ProgressRing and WeeklyBarChart (`CustomPainter`), RatingBar, MoodPicker,
  WeekdaySelector, EpisodeStepper, BingeCalendarStrip, app-wide sync banner
- Guest mode, light/dark theme, "work offline" switch for demonstrations

## Repository layout

```
backend/    Node.js REST API (auth, CRUD, delta sync) + 14 tests
mobile/     Flutter app + 25 tests
docs/       report (DOCX + PDF), presentation, demo video, diagrams, wireframes, screenshots, evidence
scripts/    build_release.sh
render.yaml Render deployment blueprint for the API
```

## Run the backend

Requires Node.js 22.13 or newer.

```bash
cd backend
npm install
npm run seed     # demo account: demo@bingevault.app / demo12345
npm start        # http://localhost:4000
npm test
```

Endpoints and error codes are documented in [backend/README.md](backend/README.md).

### Deploy the API (so the APK works on any phone)

1. Push this repository to GitHub.
2. On [Render](https://render.com) choose **New → Blueprint** and select the repository; `render.yaml`
   creates the `bingevault-api` web service and a random `JWT_SECRET`.
3. Note the service URL, e.g. `https://bingevault-api.onrender.com`.

The free Render plan has an ephemeral disk, so data is reset when the service restarts; the seed
script recreates the demo account on every start. Any Docker host works too (`backend/Dockerfile`).

## Run the app

Requires the Flutter SDK (3.50 stable) and Android SDK.

```bash
cd mobile
flutter pub get
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000   # Android emulator -> local API
```

The server address can also be changed inside the app (login screen → "Server" chip, or
Settings → Server address).

## Build the release APK

```bash
scripts/build_release.sh https://bingevault-api.onrender.com
```

Release signing reads `mobile/android/key.properties` (not committed). Without it the build falls
back to the debug key. Template:

```
storePassword=...
keyPassword=...
keyAlias=bingevault
storeFile=bingevault-upload.jks
```

## Documentation

- Technical report: [`docs/report/BingeVault_Technical_Report.pdf`](docs/report/BingeVault_Technical_Report.pdf)
  (editable `.docx` alongside)
- Presentation: [`docs/presentation/BingeVault_Presentation.pptx`](docs/presentation/BingeVault_Presentation.pptx)
- Demo walkthrough video: [`docs/demo/BingeVault_demo_walkthrough.mp4`](docs/demo/BingeVault_demo_walkthrough.mp4)
- Diagrams, wireframes, screenshots and test evidence: [`docs/`](docs)

Show data is provided by [TVmaze](https://www.tvmaze.com/api) (CC BY-SA).
