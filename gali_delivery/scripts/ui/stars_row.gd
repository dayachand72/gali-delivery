class_name StarsRow
extends Control
## Draws up to three stars (filled = earned). Custom drawing avoids relying on
## a font containing the star glyph. reveal() plays the pop-in animation.

var earned: int = 0
var shown: float = 3.0            # how many earned stars are visible (animated)
var star_size: float = 40.0

func _init(count: int = 0, size_px: float = 40.0) -> void:
	earned = count
	star_size = size_px
	custom_minimum_size = Vector2(star_size * 3.2, star_size * 1.1)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func reveal(count: int) -> void:
	earned = count
	shown = 0.0
	var tw := create_tween()
	for i in count:
		tw.tween_callback(Audio.play.bind("star"))
		tw.tween_property(self, "shown", float(i + 1), 0.35)
	queue_redraw()

func _process(_d: float) -> void:
	if shown < float(earned):
		queue_redraw()

func _draw() -> void:
	for i in 3:
		var c := Vector2(size.x * (0.2 + 0.3 * i), size.y * 0.5)
		var on := float(i) < minf(shown, float(earned))
		var pop := 1.0
		if on:
			pop = 1.0 + 0.4 * clampf(1.0 - (shown - float(i)), 0.0, 1.0) if shown - float(i) < 1.0 else 1.0
		_star(c, star_size * 0.5 * pop, Color("ffd60a") if on else Color(1, 1, 1, 0.25), on)

func _star(c: Vector2, r: float, col: Color, filled: bool) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var rad := r if k % 2 == 0 else r * 0.45
		var a := -PI / 2.0 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, col)
	if filled:
		pts.append(pts[0])
		draw_polyline(pts, Color("b8860b"), 2.0)
