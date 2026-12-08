extends SceneTree
## Soak test (task 10.4): runs the real main screen for a long stretch of game time and plays it like a busy player:
## taps, buys helpers and upgrades, unlocks puzzles, starts Lab projects, opens and closes the screens, competes when
## a championship is ready, with a windfall of Solves every 30 s so an hour reaches the late game too. Afterwards it checks that nodes and objects didn't pile up (a leak). Errors are found by
## tools/launch_check.sh in the log. Run with a fixed frame rate so game time is exact:
##   godot --headless --path . --fixed-fps 60 -s res://tools/soak.gd -- --minutes 60
## The save goes to a throwaway user:// (launch_check.sh sets XDG_DATA_HOME); Game saves as usual (autosave included).

const FPS := 60
const WARM_UP_MINUTES := 2.0       ## counts are taken from here on (the first screens and pools get built)
const MAX_NODE_GROWTH := 400       ## more nodes than this after warm-up = a leak
const MAX_OBJECT_GROWTH := 4000

var _main: Node
var _frame := 0
var _frames_total := 0
var _base_nodes := -1
var _base_objects := -1
var _peak_nodes := 0
var _rng := RandomNumberGenerator.new()
var _closing := -1  ## frames left after the main screen was freed (sounds and nodes get released before quitting)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var minutes := 60.0
	var at := args.find("--minutes")
	if at >= 0 and at + 1 < args.size():
		minutes = float(args[at + 1])
	_frames_total = int(minutes * 60.0 * FPS)
	_rng.seed = 10
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	print("Soak: %s min of game time (%d frames)" % [minutes, _frames_total])


func _process(_delta: float) -> bool:
	if _closing >= 0:
		_closing -= 1
		return _closing <= 0
	_frame += 1
	var game: Node = root.get_node("Game")
	if _frame % 6 == 0:  # ~10 taps a second
		_main._on_tap_pressed()
	if _frame % FPS == 0:  # once a second: shop like a greedy player
		_shop(game)
	if _frame % (FPS * 20) == 0:  # every 20 s: open a screen, close it a little later
		_open_something()
	if _frame % (FPS * 20) == FPS * 3:
		_close_everything()
	if _frame % (FPS * 30) == 0:  # every 30 s: a windfall, so one hour also reaches the late game and championships
		game.cheat_add_solves(maxf(1000.0, game.total_solves))  # lifetime doubles: the whole game in under an hour
	if _frame % (FPS * 300) == 0 and game.can_compete():  # every 5 min: compete when it pays
		game.compete()
	if _frame == mini(int(WARM_UP_MINUTES * 60.0 * FPS), _frames_total / 2):  # (a short soak: from its middle)
		_base_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		_base_objects = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	if _frame % (FPS * 60) == 0:
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		_peak_nodes = maxi(_peak_nodes, nodes)
		print("Soak %d min: %d nodes, %d objects, %.0f MB, %s Solves lifetime, %d championships" % [_frame / (FPS * 60),
				nodes, int(Performance.get_monitor(Performance.OBJECT_COUNT)),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6, Num.format(game.total_solves),
				game.get_lifetime_championships()])
	if _frame >= _frames_total:
		_finish()
	return false


func _shop(game: Node) -> void:
	for def: Dictionary in Content.BUILDINGS:
		if game.is_building_unlocked(def["id"]):
			game.buy_buildings(def["id"], 1)
	for def: Dictionary in Content.UPGRADES:
		game.buy_upgrade(def["id"])
	var next: String = game.get_next_locked_puzzle()
	if game.can_unlock_puzzle(next):
		game.unlock_puzzle(next)
	if game.research.is_empty():
		for def: Dictionary in Content.get_lab_projects():
			if game.can_start_research(def["id"]):
				game.start_research(def["id"])
				break


func _open_something() -> void:
	match _rng.randi_range(0, 4):
		0:
			_main.settings_panel.open()
		1:
			_main.open_goals(_rng.randi_range(0, 2))
		2:
			_main.solve_station.open("")
		3:
			_main.open_compete()
		4:
			_main.tabs.current_tab = _rng.randi_range(0, _main.tabs.get_tab_count() - 1)


func _close_everything() -> void:
	for panel: Control in [_main.settings_panel, _main.goals_panel, _main.solve_station, _main.compete_panel,
			_main.credits_panel]:
		if panel.visible:
			panel.close()


func _finish() -> void:
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var node_growth := nodes - _base_nodes
	var object_growth := objects - _base_objects
	print("Soak done: nodes %d -> %d (peak %d), objects %d -> %d" % [_base_nodes, nodes, _peak_nodes, _base_objects, objects])
	if _base_nodes >= 0 and (node_growth > MAX_NODE_GROWTH or object_growth > MAX_OBJECT_GROWTH):
		print("SOAK FAILED: +%d nodes, +%d objects since minute %d (a leak?)" % [node_growth, object_growth, int(WARM_UP_MINUTES)])
	else:
		print("Soak OK")
	_main.queue_free()
	root.get_node("Audio").quit_cleanly()  # the game's own quit: every sound stopped, then quit after a real-time wait
	_closing = 1_000_000  # Audio quits
