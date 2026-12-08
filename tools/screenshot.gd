extends Node
## Takes one screenshot of the main scene in a preset game state, then quits.
## Run through tools/screenshot.sh, which passes:
##   -- --preset <name> --out <file.png> [--puzzle 5x5] [--pose turn|solved] [--graphics high|low] [--tab 1] [--juice 1] [--buy 10|-1] [--settings 1] [--solve inspecting|solving|done] [--showcase <moves>] [--method beginner|cfop|...] [--keys cstimer|simple] [--news 1] [--golden glow|case|known|buff] [--flow 1] [--scroll 1] [--lab 1] [--pick <upgrade id>] [--compete 1|won] [--perks 1] [--auto 1|coach] [--turns 1] [--drill solving|done] [--daily fmc|timed] [--banner puzzle|helper|method|champion] [--goals achievements|collection|stats|kit] [--toast career|achievement|drop|set] [--comps register|running|result] [--challenge pick|running] [--hall 1] [--legacy 1] [--hint <hint id>] [--credits top|icons]
## Presets "bench" and "bench_row" are special: the row5 state (all cubes, late-game helpers) with the economy running
## (speed mode, solves every frame), BENCH_FRAMES frames at each graphics quality, logging the average and worst frame
## time. "bench" runs only the 7×7 (one 3D view); "bench_row" runs all five cubes (the big 7×7 + four small views).
## Task 4.3a: bench_row must stay within 1.5× of bench.
## Not part of the game: never reference this from scenes/ or scripts/.

const Presets := preload("res://tools/screenshot_presets.gd")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const SETTLE_FRAMES := 30  ## lets layout, the cube's punch animation and the UI refresh settle
const RANDOM_SEED := 1     ## same cube colours every run, so before/after shots compare
const BENCH_FRAMES := 600
const BENCH_WARMUP := 60


