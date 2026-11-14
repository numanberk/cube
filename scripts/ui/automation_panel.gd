class_name AutomationPanel
extends VBoxContainer
## The shop's "Auto" tab (task 6.3b): one row per auto-buyer (Content.AUTOMATION kinds) with an On/Off switch, and
## auto-Compete's trophy target (− / +). An auto-buyer not bought yet shows which perk opens it. The rules live in
## GameState (run_automation); this only reads Game and calls set_auto / set_auto_compete_at. main.gd shows the tab
## once the "automation" perk is owned and calls refresh() while it's open.

const STICKER_SCENE := preload("res://scenes/icon_sticker.tscn")

## The steps − / + move auto-Compete's target through.
const COMPETE_STEPS: Array[int] = [1, 2, 3, 5, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 200, 300, 500, 750, 1000, 1500,
		2000, 3000, 5000, 7500, 10000]

@onready var _rows: VBoxContainer = %AutoRows

var _row_views: Dictionary = {}  ## kind -> {box, status: Label, toggle: Button, target: Label, minus, plus}
var _coach_box: VBoxContainer     ## 8.5: the Coach rules section (shown with the Coach perk)
var _coach_list: VBoxContainer
var _coach_add: Button
var _coach_cards: Array[Dictionary] = []  ## per rule: {card, when, when_value, then, then_value, on, up, down, remove, now}


func _ready() -> void:
	_build()
	_build_coach()
	refresh()


## The perk that opens an auto-buyer ("auto_<kind>").
static func perk_for(kind: String) -> Dictionary:
	for def: Dictionary in Content.PERKS:
		if String(def["effect"].get("system", "")) == "auto_" + kind:
			return def
	return {}


## The next step up (dir 1) or down (dir -1) from `value` in COMPETE_STEPS.
static func step(value: int, dir: int) -> int:
	if dir > 0:
		for s: int in COMPETE_STEPS:
			if s > value:
				return s
		return COMPETE_STEPS.back()
	for i in range(COMPETE_STEPS.size() - 1, -1, -1):
		if COMPETE_STEPS[i] < value:
			return COMPETE_STEPS[i]
	return COMPETE_STEPS[0]


func _build() -> void:
	for kind: String in Content.AUTOMATION["kinds"]:
		var perk := perk_for(kind)
		var row := HBoxContainer.new()
		row.theme_type_variation = &"ColumnsBox"
		var icon: IconSticker = STICKER_SCENE.instantiate()  # V.8: the kit's coloured sticker (the perks are trophies')
		icon.custom_minimum_size = Vector2(40, 40)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		icon.texture = Content.icon(perk.get("icon", Content.LOCKED_ICON))
		icon.category = &"trophies"
		var text := VBoxContainer.new()
		text.theme_type_variation = &"TightBox"
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(_label(perk.get("name", kind), &"CardTitle"))
		var status := _label("", &"CardLine")
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(status)
		var views := {"box": row, "status": status}
		if kind == "compete":
			var target_row := HBoxContainer.new()
			var minus := _button("−")
			minus.pressed.connect(func() -> void:
				Game.set_auto_compete_at(step(Game.get_auto_compete_at(), -1))
				refresh())
			var target := _label("", &"CostAffordable")
			target.custom_minimum_size = Vector2(130, 0)
			target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var plus := _button("+")
			plus.pressed.connect(func() -> void:
				Game.set_auto_compete_at(step(Game.get_auto_compete_at(), 1))
				refresh())
			target_row.add_child(minus)
			target_row.add_child(target)
			target_row.add_child(plus)
			text.add_child(target_row)
			views.merge({"target": target, "minus": minus, "plus": plus})
		row.add_child(text)
		var toggle := Button.new()
		toggle.theme_type_variation = &"ToggleChip"
		toggle.toggle_mode = true
		toggle.focus_mode = Control.FOCUS_NONE
		toggle.custom_minimum_size = Vector2(64, 0)
		toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		toggle.toggled.connect(func(on: bool) -> void:
			Game.set_auto(kind, on)
			refresh())
		row.add_child(toggle)
		views["toggle"] = toggle
		_rows.add_child(row)
		_row_views[kind] = views


func refresh() -> void:
	for kind: String in _row_views:
		var views: Dictionary = _row_views[kind]
		var perk := perk_for(kind)
		var unlocked: bool = Game.is_auto_unlocked(kind)
		var on: bool = Game.is_auto_on(kind)
		var toggle: Button = views["toggle"]
		toggle.disabled = not unlocked
		toggle.set_pressed_no_signal(on)
		toggle.text = "On" if on else "Off"
		(views["box"] as Control).modulate.a = 1.0 if unlocked else 0.5
		(views["status"] as Label).text = String(perk.get("description", "")) if unlocked \
				else "Buy %s in Perks (%s trophies) to use it." % [perk.get("name", kind), Num.format(float(perk.get("cost", 0)))]
		if views.has("target"):
			var wanted: int = Game.get_auto_compete_at()
			(views["target"] as Label).text = "at +%s %s" % [Num.format(float(wanted)), "trophy" if wanted == 1 else "trophies"]
			(views["minus"] as Button).disabled = not unlocked
			(views["plus"] as Button).disabled = not unlocked
	_refresh_coach()


