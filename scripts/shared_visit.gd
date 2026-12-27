extends Node
## Two guests share movement in the family district. Story state stays local.
const Person := preload("res://scripts/person_visual.gd")
var relay: JavaScriptObject
var room: String
var session := Crypto.new().generate_random_bytes(16).hex_encode()
var guest: Node3D
var destination: Vector3
var yaw := 0.0
var phase := 0.0
var cooldown := 0.0
var game: Node

func _ready() -> void:
	game = get_parent().game
	var browser = JavaScriptBridge.get_interface("window")
	var location = browser.location
	relay = JavaScriptBridge.get_interface("Sarv")
	room = str(location.hash).trim_prefix("#")
	if room.length() != 32 or not room.is_valid_hex_number(false):
		room = Crypto.new().generate_random_bytes(16).hex_encode()
		browser.prompt(game.localize("invite_link"), location.origin + location.pathname + "#" + room)
	else:
		game.player.position.z += 1.5
	game.notify("visit_wait", 8)

func _process(delta: float) -> void:
	cooldown -= delta
	if cooldown <= 0:
		if relay.session == session:
			if relay.pose == "error":
				disconnected()
				return
			receive(relay.pose)
		var p: Vector3 = game.player.position
		var data := [room, session, p.x, p.y, p.z, wrapf(game.player.rotation.y, -PI, PI)]
		cooldown = 0.15
		relay.send(JSON.stringify(data))
	if not is_instance_valid(guest) or not guest.visible:
		return
	var distance := guest.position.distance_to(destination)
	var blend := 1.0 - exp(-15.0 * delta)
	guest.position = destination if distance > 4 else guest.position.lerp(destination, blend)
	guest.rotation.y = lerp_angle(guest.rotation.y, yaw, blend)
	phase += delta * 9
	Person.walk_pose(guest, phase, minf(distance * 4, 1))

func receive(body: String) -> void:
	var pose: Variant = JSON.parse_string(body)
	if not pose is Array or pose.size() != 4:
		if is_instance_valid(guest) and guest.visible:
			guest.hide()
			game.notify("visit_left", 5)
		return
	destination = Vector3(pose[0], pose[1], pose[2])
	yaw = pose[3]
	if not is_instance_valid(guest):
		guest = get_parent().person(destination, Color("386b65"), 0, Color("352826"), 14)
		guest.get_node("Body collider").collision_layer = 0
		guest.hide()
	if not guest.visible:
		guest.position = destination
		guest.show()
		game.notify("visit_join", 5)

func disconnected() -> void:
	game.notify("visit_failed", 6)
	if is_instance_valid(guest):
		guest.queue_free()
	queue_free()
