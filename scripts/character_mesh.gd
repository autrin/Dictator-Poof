extends RefCounted
## Build the surfaces once per appearance. Only the articulation nodes move.
const FACES := preload("res://assets/characters/portraits.png")
static var surfaces := {}

static func part(parent: Node3D, title: String, at: Vector3, mesh: Mesh, tint: Color, texture: Texture2D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.set_meta("part", title)
	node.mesh = mesh
	node.position = at
	var mat := PoofShapes.material(tint)
	mat.albedo_texture = texture
	mat.roughness = .78
	node.material_override = mat
	parent.add_child(node)
	return node

static func join_rows(rows: Array, steps: int, key: String) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows:
		for point in row:
			tool.set_uv(point[1])
			tool.add_vertex(point[0])
	var stride := steps+1
	for y in rows.size()-1:
		for x in steps:
			var a := y*stride+x
			for index in [a,a+1,a+stride, a+1,a+stride+1,a+stride]:
				tool.add_index(index)
	tool.generate_normals()
	var mesh := tool.commit()
	surfaces[key] = mesh
	return mesh

# Local ellipses run from the chin to the crown. The front surface includes
# the bridge, nose tip, lips, brow ridge and recessed orbits.
static func head(id: int) -> ArrayMesh:
	var key := "head%d" % id
	if surfaces.has(key):
		return surfaces[key]
	var rows := []
	var female := id%8 < 4
	var width := (.093 if female else .099) + .002*(id%3)
	var origin := Vector2(id%4,id/4)
	var eyes := .35 if female else .30
	var lips := .79 if female else .74
	var rings := 28 if OS.has_feature("web") else 48
	var sides := 40 if OS.has_feature("web") else 64
	for j in rings + 1:
		var v := 1.0-float(j)/rings
		var y := .133-v*.26
		var w := sqrt(maxf(.0001,1.0-pow(absf(y/.134),2.35)))
		var jaw := 1.0-.17*smoothstep(.56,1.0,v)
		var t := clampf((v-.205)/.795,0,1)
		var row_v := remap(t,.0,.35,.019,eyes) if t<.35 else (remap(t,.35,.79,eyes,lips) if t<.79 else remap(t,.79,1,lips,.985))
		var row := []
		for i in sides + 1:
			var angle := TAU*(float(i)/sides-.5)
			var front := cos(angle)
			var x := width*w*jaw*sin(angle)
			var z := -.112*w*front
			if front>0:
				var u := x/width
				var bridge := exp(-pow(u/.136,2))*.019*exp(-pow((t-.46)/.2,2))
				var tip := exp(-pow(u/.19,2)-pow((t-.59)/.069,2))*.024
				var socket := exp(-pow((absf(u)-.40)/.24,2)-pow((t-.35)/.09,2))*.009
				var mouth := exp(-pow(u/.37,2)-pow((t-.79)/.093,2))*.012
				z += socket-bridge-tip-mouth-.021*smoothstep(.62,.95,t)
			var ty := row_v
			var tx := .5+.48*clampf(x/width,-.865,.865)
			if front < .55:
				var wrap := smoothstep(-.3,.25,front)
				tx = lerpf(.5+signf(sin(angle))*.32,tx,wrap)
				ty = lerpf(.5,ty,wrap)
			row.append([Vector3(x,y,z), (origin+Vector2(tx,ty))*.25])
		rows.append(row)
	return join_rows(rows,sides,key)

# Each profile ring gives height, half-width and depth, in metres.
static func cut(key: String, profile: Array) -> ArrayMesh:
	if surfaces.has(key):
		return surfaces[key]
	var rows := []
	var sides := 16 if OS.has_feature("web") else 32
	for r: Vector3 in profile:
		var row := []
		for i in sides + 1:
			var a := TAU*(float(i)/sides-.5)
			var x := sin(a)
			var z := cos(a)
			row.append([Vector3(x*r.y,r.x,-z*r.z),Vector2.ZERO])
		rows.append(row)
	return join_rows(rows,sides,key)

static func head_parts(actor: Node3D, id: int, style: int, hair: Color) -> void:
	var face := part(actor,"Head",Vector3(0,1.695,-.009),head(id),Color.WHITE,FACES)
	face.set_meta("portrait",id)
	var crown := cut("crown%d" % style,[
		Vector3(-.041,.087,.088),Vector3(-.021,.099,.098),Vector3(.007,.096,.096),
		Vector3(.032,.078,.085),Vector3(.048,.052,.066),Vector3(.055,.002,.002)])
	part(actor,"Hair crown",Vector3(0,1.788,.006),crown,hair).rotation.z = -.07 if style%2 else .055
	var length: float = [.104,.34,.119,.253,.12][style%5]
	if style == 2:
		var tail := cut("ponytail",[
			Vector3(-.248,.009,.018),Vector3(-.212,.038,.033),
			Vector3(-.128,.049,.042),Vector3(-.05,.041,.034),
			Vector3(0,.024,.024),Vector3(.023,.007,.007)])
		part(actor,"Ponytail",Vector3(0,1.739,.135),tail,hair).rotation.x = -.27
		part(actor,"Tie",Vector3(0,1.733,.137),cut("elastic",[
			Vector3(-.007,.032,.032),Vector3(.007,.032,.032)]),Color("805039"))
	if style in [1,3]:
		for side in [-1,1]:
			var wave := cut("wave%d" % style,[
				Vector3(-length,.004,.006),Vector3(-length*.9,.021,.024),
				Vector3(-length*.72,.032,.038),Vector3(-length*.55,.028,.035),
				Vector3(-length*.32,.026,.031),Vector3(-.036,.03,.047),Vector3(.01,.012,.021)])
			var strand := part(actor,"Wave",Vector3(side*.089,1.795,-.032),wave,hair.lightened(.025))
			strand.rotation.x = -.08
			strand.rotation.z = side*.055
	for side in [-1,1]:
		var lock := cut("lock%d" % style,[
			Vector3(-length,.012,.015),Vector3(-length*.85,.035,.053),
			Vector3(-length*.4,.041,.072),Vector3(-.02,.037,.075),Vector3(.03,.019,.04)])
		var temple := part(actor,"Temple",Vector3(side*.069,1.788,.031),lock,hair)
		temple.rotation.z = side*.08
		if length>.2:
			temple.position.z += .027
	var back := cut("back%d" % style,[
		Vector3(-length-.028,.012,.01),Vector3(-length,.076,.038),
		Vector3(-length*.4,.10,.055),Vector3(0,.095,.056),Vector3(.04,.04,.02)])
	part(actor,"Hair back",Vector3(0,1.78,.071),back,hair)
