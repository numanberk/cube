class_name HallPanel
extends Control
## The Hall of Fame screen (task 8.6, D12): what entering would give now (Legacy points, the moves bonus before and
## after, progress to the next point, the formula) and exactly what you keep and what starts over
## (Content.HALL_OF_FAME). Display only: main.gd opens it with Game.get_hall_of_fame_preview(), refreshes it while open,
## and calls Game.enter_hall_of_fame() when `enter_pressed` comes. Escape, ×, "Not yet" or a click outside close it.

signal closed
signal enter_pressed
signal legacy_pressed  ## 8.7: open the Legacy perk tree

@onready var _dim: ColorRect = %Dim
@onready var _panel: Control = %Panel
@onready var _close: Button = %CloseButton
@onready var _gain: Label = %Gain
@onready var _moves_now: StatChip = %MovesNow
@onready var _moves_after: StatChip = %MovesAfter
@onready var _next_label: Label = %NextLabel
@onready var _next_bar: ProgressBar = %NextBar
@onready var _formula: Label = %Formula
@onready var _keep_list: VBoxContainer = %KeepList
@onready var _reset_list: VBoxContainer = %ResetList
@onready var _unlocks: Label = %Unlocks
@onready var _not_yet: Button = %NotYetButton
@onready var _enter: Button = %EnterButton
@onready var _hint: Label = %EnterHint

var preview: Dictionary = {}  ## the last Game.get_hall_of_fame_preview() shown
var legacy_button: Button     ## 8.7: "Legacy perks…" (shown once there's Legacy to spend or spent)


func _ready() -> void:
	_enter.set_meta(&"no_press_sound", true)  # entering plays "unlock" (Audio.NO_PRESS_SOUND)
	_close.pressed.connect(close)
	_not_yet.pressed.connect(close)
	_dim.gui_input.connect(_on_dim_input)
	_enter.pressed.connect(func() -> void: enter_pressed.emit())
	_fill_list(_keep_list, Content.HALL_OF_FAME["keeps"])
	_fill_list(_reset_list, Content.HALL_OF_FAME["resets"])
	legacy_button = Button.new()
	legacy_button.theme_type_variation = &"SubtleButton"
	legacy_button.focus_mode = Control.FOCUS_NONE
	legacy_button.text = "Legacy perks…"
	legacy_button.pressed.connect(func() -> void: legacy_pressed.emit())
	_not_yet.get_parent().add_child(legacy_button)
	_not_yet.get_parent().move_child(legacy_button, 0)
	_unlocks.text = "Spend Legacy on perks: automation, a 6th competition, hard challenges."


func open(data: Dictionary) -> void:
	set_preview(data)
	UiFx.open_panel(self, _dim, _panel)


func close() -> void:
	if not visible or UiFx.is_closing(self):
		return
	UiFx.close_panel(self, _dim, _panel)
	closed.emit()


## Fills the screen from Game.get_hall_of_fame_preview():
## {cycle_trophies, gain, legacy, after, mult_now, mult_after, next_at, next_progress, entered}.
func set_preview(data: Dictionary) -> void:
	preview = data
	var gain := int(data.get("gain", 0))
	_gain.text = "+%s Legacy" % Num.format(float(gain)) if gain > 0 else "No Legacy points yet"
	_moves_now.set_stat(CompetePanel.bonus_text(float(data.get("mult_now", 1.0))), "now")
	_moves_after.set_stat(CompetePanel.bonus_text(float(data.get("mult_after", 1.0))), "after")
	_next_label.text = "%s / %s trophies won since %s for %s" % [Num.format(float(data.get("cycle_trophies", 0.0))),
			Num.format(float(data.get("next_at", 0.0))), "the last Hall of Fame" if int(data.get("entered", 0)) > 0 else "you started",
			"your first Legacy point" if gain == 0 else "Legacy point %s" % Num.format(float(gain + 1))]
	_next_bar.value = float(data.get("next_progress", 0.0))
	_formula.text = "Legacy = √(trophies won since the last Hall of Fame ÷ %s), rounded down. Each unspent Legacy point: +%s %% moves, for good. You have %s." % [
			Num.format(float(Content.HALL_OF_FAME["divisor"])), Num.format(float(Content.HALL_OF_FAME["bonus_per_point"]) * 100.0),
			Num.format(float(data.get("legacy", 0)))]
	legacy_button.visible = int(data.get("legacy", 0)) > 0 or int(data.get("entered", 0)) > 0
	var blocked := String(data.get("blocked", "")) == "competition"
	_enter.disabled = gain < 1 or blocked
	_enter.text = "Not ready yet" if gain < 1 else "Enter for %s Legacy" % Num.format(float(gain))
	_hint.visible = blocked and gain >= 1
	_hint.text = "Your team is at a competition: enter the Hall of Fame once it's over."


func _fill_list(list: VBoxContainer, lines: Array) -> void:
	for child in list.get_children():
		child.queue_free()
	for line: String in lines:
		var label := Label.new()
		label.theme_type_variation = &"CardLine"
		label.text = "·  " + line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(label)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _on_dim_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		close()
