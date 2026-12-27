extends Node3D
## The west courtyard is open to the lane. Its errand never advances the family story.
const Props := preload("res://scripts/domestic_props.gd")
const Person := preload("res://scripts/person_visual.gd")
const TILE := preload("res://assets/textures/interiors/garden_tile.svg")
const BRICK := preload("res://assets/textures/interiors/courtyard_brick.svg")
const OCHRE := Color("c5895d")
const JADE := Color("226365")
const IVORY := Color("f4dbaf")
const HERBS := Vector3(-37,0,-36)
const KITCHEN := Vector3(-52,0,-5)
enum Errand { ASK, MINT, RETURN, BOWL, SHARED }
var chapter: Node3D
var progress := Errand.ASK
var stalls: Array[Node3D] = []
var vendors: Array[Node3D] = []
var lamps: Array[OmniLight3D] = []
var soup: Node3D
var mint: Node3D
const TASKS := ["sarv_ask","sarv_pick","sarv_carry","sarv_give"]

func _ready() -> void:
	chapter = get_parent()
	var floor_mesh := PoofShapes.box(self, Vector3(-44.5,-.21,-20), Vector3(45,.4,62), Color("cdb699"), true)
	floor_mesh.material_override.albedo_texture = BRICK
	floor_mesh.material_override.uv1_scale = Vector3(40,49,1)
	masonry(Vector3(-67,1.5,-20), Vector3(.25,3,62))
	for z in [-51,11]:
		masonry(Vector3(-44.5,1.5,z), Vector3(45,3,.25))
	for z in [-37, -3]:
		masonry(Vector3(-22,1.5,z), Vector3(.3,3,28))
	arcade(Vector3(-22,0,-20), 1, PI/2)
	arcade(Vector3(-44,0,-44), 5, 0)
	arcade(Vector3(-44,0,4), 5, PI)
	arcade(Vector3(-61,0,-20), 7, PI/2)
	fountain()
	for side in [-1,1]:
		for i in 4:
			var at := Vector3(-56+i*8,0,-20+side*9)
			garden(at, i + (4 if side == 1 else 0))
	stall(HERBS, false)
	stall(KITCHEN, true)
	var seats := [Vector3(-30,0,-32), Vector3(-59,0,-8), Vector3(-27,0,-12)]
	for i in seats.size():
		var at: Vector3 = seats[i]
		var guest: Node3D = chapter.person(at, Color("476565"), 3, Color("392729"), [1,8,9][i])
		guest.rotation.y = PI/2
		Props.chair(self, at, PI/2)
		Person.sit(guest)
		Props.table(self, at+Vector3.LEFT*.82, Vector2(.8,.8))
		Props.tea_glass(self, at+Vector3(-.65,.79,0))
	chapter.neighborhood.add_walker(chapter.person(Vector3(-58,0,-35), Color("915743"), 1), Vector3(-58,0,-5))
	chapter.neighborhood.add_walker(chapter.person(Vector3(-31,0,-15), Color("58687a"), 4), Vector3(-55,0,-15))
	set_night(false)
	restore(Errand.ASK)

func masonry(at: Vector3, size: Vector3) -> void:
	var wall := PoofShapes.box(self, at, size, Color("e1b891"), true)
	wall.material_override.albedo_texture = BRICK
	wall.material_override.uv1_scale = Vector3(maxf(size.x,size.z),size.y,1)

func lamp(parent: Node3D, at: Vector3) -> void:
	Props.round_shape(parent,at,.19,.46,IVORY).material_override = PoofShapes.material(IVORY,.6)
	for y in [-.24,.24]:
		Props.round_shape(parent,at+Vector3.UP*y,.23,.07,Props.WOOD)
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = at-Vector3.UP*.3
	light.light_color = Color("ffd6a0")
	light.light_energy = 3.8
	light.omni_range = 8
	lamps.append(light)

