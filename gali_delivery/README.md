# Gali Delivery – India Last-Mile Challenge (MVP)

Offline 2D top-down delivery puzzle for Android, built with **Godot 4.3+** and GDScript.
You run a small delivery service in the fictional neighbourhood **Rangpur Colony**:
read the house number and landmark on each order, tap the orders in the sequence you want
to deliver them, press **GO!**, and the scooter drives the route. Beat the deadlines,
avoid bumps, earn coins and up to 3 stars per level. English and Hindi (हिन्दी) UI.

> **Status (honest):** the source project, 20 levels and assets are complete. It has **not been
> opened in Godot, run, or exported to an APK** because the authoring environment had no Godot
> and no Android SDK. See `docs/TEST_REPORT.md` for exactly what was and was not verified.

## Quick start (desktop test)
1. Install Godot **4.3 or newer** (standard build, not .NET).
2. `Project > Import` → select `project.godot`. Let it import assets once.
3. Press **F5**. The window is portrait 720×1280; resize it to try other aspect ratios.
   Esc acts as the Android back button.

## Build a debug APK
One-time setup:
1. Install **JDK 17** and the **Android SDK** (Android Studio, or command-line tools with
   `platform-tools`, `build-tools;34.0.0`, `platforms;android-34`, `cmdline-tools;latest`).
2. In Godot: `Editor > Manage Export Templates` → download templates for your Godot version.
3. `Editor > Editor Settings > Export > Android`: set **Android SDK Path**, **Java SDK Path**
   and a **Debug Keystore** (create one: `keytool -genkeypair -v -keystore debug.keystore
   -alias androiddebugkey -storepass android -keypass android -keyalg RSA -keysize 2048
   -validity 10000 -dname "CN=Android Debug,O=Android,C=US"`; user `androiddebugkey`,
   password `android`).
4. `Project > Export`: check the preset **Android Debug** (it is in `export_presets.cfg`; if Godot
   reports problems, re-create the preset with *Add… > Android* using the same options).
   Change `package/unique_name` from `org.example.galidelivery` to your own id.

Build:
- Editor: `Project > Export > Android Debug > Export Project` (untick "Export With Debug" only for release).
- or command line:
  `godot --headless --path . --import` then
  `godot --headless --path . --export-debug "Android Debug" build/gali_delivery_debug.apk`

Install on a phone (USB debugging on): `adb install -r build/gali_delivery_debug.apk`

## Hindi font
The game asks the phone for a system font, and most Android phones have a Devanagari font.
To be safe on every device, download **Noto Sans Devanagari** (SIL Open Font License) and save
it as `assets/fonts/NotoSansDevanagari-Regular.ttf`. The game picks it up automatically.

## Project layout
```
project.godot            Godot settings (portrait 720x1280, GL Compatibility renderer, autoloads)
export_presets.cfg       Android Debug export preset
icon.svg                 original app icon
scenes/Main.tscn         only scene; everything else is built in code
scripts/main.gd          boot
scripts/core/            autoloads: save_system, localization, audio_manager, game_manager
scripts/game/            road_grid (roads/obstacles/routing), level_manager, order_manager, scoring,
                         scooter (player controller), traffic_vehicle, map_view, route_overlay, rain_layer
scripts/ui/              ui_kit, screen base, menu/level-select/garage/settings/game screens, stars_row
data/levels/             level_01.json … level_20.json (generated + validated)
i18n/strings.json        English + Hindi strings
assets/audio/            original generated sounds and a music loop (WAV)
tools/build_levels.py    level generator + solvability validator
tools/check_project.py   static sanity checks
tests/run_tests.gd       headless Godot logic tests
docs/                    test report, limitations, content guide
```
All graphics are drawn in code (no image files), so the art is original and the APK is small.

## Gameplay summary
- 12×16 tile map, one scooter, 3 parcel types (parcel, fragile sweets, urgent medicine).
- 4 obstacle types: parked vehicle (blocked), construction (blocked), stray cow (slows), moving
  auto-rickshaw traffic (bump = stop, breaks sweets). Rain slows you and darkens the map.
- Stars: 1 = all delivered, 2 = all on time, 3 = all on time + under par time + no bumps.
- Coins: parcel 20 / sweets 35 / medicine 45, halved when late, halved again if sweets break;
  +10 per *newly earned* star. Level N+1 unlocks with ≥1 star on level N.
- Garage: Engine (3 levels, +0.4 tiles/s each) and Bumper (3 levels, shorter stop after a bump).
- Save: `user://gali_save.json` (atomic write + backup). An unfinished level is saved when you
  pause, leave, or the app goes to the background; **Continue** on the menu restores it.

## Build APK with GitHub Actions
1. Create a GitHub repository and upload/push the **contents** of this `gali_delivery` folder (so `project.godot` is at the repository root).
2. Open the repository's **Actions** tab and enable GitHub Actions if prompted.
3. Select **Build Android APK** → **Run workflow**. A push to `main` or `master` also starts a build.
4. When the run finishes, open the run's **Artifacts** section and download `gali-delivery-android-debug`.
5. Extract the downloaded artifact ZIP; it contains `gali_delivery_debug.apk`. Transfer that APK to your Android phone and install it.

The workflow creates a temporary debug keystore for each run. This is suitable for testing; it is not a production/release signing setup. The first successful CI export is still not a substitute for testing gameplay on a real phone.