# --- Coach rules (task 8.5) -------------------------------------------------------------------

func _build_coach() -> void:
	_coach_box = VBoxContainer.new()
	_coach_box.theme_type_variation = &"StackBox"
	add_child(_coach_box)
	_coach_box.add_child(_label("Coach rules", &"CardTitle"))
	var hint := _label("Checked in order every second, before Team Manager. A new or edited rule is Off until you switch it on.", &"FaintLabel")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coach_box.add_child(hint)
	_coach_list = VBoxContainer.new()
	_coach_list.theme_type_variation = &"StackBox"
	_coach_box.add_child(_coach_list)
	_coach_add = Button.new()
	_coach_add.theme_type_variation = &"SubtleButton"
	_coach_add.focus_mode = Control.FOCUS_NONE
	_coach_add.text = "+ Add a rule"
	_coach_add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_coach_add.pressed.connect(func() -> void:
		Game.add_coach_rule(GameState.make_coach_rule("helper_cheap", 10, "buy_helper", "cheapest"))
		refresh())
	_coach_box.add_child(_coach_add)


## The menu items of a condition's or action's parameter: [[text, value], ...] ([] if it has none).
static func param_items(param: String, options: Array) -> Array:
	match param:
		"percent":
			return options.map(func(v: Variant) -> Array: return ["%d %% of your Solves" % int(v), v])
		"trophies":
			return options.map(func(v: Variant) -> Array: return ["%s %s" % [Num.format(float(v)), "trophy" if int(v) == 1 else "trophies"], v])
		"solves":
			return options.map(func(v: Variant) -> Array: return [Num.format(float(v)), v])
		"helper":  # (only helpers met so far: the rest are still "???" in the shop)
			var items: Array = [["the cheapest helper", "cheapest"]]
			for def: Dictionary in Content.BUILDINGS:
				if Game.is_building_unlocked(def["id"]) or int(Game.buildings.get(def["id"], 0)) > 0:
					items.append([GameState.a_name(String(def["name"])), def["id"]])
			return items
		"puzzle":  # (puzzles reached so far)
			return (Content.COMPETITIONS["events"] as Dictionary).keys().filter(func(id: Variant) -> bool:
				return Game.puzzles_reached.has(str(id)) or Game.is_puzzle_unlocked(str(id))).map(func(id: Variant) -> Array:
				return ["the " + String(Content.get_puzzle(str(id))["name"]), id])
	return []


func _coach_card(index: int) -> Dictionary:
	var card := PanelContainer.new()
	card.theme_type_variation = &"ItemCard"
	var box := VBoxContainer.new()
	box.theme_type_variation = &"TightBox"
	card.add_child(box)
	var line1 := HFlowContainer.new()
	box.add_child(line1)
	line1.add_child(_label("If", &"CardLine"))
	var when := _menu(Content.COACH["conditions"])
	line1.add_child(when)
	var when_value := OptionButton.new()
	when_value.focus_mode = Control.FOCUS_NONE
	when_value.theme_type_variation = &"ToggleChip"
	when_value.fit_to_longest_item = false  # as wide as what's picked, so a rule reads as one line
	line1.add_child(when_value)
	var line2 := HFlowContainer.new()
	box.add_child(line2)
	line2.add_child(_label("then", &"CardLine"))
	var then := _menu(Content.COACH["actions"])
	line2.add_child(then)
	var then_value := OptionButton.new()
	then_value.focus_mode = Control.FOCUS_NONE
	then_value.theme_type_variation = &"ToggleChip"
	then_value.fit_to_longest_item = false
	line2.add_child(then_value)
	var line3 := HBoxContainer.new()
	box.add_child(line3)
	var now := _label("", &"FaintLabel")
	now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line3.add_child(now)
	var on := Button.new()
	on.theme_type_variation = &"ToggleChip"
	on.toggle_mode = true
	on.focus_mode = Control.FOCUS_NONE
	on.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line3.add_child(on)
	var up := _button("↑")
	var down := _button("↓")
	var remove := _button("×")
	for button: Button in [up, down, remove]:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line3.add_child(button)
	up.tooltip_text = "Earlier (rules run in order)"
	down.tooltip_text = "Later"
	remove.tooltip_text = "Delete this rule"
	var view := {"card": card, "when": when, "when_value": when_value, "then": then, "then_value": then_value, "on": on,
			"up": up, "down": down, "remove": remove, "now": now}
	when.item_selected.connect(func(_i: int) -> void: _change_rule(index, "when", "type", when.get_selected_metadata()))
	when_value.item_selected.connect(func(_i: int) -> void: _change_rule(index, "when", "value", when_value.get_selected_metadata()))
	then.item_selected.connect(func(_i: int) -> void: _change_rule(index, "then", "type", then.get_selected_metadata()))
	then_value.item_selected.connect(func(_i: int) -> void: _change_rule(index, "then", "value", then_value.get_selected_metadata()))
	on.toggled.connect(func(pressed: bool) -> void:
		if index >= Game.coach_rules.size():
			return
		var rule: Dictionary = Game.coach_rules[index].duplicate(true)
		rule["on"] = pressed
		Game.set_coach_rule(index, rule)
		refresh())
	up.pressed.connect(func() -> void:
		Game.move_coach_rule(index, -1)
		refresh())
	down.pressed.connect(func() -> void:
		Game.move_coach_rule(index, 1)
		refresh())
	remove.pressed.connect(func() -> void:
		Game.remove_coach_rule(index)
		refresh())
	return view


