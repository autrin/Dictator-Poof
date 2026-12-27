extends Node3D
## Map choreography controls to the skinned Blender body, in actor-local metres.
const BODY := preload("res://assets/models/citizen.glb")
const FABRIC := preload("res://assets/characters/wardrobe.png")
var skeleton: Skeleton3D
var torso: Node3D
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var hips: Array[int] = []
var knees: Array[int] = []
var feet: Array[int] = []
var controls: Array[Node3D] = []
var joints: Array[int] = []
var bind: Array[Transform3D] = []
var last: Array[Transform3D] = []
var previous_offset := Vector3.ZERO

func build(actor: Node3D, tile: int, skin: Color) -> void:
	name = "Citizen"
	actor.add_child(self)
	var model := BODY.instantiate()
	add_child(model)
	skeleton = model.get_node("Rig/Skeleton3D")
	var body: MeshInstance3D = skeleton.get_node("Body")
	body.custom_aabb = AABB(Vector3(-1,0,-1),Vector3(2,2,2))
	var jacket := PoofShapes.material(Color.WHITE)
	jacket.albedo_texture = FABRIC
	jacket.uv1_scale = Vector3(.25,.25,1)
	jacket.uv1_offset = Vector3(tile%4,tile/4,0)*.25
	body.set_surface_override_material(0,jacket)
	body.set_surface_override_material(1,PoofShapes.material(skin))
	body.set_surface_override_material(2,PoofShapes.material(Color("343842") if tile%3 else Color("423934")))
	torso = Node3D.new()
	torso.name = "Torso"
	actor.add_child(torso)
	link(torso,"Chest")
	for i in 2:
		var suffix := "L" if i == 0 else "R"
		var side := "Left" if i == 0 else "Right"
		var arm := Node3D.new()
		arm.name = side + " arm"
		arm.position = Vector3((2*i-1)*.214,1.43,0)
		arm.rotation.z = (2*i-1)*.10
		actor.add_child(arm)
		var forearm := Node3D.new()
		forearm.name = "Forearm"
		forearm.position.y = -.32
		arm.add_child(forearm)
		var palm := Marker3D.new()
		palm.name = side + " hand"
		palm.position.y = -.33
		forearm.add_child(palm)
		arms.append(arm)
		elbows.append(forearm)
		link(arm,"Arm"+suffix)
		link(forearm,"Elbow"+suffix)
		hips.append(skeleton.find_bone("Hip"+suffix))
		knees.append(skeleton.find_bone("Knee"+suffix))
		feet.append(skeleton.find_bone("Foot"+suffix))
	process_priority = 10
	sync_upper_body()

func link(control: Node3D, joint: String) -> void:
	var index := skeleton.find_bone(joint)
	var rest := skeleton.get_bone_global_rest(index)
	controls.append(control)
	joints.append(index)
	bind.append(rest if control == torso else Transform3D(rest.basis,Vector3.ZERO))
	last.append(Transform3D.IDENTITY)

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		sync_upper_body()

func sync_upper_body() -> void:
	var changed := position != previous_offset
	previous_offset = position
	for i in controls.size():
		if controls[i].transform != last[i]:
			last[i] = controls[i].transform
			changed = true
	if not changed:
		return
	for i in joints.size():
		var pose := last[i]
		if i == 2 or i == 4:
			pose = last[i-1] * pose
		pose.origin -= position
		skeleton.set_bone_global_pose(joints[i],pose * bind[i])

func legs(i: int, hip: float, knee: float, ankle: float) -> void:
	skeleton.set_bone_pose_rotation(hips[i],Quaternion(Vector3.RIGHT,hip))
	skeleton.set_bone_pose_rotation(knees[i],Quaternion(Vector3.RIGHT,knee))
	skeleton.set_bone_pose_rotation(feet[i],Quaternion(Vector3.RIGHT,ankle))