func arcade(at: Vector3, bays: int, yaw: float) -> void:
	var row := Node3D.new()
	add_child(row)
	row.position = at
	row.rotation.y = yaw
	var width := bays * 6.0
	PoofShapes.box(row,Vector3(0,5.45,-1.4),Vector3(width+.8,.32,3.7),OCHRE)
	var frieze := PoofShapes.box(row,Vector3(0,5.41,.47),Vector3(width+.8,.41,.09),Color.WHITE)
	frieze.material_override.albedo_texture = TILE
	frieze.material_override.uv1_scale.x = width/.41
	var arches := MultiMesh.new()
	arches.transform_format = MultiMesh.TRANSFORM_3D
	arches.use_colors = true
	var stone := BoxMesh.new()
	stone.size = Vector3(.63,.61,.72)
	arches.mesh = stone
	arches.instance_count = bays*15
	var arch_row := MultiMeshInstance3D.new()
	arch_row.multimesh = arches
	var masonry := PoofShapes.material(Color.WHITE)
	masonry.vertex_color_use_as_albedo = true
	arch_row.material_override = masonry
	row.add_child(arch_row)
	for i in range(bays+1):
		var x := 6*i-width/2
		PoofShapes.box(row,Vector3(x,2.65,0),Vector3(.64,5.3,.64),OCHRE,true)
		for h in [.23,2.34]:
			PoofShapes.box(row,Vector3(x,h,0),Vector3(.82,.26,.82),JADE)
		if i == bays:
			break
		# Voussoirs follow a semicircle above a clear pedestrian opening.
		for k in 15:
			var angle := PI*(k+.5)/15
			var pos := Vector3(x+3+2.75*cos(angle),2.42+2.75*sin(angle),0)
			arches.set_instance_transform(i*15+k,Transform3D(Basis(Vector3.BACK,angle-PI/2),pos))
			arches.set_instance_color(i*15+k,IVORY if k%2 else OCHRE)
		if i%2 == 0:
			Props.round_shape(row,Vector3(x+3,4.65,-1),.026,1.4,Props.WOOD)
			lamp(row,Vector3(x+3,3.75,-1))
	if bays == 1:
		for side in [-1,1]:
			var board := PoofShapes.box(row,Vector3(0,3.69,side*.45),Vector3(4,.69,.12),JADE)
			var sign: Label3D = chapter.label_at(board,Vector3(0,0,side*.07),"sarv_square" if side == 1 else "sarv_exit")
			sign.rotation.y = 0 if side == 1 else PI
			sign.pixel_size = .009

func garden(at: Vector3, index: int) -> void:
	PoofShapes.box(self,at+Vector3.UP*.18,Vector3(3.2,.36,4.6),IVORY,true)
	PoofShapes.box(self,at+Vector3.UP*.37,Vector3(2.93,.06,4.31),Color("55673b"))
	var height := 4.4+sin(index*3.7)
	Props.round_shape(self,at+Vector3.UP*1.5,.18,2.6,Props.WOOD)
	for j in 8:
		var angle := j*2.4+index
		var offset := Vector3(cos(angle),height-.22*j,sin(angle))
		Person.sphere(self,"Canopy",at+offset,Vector3(2.1,2.3,2.2),Color("37573d").lightened(j*.022))
	for j in 9:
		var pos := at+Vector3(1.15*cos(j*2.4),.54,1.85*sin(j*2.4))
		Person.sphere(self,"Wallflower",pos,Vector3(.45,.28,.43),Color("758344"))
		Person.sphere(self,"Petals",pos+Vector3.UP*.15,Vector3(.24,.13,.23),Color("dc9845") if j%2 else IVORY)

func fountain() -> void:
	var center := Vector3(-44,0,-20)
	PoofShapes.box(self,center+Vector3.UP*.24,Vector3(14,.48,5),JADE,true)
	var water := PoofShapes.box(self,center+Vector3.UP*.49,Vector3(13.6,.04,4.6),Color("358d99"))
	water.material_override.roughness = .22
	for side in [-1,1]:
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			var edge := PoofShapes.box(self,center+Vector3.UP*.53+axis*side*(6.9 if axis.x else 2.4),Vector3(14,.2,.24) if axis.z else Vector3(.24,.2,4.6),Color.WHITE)
			edge.material_override.albedo_texture = TILE
			edge.material_override.uv1_scale.x = 28
	for x in [-4,0,4]:
		var base: Vector3 = center+Vector3.RIGHT*x
		Props.round_shape(self,base+Vector3.UP*.83,.17,.68,IVORY)
		var basin := Props.round_shape(self,base+Vector3.UP*1.14,.69,.3,JADE)
		basin.mesh.bottom_radius = .25
		Props.round_shape(self,base+Vector3.UP*1.3,.63,.035,Color("72bcc0"))
		var jet := GPUParticles3D.new()
		jet.amount = 52
		jet.lifetime = .95
		var spray := ParticleProcessMaterial.new()
		spray.direction = Vector3.UP
		spray.spread = 8
		spray.initial_velocity_min = 3.1
		spray.initial_velocity_max = 4.25
		jet.process_material = spray
		var drop := SphereMesh.new()
		drop.radius = .025
		drop.height = .11
		drop.radial_segments = 6
		drop.rings = 3
		drop.material = PoofShapes.material(Color("acdfdc"),.24)
		jet.draw_pass_1 = drop
		add_child(jet)
		jet.position = base+Vector3.UP*1.32

