extends CharacterBody3D
## Armed patrol with line-of-sight checks and telegraphed fire.

const Portraits := preload("res://scripts/guard_portraits.gd")
const Person := preload("res://scripts/person_visual.gd")

var game: Node3D
var health := 100
var alive := true
var attack_left := 1.5
var visual: Node3D
var visor: MeshInstance3D
var patrol_origin := Vector3.ZERO
var elapsed := 0.0
var guard_index := 0
var bark: Label3D
var chase_memory := 0.0
var last_seen := Vector3.ZERO
var path: PackedVector2Array = PackedVector2Array()
var path_left := 0.0

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	patrol_origin = position
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	visual = Node3D.new()
	add_child(visual)
	Person.build(visual,Color("4b505a"),Color("b78a72"),Color("282623"),0,false,false,12+guard_index%3,13)
	visual.get_node("Body collider").collision_layer = 0
	var portrait := (int(game.patrol_start)+guard_index)%Portraits.FITS.size()
	if not Portraits.apply(visual,portrait):
		Person.sphere(visual,"Cap",Vector3(0,1.831,0),Vector3(.249,.114,.29),Color("252932"))
		PoofShapes.box(visual,Vector3(0,1.805,-.126),Vector3(.205,.017,.17),Color("252932"))
	visor = PoofShapes.box(visual, Vector3(.117,1.34,-.132), Vector3(.066,.038,.018), Color("ed8575"),false,1.2)
	PoofShapes.box(visual,Vector3(.19,1.035,-.44),Vector3(.093,.12,.53),Color("181f2b"))
	bark = game.world.persian(self, Vector3(0, 2.65, 0), "", Color("f9d7a0"), 24)
	bark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	refresh_language()

func refresh_language() -> void:
	bark.language = game.language
	bark.text_direction = TextServer.DIRECTION_RTL if game.language == "fa" else TextServer.DIRECTION_LTR
	if bark.text != "":
		bark.text = game.localize("guard_%d" % (guard_index % 3))

func _physics_process(delta: float) -> void:
	if not alive or not game.active:
		return
	elapsed += delta
	var target: Vector3 = game.player.global_position
	var flat := Vector3(target.x, global_position.y, target.z)
	var distance := global_position.distance_to(target)
	var visible := can_see_player()
	if distance < 23.0 and visible:
		chase_memory = 6.0
		last_seen = target
	else:
		chase_memory = maxf(0.0, chase_memory - delta)
	if chase_memory > 0.0:
		if flat.distance_to(global_position) > 0.01:
			look_at(flat, Vector3.UP)
		path_left -= delta
		if path_left <= 0.0:
			path_left = 0.35
			path = game.chase_path(global_position, last_seen)
		var waypoint := last_seen
		if path.size() > 1:
			waypoint = Vector3(path[1].x, global_position.y, path[1].y)
		var toward := waypoint - global_position
		toward.y = 0
		toward = toward.normalized()
		velocity.x = toward.x * (3.5 if distance > 2.3 else 0.0)
		velocity.z = toward.z * (3.5 if distance > 2.3 else 0.0)
		# Ranged attacks remain slow and telegraphed while the guards pursue.
		if visible:
			attack_left -= delta
		visor.material_override.albedo_color = Color("fff1c2") if attack_left < 0.4 else Color("ed8575")
		bark.text = game.localize("guard_%d" % (guard_index % 3))
		if attack_left <= 0.0 and visible:
			attack_left = 2.1
			game.tracer(global_position + Vector3(0, 1.25, 0), game.player.camera.global_position, Color("ff726e"))
			game.player.take_damage(8)
	else:
		attack_left = 1.2
		bark.text = ""
		var patrol_target := patrol_origin + Vector3(sin(elapsed * 0.35) * 1.8, 0, 0)
		var drift := patrol_target - global_position
		drift.y = 0
		velocity.x = clampf(drift.x, -0.8, 0.8)
		velocity.z = clampf(drift.z, -0.8, 0.8)
		if drift.length() > 0.1:
			look_at(global_position + drift, Vector3.UP)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	move_and_slide()
	var running := Vector2(velocity.x, velocity.z).length() > 0.3
	Person.walk_pose(visual,elapsed*10,1.0 if running else 0.0)
	visual.get_node("Right arm").rotation.x = .2
	visual.get_node("Right arm/Forearm").rotation.x = 1.16

func can_see_player() -> bool:
	var from := global_position + Vector3(0, 1.5, 0)
	var query := PhysicsRayQueryParameters3D.create(from, game.player.camera.global_position, 1 | 2, [get_rid()])
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	return not result.is_empty() and result.collider == game.player

func take_damage(amount: int, point: Vector3) -> void:
	if not alive:
		return
	health -= amount
	game.impact(point, true)
	if health <= 0:
		alive = false
		bark.text = ""
		visual.rotation = Vector3.ZERO
		collision_layer = 0
		collision_mask = 0
		game.guards_defeated += 1
		var tween := create_tween()
		tween.tween_property(visual, "rotation:x", -PI / 2.0, 0.3)
		tween.parallel().tween_property(visual, "position:y", 0.22, 0.3)
		# Bodies stay in the level; no smoke or disappearing death effect.
