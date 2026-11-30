class_name GameScreen
extends Screen
## The gameplay page: map, HUD, order cards, route planning, running the
## delivery, pause, result and tutorial. The rules live in the helper classes
## (RoadGrid, OrderManager, Scooter, Scoring); this class wires them to the UI.

const TILE := 60.0
const MAP_W := 720.0
const MAP_H := 960.0
const TOP_H := 96.0
const BOTTOM_H := 300.0
const PARCEL_COLORS := {"box": Color("fb8500"), "sweets": Color("ff4d9d"), "medicine": Color("2ec4b6")}

enum State { PLANNING, RUNNING, PAUSED, DONE }

var level_n := 1
var level: Dictionary = {}
var resume_data: Dictionary = {}
var grid: RoadGrid
var orders := OrderManager.new()
var state := State.PLANNING
var state_before_pause := State.PLANNING
var elapsed := 0.0                         # driving time since the first GO
var hits := 0
var damaged_ids: Dictionary = {}
var rain := false
var discard_snapshot := false              # set when leaving on purpose (restart/next)

var vehicles: Array = []
var map_area: Control
var map_root: Node2D
var map_view: MapView
var overlay: RouteOverlay
var scooter: Scooter
var rain_dark: RainLayer
var time_label: Label
var earned_label: Label
var hint_label: Label
var card_row: HBoxContainer
var cards: Dictionary = {}
var go_btn: Button
var clear_btn: Button
var modal: Control = null
var modal_kind := ""
var modal_dim: ColorRect
var base_map_pos := Vector2.ZERO
var _ui_timer := 0.0
var _tutorial: Array = []
var _tutorial_i := 0
var _tutorial_key := ""

func setup_level(n: int, resume: Dictionary) -> void:
	level_n = n
	level = LevelManager.load_level(n)
	resume_data = resume

# ------------------------------------------------------------------- build ---
func build() -> void:
	if level.is_empty():
		var l := UIKit.label("Level data missing", 40, Color.WHITE)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(l)
		get_tree().create_timer(1.5).timeout.connect(func(): Game.go("menu"))
		return
	grid = LevelManager.make_grid(level)
	orders.setup(level["orders"])
	rain = bool(level.get("rain", false))
	var start := Vector2i(int(level["start"][0]), int(level["start"][1]))
	var bg := ColorRect.new()
	bg.color = Color("1d3557")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	map_area = Control.new()
	map_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_area.clip_contents = true
	map_area.gui_input.connect(_on_map_input)
	add_child(map_area)
	map_root = Node2D.new()
	map_area.add_child(map_root)
	map_view = MapView.new()
	map_root.add_child(map_view)
	map_view.setup(grid, TILE, start)
	for t in level["traffic"]:
		var v := TrafficVehicle.new()
		v.setup(t["path"], float(t["phase"]), TILE)
		map_root.add_child(v)
		vehicles.append(v)
	if rain:
		rain_dark = RainLayer.new()
		map_root.add_child(rain_dark)
		rain_dark.setup(Vector2(MAP_W, MAP_H), TILE, false)
	overlay = RouteOverlay.new()
	map_root.add_child(overlay)
	overlay.setup(orders, TILE)
	scooter = Scooter.new()
	scooter.setup(grid, TILE, Scoring.scooter_speed(int(Save.data["engine"]), rain), Scoring.bump_stall(int(Save.data["bumper"])))
	map_root.add_child(scooter)
	scooter.place_at(Vector2(start))
	scooter.delivered.connect(_on_delivered)
	scooter.bumped.connect(_on_bumped)
	scooter.route_finished.connect(_on_route_finished)
	if rain:
		var streaks := RainLayer.new()
		map_root.add_child(streaks)
		streaks.setup(Vector2(MAP_W, MAP_H), TILE, true)
	_build_hud()
	_build_bottom()
	if not resume_data.is_empty():
		_apply_resume()
	for v in vehicles:
		v.place(elapsed)
	resized.connect(_layout)
	_layout()
	_draw_layout_debug()
	_refresh_plan()
	_start_tutorial_if_needed()