func _ready() -> void:
	var args := _parse_args(OS.get_cmdline_user_args())
	var preset: String = args.get("preset", "fresh")
	var out: String = args.get("out", "")
	var bench := preset in ["bench", "bench_row"]
	var single_puzzle := preset == "bench"
	var bench_name := preset
	if bench:
		preset = "row5"
	if out == "" or not Presets.PRESETS.has(preset):
		push_error("Usage: -- --preset <%s> --out <file.png>" % "|".join(Presets.PRESETS.keys()))
		_quit(2)
		return

	Game.persistence_enabled = false  # never write a save from here
	Settings.persistence_enabled = false  # nor settings
	Audio.music_enabled = false  # nothing to hear, and a track still playing at exit is reported as a leak
	var data: Dictionary = Presets.PRESETS[preset].duplicate(true)
	var now := Time.get_unix_time_from_system()
	if data.has("away_seconds"):
		data["saved_at"] = now - float(data["away_seconds"])
	if bench and single_puzzle:
		data["puzzles"] = {"unlocked": ["7x7"], "progress": {}, "focus": "7x7", "split": {"7x7": 1.0}}
	Game.apply_save_data(data, now)
	if args.has("method"):  # e.g. a Beginner showcase solve on a preset that has CFOP
		Game.method = String(args["method"])
	Game.set_process(bench)  # freeze the economy so the numbers match the preset (the bench keeps it running)
	seed(RANDOM_SEED)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	var puzzle: String = args.get("puzzle", "")
	var view: PuzzleView3D = main.get_node("%PuzzleView")
	# The background's film grain (V.3) is invisible at a glance but makes PNGs ~2× bigger (noise doesn't compress):
	# shots go without it, so committed screenshots stay under 300 KB.
	(main.get_node("%Background").material as ShaderMaterial).set_shader_parameter("grain", 0.0)
	if puzzle != "":
		view.set_puzzle(puzzle)
		main._start_showcase(puzzle)
	if args.has("settings"):
		main.get_node("%SettingsPanel").open()
	if args.has("keys"):  # the Solve Station's key layout: cstimer | simple
		Settings.set_value("solve_keys", String(args["keys"]))
	if args.has("solve"):
		_stage_solve(main.get_node("%SolveStation"), String(args["solve"]), puzzle if puzzle != "" else "3x3")
	if args.has("buy"):
		main.set_buy_amount(int(args["buy"]))
	if args.has("tab"):
		(main.get_node("%Tabs") as TabContainer).current_tab = int(args["tab"])
	var graphics: String = args.get("graphics", "")
	if graphics != "":  # through Settings, like the game: main.gd applies it to the view and the background (V.3)
		Settings.set_value("quality", graphics)
	if bench:
		for quality: String in ["low", "high"]:  # high last, so the saved PNG shows it
			await _bench(view, quality, bench_name)
	if args.has("news"):  # a few typical news lines, through the real feed
		var feed: NewsFeed = main.news
		feed.on_solves_milestone(1000.0)
		feed.on_helper_best_time("robot", "3x3", 0.21, true, 2)
		feed.on_time_tier("3x3", "Robot record pace", 0.21)
		feed.on_mastery_level_up("2x2", 5)
		feed.on_hand_pb("3x3", true, [5], 8.77)
		feed.on_helper_best_time("club", "3x3", 0.87, false, 8)
		for i in 10:
			feed.advance(10.0)
		main._show_news()
	if args.has("daily"):  # S.5: today's scramble (a fixed date, so shots compare): fmc (a few moves in) | timed
		Game.daily_now = 1793750400.0  # 2026-11-04 UTC
		Game.record_daily("3x3", "fmc", 41.0)
		Game.record_daily("3x3", "time", 63.52)
		var station: Node = main.get_node("%SolveStation")
		station.open("3x3")
		station.frozen_now = 300.0
		station.set_daily_mode(true)
		if String(args["daily"]) == "fmc":
			station.set_fmc(true)
			var plan: Array = station.session.model.inverse_sequence(station.session.scramble)
			for move in plan.slice(0, 7):
				station.play_move(move)
		station._refresh()
	if args.has("drill"):  # S.4: a PLL drill, solving (clock running) or done (case named), with some cases learned
		var station: Node = main.get_node("%SolveStation")
		for alg: Dictionary in Content.get_drill_cases("pll").slice(0, 6):
			for i in int(Content.DRILLS["clean_needed"]):
				Game.record_drill("pll", alg["id"], 6.0 + i * 0.4)
		Game.record_drill("pll", "pll_ja", 12.4)
		station.open("3x3")
		station.drill_rng.seed = RANDOM_SEED
		station.frozen_now = 200.0
		station.set_drill_mode(true)
		station.select_drill_set("pll")
		station.new_drill("pll_ja")
		if String(args["drill"]) == "done":
			station.frozen_now = 207.8
			for move in station.session.model.inverse_sequence(station.session.scramble.slice(1)):  # keep the z2: yellow on top
				station.play_move(move)
		else:
			station.frozen_now = 203.1
		station._refresh()
	if args.has("lab"):  # 5.6: the Lab tab with one project done and one running
		Game.research_done["finger_tricks"] = true
		Game.invalidate_upgrade_cache()
		Game.research = {"id": "two_look_pll", "left": 222.0}
		(main.get_node("%Tabs") as TabContainer).current_tab = main.LAB_TAB
		main._refresh()
	if args.has("pick"):  # 5.7b: one side of a choice picked (bought for free), the Upgrades tab open
		Game.upgrades[String(args["pick"])] = true
		Game.invalidate_upgrade_cache()
		(main.get_node("%Tabs") as TabContainer).current_tab = main.UPGRADES_TAB
		main._refresh()
	if args.has("compete"):  # 6.1: the Compete screen open with what competing would give now | won (6.2): just competed
		if String(args["compete"]) == "won":
			Game.collection_rng.seed = RANDOM_SEED  # the championship's Cube Collection drop (7.3a): the same every shot
			Game.compete()
			for i in 3:
				main.news.advance(10.0)
			main._show_news()
		else:
			main.open_compete()
	if args.has("challenge"):  # 8.4: the Compete screen's "Next run" column: pick (one picked, one done) | running
		Game.championships = maxi(1, Game.championships)
		Game.challenges_done["stock_cubes"] = true
		if String(args["challenge"]) == "running":  # (the longest texts: Pocket Cubes running, Charity Tour picked)
			Game.challenge = "pocket_cubes"
			Game.set_next_challenge("charity_tour")
			Game.venue = "sao_paulo"  # 8.4b: this run's host city, and the longest twist picked for the next
			var offer: Array[String] = Game.get_venue_offer()
			Game.set_next_venue("melbourne" if offer.has("melbourne") else offer[0])
		else:
			Game.set_next_challenge("one_handed")
		Game.invalidate_upgrade_cache()
		main._refresh()
		main.open_compete()
	if args.has("legacy"):  # 8.7: the Legacy perk tree: 5 Legacy, Assistant Coach and Trophy Cabinet owned
		Game.legacy = 7
		Game.hall_of_fames = 1
		Game.buy_legacy_perk("assistant_coach")
		Game.buy_legacy_perk("trophy_cabinet")
		Game.invalidate_upgrade_cache()
		main.open_legacy()
	if args.has("hall"):  # 8.6: the Hall of Fame screen: 1,450 trophies won this cycle (+3 Legacy), 2 Legacy already
		Game.cycle_trophies = 1450.0
		Game.legacy = 2
		Game.legacy_won = 2
		Game.hall_of_fames = 1
		Game.invalidate_upgrade_cache()
		main.open_hall()
	if args.has("perks"):  # 6.3: the trophy perk tree open: three perks owned, 34 trophies left (some affordable, one not)
		Game.trophies = 34
		for id: String in ["warm_up", "practice_away", "team_captain"]:
			Game.perks[id] = true
		Game.invalidate_upgrade_cache()
		main._refresh()
		main.open_perks()
	if args.has("auto"):  # 6.3b: the Auto tab: three auto-buyers bought (Shopping List switched off), Puzzle Scout not yet
		Game.trophies = 200
		for id: String in ["automation", "auto_helpers", "auto_upgrades", "auto_compete"]:
			Game.buy_perk(id)
		Game.set_auto("upgrades", false)
		Game.set_auto_compete_at(50)
		if String(args["auto"]) == "coach":  # 8.5: Coach rules: three of them, one off
			Game.trophies = 200
			Game.buy_perk("coach")
			Game.add_coach_rule(GameState.make_coach_rule("helper_cheap", 10, "buy_helper", "cheapest"))
			Game.add_coach_rule(GameState.make_coach_rule("lab_free", null, "start_research", null))
			Game.add_coach_rule(GameState.make_coach_rule("trophies_at", 100, "compete", null))
			Game.coach_rules[0]["on"] = true  # (rules are added off; the first two switched on)
			Game.coach_rules[1]["on"] = true
			main._refresh()
			for i in 4:
				await get_tree().process_frame
			var scroll := main.automation_panel.get_parent() as ScrollContainer
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		(main.get_node("%Tabs") as TabContainer).current_tab = main.AUTO_TAB
		main._refresh()
	if args.has("flow"):  # S.3: Flow running after a Gold hand solve
		Game.record_hand_solve("3x3", 84.2, "", 58)
		Game.flow["left"] = 105.0
		main._refresh_golden()
	if args.has("golden"):  # Golden Scramble: glow (sticker + button) | case (the 10 s case open) | buff (Frenzy running)
		var mode := String(args["golden"])
		Game.golden_rng.seed = RANDOM_SEED
		if mode == "buff":
			Game._apply_golden_buff(Content.GOLDEN["buffs"][0])
			Game.buff["left"] = 24.0
		else:
			Game.golden_next = 0.0
			Game.update_golden(0.01)
			Game.golden_glow_left = 9.0
			if mode == "case":
				main.open_golden()
				Game.golden_attempt_left = 7.4
			elif mode == "known":  # 7.13: a real PLL case the player learned in the drills
				for i in int(Content.DRILLS["clean_needed"]):
					Game.record_drill("pll", "pll_t", 5.0)
				Game.claim_golden()
				Game.golden_case = {"kind": "pll", "case_id": "pll_t", "alg": String(Content.get_algorithm("pll_t")["alg"]),
						"name": "T perm", "known": true}
				Game.golden_attempt_left = 14.2
				main.solve_station.open_golden_case(Game.golden_case)
		main._refresh_golden()
	if args.has("showcase"):  # the showcase solve held N moves in
		main.pose_showcase(int(args["showcase"]))
	if args.has("turns"):  # S.7: the player turning the main cube with the keys (R U R' U' F), a streak building
		for key: int in [KEY_I, KEY_J, KEY_K, KEY_F, KEY_H]:
			main.handle_turn_key(key)
		Game.upgrades["metronome"] = true  # the streak only shows once taps have a team share
		Game.invalidate_upgrade_cache()
		Game.streak = 0.62
		main.showcase_paused = true  # hold "Your turns" (the team would take over after a pause)
		main._refresh_golden()
	var pose: String = args.get("pose", "")
	if pose != "":
		for i in SETTLE_FRAMES:  # let the starting animations finish first
			await get_tree().process_frame
		view.pose(pose)

	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	if args.has("scroll"):  # the shop list scrolled to the bottom (the last helpers)
		var scroll := main.helper_list.get_parent() as ScrollContainer
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		for i in 3:
			await get_tree().process_frame
	if args.has("banner"):  # V.7: a big moment's banner, its confetti in the air
		var moment := String(args["banner"])
		var views := {
			"puzzle": main.puzzle_banner("4x4"),
			"helper": {"kind": "helper", "title": "New helper: Solving Robot", "subtitle": Content.get_building("robot")["description"],
					"icon": Content.icon("robot"), "category": &"helpers"},
			"method": {"kind": "method", "title": "Method learned: CFOP", "subtitle": Content.get_method("cfop")["description"],
					"icon": Content.icon("cfop"), "category": &"lab"},
			"champion": {"kind": "championship", "title": "World Champion!", "subtitle": "+62 trophies. A new run starts.",
					"icon": Content.icon("stat_trophy"), "category": &"trophies"},
		}
		main.banner.push(views.get(moment, views["puzzle"]))
		main.banner.advance(0.0)
		for i in 5:  # the slide done, confetti in the air, the sweep on its way
			await get_tree().process_frame
	if args.has("goals") or args.has("toast"):  # 7.0b-7.4b: a few collection items (the same every shot), achievements
		_stage_goals(main)
	if args.has("goals"):  # 7.1b-7.4b: the Goals screen open on a tab
		var tab := ["achievements", "collection", "stats", "kit"].find(String(args["goals"]))
		main.open_goals(1 if tab == 3 else maxi(0, tab))
		if tab == 3:  # kit: the Collection tab with the Timer slot picked to fill (the other kinds dim)
			main.goals_panel.select_slot("timer")
		for i in 8:
			await get_tree().process_frame
	if args.has("comps"):  # 8.3b: the Goals screen's Competitions tab: register | running | result
		var comp_mode := String(args["comps"])
		Game.perks["comp_circuit"] = true
		Game.invalidate_upgrade_cache()
		Game.competition_now = 5000.0
		Game.competition_medals = {"local:2x2": 3, "local:3x3": 3, "regional:3x3": 2, "national:3x3": 1}
		Game.competition_records = {"3x3": {"single": 7.41, "average": 8.93}}
		Game.competitions_entered = 4
		if comp_mode != "register":
			Game.enter_competition("continental", "3x3", RANDOM_SEED)
			Game.competition["rating"] = 12.4
			Game.competition_now = 5000.0 + 14400.0 * (0.45 if comp_mode == "running" else 1.0)  # round 2 of 3 under way | over
			Game.update_competition()
		main.open_goals(3)
		for i in 8:
			await get_tree().process_frame
	if args.has("toast"):  # 7.0b/7.1b/7.3b: a small pop in the stage's corner
		var kind := String(args["toast"])
		var views := {
			"career": main.career_toast("first_competition"),
			"achievement": {"kind": "achievement", "caption": "ACHIEVEMENT", "title": "Solver V",
					"text": Content.describe_achievement(Content.get_achievement("solves_5")), "icon": Content.icon("stat_solves"),
					"category": &"trophies"},
			"drop": main.drop_toast("torque_3m", 2),
			"set": {"kind": "set", "caption": "BRAND SET COMPLETE", "title": "Budget Kit (3 pieces)",
					"text": "+15 % tap moves while it's in your kit.", "icon": Content.icon("magnets"), "category": &"trophies"},
		}
		main.toast.push(views.get(kind, views["career"]))
		main.toast.advance(0.0)
		for i in 12:  # the slide done
			await get_tree().process_frame
	if args.has("credits"):  # 9.3: the Credits screen, scrolled to a row (top | icons)
		main.open_credits()
		for i in 12:
			await get_tree().process_frame
		if String(args["credits"]) == "icons":
			main.credits_panel.get_node("%Scroll").scroll_vertical = 1400
			await get_tree().process_frame
	if args.has("hint"):  # 9.2: a first-time hint bubble (tap | first_helper | upgrades | puzzle | solve_station | goals | compete)
		main.hint_preview = String(args["hint"])
		main._refresh()
		for i in 12:  # popped in
			await get_tree().process_frame
	if args.has("juice"):  # a few taps and a solve, caught mid-animation
		var center := view.get_global_rect().get_center()
		for offset: Vector2 in [Vector2(-60, -20), Vector2(40, 30), Vector2(90, -50)]:
			main._on_tap_pressed(center + offset)
		main._pending_solve_value = 5.0
		main._pop_solves(0.0)
		# V.6: a helper bought (its card squashes, a "+1" flies to the count) and Settings caught half-way open,
		# its backdrop half dimmed (and blurred on High).
		Game.solves += Game.get_building_cost("friend")
		main._on_helper_card_pressed("friend")
		main.settings_panel.open()
		var opening: Variant = main.settings_panel.get_meta(&"ui_fx_tween") if main.settings_panel.has_meta(&"ui_fx_tween") else null
		if opening is Tween:
			(opening as Tween).pause()
			await get_tree().process_frame  # let its CenterContainer lay it out first (the tween waits)
			(opening as Tween).custom_step(UiFx.OPEN_TIME * 0.12)  # early: still small, backdrop half-faded
		for i in 8:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw

	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(out)
	if err != OK:
		push_error("Could not write %s: %s" % [out, error_string(err)])
		_quit(1)
		return
	print("Saved %s (%dx%d, preset '%s')" % [out, image.get_width(), image.get_height(), bench_name if bench else preset])
	_quit(0)