func stall(at: Vector3, kitchen: bool) -> void:
	var shop := Node3D.new()
	stalls.append(shop)
	add_child(shop)
	shop.position = at
	shop.rotation.y = PI if kitchen else 0
	var vendor: Node3D = chapter.person(at+Vector3.BACK*(1.15 if kitchen else -1.15), Color("924f34") if kitchen else JADE, 2 if kitchen else 0,Color("493832"), 10 if kitchen else 15)
	vendor.rotation.y = 0 if kitchen else PI
	vendors.append(vendor)
	if kitchen:
		PoofShapes.box(vendor, Vector3(0,1.09,-.15), Vector3(.32,.57,.023), IVORY)
	else:
		Person.reading_glasses(vendor.get_node("Gaze"))
	var cloth := Color("a34332") if kitchen else JADE
	for x in [-3.0,3.0]:
		PoofShapes.box(shop,Vector3(x,1.6,0),Vector3(.13,3.2,.13),Props.WOOD,true)
	PoofShapes.box(shop,Vector3(0,1.56,-2.75),Vector3(6.2,3.12,.2),OCHRE,true)
	for i in 15:
		var stripe := cloth if i%2 == 0 else IVORY
		PoofShapes.box(shop,Vector3((i-7)*.44,3.15,-.88),Vector3(.44,.09,4.2),stripe).rotation.x = .1
		PoofShapes.box(shop,Vector3((i-7)*.44,2.78,1.2),Vector3(.44,.32,.07),stripe)
	PoofShapes.box(shop,Vector3(0,2.3,.45),Vector3(5.9,.55,.08),cloth)
	chapter.label_at(shop,Vector3(0,2.31,.51),"sarv_kitchen" if kitchen else "sarv_herbs")
	PoofShapes.box(shop,Vector3(0,.47,0),Vector3(5.94,.94,.9),Props.WOOD,true)
	PoofShapes.box(shop,Vector3(0,.96,0),Vector3(6,.08,1),IVORY)
	lamp(shop,Vector3(2.45,2.5,-1))
	if kitchen:
		var tile := PoofShapes.box(shop,Vector3(0,1.36,-2.62),Vector3(6,.8,.08),Color.WHITE)
		tile.material_override.albedo_texture = TILE
		tile.material_override.uv1_scale = Vector3(14,2,1)
		PoofShapes.box(shop,Vector3(0,.46,-2.18),Vector3(6,.92,.8),JADE,true)
		for i in 6:
			var jar := Vector3(-2.2 + i*.84,1.08,-2.17)
			Props.round_shape(shop,jar,.135,.32, [Color("d19f45"), IVORY, Color("92653c")][i%3])
			Props.round_shape(shop,jar+Vector3.UP*.18,.15,.05,Props.WOOD)
		for x in [-1.9,1.9]:
			for side in [-1,1]:
				PoofShapes.box(shop,Vector3(x+side*.46,1.42,0),Vector3(.2,.055,.11),Props.WOOD)
			steam(shop,Vector3(x,1.59,0))
			Props.round_shape(shop,Vector3(x,1.26,0),.44,.52,Color("ae663c"))
			Props.round_shape(shop,Vector3(x,1.53,0),.46,.06,IVORY)
			Props.round_shape(shop,Vector3(x,1.57,0),.41,.03,Color("626637"))
			PoofShapes.box(shop,Vector3(x+.18,1.77,0),Vector3(.045,.63,.045),Props.WOOD).rotation.z = -.5
		for i in 5:
			Props.round_shape(shop,Vector3(-.91,1.06+.055*i,0),.19,.13,IVORY).mesh.bottom_radius = .1
		soup = Node3D.new()
		shop.add_child(soup)
		Props.round_shape(soup,Vector3(0,1.08,.2),.2,.16,JADE).mesh.bottom_radius = .1
		Props.round_shape(soup,Vector3(0,1.16,.2),.185,.01,Color("737538"))
	else:
		greengrocer(shop)

