class_name MenuScreen
extends Screen
## Main menu: Continue (if an unfinished level is saved), Play, Levels, Garage, Settings.

var _exit_armed := false

func build() -> void:
	var bg := ColorRect.new()
	bg.color = UIKit.BG_TOP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var road := ColorRect.new()                       # decorative road strip
	road.color = Color("5c6270")
	road.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	road.offset_top = -200
	add_child(road)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 80
	col.offset_right = -80
	col.offset_top = 90
	col.offset_bottom = -90
	col.add_theme_constant_override("separation", 22)
	add_child(col)
	col.add_child(UIKit.label(Loc.t("title"), 72, UIKit.RED))
	col.add_child(UIKit.label(Loc.t("subtitle"), 32, UIKit.BG))
	var info := UIKit.label("%s: %d    %d / %d" % [Loc.t("coins"), Save.coins(), Save.total_stars(), LevelManager.LEVEL_COUNT * 3], 30, UIKit.BG)
	col.add_child(info)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	col.add_child(spacer)
	if Save.has_resume():
		var c := UIKit.button(Loc.t("continue"), UIKit.BLUE, Vector2(0, 96), 38)
		c.pressed.connect(func(): Audio.play("tap"); Game.start_level(int(Save.data["resume"]["level"]), Save.data["resume"]))
		col.add_child(c)
	var p := UIKit.button(Loc.t("play"), UIKit.TEAL, Vector2(0, 96), 38)
	p.pressed.connect(func(): Audio.play("tap"); Game.start_level(Save.highest_unlocked(LevelManager.LEVEL_COUNT)))
	col.add_child(p)
	var drive := UIKit.button(Loc.t("drive_test"), UIKit.BLUE, Vector2(0, 84), 30)
	drive.pressed.connect(func(): Audio.play("tap"); Game.go("drive_test"))
	col.add_child(drive)
	for entry in [["levels", "levels"], ["garage", "garage"], ["settings", "settings"]]:
		var b := UIKit.button(Loc.t(entry[0]), UIKit.ORANGE, Vector2(0, 84), 34)
		var target: String = entry[1]
		b.pressed.connect(func(): Audio.play("tap"); Game.go(target))
		col.add_child(b)
	# quick language switch in the corner
	var lang := UIKit.button("हिन्दी" if Loc.lang == "en" else "English", UIKit.BG, Vector2(170, 70), 28)
	lang.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lang.offset_left = -190
	lang.offset_top = 20
	lang.offset_right = -20
	lang.offset_bottom = 90
	lang.pressed.connect(func(): Audio.play("tap"); Loc.set_language("hi" if Loc.lang == "en" else "en"))
	add_child(lang)

## Back on the menu exits, but only after a second press so it is never accidental.
func on_back() -> bool:
	if _exit_armed:
		Game.save_now()
		get_tree().quit()
		return true
	_exit_armed = true
	UIKit.toast(self, Loc.t("quit_hint"), 1.8)
	get_tree().create_timer(2.0).timeout.connect(func(): _exit_armed = false)
	return true
