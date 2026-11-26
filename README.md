# Job Site Crew

A small Flutter app for Android that shows who is on a job site: sign in, browse and search the crew, and open each worker's details. It pulls live data from a REST API.

I built it as a working sample of the kind of small app clients ask for: login and signup, a list screen, a details page, and a REST API connection, with clean, commented code.

**Try it:** download `jobsite-crew.apk` from the [latest release](../../releases/latest) and sign in with the demo account
`emilys` / `emilyspass`, or tap **Use demo account** on the sign-in screen.

## Screenshots

<p>
<img src="docs/screenshots/crew_login.png" width="250" alt="Sign in">
<img src="docs/screenshots/crew_list.png" width="250" alt="Crew list with search">
<img src="docs/screenshots/crew_detail.png" width="250" alt="Worker details">
</p>

Rendered by CI from the real app and the DummyJSON demo API (`tool/screenshots`).

## Features

- **Sign in and sign up** with form validation, a show/hide password toggle and friendly error messages
- **Crew list** with search (debounced while you type), infinite scroll, pull to refresh, and loading, empty and error states
- **Worker details** that appear immediately from the list, then refresh from the API; tap to copy a phone number or email
- **Error handling everywhere:** no connection, timeouts, wrong password and server errors all show a plain-English message with a retry option
- **Job-site theme:** dark charcoal with safety orange

## How it's built

```
lib/
  main.dart                   App entry; creates one ApiClient and passes it down
  theme.dart                  Colors and Material 3 theme
  api/api_client.dart         All REST calls, auth token, error handling
  models/worker.dart          Data model with safe JSON parsing
  screens/
    login_screen.dart
    signup_screen.dart
    crew_list_screen.dart     Search, paging, refresh
    worker_detail_screen.dart
  widgets/common.dart         Avatar, message view, form validators
test/                         Unit tests for the model and API client
```

- **Flutter + Dart** with the `http` package and no heavy frameworks, so it's easy for anyone to pick up.
- **One API client.** Every network call goes through `ApiClient`, which turns any failure into a single `ApiException` that the screens can show. To switch to a real backend, change `baseUrl`; the screens stay the same.
- **Bearer-token auth.** The token from sign-in is sent on every later request.
- **No stale results.** Each search tags its request, so a slow old response can't overwrite newer results.
- **Tested.** Unit tests use a mock HTTP client, so they run offline and don't touch the real server.
- **CI.** Every push to `main` runs `flutter analyze`, the tests and a release build, then publishes the APK to Releases (see `.github/workflows/build.yml`).

The backend is [DummyJSON](https://dummyjson.com), a free public test API. It accepts signups but doesn't save them, so use the demo account to sign in.

## Run it yourself

```bash
flutter create --platforms=android .   # generates the android/ folder
flutter pub get
flutter test
flutter run
```

---

© 2026 Abel Rios / Habex Studios. All rights reserved. This code is shared so people can review my work. It's not licensed for reuse.