## A menu of a COACH table's entries (their names), each item's metadata its id.
func _menu(table: Dictionary) -> OptionButton:
	var menu := OptionButton.new()
	menu.focus_mode = Control.FOCUS_NONE
	menu.theme_type_variation = &"ToggleChip"
	menu.fit_to_longest_item = false
	for id: String in table:
		menu.add_item(String(table[id]["name"]))
		menu.set_item_metadata(menu.item_count - 1, id)
	return menu


## A menu changed: the rule's part (when/then) gets the new type or value. A new type takes its first option.
func _change_rule(index: int, part: String, key: String, value: Variant) -> void:
	if index >= Game.coach_rules.size():
		return
	var rule: Dictionary = Game.coach_rules[index].duplicate(true)
	rule[part][key] = value
	if key == "type":
		var table: Dictionary = Content.COACH["conditions" if part == "when" else "actions"]
		var items := param_items(String(table[value]["param"]), table[value].get("options", []))
		rule[part]["value"] = items[0][1] if not items.is_empty() else null
	rule["on"] = false  # any edit switches the rule off: it acts only once the player turns it on as it now reads
	Game.set_coach_rule(index, rule)
	refresh()


func _refresh_coach() -> void:
	_coach_box.visible = Game.is_coach_unlocked()
	if not _coach_box.visible:
		return
	var rules: Array[Dictionary] = Game.coach_rules
	while _coach_cards.size() < rules.size():
		var view := _coach_card(_coach_cards.size())
		_coach_list.add_child(view["card"])
		_coach_cards.append(view)
	while _coach_cards.size() > rules.size():
		var view: Dictionary = _coach_cards.pop_back()
		(view["card"] as Control).queue_free()
	for i in rules.size():
		var rule: Dictionary = rules[i]
		var view: Dictionary = _coach_cards[i]
		_select_by_meta(view["when"], rule["when"]["type"])
		_select_by_meta(view["then"], rule["then"]["type"])
		var condition: Dictionary = Content.COACH["conditions"][rule["when"]["type"]]
		var action: Dictionary = Content.COACH["actions"][rule["then"]["type"]]
		_fill_values(view["when_value"], param_items(String(condition["param"]), condition.get("options", [])), rule["when"].get("value"))
		_fill_values(view["then_value"], param_items(String(action["param"]), action.get("options", [])), rule["then"].get("value"))
		var on: Button = view["on"]
		on.set_pressed_no_signal(bool(rule.get("on", true)))
		on.text = "On" if rule.get("on", true) else "Off"
		(view["up"] as Button).disabled = i == 0
		(view["down"] as Button).disabled = i == rules.size() - 1
		(view["now"] as Label).text = Game.describe_coach_rule(rule)
	_coach_add.disabled = rules.size() >= int(Content.COACH["max_rules"])
	_coach_add.text = "+ Add a rule" if not _coach_add.disabled else "Rules are full (%d)" % int(Content.COACH["max_rules"])


func _select_by_meta(menu: OptionButton, meta: Variant) -> void:
	for i in menu.item_count:
		if menu.get_item_metadata(i) == meta:
			if menu.selected != i:
				menu.select(i)
			return


## A parameter menu: rebuilt only when its items change; hidden when the part has no parameter.
func _fill_values(menu: OptionButton, items: Array, value: Variant) -> void:
	menu.visible = not items.is_empty()
	var key := str(items)
	if menu.get_meta(&"items", "") != key:
		menu.clear()
		for item: Array in items:
			menu.add_item(String(item[0]))
			menu.set_item_metadata(menu.item_count - 1, item[1])
		menu.set_meta(&"items", key)
	for i in menu.item_count:
		if menu.get_item_metadata(i) == value or (typeof(value) in [TYPE_INT, TYPE_FLOAT] and typeof(menu.get_item_metadata(i)) in [TYPE_INT, TYPE_FLOAT]
				and is_equal_approx(float(menu.get_item_metadata(i)), float(value))):
			if menu.selected != i:
				menu.select(i)
			return


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	return label


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"ToggleChip"
	button.custom_minimum_size = Vector2(36, 0)
	return button