## Goals screens (7.1b-7.4b): the achievements the preset has reached (earned silently), some play stats, and a fixed
## handful of Cube Collection items (one of them put in the kit by hand), so every shot shows the same thing.
func _stage_goals(main: Node) -> void:
	Game.check_achievements(false)
	Game.stats["time_played"] = 5.0 * 3600.0 + 23.0 * 60.0
	Game.stats["run_time"] = 2.0 * 3600.0 + 4.0 * 60.0
	Game.stats["taps"] = 4210.0
	Game.stats["best_solves_per_second"] = Game.get_solves_per_second()
	Game.stats["golden_solved"] = 7.0
	Game.stats["dailies"] = 3.0
	Game.stats["puzzle_solves"] = {"2x2": 2.1e13, "3x3": 1.4e14, "4x4": 9.0e13, "5x5": 3.2e13}
	var items := {"pocket_mini": 3, "pocket_classic": 2, "torque_3m": 2, "lumen_neon": 1, "swift_3_pro": 1,
			"pocket_4": 1, "pocket_timer": 2, "lumen_glow_timer": 1, "pocket_mat": 1, "torque_lube": 1, "kestrel_air": 4}
	for id: String in items:
		Game.collection[id] = items[id]
	Game._collection_stars = 0
	for id: String in Game.collection:
		Game._collection_stars += int(Game.collection[id])
	Game.auto_fill_kit(false)
	Game.equip("backup", "pocket_classic")
	Game.invalidate_upgrade_cache()
	main._refresh()


