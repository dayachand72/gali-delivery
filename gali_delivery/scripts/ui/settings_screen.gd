class_name SettingsScreen
extends Screen
## Sound effects, music, volume, language and progress reset.

var _reset_armed := false

func build() -> void:
	var bg := ColorRect.new()
	bg.color = UIKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 50
	root.offset_right = -50
	root.offset_top = 40
	root.offset_bottom = -40
	root.add_theme_constant_override("separation", 22)
	add_child(root)
	root.add_child(UIKit.label(Loc.t("settings"), 56, UIKit.BG_TOP))
	root.add_child(_toggle("sound", "sfx"))
	root.add_child(_toggle("music", "music"))
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = float(Save.data["volume"])
	vol.custom_minimum_size = Vector2(0, 50)
	vol.value_changed.connect(func(v: float):
		Save.data["volume"] = v
		Audio.apply_settings()
		Audio.play("tap"))
	root.add_child(vol)
	root.add_child(UIKit.label(Loc.t("language"), 34, Color.WHITE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	for code in ["en", "hi"]:
		var b := UIKit.button("English" if code == "en" else "हिन्दी", UIKit.TEAL if Loc.lang == code else Color("4a4e69"), Vector2(0, 84), 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c: String = code
		b.pressed.connect(func(): Audio.play("tap"); Loc.set_language(c))
		row.add_child(b)
	root.add_child(row)
	var reset := UIKit.button(Loc.t("reset"), UIKit.RED, Vector2(0, 80), 30)
	reset.pressed.connect(func():
		if _reset_armed:
			Save.reset_all()
			Audio.apply_settings()
			Game.go("menu")
		else:
			_reset_armed = true
			reset.text = Loc.t("reset_confirm"))
	root.add_child(reset)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(spacer)
	var back := UIKit.button(Loc.t("back"), UIKit.ORANGE, Vector2(0, 84), 34)
	back.pressed.connect(func(): Audio.play("tap"); Save.flush(); Game.go("menu"))
	root.add_child(back)

func _toggle(label_key: String, save_key: String) -> Control:
	var b := UIKit.button("%s: %s" % [Loc.t(label_key), "ON" if bool(Save.data[save_key]) else "OFF"],
			UIKit.TEAL if bool(Save.data[save_key]) else Color("4a4e69"), Vector2(0, 84), 32)
	b.pressed.connect(func():
		Save.data[save_key] = not bool(Save.data[save_key])
		Audio.apply_settings()
		Audio.play("tap")
		_on_language_changed())
	return b

func on_back() -> bool:
	Save.flush()
	Game.go("menu")
	return true
