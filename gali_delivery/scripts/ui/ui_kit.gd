class_name UIKit
extends RefCounted
## Small helpers so every screen shares one look: bright, rounded, big touch
## targets (minimum ~84 px tall buttons in the 720x1280 design space).

const BG_TOP := Color("ffd166")
const BG := Color("264653")
const TEAL := Color("2a9d8f")
const ORANGE := Color("f77f00")
const RED := Color("e63946")
const BLUE := Color("3a86ff")
const CREAM := Color("fff8e7")

static var _theme: Theme

static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = Loc.ui_font
		_theme.default_font_size = 28
	return _theme

static func style(color: Color, radius: int = 20, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(border_w)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func button(text: String, color: Color = TEAL, min_size: Vector2 = Vector2(220, 84), font_size: int = 32) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.55))
	b.add_theme_stylebox_override("normal", style(color, 22, color.darkened(0.3), 3))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.08), 22, color.darkened(0.3), 3))
	b.add_theme_stylebox_override("pressed", style(color.darkened(0.15), 22, color.darkened(0.4), 3))
	b.add_theme_stylebox_override("disabled", style(color.darkened(0.35), 22))
	b.focus_mode = Control.FOCUS_NONE
	return b

static func label(text: String, size: int = 28, color: Color = Color.WHITE, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func panel(color: Color = Color(0, 0, 0, 0.55), radius: int = 26) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(color, radius))
	return p

## Short message near the bottom of the screen that fades by itself.
static func toast(parent: Control, text: String, secs: float = 2.0) -> void:
	var l := label(text, 28, Color.WHITE)
	l.add_theme_stylebox_override("normal", style(Color(0, 0, 0, 0.8), 18))
	l.custom_minimum_size = Vector2(560, 70)
	l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	l.offset_left = -300
	l.offset_right = 300
	l.offset_top = -330
	l.offset_bottom = -250
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(secs)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
