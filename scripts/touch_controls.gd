extends Control
## Independent touch indices let players walk and turn at the same time.
var game: Node3D
const FONT := preload("res://assets/fonts/vazirmatn/Vazirmatn.ttf")
const WORDS := {
	"interact":["انجام","Use"], "pause":["درنگ","Pause"], "jump":["پرش","Jump"],
	"fire":["تیر","Fire"], "reload":["پر کن","Reload"], "holster":["تفنگ","Gun"],
	"drink":["آب","Drink"], "photograph":["نگاره","Photo"], "album":["یادها","Album"]
}
var held := {}
var stick := Vector2.ZERO
var table := false
var buttons := {}
const MOVE := ["left","right","forward","back"]
const RADIUS := 82.0

func _ready() -> void:
	z_index = 10
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(layout)
	layout()

func layout() -> void:
	buttons = {
		"pause": Vector2(size.x-56,58),
		"interact": size-Vector2(100,164),
		"jump": size-Vector2(234,109),
		"fire": size-Vector2(105,300),
		"reload": size-Vector2(224,250),
		"holster": size-Vector2(343,98),
		"photograph": size-Vector2(112,295),
		"drink": size-Vector2(345,99),
		"album": Vector2(size.x-172,58)
	}
	queue_redraw()

func enabled(action: String) -> bool:
	if table:
		return action == "pause"
	if action in ["fire","reload","holster"]:
		return not game.story_mode
	if action in ["photograph","drink"]:
		return game.story_mode
	return true

func _process(_delta: float) -> void:
	var overlay: bool = game.story_mode and (is_instance_valid(game.world.cards) or game.world.bakery.packing)
	if table != overlay or visible != game.active:
		table = overlay
		queue_redraw()
	if (not game.active or table) and not held.is_empty():
		reset()
	visible = game.active

func reset() -> void:
	for action in held.values():
		if InputMap.has_action(action):
			Input.action_release(action)
	held.clear()
	move_stick(Vector2.ZERO)

func move_stick(offset: Vector2) -> void:
	stick = offset.limit_length(RADIUS)
	var v := stick/RADIUS
	var values := [-v.x,v.x,-v.y,v.y]
	for i in 4:
		if values[i] > .12:
			Input.action_press(MOVE[i],values[i])
		else:
			Input.action_release(MOVE[i])
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or not game.active:
		return
	if event is InputEventScreenTouch:
		if table and event.position.distance_to(buttons.pause) >= 54:
			return
		if event.pressed:
			var action := "move" if event.position.x < size.x*.38 else "look"
			for key: String in buttons:
				if enabled(key) and event.position.distance_to(buttons[key]) < 54:
					action = key
					break
			if held.values().has(action):
				return
			held[event.index] = action
			match action:
				"move": move_stick(event.position-pad_center())
				"look": pass
				"pause": game.pause_run()
				"photograph": game.world.take_photo()
				"drink": game.world.drink()
				"album":
					game.pause_run()
					game.hud.open_album()
				_: Input.action_press(action)
		else:
			var action: String = held.get(event.index,"")
			held.erase(event.index)
			if action == "move":
				move_stick(Vector2.ZERO)
			elif InputMap.has_action(action):
				Input.action_release(action)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and not table:
		match held.get(event.index,""):
			"move": move_stick(event.position-pad_center())
			"look":
				game.player.rotate_y(-event.relative.x*.004)
				var camera: Camera3D = game.player.camera
				camera.rotation.x = clampf(camera.rotation.x-event.relative.y*.004,-1.45,1.45)
		get_viewport().set_input_as_handled()

func pad_center() -> Vector2:
	return Vector2(165,size.y-163)

func _draw() -> void:
	var ink := Color(0.03,.08,.09,.62)
	var line := Color(.93,.91,.81,.85)
	if not table:
		draw_circle(pad_center(),RADIUS,ink)
		draw_arc(pad_center(),RADIUS,0,TAU,48,line,2,true)
		draw_circle(pad_center()+stick,33,line)
	for key: String in buttons:
		if enabled(key):
			var at: Vector2 = buttons[key]
			draw_circle(at,47,ink)
			draw_arc(at,47,0,TAU,32,line,2,true)
			draw_string(FONT,at+Vector2(-45,8),WORDS[key][0 if game.language == "fa" else 1],HORIZONTAL_ALIGNMENT_CENTER,90,25,line)
