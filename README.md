# Donezo

**Offline-first mobile application for managing compulsive checking behaviors.**

Donezo is a cross-platform mobile application built with Flutter and Dart as a Computer Science diploma project. It helps individuals dealing with OCD tendencies or checking-related anxiety record routine safety tasks (locking doors, turning off appliances, closing windows) once and gradually reduce reliance on repetitive photo checks.

Unlike generic reminder or checklist apps that can turn into a new reassurance-seeking habit, Donezo pairs mindful one-time verification with progressive daily photo limits, passive physical NFC verification, a lightweight CBT worry journal, and strict on-device privacy.

---

## Core Features

- **Daily Routine & Vacation Mode Checklists**  
  Separate verification lists for everyday departures and extended trips. Checking an item records an exact timestamp. Switching to Vacation Mode pauses daily Healing Mode quotas, freezes streak tracking, and suspends 48-hour photo expiration so travel checks stay intact until return.

- **Private Local Photo Evidence & 48-Hour Auto-Cleanup**  
  Captures verification photos directly into the app's private documents directory (`evidence_photos/`) rather than the public device gallery. Photos include inline thumbnails and full-screen zoom, are removed immediately when a task is deleted or reset, and expire automatically after 48 hours based on file modification timestamps.

- **Healing Mode & Non-Punitive Trust Streak**  
  Enforces a user-configured daily photo quota (1–15 photos/day, default 5) that resets every calendar day and decreases weekly by a chosen step-down value (1–5 photos/week, default 1) down to zero. Days spent without opening the app still count toward the Trust Streak, treating reduced checking as positive progress. Destructive resets require two-step confirmation with an elevated SOS shortcut.

- **Passive Physical NFC Verification (Android)**  
  Tasks can be linked to physical NFC tags placed near household checkpoints. Tapping a linked tag verifies the task automatically without opening a manual scan dialog or consuming the daily photo quota. Supports foreground taps (`enableReaderMode` with `enableForegroundDispatch` fallback) as well as cold launches and background resumes via Android intent filters.

- **CBT Worry Journal**  
  A 4-step reflection flow capturing pre-writing anxiety (1–10), the trigger, the anxious thought, and post-writing anxiety (1–10). Users can either save entries for trend tracking or choose **Release Without Saving** to avoid record-keeping pressure.

- **Calming Center (Floating SOS)**  
  An always-accessible floating SOS button opens a distraction-free screen with a user-initiated 4-4-4 guided breathing animation (`4s` inhale, `4s` hold, `4s` exhale).

- **Progress & Insights Dashboard**  
  Displays Daily Routine completion, Healing Mode quota reduction, Trust Streak metrics, and a 7-entry paired vertical bar chart of before/after anxiety ratings—built entirely with native Flutter widgets and no third-party charting packages.

- **MindSafe Light & Dark Themes**  
  Material 3 theme system using low-glare neutral surfaces and muted teal/coral palettes designed to reduce visual tension during stressful routines.

---

## Privacy & Offline-First Design

Donezo operates 100% locally with no backend servers, user accounts, cloud synchronization, or third-party analytics:

- Structured checklists and journal reflections live in a local SQLite database (`donezo_tracker.db`).
- Evidence photographs stay isolated inside the application sandbox and are never exposed to the system gallery.
- Lightweight settings, quotas, and streaks are stored locally in `SharedPreferences`.

---

## Tech Stack & Architecture

The project follows the **Model–View–ViewModel (MVVM)** pattern with strict separation between UI widgets, reactive `ChangeNotifier` providers, and local infrastructure services.

| Layer | Technology / Approach |
| --- | --- |
| **Framework & Language** | Flutter (Material 3), Dart (`>=3.0.0 <4.0.0`) |
| **State Management** | `provider` (`MultiProvider`, `ChangeNotifier`, `Consumer`) |
| **Relational Storage** | SQLite via `sqflite` (schema v5 with versioned migrations, 3 indexes, and atomic batch transactions) |
| **Desktop & Test DB Engine** | `sqflite_common_ffi` (desktop execution and isolated in-memory tests) |
| **Preferences & Media** | `shared_preferences`, `image_picker`, `path_provider`, `path`, `intl` |
| **Native Android NFC** | Custom Kotlin `MethodChannel` (`com.donezo/nfc`) over `android.nfc.NfcAdapter` |
| **Charts & Visualizations** | Pure Flutter layout/animation widgets (zero external chart dependencies) |

### Key Engineering Decisions

- **Native Kotlin NFC over `nfc_manager`:** Replaced `nfc_manager` with a lightweight native Android `NfcAdapter` implementation to resolve Gradle/AndroidX `compileSdk` compatibility conflicts and handle cold-launch/foreground re-tap lifecycles reliably. *(iOS CoreNFC support is left as future work.)*
- **Zero External Charting Libraries:** Built the 7-entry paired-bar anxiety chart directly with Flutter widgets to keep the bundle small, preserve exact theme alignment, and maintain deterministic widget tests.

---

## Project Structure

```text
lib/
├── main.dart                     # Entry point, desktop FFI setup, MultiProvider root
├── constants/                    # MindSafe Light/Dark color tokens and shared strings
├── models/                       # Immutable CheckItem & JournalEntry models
├── services/
│   ├── database_helper.dart      # SQLite v5 singleton, migrations, indexes, batches
│   ├── preferences_service.dart  # SharedPreferences wrapper
│   ├── photo_service.dart        # Camera capture, private storage, 48h expiration sweep
│   └── nfc_service.dart          # MethodChannel ("com.donezo/nfc") passive tag stream
├── providers/                    # Theme, Checklist, Healing, and Journal ViewModels
├── screens/                      # Onboarding, Home, Calming Center, Worry Journal, Insights
└── widgets/                      # Reusable cards, dialogs, checklist tiles, floating SOS

android/app/src/main/
├── AndroidManifest.xml           # NFC permissions, optional hardware flags, intent filters
├── kotlin/com/donezo/MainActivity.kt
└── res/xml/nfc_tech_filter.xml
```

---

## Getting Started

### Prerequisites

- Flutter SDK (Dart `>=3.0.0 <4.0.0`)
- Java 17 and Android SDK (for Android builds and physical NFC testing)

### Run Locally

```bash
# Install dependencies
flutter pub get

# Run on a connected device or emulator
flutter run

# Build Android debug APK
flutter build apk --debug
```

---

## Testing & Quality Assurance

The repository includes **43 automated unit and widget tests** across **12 test suites** running against isolated in-memory SQLite (`sqflite_common_ffi`) and mocked preferences. Test coverage includes:

- SQLite migrations (v1–v5), index verification, and atomic batch operations
- Deterministic 48-hour photo expiration (`DateTime` injection) and file cleanup
- Healing Mode daily resets, custom weekly step-downs, and non-punitive Trust Streak rollovers
- Passive Android NFC linking, cold-launch verification, and quota-free completion
- Vacation Mode state isolation and CBT Worry Journal flows

Run verification commands:

```bash
# Static code analysis (0 errors, 0 warnings)
flutter analyze

# Run full automated test suite
flutter test
```

---

## Diploma Project Context

Developed at the **Faculty of Finance and Banking (Poznań)** for the Computer Science Diploma Project.

- **Team:** Ayet Enes Alkus, Emre Duman, Gunes Ezgi Kus
- **Supervisor:** Dr. Paweł Płaczek
