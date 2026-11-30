#!/usr/bin/env python3
"""Static sanity checks for the project (no Godot needed). It is NOT a GDScript
compiler: it catches typos that are cheap to catch - indentation mix, unbalanced
brackets, missing string keys, missing resource paths, unknown class names."""
import json, os, re, sys
root = os.path.join(os.path.dirname(__file__), "..")
errs = []
strings = json.load(open(os.path.join(root, "i18n/strings.json"), encoding="utf-8"))
for k, v in strings.items():
    if not v.get("en") or not v.get("hi"):
        errs.append(f"strings.json: {k} lacks en/hi")
gd = []
for d, _, fs in os.walk(root):
    for f in fs:
        if f.endswith(".gd"):
            gd.append(os.path.join(d, f))
classes = set()
for p in gd:
    m = re.search(r"^class_name (\w+)", open(p, encoding="utf-8").read(), re.M)
    if m:
        classes.add(m.group(1))
for p in gd:
    rel = os.path.relpath(p, root)
    src = open(p, encoding="utf-8").read()
    for i, line in enumerate(src.split("\n"), 1):
        if re.match(r"^ +\S", line):
            errs.append(f"{rel}:{i} indented with spaces")
    stripped = re.sub(r'"(\\.|[^"\\])*"', '""', src)
    stripped = re.sub(r"#.*", "", stripped)
    for a, b in ("()", "[]", "{}"):
        if stripped.count(a) != stripped.count(b):
            errs.append(f"{rel}: unbalanced {a}{b} ({stripped.count(a)} vs {stripped.count(b)})")
    for key in re.findall(r'Loc\.t\("(\w+)"\)', src):
        if key not in strings:
            errs.append(f"{rel}: missing string key {key}")
    for m in re.finditer(r'"res://([^"%]+)"', src):
        if m.group(1).startswith("assets/fonts/"):
            continue                      # optional bundled font, guarded in code
        if not os.path.exists(os.path.join(root, m.group(1))):
            errs.append(f"{rel}: missing resource {m.group(1)}")
    for m in re.finditer(r"\b([A-Z][A-Za-z]+)\.new\(", src):
        n = m.group(1)
        builtin = {"Node2D","Control","Label","Button","VBoxContainer","HBoxContainer","GridContainer","ColorRect","PanelContainer",
                   "ScrollContainer","HSlider","Theme","StyleBoxFlat","AudioStreamPlayer","SystemFont","Gradient","GradientTexture2D",
                   "Sprite2D","CanvasItemMaterial","InputEventKey","CanvasLayer","StaticBody2D",
                   "CollisionShape2D","RectangleShape2D"}
        if n not in classes and n not in builtin:
            errs.append(f"{rel}: unknown class {n}")
print(f"checked {len(gd)} GDScript files, {len(classes)} class_names")
for e in errs:
    print("ERROR", e)
print("OK" if not errs else f"{len(errs)} problem(s)")
sys.exit(1 if errs else 0)
