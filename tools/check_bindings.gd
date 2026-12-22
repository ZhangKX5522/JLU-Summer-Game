extends SceneTree
## Run from the repository root with
## godot --headless --path game -s "$PWD/tools/check_bindings.gd" -- --check
const Keys = preload("res://ui/bindings.gd")
var failures := 0

# The music handler consults the active pilot state. Keep this shortcut
# fixture outside the tree so it does not launch a second audio mixer.
class SoundHost extends Node:
	var flight

func _initialize():
	if "--check" not in OS.get_cmdline_user_args():
		push_error("Run with -- --check to isolate keyboard settings")
		quit(2)
		return
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		push_error(message)
		failures += 1

func event(k: Key, pressed := true) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = pressed
	return e

func tap(k: Key):
	root.push_input(event(k), true)
	root.push_input(event(k, false), true)

func exercise_config():
	# Exercise the actual ConfigFile reader and writer in an isolated folder.
	var folder := ProjectSettings.globalize_path("res://../qa/v16/bindings")
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("keys-%d.cfg" % OS.get_process_id())
	var layout := Keys.DEFAULTS.duplicate()
	layout["map"] = KEY_K
	check(Keys._write(path, layout) == OK, "Save failed")
	check(Keys._read(path) == layout, "Saved layout did not survive reload")
	layout["hud"] = KEY_K
	Keys._write(path, layout)
	check(Keys._read(path) == Keys.DEFAULTS, "Duplicate keys survived reload")
	layout["hud"] = "invalid"
	Keys._write(path, layout)
	check(Keys._read(path) == Keys.DEFAULTS, "Invalid key type survived reload")
	var legacy=ConfigFile.new()
	for action in Keys.ACTIONS:
		if action!="folio":legacy.set_value(Keys.SECTION,action,KEY_J if action=="map" else Keys.DEFAULTS[action])
	legacy.save(path)
	var migrated=Keys._read(path)
	check(migrated.map==KEY_J and migrated.folio!=KEY_J,"2.2 J assignment lost")
	DirAccess.remove_absolute(path)

func run():
	exercise_config()
	for action in Keys.ACTIONS:
		check(Keys.code(action) == Keys.DEFAULTS[action], "Unexpected initial binding")
	check(Keys.label("brake") == "空格" and Keys.label("run") == "Shift", "Modifier label")
	check(Keys.assign("map", KEY_E).contains(Keys.ACTIONS.interact), "Conflict feedback")
	for k in [KEY_NONE, KEY_ESCAPE, KEY_ENTER, KEY_HOME, KEY_UP, KEY_TAB, KEY_CTRL]:
		check(not Keys.assign("map", k).is_empty(), "Reserved key accepted")
	check(Keys.code("map") == KEY_M, "Invalid assignment changed map key")
	var sample := event(KEY_K)
	sample.keycode = KEY_M
	check(Keys.event_code(sample) == KEY_K, "Logical key overrode physical key")
	sample.meta_pressed = true
	check(Keys.event_code(sample) == KEY_NONE, "System shortcut accepted")
	var custom := {
		"folio": KEY_N,
		"forward": KEY_I, "left": KEY_J, "backward": KEY_K, "right": KEY_L,
		"run": KEY_R, "brake": KEY_T, "map": KEY_G, "music": KEY_Y,
		"hud": KEY_U, "fullscreen": KEY_F10, "interact": KEY_SPACE, "alternate": KEY_X
	}
	for action in custom:
		check(Keys.assign(action, custom[action]).is_empty(), "Binding rejected: "+action)
		check(Keys.code(action) == custom[action], "Rebind failed: "+action)
	var campus = load("res://campus.tscn").instantiate()
	root.add_child(campus)
	for i in 90:
		if campus.ready_to_play: break
		await physics_frame
	if not campus.ready_to_play:
		push_error("No playable scene")
		quit(1)
		return
	tap(KEY_J)
	check(not campus.folio.visible, "Old journal key active")
	tap(KEY_N)
	check(campus.folio.visible,"Rebound journal key failed")
	tap(KEY_ESCAPE)
	check(not campus.folio.visible,"Escape failed in book")
	tap(KEY_M)
	check(not campus.atlas.visible, "Old map key active")
	tap(KEY_G)
	check(campus.atlas.visible, "New map key inactive")
	tap(KEY_M)
	check(campus.atlas.visible, "Old map key dismissed map")
	tap(KEY_G)
	check(not campus.atlas.visible, "New map key did not dismiss map")
	tap(KEY_U)
	check(not campus.hud.visible, "HUD toggle failed")
	tap(KEY_U)
	check(campus.hud.visible, "HUD restore failed")
	tap(KEY_E)
	tap(KEY_F)
	check(not campus.request, "Old interaction key active")
	for k in [KEY_X, KEY_SPACE]:
		tap(k)
		check(campus.request, "Interaction binding inactive")
		campus.request = false
	var sound = load("res://sound/summer.gd").new()
	var host:=SoundHost.new()
	host.flight=campus.flight
	host.add_child(sound)
	var emitted := []
	sound.music_changed.connect(func(enabled: bool): emitted.append(enabled))
	for k in [KEY_B, custom.music, custom.music]:
		sound._unhandled_input(event(k))
	check(emitted == [false, true], "Music shortcut or signal failed")
	host.free()
	for action in ["forward", "backward", "left", "right", "run", "brake"]:
		var k: Key = custom[action]
		Input.parse_input_event(event(k))
		Input.flush_buffered_events()
		check(Keys.held(action), "Keydown failed: "+action)
		Input.parse_input_event(event(k, false))
		Input.flush_buffered_events()
		check(not Keys.held(action), "Keyup failed: "+action)
	check(Keys.reset().is_empty(), "Restore defaults failed")
	for action in Keys.ACTIONS:
		check(Keys.code(action) == Keys.DEFAULTS[action], "Wrong default: "+action)
	tap(KEY_M)
	check(campus.atlas.visible, "Restored map key failed")
	tap(KEY_ESCAPE)
	check(not campus.atlas.visible, "Escape no longer closes map")
	campus.queue_free()
	await process_frame
	print("Bindings tested ", Keys.ACTIONS.size(), " failures ", failures)
	quit(1 if failures else 0)
