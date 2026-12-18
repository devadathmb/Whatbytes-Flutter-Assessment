# Task Manager

A Flutter task manager with Firebase sign-in, real-time sync, priority-coloured task tiles, light/dark themes and due-time reminders.

## Features

- **Authentication:** email and password sign-up and sign-in with Firebase Auth.
- **Real-time tasks:** create, edit, complete and delete tasks, synced through Cloud Firestore (works offline and syncs when back online).
- **Due date and time:** every task has a date and a time, chosen with the native pickers.
- **Priority colours:** each tile has a gradient rising from the bottom edge in its priority colour (Low = blue, Medium = amber, High = red).
- **Completion animation:** ticking a task sweeps a green fill across the tile, and unticking sweeps it back out.
- **Swipeable tabs:** swipe between **All**, **Pending** and **Completed**, each with a live count badge.
- **Filtering and sorting:** toggle **L / M / H** priority chips (multi-select), clear them with one tap, and flip due-date order between earliest-first and latest-first.
- **Deleting:** delete a task from its tile or the edit screen and use **Undo** in the snackbar. **Delete completed** (in the ⋮ menu) clears all finished tasks after a confirmation.
- **Reminders:** local notifications **1 hour** and **10 minutes** before a task is due. They update automatically when a task is edited, completed or deleted.
- **Themes:** light, dark or system default (the default on first install), remembered between launches.

## Tech stack

| Area | Choice |
|---|---|
| Framework | Flutter (Material 3) |
| State management | Riverpod |
| Backend | Firebase Auth + Cloud Firestore |
| Notifications | `flutter_local_notifications` + `timezone` |
| Preferences | `shared_preferences` (theme mode) |
| Formatting | `intl` |

## Project structure

The app is organised by feature, with domain, data and presentation layers inside each.

```
lib/
├── main.dart
├── app.dart
├── core/
│   ├── errors/            # failures and exceptions
│   ├── notifications/     # NotificationService (schedules reminders)
│   ├── theme/             # AppTheme, theme mode provider
│   ├── utils/             # validators, dialogs, UI helpers
│   └── widgets/           # shared widgets (auth scaffold, theme button)
└── features/
    ├── auth/
    │   └── presentation/  # login, register, auth providers
    └── tasks/
        ├── domain/        # Task entity, repository contract, use cases
        ├── data/          # Firestore data source and repository
        └── presentation/  # list page, form page, cards, filter bar, providers
```

## Getting started

### Prerequisites

- Flutter SDK (stable channel) and a connected device or emulator
- A Firebase project with **Authentication (Email/Password)** and **Cloud Firestore** enabled

### Setup

```bash
git clone https://github.com/devadathmb/Whatbytes-Flutter-Assessment
cd Whatbytes-Flutter-Assessmen
flutter pub get
```

Connect the app to your Firebase project (skip this if `firebase_options.dart` and `google-services.json` are already in the repo):

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Then run it:

```bash
flutter run
```

### Firestore security rules

Lock the database down so each user can only reach their own tasks. If tasks are stored under `users/{uid}/tasks`, use rules like:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/tasks/{taskId} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

Adjust the path if your data source stores tasks elsewhere.

## Notifications (Android)

Reminders are scheduled on the device with `flutter_local_notifications`. In `android/app/src/main/AndroidManifest.xml`:

- Above `<application>`, add the `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED` and `VIBRATE` permissions.
- Inside `<application>`, add the plugin's `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver` receivers.

In `android/app/build.gradle.kts`, inside the existing `compileOptions` block, set `isCoreLibraryDesugaringEnabled = true`, and add this to `dependencies`:

```kotlin
coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
```

On first launch the app asks for notification permission and, on Android 14 and later, for the **Alarms & reminders** permission. Without exact-alarm permission, reminders still arrive but can be delayed by a few minutes.

On some phones (vivo, Xiaomi, OnePlus and others), also set the app's battery usage to unrestricted and enable autostart, or the system may block reminders in the background.

### How reminders work

The app watches the live task list and keeps the scheduled notifications in step with it. Each pending task with a future due time gets a reminder at 1 hour and at 10 minutes before. A task due in less than an hour only gets the 10-minute reminder, and one due in less than 10 minutes gets none. Completing or deleting a task cancels its reminders, and signing out cancels them all.

## Known limitations

- Reminders are **local to the device**. A device only schedules them after the app has run and synced the task. Server-driven push (for reminders when the app is closed everywhere) would need Firebase Cloud Messaging and a Cloud Function.
- Tasks created before due times were added are stored at midnight and show as 12:00 AM until edited.
- **Delete completed** asks for confirmation and has no undo.

## Screenshots

_Add screenshots of the task list (light and dark), the task form and the filter bar here._
