# Planly

Planly is a cross-platform task planner being built with Flutter for Android and iOS.

## Current features

- Create and delete personal tasks.
- Assign due dates and view tasks in a monthly calendar.
- Set local reminder notifications for scheduled tasks.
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

1. Generate and verify native Android and iOS projects.
2. Add recurring tasks and improve reminder management.
3. User accounts and shared lists.
4. Supabase Realtime synchronization with row-level security.

## Cost approach

The app is designed to use free development tools and local-first storage. Realtime sharing will use a free-tier backend initially, subject to provider limits. Store registration, publishing, and any usage beyond free service limits may cost money. No paid service should be enabled without approval.


## Local reminders

Planly can store a reminder time for a task and schedule a local notification on the device. Reminders are local to each device; they do not require a continuously running server.

The notification implementation uses `flutter_local_notifications`, `timezone`, and `flutter_local_timezone`. It requests notification permission on Android and iOS, schedules reminders in the device's time zone, restores future reminders when the app starts, and cancels reminders when a task is completed or deleted.

### Native project setup still required

The repository currently contains the Flutter Dart source. A GitHub Actions workflow named **Generate Android and iOS projects** can create the native `android/` and `ios/` folders and commit them to `main`. Open the repository's Actions tab, select that workflow, choose **Run workflow**, and wait for it to finish. The workflow runs dependency installation, analysis, and tests before committing the generated folders.

For Android scheduled notifications, ensure the app manifest includes the `RECEIVE_BOOT_COMPLETED` permission and the notification plugin's scheduled-notification receivers as documented by the package. Configure Android Gradle desugaring and the required Android Gradle Plugin version from the package's current setup guide.

For iOS, verify the notification delegate setup in the generated AppDelegate against the package's current iOS setup guide.

Package setup reference: https://pub.dev/packages/flutter_local_notifications
