# BingeVault

**BingeVault** is an offline-first mobile app for planning and tracking binge-watching
(project area 4 – *Entertainment and Lifestyle*). Users keep a personal vault of series and
films, log watch sessions, and build "binge plans" that tell them exactly when they will
finish a show based on the time they actually have each day.

| Part | Technology |
|------|------------|
| Mobile app | Flutter / Dart, Provider (MVVM) |
| Backend API | Node.js + Express REST API, SQLite |
| Discovery data | TVmaze public API |

Repository layout:

```
backend/   Node.js REST API (auth, CRUD, delta sync)
mobile/    Flutter application
docs/      Report, diagrams, wireframes, screenshots and presentation
```
