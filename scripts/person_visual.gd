extends RefCounted
const Citizen := preload("res://scripts/citizen_rig.gd")
const Model := preload("res://scripts/character_mesh.gd")

static func build(parent: Node3D, clothes: Color, skin: Color, hair: Color, style: int, scarf: bool = false, tattoo: bool = false, portrait := -1, uniform := -1) -> void:
	# All pieces belong to the character root so existing scene animation can move it.
	var body := AnimatableBody3D.new()
	body.name = "Body collider"
	# The character root is animated directly; keep this child at the root's transform.
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.28
	capsule_shape.height = 1.7
	collision.shape = capsule_shape
	collision.position.y = 0.9
	body.add_child(collision)
	if portrait < 0:
		var choices := [0,1,2,8,9,10] if style in [1,2,3] or scarf else [4,5,6,7,14,15]
		portrait = choices[clothes.to_rgba32()%choices.size()]
	var tile := uniform if uniform >= 0 else portrait
	Citizen.new().build(parent,tile,skin)
	Model.head_parts(parent,portrait,style,hair)
	Model.part(parent,"Neck",Vector3(0,1.532,.012),Model.cut("neck",[
		Vector3(-.08,.118,.093),Vector3(-.043,.083,.076),Vector3(-.006,.059,.064),
		Vector3(.035,.055,.06),Vector3(.084,.065,.071),Vector3(.116,.056,.059)]),skin.darkened(.06))
	for side in [-1, 1]:
		sphere(parent, "Ear", Vector3(side*.096,1.673,.004), Vector3(.028,.069,.039),skin)
	var mouth := Marker3D.new()
	mouth.name = "Smile"
	mouth.position = Vector3(0,1.621,-.124)
	parent.add_child(mouth)
	if scarf:
		sphere(parent,"Loose scarf",Vector3(0,1.82,.045),Vector3(.24,.11,.25),Color("a8899a"))
	if tattoo:
		PoofShapes.box(parent.get_node("Right arm/Forearm"), Vector3(0, 0, -0.055), Vector3(0.04, 0.1, 0.006), Color("344457"))
	for side in [-1, 1]:
		var tear := sphere(parent, "Tear left" if side < 0 else "Tear right", Vector3(side * 0.042, 1.665, -0.113), Vector3(0.019, 0.05, 0.013), Color("8bcad1"))
		tear.visible = false
	remember_pose(parent)

static func remember_pose(parent: Node3D) -> void:
	var rest: Dictionary = {}
	for part in parent.get_children():
		if part is Node3D and not part is PhysicsBody3D:
			rest[part] = part.transform
	parent.set_meta("standing_pose", rest)

static func articulate_head(actor: Node3D) -> void:
	# The face, hair and ears turn as one unit about the base of the neck.
	var pivot := Node3D.new()
	pivot.name = "Gaze"
	pivot.position.y = 1.52
	actor.add_child(pivot)
	for part in actor.get_children():
		if (part is MeshInstance3D or part is Marker3D) and part.position.y > 1.54:
			var offset: Vector3 = part.position - pivot.position
			part.reparent(pivot, false)
			part.position = offset
	remember_pose(actor)

static func look_toward(actor: Node3D, target: Vector3, delta: float, nod := 0.0) -> void:
	var pivot: Node3D = actor.get_node("Gaze")
	var direction := actor.to_local(target) - pivot.position
	var yaw := clampf(atan2(-direction.x, -direction.z), -0.84, 0.84)
	var pitch := clampf(atan2(direction.y, Vector2(direction.x, direction.z).length()), -0.27, 0.23)
	pivot.rotation.y = rotate_toward(pivot.rotation.y, yaw, delta * 2.6)
	pivot.rotation.x = rotate_toward(pivot.rotation.x, pitch + nod, delta * 1.4)

static func reading_glasses(pivot: Node3D) -> void:
	var brass := Color("79644c")
	for side in [-1, 1]:
		var lens := MeshInstance3D.new()
		var rim := TorusMesh.new()
		rim.inner_radius = 0.029
		rim.outer_radius = 0.033
		rim.rings = 20
		rim.ring_segments = 6
		lens.mesh = rim
		lens.material_override = PoofShapes.material(brass)
		lens.position = Vector3(side * 0.043, 0.184, -0.137)
		lens.rotation.x = PI / 2
		lens.scale.z = 0.76
		pivot.add_child(lens)
		PoofShapes.box(pivot, Vector3(side * 0.084, 0.187, -0.071), Vector3(0.006, 0.007, 0.13), brass)
	PoofShapes.box(pivot, Vector3(0, 0.187, -0.141), Vector3(0.026, 0.006, 0.006), brass)

static func stand(parent: Node3D) -> void:
	var rest: Dictionary = parent.get_meta("standing_pose")
	for part: Node3D in rest:
		part.transform = rest[part]
	var rig: Citizen = parent.get_node("Citizen")
	for i in 2:
		rig.elbows[i].rotation = Vector3.ZERO
		rig.legs(i,0,0,0)
	var collision: CollisionShape3D = parent.get_node("Body collider").get_child(0)
	collision.shape.height = 1.7
	collision.position.y = 0.9

static func walk_pose(parent: Node3D, phase: float, amount: float) -> void:
	var rig: Citizen = parent.get_node("Citizen")
	var bounce := .018 * amount * cos(phase * 2)
	var rest: Dictionary = parent.get_meta("standing_pose")
	for part: Node3D in rest:
		part.position.y = rest[part].origin.y + bounce
	for i in 2:
		var side := 2*i-1
		var swing := sin(phase) * side * .36 * amount
		var lift := maxf(0,cos(phase)*side)
		var knee := -lift * lift * .63 * amount
		rig.legs(i,swing,knee,-.52*(swing+knee))
		rig.arms[i].rotation.x = -swing * .8
		rig.elbows[i].rotation.x = (.16 + .13 * lift) * amount

static func sit(parent: Node3D) -> void:
	stand(parent)
	var rig: Citizen = parent.get_node("Citizen")
	for child: Node3D in parent.get_meta("standing_pose"):
		child.position.y -= .38
	for i in 2:
		rig.legs(i,PI/2,-PI/2,0)
	var collision := parent.get_node("Body collider").get_child(0) as CollisionShape3D
	collision.shape.height = 1.35
	collision.position.y = 0.7

static func sphere(parent: Node3D, name: String, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 10 if OS.has_feature("web") else 16
	shape.rings = 5 if OS.has_feature("web") else 8
	mesh.name = name
	mesh.mesh = shape
	mesh.position = at
	mesh.scale = size
	mesh.material_override = PoofShapes.material(color)
	parent.add_child(mesh)
	mesh.set_meta("part", name)
	return mesh
