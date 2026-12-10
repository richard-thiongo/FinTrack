# FinTrack — Weekly Budget Tracker

![Flutter](https://img.shields.io/badge/Flutter-3.44.5-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.12.2-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![GoRouter](https://img.shields.io/badge/GoRouter-14.8.1-1B5E20?style=for-the-badge)
![fl_chart](https://img.shields.io/badge/fl__chart-1.3.2-3DCA10?style=for-the-badge)
![carousel_slider](https://img.shields.io/badge/carousel__slider-5.1.2-9D10CA?style=for-the-badge)
![SharedPreferences](https://img.shields.io/badge/SharedPreferences-2.5.6-2E7D32?style=for-the-badge)
![Offline First](https://img.shields.io/badge/Storage-100%25%20Offline-071A02?style=for-the-badge)

An offline-first Flutter mobile app for managing weekly money. Record the amount you receive at the start of the week, log expenses as you spend, watch your remaining balance update automatically on a rolling meter-board readout, and inspect spending trends on a dedicated charts page.

---

## Core Budget Rules

$$\text{Remaining} = \text{Money Received} - \text{Total Expenses}$$

- **Weekly registration**: Start each week by entering the money you received.
- **Mid-week top-ups**: Add extra income at any time during the week to increase your weekly received total and remaining balance immediately.
- **Predetermined expense purposes**: Log spending under `Food`, `Transport`, `Airtime`, `Clothes`, `Rent`, or `Others` with automatic date and time stamps.
- **Edit & delete**: Tap any expense or income entry to edit it, or swipe an expense left to delete it—all balances and charts recalculate automatically.
- **New week & optional carryover**: Starting a new week archives the current week into **History** (never deleting past weeks) and lets you optionally carry over any positive leftover balance into the fresh week.

---

## Key Features & UI Highlights

- **Animated Splash Screen (`SplashScreen`)**:
  - Launches on a pure black background with the centered `app_logo.png` spinning two full turns.
  - Fills the screen from the center with the primary color (`#3DCA10`), then types out **FinTrack** using the bundled offline `Calligraphic` font (`Gabriola.ttf`) and a blinking cursor before fading into the main shell.
- **Rolling Meter-Board Numbers (`MeterNumber`)**:
  - Every numeric readout (`Left`, `Received`, `Spent`, `Today`) animates smoothly via vertical `0–9` rolling drums (`1400ms`, `Curves.easeInOutCubic`).
  - The hero **Left** amount places every character in its own borderless black-opacity tile.
- **Home Page (`WeeklyBudgetPage`)**:
  - Displays the hero remaining balance, received/spent/today metrics, expandable income breakdown, **Today** and **Earlier** expense lists, **History** of past weeks, and a dark circular **`+`** floating button on the right side.
- **Charts Page (`ChartsPage`)**:
  - Built with **`fl_chart`** and **`carousel_slider`**, featuring a swipeable carousel of the **Week Usage** donut (`PieChart`) and **Spend Across Weeks** (`BarChart`), followed by a **By Purpose** bar chart and **By Day** totals.
- **Floating Liquid Glass Navigation (`LiquidGlassNavBar`)**:
  - Borderless, blurred (`BackdropFilter`) primary-hue glass pill hovering over the bottom of the screen, with an animated liquid droplet indicator that stretches and glides smoothly between **Home** and **Charts** on tap or horizontal swipe.
- **100% Offline Persistence (`BudgetStorage`)**:
  - All active and archived weeks are serialized to JSON and persisted locally on-device via `shared_preferences`.

---

## Visual System

| Token | Value | Usage |
| :--- | :--- | :--- |
| **Primary** | `#3DCA10` | Balance accents, splash fill, glass nav hue, remaining chart slice, primary actions |
| **Secondary** | `#9D10CA` | Spent chart arcs/bars, `New week` pill, purpose highlights, liquid indicators |
| **Backdrop** | `assets/images/main_bg.jpg` | Full-bleed background covered with a flat dark `#3DCA10`-hue opacity overlay (`AppColors.bgOverlay`) |
| **Calligraphic Font** | `assets/fonts/Gabriola.ttf` | Offline bundled script font for the splash wordmark |

---

## Project Structure

```text
lib/
├── main.dart                          # App entrypoint & MaterialApp.router setup
├── core/
│   └── router/
│       └── app_router.dart            # GoRouter routes (/splash, /home, /charts) & liquid glass shell
├── features/
│   └── splash_screen.dart             # Black-to-primary spin + calligraphic typing splash screen
├── models/
│   └── budget_models.dart             # ExpenseEntry, IncomeEntry, BudgetWeek, BudgetState, summaries
├── screens/
│   ├── weekly_budget_page.dart        # Home screen: hero meter, metrics, expenses, history, side FAB
│   └── charts_page.dart               # Dedicated Charts screen: large fl_chart visuals
├── services/
│   └── budget_storage.dart            # Offline JSON persistence via SharedPreferences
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
- Android SDK / connected device or emulator

### Install Dependencies
```powershell
flutter pub get
```
*(Or `flutter pub get --offline` if resolving from the local Pub cache.)*

### Run Static Analysis & Tests
```powershell
flutter analyze --no-pub
flutter test --no-pub
```

### Build & Install Android APK
```powershell
flutter build apk --release
flutter install --release
```
The compiled release APK is output to:
`build/app/outputs/flutter-apk/app-release.apk`
