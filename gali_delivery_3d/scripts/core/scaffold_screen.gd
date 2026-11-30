extends Control
## M3D-1 scaffold screen.
## Visible purpose: confirm the separate 3D project opens, renders UI, and runs
## its own smoke test harness. This is not gameplay.

const TITLE_TEXT := "Gali Delivery 3D"
const STATUS_TEXT := "M3D-1 scaffold only — no playable 3D gameplay yet."
const DETAIL_TEXT := "Planned next: graybox street, scooter controller, camera, touch controls, mission."
const RENDERER_LABEL := "Configured renderer: mobile"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = Color("1d3557")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.name = "Content"
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)

	var title := Label.new()
	title.name = "TitleLabel"
	title.text = TITLE_TEXT
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 48)
	box.add_child(title)

	var status := Label.new()
	status.name = "StatusLabel"
	status.text = STATUS_TEXT
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 28)
	box.add_child(status)

	var detail := Label.new()
	detail.name = "DetailLabel"
	detail.text = DETAIL_TEXT
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 22)
	box.add_child(detail)

	var renderer := Label.new()
	renderer.name = "RendererLabel"
	renderer.text = RENDERER_LABEL
	renderer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	renderer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	renderer.add_theme_font_size_override("font_size", 20)
	box.add_child(renderer)
