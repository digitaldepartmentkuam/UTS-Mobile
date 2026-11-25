# UTS-Mobile: working notes for Claude

## Branch and git rules (feature/notification-mobile)
- Work on `feature/notification-mobile` only. It was cut from `feature/mobile-auth` (not from `main`/`master`).
- Do **not** pull, fetch, merge, rebase, open PRs or run any other GitHub/remote action unless the user explicitly asks. Pushing has its own rules below.
- Do not commit unless the user asks.
- Never commit secrets: `google-services.json`, `GoogleService-Info.plist` and Firebase service-account JSON stay out of git (see `.gitignore`).

### Pushing (only when the user explicitly asks)
- Push **only** this branch, with an explicit name and upstream: `git push -u origin feature/notification-mobile`.
  Never a bare `git push` / `git push origin`, and never `--all`, `--mirror`, `--tags`, `--force` or `--force-with-lease`.
- **Never** push to, merge into, rebase onto, reset or otherwise modify `main`, `master` or any other existing branch, local or remote.
  Never delete a remote branch. Do not open or merge a pull request unless the user asks.
- Before pushing, confirm: `git branch --show-current` is `feature/notification-mobile`, `git remote -v` points at the expected repository,
  and record the remote `main`/`master` commits (`git ls-remote origin refs/heads/main refs/heads/master`).
  After pushing, confirm they are unchanged and that `refs/heads/feature/notification-mobile` exists.
- Commit only files that belong to the change (never other people's uncommitted work, never secrets); stage them by name, not `git add -A`.

## App id
- Android `applicationId`/`namespace` (`android/app/build.gradle.kts`, Kotlin package `kz.kuam.uts.mobile`) and the iOS bundle id
  (`PRODUCT_BUNDLE_IDENTIFIER`, tests `kz.kuam.uts.mobile.RunnerTests`) are **`kz.kuam.uts.mobile`**. Keep them identical.
- Firebase apps (Android and iOS), the Apple App ID and the Play Console app must be registered with exactly this id.
  It must not change after the first store upload. (macOS/Linux still carry the Flutter template ids; they are not part of the mobile app.)

## Mobile notifications: design (agreed with the user)
The server (UTS-MS `UTS.MS-Notifications`, same branch name) owns the inbox, the preferences and the delivery engine.
The app is only a client of it. **Do not duplicate server rules in the app** (muting, quiet hours, digest, emergency override are enforced server-side).

Flow:
1. A backend service reports an event; notifications-api stores one inbox row per recipient (unless the section is muted).
2. The dispatcher delivers it live to the web bell and as a push, per the account's preferences.
3. New: the app registers its Firebase (FCM) token for the signed-in account (`/api/notifications/push/device`); the server pushes to it through FCM for **both Android and iOS** (iOS goes FCM → APNs; APNs key is uploaded to Firebase once).
4. The app shows an inbox (read / read-all / confirm / badge) and a settings screen that mirrors the web one (13 sections, push mode, quiet hours), all via `/api/notifications` and `/api/notifications/prefs`.

Rules for app code (`lib/features/notifications`, domain/data/application/presentation):
- All HTTP goes through the shared `ApiHandler`. No new Dio/cookie logic.
- Language: the app's Kazakh code is `kk`, the server expects `kz`. Always map when sending `lang`.
- "Account" section is unmutable (server returns it in `Unmutable`). Never allow muting it.
- Push tap only **navigates**. Never trust push content: re-fetch from the server; actions (read/confirm) always go through the API.
- Links are web paths (`/home/...`). Open a screen only for known paths; unknown paths may open in the browser **only if the host is `uts.kuam.kz`** (`AppConfig.apiBaseUrl` host); otherwise ignore.
- Firebase must be optional at runtime: if the platform config files are missing, the app must still start and every other feature must work (notifications simply stay off).
- Every Firebase call is time-bounded (`FirebasePushGateway`): a hanging call must never block the app. On a timeout push stays off.
- When notifications are blocked in the system settings, offer «Открыть настройки» and re-check the permission when the app resumes (`PushController.refreshPermission`).
- On logout: unregister the device token **before** the session ends, then clear the notification caches (`invalidateUserSessionCache`).
- Add every new user-facing string to `app_ru.arb`, `app_kk.arb`, `app_en.arb`; run `flutter gen-l10n`.
- Do not change schedule, attendance, profile or auth behaviour beyond the minimal hooks (logout, dashboard/profile entry points).

## Checks
`dart format lib test`, `flutter gen-l10n`, `flutter analyze`, `flutter test`.
After adding or upgrading a dependency with native code, also run `flutter build apk --debug`: a plugin can raise the required
Android compileSdk / AGP and break the build while Dart analysis and tests stay green (this happened with permission_handler 13).

## Security notes
- Endpoints are scoped to the caller; the app cannot send notifications.
- Lock-screen text shows the notice title/body (same as web push).
- Known gap: a remote sign-out from another device does not remove this phone's token until FCM rejects it or another user signs in on it.
