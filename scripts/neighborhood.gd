extends Node3D
## Scenery outside the playable block. The chapter owns collisions and time.
const PAVING := preload("res://scripts/street.gdshader")
const FACADES := ["ac775d", "c49e78", "d5b998", "b79279", "a66c50"]
const TRIM := Color("dbc4a2")
const IRON := Color("364449")
var lit_windows := StandardMaterial3D.new()
var lamps: Array[OmniLight3D] = []
var solids: Array[Transform3D] = []
var colors: Array[Color] = []
var windows: Array[Transform3D] = []
var walking := preload("res://scripts/actor_motion.gd").new()
var walkers: Array[Dictionary] = []

func _ready() -> void:
	var pavement := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(44, 62)
	pavement.mesh = plane
	pavement.position = Vector3(0, -0.002, -20)
	var material := ShaderMaterial.new()
	material.shader = PAVING
	pavement.material_override = material
	add_child(pavement)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1403
	var matte := StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo = true
	for side in [-1, 1]:
		for i in 7:
			var origin := Vector3((-67.15 if side == -1 else 22.15), 0, -48 + i * 9)
			apartment(Transform3D(Basis(Vector3.UP, -side * PI / 2), origin), rng)
		flush_blocks(matte)
		for i in range(-5,5):
			var origin := Vector3(-18 + i * 9, 0, -20 + side * 31.15)
			apartment(Transform3D(Basis(Vector3.UP, PI if side == 1 else 0.0), origin), rng)
		flush_blocks(matte)
	for at in [Vector3(11.4,0,-12), Vector3(11.4,0,-26), Vector3(-12,0,-24), Vector3(-2,0,-24)]:
		streetlight(at)
	flush_blocks(matte)
	lit_windows.albedo_color = Color("50646a")
	lit_windows.emission = Color("ffbc70")
	set_night(false)

# Separate street fronts let the camera discard whole rows behind the player.
func flush_blocks(matte: Material) -> void:
	batch("Masonry and railings", solids, matte, colors)
	batch("Occupied flats", windows, lit_windows, [])
	solids.clear()
	colors.clear()
	windows.clear()

func batch(title: String, parts: Array[Transform3D], material: Material, tint: Array) -> void:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_colors = not tint.is_empty()
	group.mesh = BoxMesh.new()
	group.instance_count = parts.size()
	for i in parts.size():
		group.set_instance_transform(i, parts[i])
		if group.use_colors:
			group.set_instance_color(i, tint[i])
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = group
	node.material_override = material
	add_child(node)

func block(base: Transform3D, center: Vector3, size: Vector3, color: Color) -> void:
	solids.append(base * Transform3D(Basis.from_scale(size), center))
	colors.append(color)

func apartment(base: Transform3D, rng: RandomNumberGenerator) -> void:
	var floors := rng.randi_range(1, 4)
	var roof := 3.1 + 3 * floors
	var brick := Color(FACADES[rng.randi_range(0, FACADES.size()-1)])
	block(base, Vector3(0,roof/2,-3), Vector3(8.94,roof,6), brick)
	# The courtyard wall already provides the ground floor collision.
	block(base, Vector3(0,2.98,.3), Vector3(8.98,.16,.48), TRIM)
	if base.origin.distance_to(Vector3(22,0,-29)) > 5:
		block(base, Vector3(0,1.26,.31), Vector3(4.1,2.52,.08), IRON)
		for x in [-2.17,2.17]:
			block(base, Vector3(x,1.4,.35), Vector3(.23,2.8,.26), brick)
		block(base, Vector3(0,2.67,.41), Vector3(4.8,.22,.42), brick)
		for i in 14:
			block(base, Vector3(-1.89+.29*i,1.24,.37), Vector3(.25,2.35,.04), brick.darkened(.45))
		for x in [-.12,.12]:
			block(base, Vector3(x,1.12,.41), Vector3(.055,.32,.06), TRIM)
	block(base, Vector3(0,roof,-3), Vector3(9,.24,6.6), TRIM)
	block(base, Vector3(-2,roof+.8,-2), Vector3(2.7,1.6,2.8), brick.darkened(.2))
	block(base, Vector3(2,roof+.65,-1), Vector3(1.35,1.1,1.3), Color("799697"))
	for j in 5:
		block(base, Vector3(2,roof+.3+j*.16,-.33), Vector3(1,.055,.05), IRON)
	for floor_index in floors:
		var y := 4.55 + 3 * floor_index
		for x in [-2.85, 0.0, 2.85]:
			block(base, Vector3(x,y,.06), Vector3(2.12,1.98,.15), TRIM)
			var pos := Vector3(x,y,.16)
			var size := Vector3(1.91,1.79,.065)
			if rng.randf() < .32:
				windows.append(base * Transform3D(Basis.from_scale(size),pos))
			else:
				block(base,pos,size,IRON)
			block(base, Vector3(x,y,.21), Vector3(.07,1.8,.06), TRIM)
			block(base, Vector3(x,y+.47,.21), Vector3(2,.07,.06), TRIM)
		block(base, Vector3(0,y-1.36,.4), Vector3(4,.18,1.3), TRIM)
		for h in [0,.37,.74]:
			block(base, Vector3(0,y-1.15+h,1), Vector3(4,.05,.05), IRON)
		for x in [-1.95,0,1.95]:
			block(base, Vector3(x,y-.87,1), Vector3(.06,.98,.06), IRON)

func streetlight(at: Vector3) -> void:
	var base := Transform3D(Basis.IDENTITY,at)
	PoofShapes.box(self, at+Vector3(0,2.3,0), Vector3(.14,4.6,.14), IRON,true)
	block(base, Vector3(0,.25,0), Vector3(.32,.5,.32), IRON)
	block(base, Vector3(0,4.55,.61), Vector3(.1,.1,1.28), IRON)
	block(base, Vector3(0,4.55,1.3), Vector3(.46,.16,.8), IRON)
	windows.append(base * Transform3D(Basis.from_scale(Vector3(.4,.09,.7)),Vector3(0,4.43,1.3)))
	var lamp := OmniLight3D.new()
	lamp.position = at + Vector3(0,4.2,1.3)
	lamp.light_color = Color("ffd69a")
	lamp.light_energy = 3
	lamp.omni_range = 8
	add_child(lamp)
	lamps.append(lamp)

func set_night(night: bool) -> void:
	lit_windows.emission_enabled = night
	for lamp in lamps:
		lamp.visible = night

# Ambient walks never participate in the chapter's arrival conditions.
func add_walker(actor: Node3D, destination: Vector3) -> void:
	walkers.append({"actor": actor, "next": actor.position, "wait": 3.5})
	walking.walk(actor, [destination], 1.12)

func tick(delta: float, player: CharacterBody3D) -> void:
	walking.tick(delta, player)
	for walker in walkers:
		var actor: Node3D = walker.actor
		if walking.busy(actor):
			continue
		walker.wait -= delta
		if walker.wait <= 0:
			walking.walk(actor, [walker.next], 1.12)
			walker.next = actor.position
			walker.wait = 4.5