func greengrocer(shop: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1404
	var trim := PoofShapes.box(shop,Vector3(0,.8,.46),Vector3(5.94,.22,.02),Color.WHITE)
	trim.material_override.albedo_texture = TILE
	trim.material_override.uv1_scale.x = 27
	# A low stock shelf leaves the aisle behind the counter open.
	PoofShapes.box(shop,Vector3(0,.49,-2.34),Vector3(5.9,.98,.58),JADE,true)
	PoofShapes.box(shop,Vector3(0,1,-2.34),Vector3(5.9,.06,.64),Props.WOOD)
	var produce: Array[Transform3D] = []
	var colors: Array[Color] = []
	# Citrus, apples, pears and cucumbers flank the mint and the scale.
	var fruit: Array[Color] = [Color("ee8822"), Color("bb3030"), Color("cebe52"), Color("39713a")]
	for i in 4:
		var x := [-2.23, -1.13, 1.13, 2.23][i] as float
		var crate := Node3D.new()
		shop.add_child(crate)
		crate.position = Vector3(x,1.12,0)
		crate.rotation.x = .24
		PoofShapes.box(crate,Vector3.ZERO,Vector3(1,.045,.78),Props.WOOD)
		for side in [-1,1]:
			PoofShapes.box(crate,Vector3(side*.49,.08,0),Vector3(.035,.19,.78),Props.WOOD)
			for h in [.05,.14]:
				PoofShapes.box(crate,Vector3(0,h,side*.38),Vector3(1,.073,.026),Color("b27e49"))
		for layer in 3:
			for row in 5-layer:
				for col in 7-layer:
					var pos := Vector3((col-3+layer*.5)*.133,.092+.102*layer,(row-2+layer*.5)*.136)
					pos += Vector3(rng.randf_range(-.008,.008),rng.randf_range(-.01,.01),0)
					var size := Vector3(.13,.13,.13) * rng.randf_range(.92,1.05)
					if i == 3:
						size = Vector3(.077,.078,.205)
					elif i == 1:
						size.y *= .88
					var pose := crate.transform * Transform3D(Basis(Vector3.UP,rng.randf_range(-.2,.2)),pos)
					var tint := fruit[i].lightened(rng.randf_range(0,.14)).darkened(rng.randf_range(0,.17))
					produce.append(pose.scaled_local(size))
					colors.append(tint)
					if i == 2:
						produce.append(pose.translated_local(Vector3.UP*.056).scaled_local(size*.65))
						colors.append(tint)
					if i in [1,2] and layer == 2:
						produce.append(pose.translated_local(Vector3.UP*(.073 if i == 1 else .11)).scaled_local(Vector3(.012,.045,.012)))
						colors.append(Props.WOOD)
	for i in 7:
		var x := (i-3)*.79
		var tint := Color("568348") if i%3 else Color("b88452")
		for h in [1.09,1.21]:
			PoofShapes.box(shop,Vector3(x,h,-2.08),Vector3(.75,.1,.03),Color("ba8855"))
		for j in 6:
			var pos := Vector3(x+.235*(j%3-1),1.26+rng.randf_range(-.02,.04),-2.24-.24*(j/3))
			produce.append(Transform3D(Basis(Vector3.FORWARD,rng.randf_range(-.45,.45)),pos).scaled_local(Vector3(.22,.3,.22)))
			colors.append(tint.darkened(rng.randf_range(0,.23)))
	display_batch(shop,produce,colors)
	var scale_at := Vector3(-.29,1.06,.05)
	PoofShapes.box(shop,scale_at,Vector3(.38,.12,.41),JADE)
	Props.round_shape(shop,scale_at+Vector3.UP*.16,.14,.21,IVORY)
	var dial := Props.round_shape(shop,scale_at+Vector3(0,.145,.15),.135,.045,IVORY)
	dial.rotation.x = PI/2
	PoofShapes.box(shop,scale_at+Vector3(-.027,.18,.18),Vector3(.012,.11,.012),Color("9d2719")).rotation.z = .62
	Props.round_shape(shop,scale_at+Vector3.UP*.31,.24,.105,Color("b0babb")).mesh.bottom_radius = .11
	mint = Node3D.new()
	shop.add_child(mint)
	mint.position = Vector3(.24,1.04,.07)
	Props.round_shape(shop,mint.position+Vector3.UP*.05,.19,.17,Color("bc7542")).mesh.bottom_radius = .145
	produce.clear()
	colors.clear()
	for i in 72:
		var angle := i * 2.4
		var leaf := Basis(Vector3.UP,angle) * Basis(Vector3.RIGHT,rng.randf_range(.34,1.32))
		var pos := leaf.y * rng.randf_range(.14,.24) + Vector3.UP*.12
		produce.append(Transform3D(leaf,pos).scaled_local(Vector3(.079,.17,.022)))
		colors.append(Color("397337").lightened(rng.randf_range(0,.28)))
	display_batch(mint,produce,colors)

func display_batch(parent: Node3D, poses: Array[Transform3D], colors: Array[Color]) -> void:
	var shape := SphereMesh.new()
	shape.radial_segments = 10
	shape.rings = 5
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = shape
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i,poses[i])
		batch.set_instance_color(i,colors[i])
	var display := MultiMeshInstance3D.new()
	display.multimesh = batch
	var mat := PoofShapes.material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	display.material_override = mat
	display.visibility_range_end = 32
	parent.add_child(display)

