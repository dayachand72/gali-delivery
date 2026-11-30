extends Node
## Localization (autoload "Loc") - English / Hindi strings from res://i18n/strings.json.
## Usage: Loc.t("play")  or  Loc.tf("level_n", [3]) for printf-style strings.

signal language_changed

const STRINGS_PATH := "res://i18n/strings.json"
const OPTIONAL_HINDI_FONT := "res://assets/fonts/NotoSansDevanagari-Regular.ttf"

var _strings: Dictionary = {}
var lang: String = "en"
var ui_font: Font

func _ready() -> void:
	var f := FileAccess.open(STRINGS_PATH, FileAccess.READ)
	if f != null:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			_strings = parsed
	lang = str(Save.data.get("lang", "en"))
	_build_font()

## Hindi needs Devanagari glyphs. We ask the OS for a font and, if the project
## bundles Noto Sans Devanagari (see README), use that as a fallback first.
func _build_font() -> void:
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["Noto Sans", "Roboto", "sans-serif"])
	sys.allow_system_fallback = true
	if ResourceLoader.exists(OPTIONAL_HINDI_FONT):
		var bundled = load(OPTIONAL_HINDI_FONT)
		if bundled is Font:
			var fb: Array[Font] = [bundled]
			sys.fallbacks = fb
	ui_font = sys

func set_language(code: String) -> void:
	if code != "en" and code != "hi":
		return
	lang = code
	Save.data["lang"] = code
	Save.flush()
	language_changed.emit()

func t(key: String) -> String:
	var entry = _strings.get(key, null)
	if entry == null:
		return key                     # visible fallback makes missing keys obvious
	return str(entry.get(lang, entry.get("en", key)))

## Level names live in the level JSON, not the string table.
func level_name(level_data: Dictionary) -> String:
	if lang == "hi":
		return str(level_data.get("name_hi", level_data.get("name_en", "")))
	return str(level_data.get("name_en", ""))