func _build_hud() -> void:
	var hud := PanelContainer.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud.offset_bottom = TOP_H
	hud.add_theme_stylebox_override("panel", UIKit.style(Color(0.08, 0.12, 0.18, 0.95), 0))
	add_child(hud)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	hud.add_child(row)
	var pause := UIKit.button("II", UIKit.ORANGE, Vector2(84, 72), 36)
	pause.pressed.connect(func(): Audio.play("tap"); _open_pause())
	row.add_child(pause)
	var title := UIKit.label("%s %d" % [Loc.t("level"), level_n], 30, UIKit.BG_TOP)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	earned_label = UIKit.label("", 28, Color.WHITE)
	earned_label.custom_minimum_size = Vector2(110, 0)
	row.add_child(earned_label)
	time_label = UIKit.label("0.0", 34, Color.WHITE)
	time_label.custom_minimum_size = Vector2(110, 0)
	row.add_child(time_label)

func _build_bottom() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -BOTTOM_H
	panel.add_theme_stylebox_override("panel", UIKit.style(Color(0.08, 0.12, 0.18, 0.96), 0))
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	hint_label = UIKit.label("", 24, Color("ffd166"))
	hint_label.custom_minimum_size = Vector2(0, 54)
	v.add_child(hint_label)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 146)
	v.add_child(sc)
	card_row = HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 8)
	sc.add_child(card_row)
	for o in orders.orders:
		var id := int(o["id"])
		var b := Button.new()
		b.custom_minimum_size = Vector2(112, 136)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 22)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): _toggle_order(id))
		card_row.add_child(b)
		cards[id] = b
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	clear_btn = UIKit.button(Loc.t("clear"), Color("6c757d"), Vector2(190, 76), 30)
	clear_btn.pressed.connect(func(): Audio.play("tap"); _clear_plan())
	row.add_child(clear_btn)
	go_btn = UIKit.button(Loc.t("go"), UIKit.TEAL, Vector2(0, 76), 40)
	go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_btn.pressed.connect(_on_go)
	row.add_child(go_btn)

## Fits the 720x960 map into the space between HUD and order panel on any aspect ratio.
func _layout() -> void:
	if map_root == null:
		return
	var area_h := maxf(size.y - TOP_H - BOTTOM_H, 100.0)
	var s := minf(size.x / MAP_W, area_h / MAP_H)
	map_root.scale = Vector2(s, s)
	map_root.position = Vector2((size.x - MAP_W * s) * 0.5, TOP_H + (area_h - MAP_H * s) * 0.5)
	base_map_pos = map_root.position


func _draw_layout_debug() -> void:
	var d := Label.new()
	d.name = "LayoutDebug"
	d.text = "SCREEN: %s\nMAP AREA: %s\nGRID: %d x %d\nMAP SCALE: %s\nMAP POS: %s" % [
		str(size), str(map_area.size), grid.cols, grid.rows,
		str(map_root.scale), str(map_root.position)
	]
	d.position = Vector2(8, TOP_H + 8)
	d.add_theme_font_size_override("font_size", 20)
	d.add_theme_color_override("font_color", Color.YELLOW)
	d.z_index = 100
	add_child(d)

# -------------------------------------------------------------- planning ---
func _on_map_input(ev: InputEvent) -> void:
	if state != State.PLANNING or modal != null:
		return
	var mb := ev as InputEventMouseButton      # touch arrives as an emulated mouse press
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var local: Vector2 = (mb.position - map_root.position) / map_root.scale.x
		var tile := Vector2i(int(floor(local.x / TILE)), int(floor(local.y / TILE)))
		for o in orders.orders:                                  # tap the house itself...
			if Vector2i(int(o["cell"][0]), int(o["cell"][1])) == tile:
				_toggle_order(int(o["id"]))
				return
		for o in orders.orders:                                  # ...or its stopping point
			if Vector2i(int(o["door"][0]), int(o["door"][1])) == tile:
				_toggle_order(int(o["id"]))
				return

