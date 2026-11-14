class_name PerkNode
extends Button
## One node of the trophy perk tree (task 6.3): icon, name and cost in trophies; hovering shows the description.
## Display only: PerkPanel fills it with set_view() and connects `pressed`.

const PRESS_DEPTH := 2.0
const DIM_UNAFFORDABLE := 0.7
const DIM_LOCKED := 0.4

@onready var _content: Control = %Content
@onready var _icon: IconSticker = %Icon
@onready var _name: Label = %Name
@onready var _cost: Label = %Cost

var status := ""       ## Game.get_perk_status(): owned, available, locked, soon
var affordable := false
var _title := ""
var _description := ""
var _note := ""


func _ready() -> void:
	set_meta(&"no_press_sound", true)  # V.9: buying plays "buy" (Audio.NO_PRESS_SOUND)


## The pressed style sinks the face 2 px (V.2): the content, laid out by anchors, sinks with it (its offsets, so a
## release puts it back exactly). Read from the draw mode, so it also comes back up when the button is disabled
## mid-press or the mouse leaves it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW:
		sync_press.call_deferred()


func sync_press(mode: int = -1) -> void:
	if mode < 0:
		mode = get_draw_mode()
	var sink := PRESS_DEPTH if mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED else 0.0
	_content.offset_top = sink
	_content.offset_bottom = sink


## view: {icon: Texture2D, title, description, cost: int, status: String, affordable: bool, soon: String (a note),
##   needs: String (the missing parent's name, for "locked")}
func set_view(view: Dictionary) -> void:
	_icon.texture = view.get("icon")
	_icon.category = StringName(view.get("category", &"trophies"))
	_title = view.get("title", "")
	_description = view.get("description", "")
	status = view.get("status", "locked")
	affordable = view.get("affordable", false) and status == "available"
	var cost := int(view.get("cost", 0))
	var units: Array = view.get("units", ["trophy", "trophies"])  # 8.7: Legacy perks cost Legacy
	var cost_text := "%s %s" % [Num.format(float(cost)), units[0] if cost == 1 else units[1]]
	_name.text = _title
	match status:
		"owned":
			_cost.text = "Owned"
			_note = String(view.get("kept", "Owned. Kept in every run."))
		"soon":
			_cost.text = "Soon"
			_note = "%s. Costs %s." % [view.get("soon", "Coming soon"), cost_text]
		"locked":
			_cost.text = cost_text
			_note = "Needs %s first. Costs %s." % [view.get("needs", "the perk above"), cost_text]
		_:
			_cost.text = cost_text
			_note = "Costs %s (each one you spend gives up +%s %% moves)." % [cost_text, view.get("bonus", "2")] \
					if affordable else "Costs %s. You have %s." % [cost_text, view.get("have", "0")]
			if String(view.get("soon", "")) != "":
				_note = "%s. %s" % [view["soon"], _note]
	theme_type_variation = &"PerkOwned" if status == "owned" else &"ShopCard"
	disabled = not affordable
	_cost.theme_type_variation = &"CostAffordable" if affordable or status == "owned" else &"CostUnaffordable"
	_icon.muted = not affordable and status != "owned"
	_content.modulate.a = 1.0 if affordable or status == "owned" \
			else (DIM_UNAFFORDABLE if status == "available" else DIM_LOCKED)
	tooltip_text = _title  # must be non-empty for the custom tooltip below to appear


## The tooltip panel: name, description and the cost or why it can't be bought.
func _make_custom_tooltip(_for_text: String) -> Object:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(260, 0)
	box.add_child(_label(_title, &"CardTitle"))
	box.add_child(_label(_description, &"CardLine"))
	box.add_child(_label(_note, &"CostAffordable" if affordable or status == "owned" else &"CostUnaffordable"))
	return box


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
