class_name CreditsPanel
extends Control
## The Credits screen (task 9.3): every asset and track with its author and license, read from assets/CREDITS.md
## (CreditsData), then the licenses that must travel with the game: the fonts' SIL OFL texts, Godot's MIT license and
## the libraries inside the engine (their full texts behind a button, built only when asked). Opened from Settings;
## Escape, × or a click outside close it. Display only.

signal closed

const TEXT_WIDTH := 700.0
const FONTS_DIR := "res://assets/fonts"  ## every *-OFL.txt here is shown (one per font family)

@onready var _dim: ColorRect = %Dim
@onready var _panel: Control = %Panel
@onready var _close: Button = %CloseButton
@onready var _scroll: ScrollContainer = %Scroll
@onready var _list: VBoxContainer = %List

var row_count := 0        ## credit rows shown (tests compare it with CreditsData)
var engine_texts: Label   ## the engine libraries' full license texts, filled on "Show" (null until built)
var _built := false


func _ready() -> void:
	_close.pressed.connect(close)
	_dim.gui_input.connect(_on_dim_input)


func open() -> void:
	if not _built:
		build()
	_scroll.scroll_vertical = 0
	UiFx.open_panel(self, _dim, _panel)


func close() -> void:
	if not visible or UiFx.is_closing(self):
		return
	UiFx.close_panel(self, _dim, _panel)
	closed.emit()


## Fills the list from assets/CREDITS.md and the license texts. Called on the first open (tests call it directly).
func build() -> void:
	_built = true
	for child in _list.get_children():
		child.queue_free()
	row_count = 0
	_add(_label("Cube Idle", &"SubtitleLabel"))
	_add(_label("Made with care for everyone who has ever been stuck on the last layer. Every asset below is free to "
			+ "use under its license; thank you to the people who made them.", &"DimLabel"))
	var sections := CreditsData.load_sections()
	if sections.is_empty():
		_add(_label("The credits file (assets/CREDITS.md) is missing from this build.", &"DimLabel"))
	for section: Dictionary in sections:
		_add(_label(String(section["title"]), &"SubtitleLabel" if int(section["level"]) <= 2 else &"CardTitle"))
		for paragraph: String in section["text"]:
			_add(_label(paragraph, &"DimLabel"))
		for row: Dictionary in section["rows"]:
			_add_row(row)
	_add(_label("Licenses", &"SubtitleLabel"))
	for file_name: String in DirAccess.get_files_at(FONTS_DIR):
		if not file_name.ends_with("-OFL.txt"):
			continue
		var path := FONTS_DIR.path_join(file_name)
		var text := FileAccess.get_file_as_string(path)
		if text != "":
			_add(_label(path.get_file().get_basename().replace("-OFL", "") + ": SIL Open Font License 1.1", &"CardTitle"))
			_add(_label(text.strip_edges(), &"FaintLabel"))
	_add(_label("Godot Engine: MIT License", &"CardTitle"))
	_add(_label(Engine.get_license_text().strip_edges(), &"FaintLabel"))
	_add(_label("Libraries inside the Godot Engine", &"CardTitle"))
	_add(_label(engine_notices(), &"FaintLabel"))
	var show := Button.new()
	show.theme_type_variation = &"SubtleButton"
	show.focus_mode = Control.FOCUS_NONE
	show.text = "Show their full license texts"
	show.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	show.pressed.connect(func() -> void:
		show.visible = false
		show_engine_licenses())
	_add(show)


## One line per library inside the engine: its name, copyright holders and license (Engine.get_copyright_info()):
## the notices MIT/BSD/Zlib licenses require to travel with the game; the license texts themselves are behind a button.
static func engine_notices() -> String:
	var lines: Array[String] = []
	for info: Dictionary in Engine.get_copyright_info():
		var holders: Array[String] = []
		var licenses: Array[String] = []
		for part: Dictionary in info.get("parts", []):
			for holder: Variant in part.get("copyright", []):
				if not holders.has(str(holder)):
					holders.append(str(holder))
			var license := String(part.get("license", ""))
			if license != "" and not licenses.has(license):
				licenses.append(license)
		lines.append("%s: © %s (%s)" % [info.get("name", ""), "; ".join(holders), ", ".join(licenses)])
	return "\n".join(lines)


## The full text of every license the engine's libraries use (long: built only when asked).
func show_engine_licenses() -> void:
	if engine_texts != null:
		return
	var info := Engine.get_license_info()
	var blocks: Array[String] = []
	for name: String in info:
		blocks.append("%s\n\n%s" % [name, String(info[name]).strip_edges()])
	engine_texts = _label("\n\n".join(blocks), &"FaintLabel")
	_add(engine_texts)


func _add_row(row: Dictionary) -> void:
	row_count += 1
	var box := VBoxContainer.new()
	box.theme_type_variation = &"TightBox"
	var name := String(row["name"]) if String(row["name"]) != "" else String(row["file"]).get_file()
	box.add_child(_label(name, &"CardLine"))
	var details: Array[String] = []
	for key: String in ["author", "license", "source"]:
		if String(row[key]) != "":
			details.append(String(row[key]))
	if String(row["file"]) != "":
		details.append(String(row["file"]))
	box.add_child(_label("  ·  ".join(details), &"FaintLabel"))
	_add(box)


func _add(node: Control) -> void:
	_list.add_child(node)


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	return label


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _on_dim_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		close()
