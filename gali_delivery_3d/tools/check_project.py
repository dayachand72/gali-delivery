#!/usr/bin/env python3
"""Static sanity checks for the separate Gali Delivery 3D project.

This is NOT a GDScript compiler and NOT a runtime/device test. It catches cheap
structural issues: missing required files, missing resource paths, tab/space
mix, simple bracket imbalance, and obvious missing script/class references.
"""
from __future__ import annotations

import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..")
ROOT = os.path.abspath(ROOT)

ERRORS: list[str] = []
GD_FILES: list[str] = []

REQUIRED = [
    "project.godot",
    "export_presets.cfg",
    "icon.svg",
    "README.md",
    "scenes/Main3D.tscn",
    "scenes/StreetLevel.tscn",
    "scripts/core/app_3d.gd",
    "scripts/core/main_3d.gd",
    "scripts/core/scaffold_screen.gd",
    "scripts/game/street_level.gd",
    "scripts/game/scooter.gd",
    "scripts/game/follow_camera.gd",
    "scripts/game/delivery_mission.gd",
    "scripts/ui/touch_controls.gd",
    "tests/run_tests.gd",
    "tools/check_project.py",
    ".gitignore",
]


def err(msg: str) -> None:
    ERRORS.append(msg)


def read_text(path: str) -> str:
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def rel(path: str) -> str:
    return os.path.relpath(path, ROOT).replace(os.sep, "/")


def collect_gd_files() -> None:
    for base, _, files in os.walk(ROOT):
        base_rel = rel(base)
        if base_rel == ".godot" or base_rel.startswith(".godot/"):
            continue
        if base_rel == "build" or base_rel.startswith("build/"):
            continue
        for name in files:
            if name.endswith(".gd"):
                GD_FILES.append(os.path.join(base, name))


def check_required_files() -> None:
    for path in REQUIRED:
        if not os.path.exists(os.path.join(ROOT, path)):
            err(f"missing required file: {path}")


def check_project_godot() -> None:
    path = os.path.join(ROOT, "project.godot")
    if not os.path.exists(path):
        return
    src = read_text(path)
    for needle, label in [
        ('config/features=PackedStringArray("4.3", "Mobile")', "4.3 Mobile features"),
        ('run/main_scene="res://scenes/Main3D.tscn"', "Main3D main scene"),
        ('renderer/rendering_method="mobile"', "mobile renderer"),
        ('renderer/rendering_method.mobile="mobile"', "mobile renderer.mobile"),
        ('config/quit_on_go_back=false', "quit_on_go_back disabled"),
    ]:
        if needle not in src:
            err(f"project.godot missing {label}")


def check_export_preset() -> None:
    path = os.path.join(ROOT, "export_presets.cfg")
    if not os.path.exists(path):
        return
    src = read_text(path)
    for needle, label in [
        ('name="Android Debug 3D"', "preset name"),
        ('platform="Android"', "Android platform"),
        ('export_path="build/gali_delivery_3d_debug.apk"', "APK export path"),
        ('package/unique_name="com.daya.galidelivery3d"', "package unique name"),
        ('package/name="Gali Delivery 3D"', "package name"),
    ]:
        if needle not in src:
            err(f"export_presets.cfg missing {label}")


def check_gd_scripts() -> None:
    class_names: set[str] = set()
    for path in GD_FILES:
        src = read_text(path)
        m = re.search(r"^class_name\s+(\w+)", src, re.M)
        if m:
            class_names.add(m.group(1))

    builtin = {
        "Node", "Node3D", "Control", "Label", "Button", "VBoxContainer", "HBoxContainer",
        "GridContainer", "ColorRect", "PanelContainer", "MarginContainer", "CenterContainer",
        "CanvasLayer", "SceneTree", "PackedScene", "GDScript", "Resource", "Object",
        "FileAccess", "DirAccess", "ProjectSettings", "ResourceLoader", "InputEvent",
        "InputEventKey", "TextServer", "Theme", "StyleBoxFlat", "SystemFont",
        "CharacterBody3D", "VehicleBody3D", "RigidBody3D", "StaticBody3D", "Area3D",
        "Camera3D", "SpringArm3D", "MeshInstance3D", "CollisionShape3D", "DirectionalLight3D",
        "WorldEnvironment", "Marker3D", "Timer", "AudioStreamPlayer", "AudioStreamPlayer3D",
        "BoxMesh", "CylinderMesh", "SphereMesh", "CapsuleMesh", "PlaneMesh", "PrismMesh",
        "BoxShape3D", "CylinderShape3D", "SphereShape3D", "CapsuleShape3D", "WorldBoundaryShape3D",
        "StandardMaterial3D", "ORMMaterial3D", "Environment", "Sky", "ProceduralSkyMaterial",
    }

    for path in GD_FILES:
        r = rel(path)
        src = read_text(path)
        for i, line in enumerate(src.splitlines(), 1):
            if re.match(r"^ +\S", line):
                err(f"{r}:{i} indented with spaces")
            if "\t" in line[0:len(line) - len(line.lstrip(" \t"))] and " " in line[0:len(line) - len(line.lstrip(" \t"))]:
                err(f"{r}:{i} mixed indentation")
        stripped = re.sub(r'"(\\.|[^"\\])*"', '""', src)
        stripped = re.sub(r"#.*", "", stripped)
        for a, b in ("()", "[]", "{}"):
            if stripped.count(a) != stripped.count(b):
                err(f"{r}: unbalanced {a}{b} ({stripped.count(a)} vs {stripped.count(b)})")
        for m in re.finditer(r'"res://([^"%]+)"', src):
            res_path = m.group(1)
            if not os.path.exists(os.path.join(ROOT, res_path)):
                err(f"{r}: missing resource {res_path}")
        for m in re.finditer(r"\b([A-Z][A-Za-z0-9_]+)\.new\(", src):
            name = m.group(1)
            if name not in class_names and name not in builtin:
                err(f"{r}: unknown class {name}")

    print(f"checked {len(GD_FILES)} GDScript files, {len(class_names)} class_names")


def main() -> int:
    check_required_files()
    check_project_godot()
    check_export_preset()
    collect_gd_files()
    check_gd_scripts()
    for e in ERRORS:
        print("ERROR", e)
    if ERRORS:
        print(f"{len(ERRORS)} problem(s)")
        return 1
    print("OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
