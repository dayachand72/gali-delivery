class_name LevelSelectScreen
extends Screen
## 4x5 grid of the 20 levels with best stars. Locked levels are greyed out.

func build() -> void:
	var bg := ColorRect.new()
	bg.color = UIKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 30
	root.offset_right = -30
	root.offset_top = 30
	root.offset_bottom = -30
	root.add_theme_constant_override("separation", 16)
	add_child(root)
	root.add_child(UIKit.label(Loc.t("levels"), 54, UIKit.BG_TOP))
	root.add_child(UIKit.label("%s: %d" % [Loc.t("coins"), Save.coins()], 30, Color.WHITE))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(grid)
	for n in range(1, LevelManager.LEVEL_COUNT + 1):
		var unlocked := Save.is_unlocked(n)
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 2)
		var b := UIKit.button(str(n), UIKit.TEAL if unlocked else Color("4a4e69"), Vector2(140, 100), 44)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.disabled = not unlocked
		var level_number := n
		b.pressed.connect(func(): Audio.play("tap"); Game.start_level(level_number))
		cell.add_child(b)
		cell.add_child(StarsRow.new(Save.get_stars(n), 26.0))
		grid.add_child(cell)
	var back := UIKit.button(Loc.t("back"), UIKit.ORANGE, Vector2(0, 80), 34)
	back.pressed.connect(func(): Audio.play("tap"); Game.go("menu"))
	root.add_child(back)

func on_back() -> bool:
	Game.go("menu")
	return true