func _toggle_order(id: int) -> void:
	if state != State.PLANNING or modal != null or orders.is_delivered(id):
		return
	orders.toggle(id)
	# Route validation: reject a plan that has a blocked leg and undo the tap.
	if not orders.queue.is_empty() and orders.build_legs(grid, scooter.current_tile()).is_empty():
		orders.toggle(id)
		UIKit.toast(self, Loc.t("blocked"))
		Audio.play("fail")
		return
	Audio.play("tap")
	_refresh_plan()

func _clear_plan() -> void:
	if state != State.PLANNING:
		return
	orders.clear_queue()
	_refresh_plan()

func _refresh_plan() -> void:
	var tiles: Array = []
	for leg in orders.build_legs(grid, scooter.current_tile()):
		tiles.append_array(leg["path"])
	overlay.set_route(tiles)
	_refresh_cards()
	var planning := state == State.PLANNING
	go_btn.disabled = orders.queue.is_empty() or not planning
	clear_btn.disabled = orders.queue.is_empty() or not planning
	hint_label.text = Loc.t("tap_house") if orders.queue.is_empty() else "%s   (%d %s)" % [Loc.t("route_ready"), orders.queue.size(), Loc.t("stops")]
	if not planning:
		hint_label.text = ""
	earned_label.text = "+%d" % orders.coin_sum() if orders.coin_sum() > 0 else ""

func _refresh_cards() -> void:
	for o in orders.orders:
		var id := int(o["id"])
		var b: Button = cards[id]
		var qi := orders.queue_index(id)
		var base: Color = PARCEL_COLORS.get(o["parcel"], Color.WHITE)
		var txt := ""
		var col := base
		if orders.is_delivered(id):
			var r: Dictionary = orders.results[id]
			txt = "#%d\n%s\n%s" % [int(o["house"]), Loc.t("delivered"), Loc.t("late") if r["late"] else Loc.t("on_time")]
			col = Color("40916c") if not r["late"] else Color("9d6b53")
			b.disabled = true
		else:
			var head := "#%d" % int(o["house"])
			if qi >= 0:
				head = "[%d] %s" % [qi + 1, head]
			var left := float(o["deadline"]) - elapsed
			txt = "%s\n%s\n%ds" % [head, Loc.t(String(o["landmark"])), maxi(int(ceil(left)), 0)]
			if left < 0.0:
				col = Color("c1121f")
			b.disabled = false
		b.text = txt
		var dim := 0.0 if (qi >= 0 or orders.is_delivered(id)) else 0.25
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_disabled_color", Color.WHITE)
		b.add_theme_stylebox_override("normal", UIKit.style(col.darkened(dim), 16, Color("3a86ff") if qi >= 0 else col.darkened(0.4), 5 if qi >= 0 else 2))
		b.add_theme_stylebox_override("hover", UIKit.style(col.darkened(dim), 16, Color("3a86ff") if qi >= 0 else col.darkened(0.4), 5 if qi >= 0 else 2))
		b.add_theme_stylebox_override("pressed", UIKit.style(col.darkened(0.2), 16))
		b.add_theme_stylebox_override("disabled", UIKit.style(col, 16))

# --------------------------------------------------------------- running ---
func _on_go() -> void:
	if state != State.PLANNING or modal != null:
		return
	var legs := orders.build_legs(grid, scooter.current_tile())
	if legs.is_empty():
		UIKit.toast(self, Loc.t("blocked"))
		return
	state = State.RUNNING
	overlay.pulse_order = -1
	go_btn.scale = Vector2.ONE
	scooter.start(legs)
	Audio.play("go")
	_refresh_plan()

