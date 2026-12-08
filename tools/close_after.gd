extends SceneTree
## Runs the game's main scene and closes its window after N frames, as a player clicking × would (task 10.4): the
## close request goes through the game's own quit path (Game saves, Audio stops every sound, then quits). For
## tools/launch_check.sh, also on an exported build: give this file's absolute path, e.g.
##   godot --main-pack CubeIdle.exe -s /abs/path/tools/close_after.gd -- --frames 1200

var _frames := 1200
var _frame := 0
var _closed_at_msec := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var at := args.find("--frames")
	if at >= 0 and at + 1 < args.size():
		_frames = int(args[at + 1])
	change_scene_to_file(String(ProjectSettings.get_setting("application/run/main_scene")))


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == _frames:
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		_closed_at_msec = Time.get_ticks_msec()
	if _closed_at_msec > 0 and Time.get_ticks_msec() - _closed_at_msec > 10000:  # real time: the game's wait is too
		print("CLOSE FAILED: still running 10 s after the close request")
		return true
	return false
