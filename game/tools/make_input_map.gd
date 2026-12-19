extends SceneTree
## One-off helper that writes the game's keyboard controls into project.godot.
## Run:  godot --headless --path game -s tools/make_input_map.gd
## (Controls can also be changed in the editor under Project > Project Settings > Input Map.)

const ACTIONS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_E],
	"chat": [KEY_ENTER, KEY_KP_ENTER],
	"hand": [KEY_H],
	"cycle_hat": [KEY_T],
	"glossary": [KEY_G],
	"mute": [KEY_M],
	"emote_1": [KEY_1], "emote_2": [KEY_2], "emote_3": [KEY_3],
	"emote_4": [KEY_4], "emote_5": [KEY_5], "emote_6": [KEY_6],
}


func _initialize() -> void:
	for action in ACTIONS:
		var events: Array = []
		for key in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			events.append(ev)
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.2, "events": events})
	print("save: ", ProjectSettings.save())
	quit()