func _process(delta: float) -> void:
	if grid == null:
		return
	if state == State.RUNNING:
		elapsed += delta
		for v in vehicles:
			v.place(elapsed)
		scooter.tick(delta, elapsed, vehicles)
		time_label.text = "%.1f" % elapsed
	if rain_dark != null:
		rain_dark.light_pos = scooter.position
	_ui_timer += delta
	if _ui_timer > 0.25:                 # deadline countdown on the cards, 4x per second
		_ui_timer = 0.0
		if state == State.RUNNING:
			_refresh_cards()

func _on_bumped() -> void:
	hits += 1
	for id in orders.queue:              # fragile sweets still on board get damaged
		if String(orders.get_order(id)["parcel"]) == "sweets":
			damaged_ids[id] = true
	Audio.play("honk")
	var tw := create_tween()
	for i in 3:
		tw.tween_property(map_root, "position", base_map_pos + Vector2(randf_range(-7, 7), randf_range(-7, 7)), 0.04)
	tw.tween_property(map_root, "position", base_map_pos, 0.04)
	_float_text("!", scooter.position, Color("ff595e"))

func _on_delivered(id: int) -> void:
	var o := orders.get_order(id)
	var r := orders.complete(id, elapsed, damaged_ids.has(id))
	Audio.play("deliver")
	var target := (Vector2(int(o["cell"][0]), int(o["cell"][1])) + Vector2(0.5, 0.5)) * TILE
	var parcel := ColorRect.new()                       # the parcel flies from scooter to house
	parcel.size = Vector2(20, 20)
	parcel.pivot_offset = Vector2(10, 10)
	parcel.color = PARCEL_COLORS.get(o["parcel"], Color.WHITE)
	parcel.position = scooter.position - Vector2(10, 10)
	map_root.add_child(parcel)
	var tw := parcel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(parcel, "position", target - Vector2(10, 10), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(parcel, "scale", Vector2(1.7, 1.7), 0.45)
	tw.chain().tween_callback(parcel.queue_free)
	_float_text("+%d" % int(r["coins"]), target, Color("ffd60a") if not r["late"] else Color("ffb4a2"))
	_refresh_plan()
	if orders.all_delivered():
		_finish_level()

func _on_route_finished() -> void:
	if state == State.RUNNING and not orders.all_delivered():
		state = State.PLANNING            # some orders were not in the plan: plan again
		_refresh_plan()

func _float_text(text: String, at: Vector2, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 38)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.position = at + Vector2(-20, -40)
	l.z_index = 10
	map_root.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 60.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(l.queue_free)

# ---------------------------------------------------------------- finish ---
func _finish_level() -> void:
	state = State.DONE
	scooter.stop()
	var stars := Scoring.stars(true, orders.all_on_time(), elapsed, float(level["par_time"]), hits, orders.any_damaged())
	var gained := maxi(stars - Save.get_stars(level_n), 0)
	var reward := Scoring.level_reward(orders.coin_sum(), gained)
	Save.add_coins(reward)
	Save.set_stars(level_n, stars)
	Save.clear_resume()
	Save.flush()                          # progress is safe before the result panel appears
	get_tree().create_timer(0.9).timeout.connect(_show_result.bind(stars, reward, gained))

func _show_result(stars: int, reward: int, gained: int) -> void:
	if not is_inside_tree():
		return
	Audio.play("win" if stars > 0 else "fail")
	var box := _open_modal("result")
	box.add_child(UIKit.label(Loc.t("level_complete"), 46, UIKit.BG_TOP))
	var row := StarsRow.new(stars, 70.0)
	row.shown = 0.0
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(row)
	row.reveal(stars)
	box.add_child(UIKit.label("%s: %.1f   (%s %.1f)" % [Loc.t("time"), elapsed, Loc.t("par"), float(level["par_time"])], 28))
	box.add_child(UIKit.label("%s: %d" % [Loc.t("hits"), hits], 28))
	box.add_child(UIKit.label("%s +%d" % [Loc.t("coins"), reward], 40, Color("ffd60a")))
	box.add_child(UIKit.label(Loc.t("star_rules"), 20, Color(1, 1, 1, 0.75)))
	if level_n < LevelManager.LEVEL_COUNT:
		var nx := UIKit.button(Loc.t("next"), UIKit.TEAL, Vector2(0, 80), 34)
		nx.pressed.connect(func(): discard_snapshot = true; Audio.play("tap"); Game.start_level(level_n + 1))
		box.add_child(nx)
	var rt := UIKit.button(Loc.t("retry"), UIKit.ORANGE, Vector2(0, 76), 32)
	rt.pressed.connect(func(): discard_snapshot = true; Audio.play("tap"); Game.start_level(level_n))
	box.add_child(rt)
	var mn := UIKit.button(Loc.t("levels"), Color("6c757d"), Vector2(0, 76), 32)
	mn.pressed.connect(func(): discard_snapshot = true; Audio.play("tap"); Game.go("levels"))
	box.add_child(mn)

# ----------------------------------------------------------------- modals ---
## Dim overlay with a panel (centred, or near the top for tutorial hints).
## Returns the VBox to fill.
func _open_modal(kind: String, top_aligned: bool = false) -> VBoxContainer:
	_close_modal()
	modal_kind = kind
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(modal)
	modal_dim = ColorRect.new()
	modal_dim.color = Color(0, 0, 0, 0.35 if top_aligned else 0.6)
	modal_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(modal_dim)
	var wrap := VBoxContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.alignment = BoxContainer.ALIGNMENT_BEGIN if top_aligned else BoxContainer.ALIGNMENT_CENTER
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(wrap)
	if top_aligned:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, TOP_H + 20.0)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(gap)
	var p := UIKit.panel(Color("264653"), 30)
	p.custom_minimum_size = Vector2(580, 0)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	return v

