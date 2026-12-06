# Planly

Planly is a cross-platform task planner being built with Flutter for Android and iOS.

## Current features

- Create and delete personal tasks.
- Mark tasks as complete.
- Save tasks locally in SQLite so they remain after the app is closed.
- Track daily completion progress.
- Material 3 interface.

## Technology

- Flutter / Dart
- SQLite via `sqflite`
- GitHub for source control and collaboration

## Getting started

Install the Flutter SDK and the Android or iOS development tools, then run:

```bash
flutter create . --platforms=android,ios
flutter pub get
flutter analyze
flutter test
flutter run
```

For iOS builds and App Store distribution, a Mac with Xcode is required. Android development can be done on Windows, macOS, or Linux.

## Planned next steps

1. Calendar view and task due dates.
2. Local notifications and recurring tasks.
3. User accounts and shared lists.
4. Supabase Realtime synchronization with row-level security.

## Cost approach

The app is designed to use free development tools and local-first storage. Realtime sharing will use a free-tier backend initially, subject to provider limits. Store registration, publishing, and any usage beyond free service limits may cost money. No paid service should be enabled without approval.
