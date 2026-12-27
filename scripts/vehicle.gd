extends Node3D

const SEDAN := preload("res://assets/models/sedan.glb")
const COUPE := preload("res://assets/models/coupe.glb")
const CLASSIC := preload("res://assets/models/classic.glb")
const RADIUS := .333
var wheels: Array[Node3D] = []
var steering: MeshInstance3D
var roll := 0.0
var turn := 0.0

func _init(design: PackedScene, at: Vector3, heading := 0.0) -> void:
	position = at
	rotation.y = heading
	var model := design.instantiate()
	add_child(model)
	var body := AnimatableBody3D.new()
	body.name = "Car collider"
	body.sync_to_physics = false
	body.collision_mask = 0
	add_child(body)
	var collision := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(1.816,1.28 if design == COUPE else 1.46,4.34)
	collision.shape = bounds
	collision.position.y = bounds.size.y*.5+.1
	body.add_child(collision)
	if design != SEDAN:
		return
	name = "Family car"
	var shell: MeshInstance3D = model.get_node("Coachwork")
	for i in shell.mesh.get_surface_count():
		if shell.mesh.surface_get_material(i).resource_name == "Glass":
			var glass := PoofShapes.material(Color(.3,.54,.62,.14))
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			shell.set_surface_override_material(i,glass)
	for i in 4:
		wheels.append(model.get_node("Wheel%d" % i))
	steering = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = .14
	ring.outer_radius = .165
	ring.rings = 24
	ring.ring_segments = 6
	steering.mesh = ring
	steering.material_override = PoofShapes.material(Color("303634"))
	steering.position = Vector3(-.4,1.09,-.68)
	steering.rotation.x = .9
	add_child(steering)
	PoofShapes.box(steering,Vector3.ZERO,Vector3(.3,.036,.052),Color("35373a"))

func travel(distance: float, yaw_change: float, delta: float) -> void:
	roll = wrapf(roll-distance/RADIUS,-PI,PI)
	var target := clampf(atan(2.54*yaw_change/distance),-.49,.49) if absf(distance) > .0001 else 0.0
	turn = move_toward(turn,target,delta*3.6)
	for i in wheels.size():
		var steer := turn if i%2 == 0 else 0.0
		wheels[i].basis = Basis(Vector3.UP,PI/2+steer) * Basis(Vector3.BACK,roll)
	steering.basis = Basis(Vector3.RIGHT,.9) * Basis(Vector3.UP,turn*3)