func _close_modal() -> void:
	if modal != null:
		modal.queue_free()
		modal = null
	modal_kind = ""

func _open_pause() -> void:
	if state == State.DONE or modal != null:
		return
	state_before_pause = state
	state = State.PAUSED
	snapshot_to_save()
	Save.flush()
	var box := _open_modal("pause")
	box.add_child(UIKit.label(Loc.t("pause"), 52, UIKit.BG_TOP))
	var res := UIKit.button(Loc.t("resume"), UIKit.TEAL, Vector2(0, 84), 36)
	res.pressed.connect(func(): Audio.play("tap"); _resume_from_pause())
	box.add_child(res)
	var rs := UIKit.button(Loc.t("restart"), UIKit.ORANGE, Vector2(0, 80), 32)
	rs.pressed.connect(func(): discard_snapshot = true; Save.clear_resume(); Audio.play("tap"); Game.start_level(level_n))
	box.add_child(rs)
	for pair in [["sound", "sfx"], ["music", "music"]]:
		var key: String = pair[1]
		var tb := UIKit.button("%s: %s" % [Loc.t(pair[0]), "ON" if bool(Save.data[key]) else "OFF"], Color("4a4e69"), Vector2(0, 70), 28)
		tb.pressed.connect(func():
			Save.data[key] = not bool(Save.data[key])
			Audio.apply_settings()
			Save.flush()
			tb.text = "%s: %s" % [Loc.t(pair[0]), "ON" if bool(Save.data[key]) else "OFF"])
		box.add_child(tb)
	var mn := UIKit.button(Loc.t("levels"), Color("6c757d"), Vector2(0, 76), 32)
	mn.pressed.connect(func(): Audio.play("tap"); Game.go("levels"))        # snapshot is kept for Continue
	box.add_child(mn)

func _resume_from_pause() -> void:
	_close_modal()
	state = state_before_pause

