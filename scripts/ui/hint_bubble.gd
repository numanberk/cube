class_name HintBubble
extends Control
## First-time hints (task 9.2): one small bubble that points at what a hint is about (a button, a tab, a card), with
## "Got it" and "Skip all hints". Display only: main.gd asks Game.get_active_hint() and calls show_hint() / hide_hint();
## the buttons send `dismissed(id)` / `skipped`, and main.gd tells Game. Which hint shows and when is GameState's.
## Built in code; %HintBubble in main.tscn is this script on a full-rect Control that ignores the mouse (only the card
## takes clicks, and only on its buttons: a click on its text reaches what's under it). The bubble sits below its anchor when there's room, else above, and a small arrow points at it.

signal dismissed(id: String)
signal skipped

const WIDTH := 300.0
const GAP := 12.0            ## between the anchor and the card (the arrow fills it)
const ARROW := 9.0           ## the arrow's half width
const EDGE := 8.0            ## the card keeps this far from the window's edges

var hint_id := ""            ## the hint shown now ("" = none)
var anchor_rect := Rect2()   ## global rect the card points at
var arrow := true            ## false: the card just sits by its anchor (the stage hint)
var _below := true
var _card: PanelContainer
var _text: Label
var _got_it: Button
var _skip: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = PanelContainer.new()
	_card.theme_type_variation = &"HintBubble"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.custom_minimum_size = Vector2(WIDTH, 0)
	_card.visible = false
	add_child(_card)
	var box := VBoxContainer.new()
	box.theme_type_variation = &"TightBox"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(box)
	_text = Label.new()
	_text.theme_type_variation = &"CardLine"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(WIDTH - 30.0, 0)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_text)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	_skip = Button.new()
	_skip.theme_type_variation = &"SubtleButton"
	_skip.text = "Skip all hints"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.pressed.connect(func() -> void: skipped.emit())
	row.add_child(_skip)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	_got_it = Button.new()
	_got_it.text = "Got it"
	_got_it.focus_mode = Control.FOCUS_NONE
	_got_it.pressed.connect(func() -> void: dismissed.emit(hint_id))
	row.add_child(_got_it)


## Shows a hint pointing at `rect` (global). The same hint again only follows its anchor; a new one pops in.
func show_hint(id: String, text: String, rect: Rect2, with_arrow: bool = true) -> void:
	var fresh := id != hint_id or not _card.visible
	hint_id = id
	anchor_rect = rect
	arrow = with_arrow
	_text.text = text
	_card.visible = true
	_place()
	if fresh:
		UiFx.pop_in(_card)
		_place.call_deferred()  # new wrapped text: its height is right once laid out
	queue_redraw()


func _process(_delta: float) -> void:
	if _card.visible and _card.modulate.a < 1.0:
		queue_redraw()  # the arrow fades in with the card


func hide_hint() -> void:
	if hint_id == "" and not _card.visible:
		return
	hint_id = ""
	_card.visible = false
	queue_redraw()


func is_showing() -> bool:
	return _card.visible


func get_card_rect() -> Rect2:
	return _card.get_global_rect()


func _place() -> void:
	if not _card.visible:
		return
	_card.size = Vector2(WIDTH, 0)
	_card.size = _card.get_combined_minimum_size()
	var view := get_global_rect()
	var card := _card.size
	_below = anchor_rect.end.y + GAP + card.y <= view.end.y - EDGE
	var y := anchor_rect.end.y + GAP if _below else anchor_rect.position.y - GAP - card.y
	var x := anchor_rect.get_center().x - card.x * 0.5 if arrow else anchor_rect.end.x - card.x  # no arrow: right-aligned
	x = clampf(x, view.position.x + EDGE, view.end.x - EDGE - card.x)
	y = clampf(y, view.position.y + EDGE, view.end.y - EDGE - card.y)
	_card.global_position = Vector2(x, y)


func _draw() -> void:
	if not _card.visible or not arrow:
		return
	var box := _card.get_theme_stylebox(&"panel") as StyleBoxFlat
	var colour := box.bg_color if box != null else Color.WHITE
	colour.a *= _card.modulate.a
	var tip_x := clampf(anchor_rect.get_center().x, _card.global_position.x + 16.0, _card.global_position.x + _card.size.x - 16.0)
	var origin := get_global_rect().position
	var base_y := _card.global_position.y + (0.0 if _below else _card.size.y)
	var tip_y := base_y + (-GAP + 2.0 if _below else GAP - 2.0)
	var points := PackedVector2Array([Vector2(tip_x - ARROW, base_y + (1.0 if _below else -1.0)) - origin,
			Vector2(tip_x + ARROW, base_y + (1.0 if _below else -1.0)) - origin, Vector2(tip_x, tip_y) - origin])
	draw_colored_polygon(points, colour)