func steam(parent: Node3D, at: Vector3) -> void:
	var mist := GPUParticles3D.new()
	mist.amount = 10
	mist.lifetime = 1.6
	var flow := ParticleProcessMaterial.new()
	flow.direction = Vector3.UP
	flow.gravity = Vector3(.06,.24,0)
	flow.initial_velocity_min = .16
	flow.initial_velocity_max = .32
	flow.spread = 32
	flow.scale_min = .35
	flow.scale_max = 1.1
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0,.24,1])
	fade.colors = PackedColorArray([Color(1,1,1,0),Color(1,1,1,.1),Color(1,1,1,0)])
	flow.color_ramp = GradientTexture1D.new()
	flow.color_ramp.gradient = fade
	mist.process_material = flow
	var puff := SphereMesh.new()
	puff.radius = .11
	puff.height = .32
	puff.radial_segments = 8
	puff.rings = 4
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = material
	mist.draw_pass_1 = puff
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mist)
	mist.position = at

func _process(delta: float) -> void:
	if not chapter.game.active:
		return
	var eye: Vector3 = chapter.game.player.camera.global_position
	for i in vendors.size():
		var actor := vendors[i]
		var focus := stalls[i].position+Vector3.UP*1.25
		if actor.position.distance_squared_to(eye) < 25 and actor.to_local(eye).z < 0:
			focus = eye
		Person.look_toward(actor,focus,delta)

func set_night(night: bool) -> void:
	for light in lamps:
		light.visible = night

func restore(value: int) -> void:
	progress = value
	mint.visible = progress < Errand.RETURN
	soup.visible = progress == Errand.BOWL or progress == Errand.SHARED
	if progress == Errand.SHARED:
		if soup.get_parent() != stalls[0]:
			soup.reparent(stalls[0],false)
		soup.position = Vector3(0,.17,0)

func task_key() -> String:
	return "sarv_home" if progress == Errand.SHARED else TASKS[progress]

func destination() -> Vector3:
	if progress == Errand.SHARED:
		return Vector3(-22, 0, -20)
	return KITCHEN if progress%2 == 0 else HERBS

func action() -> String:
	for i in stalls.size():
		if chapter.game.near_and_visible(stalls[i]):
			return task_key() if progress < Errand.SHARED and i != progress%2 else "sarv_chat"
	return ""

func interact(key: String) -> void:
	if key == "sarv_chat":
		chapter.game.notify("sarv_chat_%d" % (0 if chapter.game.near_and_visible(stalls[0]) else 1), 5)
		return
	restore(progress+1)
	chapter.game.notify("sarv_hint_%d" % progress, 8)
	chapter.game.save_left = 0.0
