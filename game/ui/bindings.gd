extends RefCounted
## Physical keys are shared by campus controls, the map and all key prompts.
## The chart and the front end keep their navigation keys on every layout.
const ACTIONS := {
	"forward": "前进 / 加速", "backward": "后退 / 减速",
	"left": "向左", "right": "向右", "run": "跑步",
	"interact": "交互 / 上升", "alternate": "备用交互 / 云台回正", "brake": "刹车 / 悬停",
	"map": "校园地图", "music": "配乐开关", "hud": "显示界面",
	"fullscreen": "切换全屏", "photo": "摄影模式", "folio": "漫游手册",
	"flight": "无人机模式", "descend": "无人机下降"
}
const DEFAULTS := {
	"forward": KEY_W, "backward": KEY_S, "left": KEY_A, "right": KEY_D,
	"run": KEY_SHIFT, "interact": KEY_E, "alternate": KEY_F, "brake": KEY_SPACE,
	"map": KEY_M, "music": KEY_B, "hud": KEY_H, "fullscreen": KEY_F11, "photo": KEY_P, "folio": KEY_J,
	"flight": KEY_V, "descend": KEY_Q
}
const PATH := "user://bindings.cfg"
const SECTION := "physical_keys"
static var _keys: Dictionary = {}

static func _valid(k: int) -> bool:
	return (k >= KEY_A and k <= KEY_Z) or (k >= KEY_0 and k <= KEY_9) \
		or (k >= KEY_F1 and k <= KEY_F12) or k in [KEY_SPACE, KEY_SHIFT, \
		KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_SEMICOLON, KEY_APOSTROPHE, \
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_BACKSLASH, KEY_QUOTELEFT]

static func _read(path: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return DEFAULTS.duplicate()
	var loaded := {}
	for action in ACTIONS:
		var k = cfg.get_value(SECTION, action, DEFAULTS[action])
		if action in ["folio","flight","descend"] and not cfg.has_section_key(SECTION,action) and k in loaded.values():
			for free in range(KEY_A,KEY_Z+1):
				if free not in loaded.values():
					k=free
					break
		# Reject a corrupted layout as a whole so a fallback cannot claim
		# a physical key already reassigned to another action.
		if k is not int or not _valid(k) or loaded.values().has(k):
			return DEFAULTS.duplicate()
		loaded[action] = k
	return loaded

static func _write(path: String, layout: Dictionary) -> Error:
	var cfg := ConfigFile.new()
	for action in ACTIONS:
		cfg.set_value(SECTION, action, layout[action])
	return cfg.save(path)

static func setup() -> void:
	if _keys.is_empty():
		_keys = DEFAULTS.duplicate() if "--check" in OS.get_cmdline_user_args() else _read(PATH)

static func code(action: String) -> Key:
	setup()
	return _keys[action]

static func label(action: String) -> String:
	var k := code(action)
	if k == KEY_SPACE: return "空格"
	if k == KEY_SHIFT: return "Shift"
	if k >= KEY_F1 and k <= KEY_F12: return "F%d" % (k - KEY_F1 + 1)
	return String.chr(k)

static func event_code(event: InputEventKey) -> Key:
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return KEY_NONE
	return event.physical_keycode if event.physical_keycode else event.keycode

# Ctrl doubles as the fine-motion modifier in free flight. Other modes
# keep their normal handling of shortcut chords.
static func pilot_event(event: InputEventKey) -> InputEventKey:
	if not event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return event
	var plain:InputEventKey=event.duplicate()
	plain.ctrl_pressed=false
	return plain

static func matches(event: InputEventKey, action: String) -> bool:
	return event_code(event) == code(action)

static func held(action: String) -> bool:
	return Input.is_physical_key_pressed(code(action))

static func _commit(layout: Dictionary) -> String:
	if "--check" not in OS.get_cmdline_user_args() and _write(PATH, layout) != OK:
		return "无法保存键位，请检查存储空间"
	_keys = layout
	return ""

static func assign(action: String, k: int) -> String:
	setup()
	if not ACTIONS.has(action):
		return "未知操作"
	if not _valid(k):
		return "此键不可用，请换一个按键"
	for other in ACTIONS:
		if other != action and _keys[other] == k:
			return "已用于「%s」，请换一个按键" % ACTIONS[other]
	var updated := _keys.duplicate()
	updated[action] = k
	return _commit(updated)

static func reset() -> String:
	return _commit(DEFAULTS.duplicate())
