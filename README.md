# StudyPro – Version 2 (Offline Android App)

StudyPro is an offline-first Flutter study planner. It does not require account creation, sign-in, or an internet connection for its core features. Tasks, notes, preferences, activity days, and completed focus-session counts are saved locally on the device using `shared_preferences`.

## Version 2 features
- Home dashboard with today's plan, task count, notes count, and study streak
- Focus timer with 15, 25, 45, and 60 minute presets, pause, and reset
- Study planner with task completion, due dates, and delete
- Notes with create, edit, and delete
- Progress page with task completion and focus-session totals
- Dark/light theme toggle (theme choice lasts for the current app run)
- Local persistence; no login or cloud account

## Run on Android
1. Install Flutter SDK and Android Studio with the Android SDK.
2. Extract this archive and open a terminal in the `StudyPro` folder.
3. Run `flutter create .` once to generate the Android platform folder if it is not included.
4. Run `flutter pub get`.
5. Connect an Android phone (USB debugging enabled) or start an emulator.
6. Run `flutter run`.

## Build an APK
Run `flutter build apk --release`. The APK will be created at `build/app/outputs/flutter-apk/app-release.apk`.

## Notes
- This archive contains Flutter source code, not a prebuilt APK.
- Data is stored locally and is not synced to another device. Clearing app storage or uninstalling the app can remove local data.
- Notifications are not included in this version; they can be added in a later release.
