# Worklio

Worklio is a Flutter task planner for Android and iOS. The app is designed around local-first storage: personal tasks are stored on the device in SQLite and do not require an account or subscription.

## Implemented app features

- Monthly calendar with date selection and daily task views.
- Create, edit, delete, search, filter and complete tasks.
- Due dates, multiple scheduled dates, recurrence, reminders, categories and priorities.
- Independent completion state for each scheduled date, including the participant who completed it.
- Optional task assignee and creator attribution.
- Separate shared projects and a whole-workspace sharing mode.
- Task detail screens with checklist steps, comments and activity history.
- Romanian and English interface selection.
- Local notifications.
- AdMob integration with the configured Android application ID and banner unit.

## Local data and collaboration

- Personal task data is stored locally in SQLite.
- Shared workspace updates are sent through a Cloudflare Workers / Durable Objects WebSocket relay.
- The relay forwards live updates between connected participants; it does **not** persist workspace snapshots.
- A participant joining while another participant is online can receive that participant's current snapshot. If every participant disconnects, there is no server-side history to restore from.
- The relay currently limits a room to 25 simultaneous connections. This is above the original 20-person target, but larger teams and 10,000-user scale have not been load-tested.
- Checklist steps, comments and activity entries for shared personal tasks are included in workspace snapshots. File attachments are not yet available as a user-facing upload/download feature and file bytes are not transferred between devices.

This is a no-required-account, local-first design. It does not depend on Supabase or Firebase for the current collaboration flow.

## Android build

The GitHub Actions workflow runs:

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
dart run flutter_launcher_icons
flutter build apk --release
```

The generated APK is uploaded as the `worklio-android-release` workflow artifact. The workflow also attempts an Android 16 emulator smoke test (install, launch and process check). A successful APK compilation alone does not prove every screen or collaboration scenario works on physical devices.

## iOS

The Flutter project includes an iOS target. Building a distributable iOS app requires macOS with Xcode and Apple signing credentials. Without those, the project can be built for development/simulator use but a signed IPA for installation or TestFlight cannot be provided.

## Development

Install the Flutter SDK and the Android or iOS development tools, then run:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Current limitations to validate before public release

- Collaboration is live relay only, without persistent server-side snapshots or offline conflict resolution.
- Simultaneous edits and reconnection behavior need multi-device testing.
- Attachments do not yet have a complete file picker, transfer and download flow.
- The 25-participant room limit and the 10,000-user overall target have not been load-tested.
- Legal documents must be completed with the publisher's verified company and contact information before public distribution.
