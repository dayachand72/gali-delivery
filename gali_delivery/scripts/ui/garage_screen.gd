class_name GarageScreen
extends Screen
## Garage: spend coins on two basic scooter upgrades (engine = faster,
## bumper = shorter stop after a bump). Upgrades only ever make levels easier.

func build() -> void:
	var bg := ColorRect.new()
	bg.color = UIKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 40
	root.offset_right = -40
	root.offset_top = 40
	root.offset_bottom = -40
	root.add_theme_constant_override("separation", 24)
	add_child(root)
	root.add_child(UIKit.label(Loc.t("garage"), 56, UIKit.BG_TOP))
	root.add_child(UIKit.label("%s: %d" % [Loc.t("coins"), Save.coins()], 36, Color.WHITE))
	for kind in ["engine", "bumper"]:
		root.add_child(_card(kind))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(spacer)
	var back := UIKit.button(Loc.t("back"), UIKit.ORANGE, Vector2(0, 84), 34)
	back.pressed.connect(func(): Audio.play("tap"); Game.go("menu"))
	root.add_child(back)

func _card(kind: String) -> Control:
	var lvl := int(Save.data[kind])
	var cost := Scoring.upgrade_cost(kind, lvl)
	var p := UIKit.panel(Color(1, 1, 1, 0.12))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UIKit.label("%s   %s %d/3" % [Loc.t(kind), Loc.t("lvl"), lvl], 38, UIKit.BG_TOP))
	v.add_child(UIKit.label(Loc.t(kind + "_desc"), 28, Color.WHITE))
	var b: Button
	if cost < 0:
		b = UIKit.button(Loc.t("maxed"), Color("52b788"), Vector2(0, 80), 32)
		b.disabled = true
	else:
		b = UIKit.button("%s  (%d)" % [Loc.t("buy"), cost], UIKit.TEAL, Vector2(0, 80), 32)
		b.disabled = Save.coins() < cost
		b.pressed.connect(func():
			if Save.spend_coins(cost):
				Save.data[kind] = lvl + 1
				Save.flush()
				Audio.play("deliver")
				_on_language_changed())        # rebuild the page with new numbers
	v.add_child(b)
	return p

func on_back() -> bool:
	Game.go("menu")
	return true
