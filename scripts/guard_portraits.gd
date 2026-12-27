extends RefCounted
## Eye midpoint, eye spacing, mouth and chin heights in a 160-unit preview
## of each supplied portrait. Resource IDs keep the fit stable across renames.
const FITS := [
	["uid://c8hogfvrv6e1y", 66,51,32,77,102],
	["uid://4dt6ep3d6p5e", 82,55,27,74,102],
	["uid://clsfnq8hw7k0y", 86,70,37,99,136],
	["uid://bmq61of4dbx4a", 80,48,16,69,91],
	["uid://c1lcgg18r8soo", 75,35,20,54,70],
	["uid://bjjopeuq6g2xv", 72,72,22,97,132],
	["uid://cndd1lhrvl3q7", 76,49,19,65,80],
	["uid://dk08ebf74fijo", 80,49,20,71,94],
	["uid://c2x4ou7fes1ih", 75,60,16,78,96],
	["uid://dyeuhpk06xrlx", 81,48,16,62,82],
	["uid://cpieofua5tij5", 72,58,22,83,109],
	["uid://bh40oybqpb1kh", 82,51,28,69,89],
	["uid://cm0fylivx2psj", 94,65,29,92,122],
	["uid://c7kk8ohgsovee", 69,64,17,80,96],
	["uid://j1togup1cfyf", 76,69,34,98,141],
]
const Model := preload("res://scripts/character_mesh.gd")

static func apply(actor: Node3D, index: int) -> bool:
	var fit: Array = FITS[index]
	var uid := ResourceUID.text_to_id(fit[0])
	if not ResourceUID.has_id(uid):
		return false
	var path := ResourceUID.get_id_path(uid)
	if not path.begins_with("res://assets/textures/faces/"):
		return false
	var photo := load(path) as Texture2D
	if photo == null:
		return false
	var face: MeshInstance3D = actor.get_node("Head")
	var key := "guard%d" % index
	if not Model.surfaces.has(key):
		var arrays := face.mesh.surface_get_arrays(0)
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var tile: int = face.get_meta("portrait")
		var origin := Vector2(tile%4,tile/4)
		for i in uv.size():
			var local := uv[i]*4-origin
			var x: float = fit[1] + (local.x-.5)*fit[3]/.40
			var y := remap(local.y,.30,.74,fit[2],fit[4]) if local.y<.74 else remap(local.y,.74,.99,fit[4],fit[5])
			uv[i] = Vector2(x,y)/160.0
		arrays[Mesh.ARRAY_TEX_UV] = uv
		var mapped := ArrayMesh.new()
		mapped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		Model.surfaces[key] = mapped
	face.mesh = Model.surfaces[key]
	face.material_override.albedo_texture = photo
	face.set_meta("source_photo",fit[0])
	if index in [1,2,5,8,14]:
		var fabric := Color("eee8de") if index in [1,5,8] else Color("252329")
		for i in 4:
			var fold := Model.cut("wrap%d"%i,[
				Vector3(-.02,.125-.006*i,.134-.006*i),
				Vector3(.001,.138-.006*i,.147-.006*i),
				Vector3(.02,.117-.006*i,.128-.006*i)])
			var band := Model.part(actor,"Fold",Vector3(0,1.79+i*.019,.008),fold,fabric)
			band.rotation.z = .09 if i%2 else -.09
		return true
	return false
