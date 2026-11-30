class_name RainLayer
extends Node2D
## Rain challenge. One instance darkens the map and carries a soft light that
## follows the scooter (reduced visibility); a second instance draws the falling streaks.

var map_size := Vector2(720, 960)
var streaks_only := false
var light_pos := Vector2.ZERO
var _drops: Array = []
var _light: Sprite2D

func setup(size_px: Vector2, tile_px: float, streaks: bool) -> void:
	map_size = size_px
	streaks_only = streaks
	if streaks:
		for i in 45:
			_drops.append([randf() * size_px.x, randf() * size_px.y, 500.0 + randf() * 300.0])
	else:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.6))
		g.set_color(1, Color(1, 1, 1, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 128
		tex.height = 128
		_light = Sprite2D.new()
		_light.texture = tex
		_light.scale = Vector2.ONE * (tile_px * 10.0 / 128.0)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_light.material = mat
		add_child(_light)
	queue_redraw()

func _process(delta: float) -> void:
	if streaks_only:
		for d in _drops:
			d[1] += d[2] * delta
			d[0] -= 90.0 * delta
			if d[1] > map_size.y or d[0] < 0.0:
				d[1] = -10.0
				d[0] = randf() * map_size.x + 90.0
		queue_redraw()
	elif _light != null:
		_light.position = light_pos

func _draw() -> void:
	if streaks_only:
		for d in _drops:
			draw_line(Vector2(d[0], d[1]), Vector2(d[0] - 6.0, d[1] + 16.0), Color(0.85, 0.93, 1.0, 0.55), 2.0)
	else:
		draw_rect(Rect2(Vector2.ZERO, map_size), Color(0.02, 0.06, 0.18, 0.5))
