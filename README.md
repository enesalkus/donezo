# Donezo

Offline-first Flutter mobile application for managing compulsive checking habits.

Donezo is a Computer Science diploma project built for people who deal with OCD tendencies or everyday checking anxiety (such as repeatedly verifying locked doors, turned-off appliances, or closed windows before leaving home). Instead of acting as an unlimited photo archive that reinforces checking loops, the app combines one-time verification with gradually decreasing daily photo limits, passive NFC tag scanning, a short CBT worry journal, and local-only storage.

## Features

* **Onboarding:** A 3-slide first-launch walkthrough covering local photo verification, Healing Mode, and the SOS button. Can be skipped and only runs once.
* **Daily Routine & Vacation Mode:** Separate checklists for everyday departures and longer trips, with completion timestamps. Switching to Vacation Mode requires confirmation, clears active checks, pauses Healing Mode quotas and streak tracking, and suspends the 48-hour photo cleanup until you return.
* **Local Photo Evidence & 48-Hour Cleanup:** Takes verification photos directly into the app's private documents folder (`evidence_photos/`) instead of the device gallery. Photos show up as inline thumbnails with a full-screen zoom view (retake/remove), get deleted when a task is removed or reset, and expire automatically after 48 hours based on file timestamps.
* **Healing Mode & Trust Streak:** Sets a daily photo limit (1–15 photos/day, default 5) that resets every calendar day and drops weekly by a chosen step-down amount (1–5/week, default 1) down to zero. Skipping days without opening the app still increments the Trust Streak. Resetting today's quota or turning off Healing Mode requires a two-step confirmation with an elevated SOS button.
* **Passive NFC Verification (Android):** Tasks can be linked to physical NFC tags placed near doors or appliances. Tapping a linked tag marks the task as verified without opening a scan dialog and without using up the daily photo quota. Works in the foreground (`enableReaderMode` with `enableForegroundDispatch` fallback) as well as from cold launch or background via Android intent filters. Devices without NFC fall back to standard or photo-based checks.
* **CBT Worry Journal:** A 4-step form that records pre-writing anxiety (1–10), the trigger, the anxious thought, and post-writing anxiety (1–10) to show the change. Entries can be saved for tracking or released without saving.
* **Calming Center (SOS):** A floating SOS button opens a simple screen with a tap-to-start 4-4-4 breathing timer (4s inhale, 4s hold, 4s exhale).
* **Progress & Insights:** Shows Daily Routine completion, Healing Mode quota reduction, Trust Streak stats, and a 7-entry paired bar chart of before/after anxiety ratings. Built with standard Flutter widgets and no third-party charting packages.
* **Light & Dark Themes:** Material 3 theme (MindSafe palette) using low-glare backgrounds and muted teal/coral colors.

## Privacy & Storage

Donezo runs completely offline. There are no user accounts, remote servers, cloud sync, analytics, or local push notifications.

* Checklists and journal entries are stored locally in SQLite (`donezo_tracker.db`).
* Verification photos stay inside the private app sandbox (`com.donezo`) and never appear in the system gallery.
* App settings, quotas, and streak counters are stored in `SharedPreferences`.

## Tech Stack & Architecture

The codebase uses the **MVVM** pattern to keep UI widgets, `ChangeNotifier` providers, and local storage/hardware services separate.

| Layer | Technology |
| ----- | ----- |
| **Framework & Language** | Flutter (Material 3), Dart (`>=3.0.0 <4.0.0`) |
| **State Management** | `provider` (`MultiProvider`, `ChangeNotifier`, `Consumer`) |
| **Local Database** | SQLite via `sqflite` (schema v5, versioned migrations, 3 indexes, batch transactions) |
| **Desktop / Test DB** | `sqflite_common_ffi` (in-memory SQLite for automated tests) |
| **Storage & Media** | `shared_preferences`, `image_picker`, `path_provider`, `path`, `intl` |
| **Android NFC** | Custom Kotlin `MethodChannel` (`com.donezo/nfc`) using `android.nfc.NfcAdapter` (JVM 17) |
| **Charts** | Built-in Flutter widgets (no external charting libraries) |

### Technical Notes

* **Native Kotlin NFC instead of `nfc_manager`:** `nfc_manager` caused Gradle/AndroidX `compileSdk` conflicts during builds, so it was replaced with a native `NfcAdapter` implementation in `MainActivity.kt`. This also made cold-launch and foreground re-tap handling much more predictable.
* **No external chart packages:** The 7-entry anxiety trend chart is built with standard Flutter layout and animation widgets to keep dependencies minimal and widget tests reliable.

## Project Structure

```text
lib/
├── main.dart                     # App entry point, desktop FFI init, MultiProvider setup
├── constants/                    # Theme color tokens and shared strings
├── models/                       # CheckItem and JournalEntry models
├── services/
│   ├── database_helper.dart      # SQLite v5 singleton, migrations, indexes, batches
│   ├── preferences_service.dart  # SharedPreferences wrapper
│   ├── photo_service.dart        # Camera capture, private storage, 48h cleanup
│   └── nfc_service.dart          # MethodChannel ("com.donezo/nfc") listener
├── providers/                    # Theme, Checklist, Healing, and Journal providers
├── screens/                      # Onboarding, Home, Calming Center, Worry Journal, Insights
└── widgets/                      # Cards, dialogs, checklist tiles, floating SOS button

android/app/src/main/
├── AndroidManifest.xml           # Optional camera/NFC flags, singleTop, NFC intent filters
├── kotlin/com/donezo/MainActivity.kt
└── res/xml/nfc_tech_filter.xml
```

## Getting Started

### Requirements

* Flutter SDK (Dart `>=3.0.0 <4.0.0`)
* Java 17 and Android SDK (for Android builds and physical NFC testing)

### Run Locally

```bash
flutter pub get
flutter run
```

To build a debug APK:

```bash
flutter build apk --debug
```

## Testing

The project has **43 unit and widget tests** across **12 test suites**, running against in-memory SQLite (`sqflite_common_ffi`) and mocked `SharedPreferences`. Tests cover SQLite v1–v5 migrations and indexes, deterministic 48-hour photo cleanup, Healing Mode rollovers and Trust Streak logic, passive Android NFC verification, Vacation Mode isolation, onboarding, SOS breathing animations, Insights, and the CBT Worry Journal.

```bash
flutter analyze   # 0 errors, 0 warnings
flutter test
```

## Future Work

* **iOS NFC support:** Add a native CoreNFC bridge to match the Android tap-to-verify flow.
* **Localization:** Add support for additional languages beyond English.
* **Local export:** Optional encrypted local export for sharing Worry Journal or Healing Mode summaries with a therapist.
* **User study:** Run a structured usability survey or pilot study to evaluate long-term checking reduction.

## Project Info

Computer Science Diploma Project (Poznań, 2027)

* **Team:** Ayet Enes Alkus, Emre Duman, Gunes Ezgi Kus
* **Supervisor:** Dr. Paweł Płaczek
