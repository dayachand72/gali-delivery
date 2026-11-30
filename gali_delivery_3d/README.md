# Gali Delivery 3D (M3D-1 Scaffold)

Separate Godot 4.3 project for the planned 3D Gali Delivery simulator.

This folder is **isolated** from `gali_delivery/` (Classic + M1 2D). It does not modify Classic levels, save data, localization, assets, or workflows.

## Status (honest)

**M3D-1 scaffold only.** This is not playable 3D gameplay.

Implemented:
- Separate Godot 4.3 project configured for the **Mobile** renderer.
- Minimal main scene and scaffold UI that clearly states no gameplay is present.
- Separate Android debug export preset.
- Separate static checker and headless smoke-test harness.
- Separate GitHub Actions workflow for the 3D project.

Not implemented yet (future milestones, not part of M3D-1):
- Drivable 3D scooter / vehicle physics.
- Third-person follow camera.
- Residential street world.
- Touch driving controls.
- Delivery mission, rider, pickup/dropoff, AI traffic, fuel/economy, etc.

## Project layout

```text
gali_delivery_3d/
  project.godot
  export_presets.cfg
  icon.svg
  README.md
  scenes/
    Main3D.tscn
  scripts/
    core/
      app_3d.gd
      main_3d.gd
      scaffold_screen.gd
  tests/
    run_tests.gd
  tools/
    check_project.py
  docs/
```

## Open in Godot

1. Install **Godot 4.3.x** (standard build).
2. Import/open `gali_delivery_3d/project.godot`.
3. Run the main scene. You should see a scaffold screen stating that no playable 3D gameplay is implemented yet.

## Local validation

From the `gali_delivery_3d/` directory:

```bash
python3 tools/check_project.py
godot --headless --path . -s res://tests/run_tests.gd
```

The static checker is not a GDScript compiler. The smoke test validates scaffold/config wiring only; it does **not** prove Android runtime compatibility, rendering quality, or performance.

## Android debug export

Prerequisites: JDK 17, Android SDK/platform-tools/build-tools, Godot 4.3 export templates, and Android editor settings configured.

Preset: **Android Debug 3D**  
Package: `com.daya.galidelivery3d`  
Output: `build/gali_delivery_3d_debug.apk`

Example:

```bash
godot --headless --path . --export-debug "Android Debug 3D" build/gali_delivery_3d_debug.apk
```

## CI

The repository root workflow `.github/workflows/build-android-3d.yml` builds only this project. It does not replace or modify the existing Classic workflow.

## Asset/licensing policy

M3D-1 adds no third-party models, textures, fonts, or audio. Future assets must be original or properly licensed for mobile/commercial redistribution, with attribution tracked in docs.