## The Solve Station in a repeatable moment: "inspecting" (9 s left), "solving" (half way, clock running) or "done"
## (just solved, with a few earlier times in the list). The solve is the scramble undone, turned at a steady pace.
func _stage_solve(station: Node, mode: String, puzzle: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = RANDOM_SEED
	station.open(puzzle)
	station.frozen_now = 100.0
	station.new_attempt(rng)
	var session: SolveSession = station.session
	if mode != "inspecting":
		for t: float in [71.84, 64.02, 58.77, 82.41, 66.36, 61.95, 69.48]:  # earlier solves at our player's pace (~1:00)
			Game.record_hand_solve(puzzle, t, "+2" if t == 82.41 else "", 58)
	if mode == "inspecting":
		station.frozen_now = 106.2
		station.handle_key(KEY_SEMICOLON)  # a y rotation during inspection
		return
	var solution := session.model.inverse_sequence(session.scramble)
	var now := 108.0  # 8 s of inspection
	var count := solution.size() if mode == "done" else solution.size() / 2
	for i in count:
		session.turn(solution[i], now)
		station.get_node("%View").turn(solution[i])
		now += 2.3
	station.frozen_now = now - 2.3 if mode == "done" else now + 0.2
	if mode == "done":
		var result: Dictionary = session.results.back()
		station.last_info = Game.record_hand_solve(puzzle, float(result["time"]), String(result["penalty"]), int(result["moves"]))
		station.get_node("%View").flash()
	station._refresh()


## Stops sounds and gives the audio thread a moment, so no playback is reported as leaked at exit.
func _quit(code: int) -> void:
	Game.set_process(false)
	Audio.shut_down()
	for i in 6:  # the audio thread releases stopped sound effects on its next mixes (slower under a heavy bench)
		await get_tree().create_timer(0.1).timeout
	get_tree().quit(code)


func _bench(view: PuzzleView3D, quality: String, bench_name: String) -> void:
	Settings.set_value("quality", quality)  # the whole screen's quality (background too), as the player sets it
	for i in BENCH_WARMUP:
		await get_tree().process_frame
	var started := Time.get_ticks_usec()
	var previous := started
	var worst := 0
	for i in BENCH_FRAMES:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - previous)
		previous = now
	var average_ms := (previous - started) / 1000.0 / BENCH_FRAMES
	print("Bench %s %s: %.2f ms/frame average (%.0f fps), worst %.2f ms, %d frames, %s, %s pieces x %d triangles, speed mode %s" % [
		bench_name, quality, average_ms, 1000.0 / average_ms, worst / 1000.0, BENCH_FRAMES, view.puzzle_id,
		view.model.piece_count(), view.body_triangles(), "on" if view.speed_mode else "off",
	])


func _parse_args(user_args: PackedStringArray) -> Dictionary:
	var result := {}
	var i := 0
	while i < user_args.size():
		var arg := user_args[i]
		if arg.begins_with("--") and i + 1 < user_args.size():
			result[arg.trim_prefix("--")] = user_args[i + 1]
			i += 2
		else:
			i += 1
	return result