# --------------------------------------------------------------- tutorial ---
func _start_tutorial_if_needed() -> void:
	if not resume_data.is_empty():
		return
	var hint = level.get("hint", null)
	if hint is String and not bool(Save.data["tutorial_seen"].get(hint, false)):
		_tutorial_key = hint
		_tutorial = ["tut_1", "tut_2", "tut_3"] if hint == "tutorial" else ["tut_" + hint]
		_tutorial_i = 0
		_show_tutorial_step()
	elif rain:
		UIKit.toast(self, Loc.t("rain_warning"), 2.5)
	elif not vehicles.is_empty():
		UIKit.toast(self, Loc.t("traffic_warning"), 2.5)

func _show_tutorial_step() -> void:
	var box := _open_modal("tutorial", true)                 # top-aligned so the map stays visible
	box.add_child(UIKit.label(Loc.t(_tutorial[_tutorial_i]), 30))
	var ok := UIKit.button(Loc.t("ok"), UIKit.TEAL, Vector2(0, 76), 34)
	ok.pressed.connect(_next_tutorial_step)
	box.add_child(ok)
	if _tutorial_key == "tutorial":                           # highlight what the step is about
		overlay.pulse_order = int(orders.orders[0]["id"]) if _tutorial_i == 1 else -1
		if _tutorial_i == 2:
			var tw := go_btn.create_tween().set_loops(3)
			go_btn.pivot_offset = go_btn.size * 0.5
			tw.tween_property(go_btn, "scale", Vector2(1.06, 1.06), 0.3)
			tw.tween_property(go_btn, "scale", Vector2.ONE, 0.3)

func _next_tutorial_step() -> void:
	Audio.play("tap")
	_tutorial_i += 1
	if _tutorial_i >= _tutorial.size():
		Save.data["tutorial_seen"][_tutorial_key] = true
		Save.flush()
		overlay.pulse_order = -1
		_close_modal()
		return
	_show_tutorial_step()

# ---------------------------------------------------------- save / resume ---
## Stores an unfinished level so Continue works after the app was closed.
func snapshot_to_save() -> void:
	if level.is_empty() or discard_snapshot or state == State.DONE or grid == null:
		return
	if elapsed <= 0.0 and orders.queue.is_empty() and orders.results.is_empty():
		Save.clear_resume()
		return
	var delivered: Array = []
	for id in orders.results.keys():
		var r: Dictionary = orders.results[id]
		delivered.append({"id": id, "time": r["time"], "late": r["late"], "damaged": r["damaged"], "coins": r["coins"]})
	var t := scooter.current_tile()
	Save.data["resume"] = {
		"level": level_n, "elapsed": elapsed, "hits": hits,
		"queue": orders.queue.duplicate(), "delivered": delivered,
		"damaged": damaged_ids.keys(), "pos": [t.x, t.y],
	}

func _apply_resume() -> void:
	elapsed = float(resume_data.get("elapsed", 0.0))
	hits = int(resume_data.get("hits", 0))
	for d in resume_data.get("delivered", []):
		orders.results[int(d["id"])] = {"time": float(d["time"]), "late": bool(d["late"]), "damaged": bool(d["damaged"]), "coins": int(d["coins"])}
	for id in resume_data.get("damaged", []):
		damaged_ids[int(id)] = true
	var pos: Array = resume_data.get("pos", [])
	if pos.size() == 2 and grid.is_passable(int(pos[0]), int(pos[1])):
		scooter.place_at(Vector2(int(pos[0]), int(pos[1])))
	for id in resume_data.get("queue", []):
		if not orders.is_delivered(int(id)):
			orders.queue.append(int(id))
	time_label.text = "%.1f" % elapsed

# ------------------------------------------------------------ app events ---
func on_back() -> bool:
	match modal_kind:
		"pause":
			_resume_from_pause()
		"tutorial":
			_next_tutorial_step()
		"result":
			discard_snapshot = true
			Game.go("levels")
		_:
			_open_pause()
	return true

func on_app_paused() -> void:
	if state == State.RUNNING:
		_open_pause()                    # never lose time in the background

func _on_language_changed() -> void:
	pass                                  # language is changed from menus only; keep the live level intact
