# FinTrack — Weekly Budget Tracker

![Flutter](https://img.shields.io/badge/Flutter-3.44.5-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.12.2-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![GoRouter](https://img.shields.io/badge/GoRouter-14.8.1-1B5E20?style=for-the-badge)
![fl_chart](https://img.shields.io/badge/fl__chart-1.3.2-3DCA10?style=for-the-badge)
![carousel_slider](https://img.shields.io/badge/carousel__slider-5.1.2-9D10CA?style=for-the-badge)
![SharedPreferences](https://img.shields.io/badge/SharedPreferences-2.5.6-2E7D32?style=for-the-badge)
![local_auth](https://img.shields.io/badge/local__auth-3.0.2-3DCA10?style=for-the-badge)
![audioplayers](https://img.shields.io/badge/audioplayers-6.8.1-9D10CA?style=for-the-badge)
![Intl](https://img.shields.io/badge/intl-0.20.2-455A64?style=for-the-badge)
![Offline First](https://img.shields.io/badge/Storage-100%25%20Offline-071A02?style=for-the-badge)

An offline-first Flutter mobile application for weekly budget tracking. Register the money you receive at the start of each week, log expenses under predetermined purposes as you spend, watch your balance update on a rolling meter-board display, and explore spending charts on a dedicated analytics page.

---

## Core Budget Rules

> **Remaining = Money Received − Total Expenses**

- **Weekly registration**: Start each week by entering the amount received.
- **Mid-week top-ups**: Add extra money at any time during the week to increase both **Received** and **Left** immediately.
- **Predetermined expense purposes**: Log spending under `Food`, `Transport`, `Airtime`, `Clothes`, `Rent`, or `Others` with automatic date and time stamps.
- **Edit & delete**: Tap any expense or income entry to edit or delete it, or swipe an expense left to remove it—balances and charts recalculate automatically.
- **New week & optional carryover**: Starting a new week archives the active week into **History** (never deleting past weeks) and lets you optionally carry over any positive leftover balance into the new week.

---

## Features & UI Highlights

- **Animated Splash Screen (`SplashScreen`) & System Fingerprint Gate (`BiometricGateScreen`)**:
  - Opens on a black background with the centered `app_logo.png` spinning two full turns, fills the screen with `#3DCA10`, and types out **FinTrack** in the bundled offline `Calligraphic` font (`Gabriola.ttf`) with a blinking cursor.
  - Prompts the phone's native biometric system via `local_auth` before entering `/home`, using biometrics enrolled on the device rather than an app-managed fingerprint. PIN, pattern, and passcode fallback are disabled.
- **Rolling Meter-Board Numbers (`MeterNumber`) + Odometer Audio**:
  - `Left`, `Received`, `Spent`, and `Today` readouts animate smoothly through vertical `0–9` rolling drums (`1400ms`, `Curves.easeInOutCubic`); the mechanical tick (`assets/audio/odometer_tick.mp3`) plays as animated digits cross steps. The audio pool is prepared before the UI starts so it is ready for the first tick, and the header includes a mute toggle.
  - The hero **Left** amount is hidden by default. Tap the eye icon to reveal or hide it; the visibility choice is saved.
- **Home Page (`WeeklyBudgetPage`)**:
  - Borderless layout over `main_bg.jpg` with a flat dark `#3DCA10`-hue opacity overlay (`AppColors.bgOverlay`).
  - Displays the hero remaining balance with privacy blur toggle, received/spent/today metrics, expandable income entries, **Today** and **Earlier** expense lists (swipe left to reveal the Delete icon and tap to confirm deletion), and a dark circular **`+`** action button on the right side.
- **Charts Page (`ChartsPage`)**:
  - Powered by **`fl_chart`** and **`carousel_slider`**:
    - **Carousel Slide 1 (`Usage`)**: Large current-week donut (`PieChart`) showing spent vs. left.
    - **Carousel Slide 2 (`Trend`)**: Weekly spend vs. budget (`BarChart`) across up to 6 weeks.
    - **Below Carousel**: Full-width **By Purpose** `BarChart` with category totals and a **By Day** breakdown.
- **History Page (`HistoryPage`)**:
  - Dedicated 12-month (`Jan–Dec`) weekly spending `BarChart` per year with a year switcher (`< 2026 >`) that preserves all past years without deletion, plus an expandable week list below.
- **Floating Liquid Glass Navigation (`LiquidGlassNavBar`)**:
  - Borderless, blurred (`BackdropFilter`) primary-hue pill floating over the bottom of the screen, with a morphing liquid droplet indicator that glides between **Home**, **Charts**, and **History** on tap or swipe.
- **100% Offline Storage (`BudgetStorage`)**:
  - All active and archived weeks persist locally on-device as JSON via `shared_preferences`.

---

## Visual & Platform Setup

| Token / Asset | Value / Path | Purpose |
| :--- | :--- | :--- |
| **Primary Color** | `#3DCA10` | Balance accents, splash fill, glass nav hue, remaining slice, action highlights |
| **Secondary Color** | `#9D10CA` | Spent chart arcs/bars, `New week` pill, purpose highlights, liquid accents |
| **Background Photo** | `assets/images/main_bg.jpg` | Full-bleed backdrop under a flat dark `#3DCA10`-hue opacity overlay |
| **Splash & App Logo** | `assets/images/app_logo.png` | Cropped transparent logo used in splash, lock screen & background-free launcher icons |
| **Odometer Audio** | `assets/audio/odometer_tick.mp3` | Mechanical tick sound synced to rolling meter digit steps |
| **Calligraphic Font** | `assets/fonts/Gabriola.ttf` | Offline bundled script font for the splash & lock screen wordmark |

Launcher icons are configured without a colored background across Android (`ic_launcher.png` / adaptive foreground), iOS, macOS, Web, and Windows, with the app display name set to **FinTrack**.

---

## Project Structure

```text
lib/
├── main.dart                          # App entrypoint & MaterialApp.router configuration
├── core/
│   └── router/
│       └── app_router.dart            # GoRouter routes ('/', /lock, /home, /charts, /history)
├── features/
│   ├── biometric_gate_screen.dart     # System fingerprint unlock screen
│   └── splash_screen.dart             # Black-to-primary spin + calligraphic typing splash screen
├── models/
│   └── budget_models.dart             # ExpenseEntry, IncomeEntry, BudgetWeek, BudgetState, summaries
├── screens/
│   ├── weekly_budget_page.dart        # Home page: blurred/meter hero, swipe-reveal delete, side FAB
│   ├── charts_page.dart               # Charts page: carousel charts, purpose bar chart, daily totals
│   └── history_page.dart              # History page: 12-month weekly spend graph & multi-year archive
├── services/
│   ├── biometric_auth.dart            # LocalAuthentication wrapper for system fingerprint unlock
│   ├── budget_storage.dart            # Offline JSON persistence via SharedPreferences
│   └── odometer_audio.dart            # Preloaded tick audio pool for rolling meter digits
├── state/
│   └── budget_controller.dart         # ChangeNotifier state & automatic balance recalculation
├── theme/
│   └── app_theme.dart                 # Primary/secondary HSL tone helpers & ThemeData
├── utils/
│   └── formatters.dart                # Currency, relative date/time, and week range formatters
└── widgets/
    ├── budget_charts_carousel.dart    # carousel_slider + fl_chart PieChart & BarChart slides
    ├── budget_sheets.dart             # Root-navigator modal sheets (expense, income, new week)
    ├── liquid_glass_nav_bar.dart      # Borderless blurred primary-hue pill nav with liquid droplet
    └── meter_number.dart              # Mechanical vertical-drum odometer number widget
```

---

## Getting Started

### Prerequisites
- Flutter SDK `3.44.5` (Dart `^3.12.2`)
- Android SDK & connected device or emulator

### Install Dependencies
```powershell
flutter pub get
```
*(Use `flutter pub get --offline` when resolving from the local Pub cache.)*

### Run Static Analysis & Tests
```powershell
flutter analyze --no-pub
flutter test --no-pub
```
Tests in `test/widget_test.dart` cover offline income/expense/mid-week top-up/edit/delete persistence, week archiving with optional carryover, the `SplashScreen` animation and routing, `MeterNumber` rendering, `LiquidGlassNavBar` navigation, and `ChartsPage` (`fl_chart` + `carousel_slider`).

### Build & Install Android APK
```powershell
flutter build apk --release --no-pub
flutter install --release
```
The compiled APK is generated at `build/app/outputs/flutter-apk/app-release.apk`.
