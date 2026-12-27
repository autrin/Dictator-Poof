"""Rebuild the game's original GLBs with Blender 5.3 (python with bpy installed)."""
from math import cos, sin, tau, pi, hypot, atan2
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets/models"
OUTPUT.mkdir(exist_ok=True)
(ROOT / "builds").mkdir(exist_ok=True)
(ROOT / "builds/.gdignore").touch()


def xyz(x, y, z):
    # Model in Godot coordinates, metres, facing -Z.
    return x, -z, y


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.file_preview_type = "NONE"


def export(name):
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "builds" / (name + ".blend")))
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / (name + ".glb")), export_format="GLB",
                              export_animations=False, export_yup=True, export_extras=False)


def material(name, color, metal=0, rough=.65):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = tuple((v / 255) ** 2.2 for v in bytes.fromhex(color)) + (1,)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    mat.metallic = metal
    mat.roughness = rough
    return mat


def object_for(name, data):
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def human():
    clear()
    rig = object_for("Rig", bpy.data.armatures.new("Human"))
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")

    def bone(name, origin, parent=None):
        b = rig.data.edit_bones.new(name)
        b.head = xyz(*origin)
        b.tail = b.head + Vector((0, .08, 0))
        if parent:
            b.parent = rig.data.edit_bones[parent]

    bone("Root", (0, 0, 0))
    bone("Chest", (0, .91, 0), "Root")
    for side, sign in (("L", -1), ("R", 1)):
        bone("Arm"+side, (.214*sign, 1.43, 0), "Chest")
        bone("Elbow"+side, (.214*sign, 1.11, 0), "Arm"+side)
        bone("Hip"+side, (.10*sign, .90, 0), "Root")
        bone("Knee"+side, (.10*sign, .48, 0), "Hip"+side)
        bone("Foot"+side, (.10*sign, .10, 0), "Knee"+side)
    bpy.ops.object.mode_set(mode="OBJECT")
    verts, faces, slots, weights, uv = [], [], [], [], []

    def contour(x, z, profile, slot, upper, lower=None, joint=0, steps=16):
        start = len(verts)
        for row, (y, width, depth, offset) in enumerate(profile):
            blend = min(1., max(0., .5 + (joint-y)/.115)) if lower else 0
            for j in range(steps+1):
                a = (j/steps-.5)*tau
                verts.append(xyz(x+width*sin(a), y, z+offset-depth*cos(a)))
                weights.append({upper:1-blend, lower:blend})
                u = .5+.47*sin(a) if cos(a)>0 and upper=="Chest" else .11+.065*sin(a)
                v = (y-profile[0][0])/(profile[-1][0]-profile[0][0])
                uv.append((u, .03+.94*v))
                if row and j:
                    i = len(verts)-1
                    faces.append((i-1, i, i-steps-1, i-steps-2))
                    slots.append(slot)

    contour(0, 0, [(y,w,d,0) for y,w,d in [
        (.85,.005,.01),(.86,.188,.147),(.94,.19,.14),(1.06,.16,.124),
        (1.12,.168,.13),(1.14,.162,.123),(1.24,.18,.14),(1.34,.21,.151),
        (1.415,.234,.116),(1.46,.222,.099),(1.50,.118,.082),(1.52,.071,.072)]],
        0, "Chest", steps=24)
    for side, sign in (("L",-1), ("R",1)):
        x = .214*sign
        contour(x,0,[(y,w,w*1.1,0) for y,w in [
            (.845,.04),(.857,.046),(.9,.047),(.91,.054),(.99,.059),
            (1.065,.067),(1.095,.061),(1.115,.068),(1.14,.061),(1.18,.065),
            (1.3,.071),(1.403,.077),(1.45,.062),(1.475,.032),(1.48,.003)]],
            0, "Arm"+side, "Elbow"+side, 1.11)
        contour(x,0,[(.733,.012,.032,0),(.76,.026,.045,0),(.8,.03,.044,0),
                     (.84,.023,.032,0),(.864,.028,.036,0)], 1,"Elbow"+side,steps=10)
        for j, length in enumerate((.066,.081,.076,.058)):
            contour(x,(j-1.5)*.019,[(.748-length,.004,.004,.0),
                (.756-length,.009,.008,0),(.72,.010,.009,0),(.76,.011,.01,0)],
                1,"Elbow"+side,steps=6)
        contour(x-sign*.018,-.038,[(.714,.006,.007,-.024),(.73,.012,.011,-.017),
                (.766,.016,.014,-.009),(.8,.018,.02,0)],1,"Elbow"+side,steps=8)
        x = .10*sign
        contour(x,0,[(.082,.073,.073,0),(.104,.076,.079,0),(.13,.067,.068,.002),
            (.158,.072,.072,.008),(.27,.072,.079,.016),(.36,.08,.09,.012),
            (.421,.075,.079,0),(.46,.078,.083,-.006),(.486,.082,.088,-.007),
            (.514,.079,.082,0),(.59,.089,.098,0),(.74,.101,.119,0),
            (.851,.099,.129,0),(.918,.091,.117,0),(.951,.002,.002,0)],
            2,"Hip"+side,"Knee"+side,.48)
        contour(x,0,[(.006,.002,.002,-.06),(.007,.071,.142,-.062),(.032,.072,.144,-.063),
            (.038,.067,.139,-.063),(.069,.065,.136,-.061),(.085,.066,.11,-.04),
            (.123,.062,.068,0),(.146,.055,.059,0)],3,"Foot"+side)
    mesh = bpy.data.meshes.new("TailoredBody")
    mesh.from_pydata(verts, [], faces)
    body = object_for("Body", mesh)
    body.parent = rig
    body.modifiers.new("Skin","ARMATURE").object = rig
    for name, color in (("Cloth","ffffff"),("Hands","bf916e"),("Trousers","313542"),("Leather","352b26")):
        mesh.materials.append(material(name,color))
    for poly, slot in zip(mesh.polygons, slots):
        poly.material_index = slot
        poly.use_smooth = True
    layer = mesh.uv_layers.new()
    for loop in mesh.loops:
        layer.data[loop.index].uv = uv[loop.vertex_index]
    groups = {b.name:body.vertex_groups.new(name=b.name) for b in rig.data.bones}
    for i, assignment in enumerate(weights):
        for name, weight in assignment.items():
            if weight:
                groups[name].add([i],weight,"REPLACE")
    export("citizen")


class Panels:
    """Combine trim and panels by material, keeping rolling wheels separate."""
    def __init__(self):
        self.mesh = bmesh.new()
        self.palette = []

    def paint(self, faces, mat):
        if mat not in self.palette:
            self.palette.append(mat)
        for face in faces:
            face.material_index = self.palette.index(mat)

    def box(self, at, size, mat, radius=0, tilt=0, yaw=0, roll=0):
        bm = self.mesh
        transform = Matrix.Translation(xyz(*at)) @ Matrix.Rotation(yaw,4,'Z') @ Matrix.Rotation(tilt,4,'X') @ Matrix.Rotation(roll,4,'Y')
        verts = bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Diagonal((*map(abs,xyz(*size)),1)))["verts"]
        self.paint({f for v in verts for f in v.link_faces},mat)
        if radius:
            edges = list({e for v in verts for e in v.link_edges})
            result = bmesh.ops.bevel(bm,geom=edges+list(verts),offset=radius,segments=2,affect="EDGES")
            self.paint(result["faces"],mat)
            verts = list({v for f in result["faces"] for v in f.verts})
        bmesh.ops.transform(bm, matrix=transform, verts=verts)

    def loft(self, sections, mat):
        rings = [[self.mesh.verts.new(xyz(x,y,z)) for x,y in ring] for z,ring in sections]
        faces = [self.mesh.faces.new(rings[0]), self.mesh.faces.new(rings[-1])]
        for a,b in zip(rings,rings[1:]):
            for i in range(len(a)):
                faces.append(self.mesh.faces.new((a[i-1],a[i],b[i],b[i-1])))
        self.paint(faces,mat)

    def finish(self, name):
        data = bpy.data.meshes.new(name)
        for mat in self.palette:
            data.materials.append(mat)
        bmesh.ops.recalc_face_normals(self.mesh, faces=list(self.mesh.faces))
        self.mesh.to_mesh(data)
        self.mesh.free()
        return object_for(name,data)


def car(name, color):
    clear()
    sport, old = name == "coupe", name == "classic"
    paint = material("Enamel",color,.26,.24)
    trim = material("Brightwork","c8d1d5",.55,.23)
    black = material("Rubber","191d23",0,.82)
    interior = material("Upholstery","514439" if not sport else "312833")
    lens = material("Lens","e5f6ff",.1,.18)
    red = material("Brake","cf1727",.15,.26)
    glass = material("Glass","263947",.15,.16)
    shell = Panels()
    box = shell.box
    h = 1.35 if sport else 1.57
    belt = .85 if sport else .94
    front = -.42 if sport else (-.78 if old else -.53)
    rear = .78 if sport else 1.0
    base = -1.09 if old else -1.29
    end = 1.29 if old else 1.59
    axle = 1.27
    # Rounded shoulders, shaped bonnet and a rising waistline.
    sections = []
    for z,w,top in [(-2.18,.72,.68 if sport else .785),(-2.08,.845,.74 if sport else .825),
                    (-1.68,.89,belt-.06),(-1.29,.895,belt),(-.93,.88,belt),
                    (.3,.89,belt+.015),(1.28,.91,belt+.048),(1.91,.88,belt+.03),(2.12,.793,belt-.015)]:
        if old:
            top = .9
        edge = [(w-.13,.205),(w-.045,.277),(w,.58),(w-.016,top-.057),(w-.11,top)]
        sections.append((z,edge+[(-x,y) for x,y in reversed(edge)]))
    if name == "sedan":
        shell.loft(sections[:4],paint)
        shell.loft(sections[6:],paint)
        for side in (-1,1):
            # Open the passenger compartment down to the floor, with inner door cards.
            panels = []
            for z,ring in sections[3:7]:
                edge = ring[:5]
                profile = edge + [(.71,edge[-1][1]),(.71,.205)]
                panels.append((z,[(x*side,y) for x,y in profile]))
            shell.loft(panels,paint)
            box((side*.71,.646,0),(.064,.565,2.46),interior,.03)
            box((side*.67,.72,0),(.08,.063,2.38),black,.028)
            box((side*.38,.46,-.38),(.55,.151,.5),interior,.064)
        box((0,.255,0),(1.55,.1,2.64),black)
        box((0,.463,.644),(1.44,.2,.53),interior,.052)
        box((0,.592,-.368),(.286,.32,1.22),black,.074)
        box((0,.825,-.85),(.305,.31,.156),black,.041)
        box((0,.851,-.761),(.242,.125,.019),glass,.008)
        box((0,.901,-.749),(.19,.006,.008),trim)
        box((0,1.527,-.945),(.028,.117,.032),black)
        box((0,1.437,-.945),(.276,.098,.051),black,.021)
        box((0,1.437,-.918),(.243,.068,.009),glass)
    else:
        shell.loft(sections,paint)
    # Glasshouse. A clear cabin in the playable sedan allows a back-seat view.
    def roof_ring(w,y):
        return [(-w,belt-.02),(w,belt-.02),(w-.038,y-.028),(w-.09,y),(-w+.09,y),(-w+.038,y-.028)]
    shell.loft([(base,roof_ring(.794,belt+.04)),(front,roof_ring(.703,h-.03)),
                (rear,roof_ring(.709,h-.03)),(end,roof_ring(.804,belt+.082))],glass)
    box((0,h,(front+rear)/2),(1.394,.077,rear-front+.10),paint,.035)
    if name == "sedan":
        box((0,h-.04,(front+rear)/2),(1.323,.032,rear-front+.042),interior,.015)
    for side in (-1,1):
        for a,b in [(base,front), (end,rear)]:
            length = hypot(a-b,h-belt)
            box((side*.712,(h+belt)/2,(a+b)/2),(.14,.094,length+.07),paint,.029,atan2(h-belt,a-b))
        box((side*.745,(h+belt)/2,.17),(.091,h-belt,.095),black,.02)
        box((side*.835,belt-.027,.17),(.038,.035,2.62),trim if not sport else black)
        box((side*.88,.322,.02),(.037,.097,1.86),black,.015)
        box((side*.947,belt+.068,-.741),(.24,.112,.16),paint,.048)
        box((side*.951,belt+.069,-.661),(.18,.072,.012),trim)
        for z in ([.18] if sport else [.02,.87]):
            box((side*.885,belt-.13,z),(.035,.042,.187),trim,.016)
        for z in ([.41] if sport else [.157,1.017]):
            box((side*.891,(belt+.35)/2,z),(.009,belt-.39,.012),black)
        # Bumper vents, swept light clusters and rear lenses.
        box((side*.551,.665 if not sport else .597,-2.15),(.465,.167 if old else .117,.112),black,.035,0,-side*.128)
        box((side*.551,.676 if not sport else .614,-2.185),(.408,.103 if old else .058,.079),lens,.023,0,-side*.128)
        box((side*.612,.392,-2.145),(.314,.115,.087),black,.036)
        box((side*.571,belt-.159,2.103),(.49,.135,.092),red,.033)
        box((side*.571,belt-.156,2.152),(.36,.024,.013),lens)
        box((side*.403,.72,-.15),(.52,.777,.158),interior,.069,.11)
        box((side*.403,1.208,-.092),(.31,.216,.132),interior,.061)
    box((0,1.02,1.025),(1.38,.31,.16),interior,.06)
    box((0,.946,-.99),(1.53,.16,.371),black,.055)
    box((0,.599 if not sport else .47,-2.189),(.734,.244,.044),black,.021)
    for i in range(5 if old else 3):
        box((0,(.52 if not sport else .41)+i*.043,-2.214),(.682,.014,.013),trim)
    for z in (-2.205,2.153):
        box((0,.425 if z<0 else .55,z),(.514,.134,.035),lens,.014)
        box((-.222,.425 if z<0 else .55,z+.019*(1 if z>0 else -1)),(.054,.132,.009),glass)
        box((0,.265,z*.981),(1.65,.086,.089),trim if old else black,.036)
    if sport:
        box((0,1.013,1.99),(1.78,.053,.215),black,.021)
        for side in (-1,1):
            box((side*.54,.942,1.98),(.043,.145,.08),black)
    shell.finish("Coachwork")
    wheel = Panels()
    for r,depth,mat in [(.333,.195,black),(.225 if not sport else .252,.202,trim),(.194,.21,black),(.07,.239,trim)]:
        ring = [(r*cos(i*tau/28),r*sin(i*tau/28)) for i in range(28)]
        wheel.loft([(-depth/2,ring),(depth/2,ring)],mat)
    for j in range(5 if sport else 7):
        angle = j*tau/(5 if sport else 7)
        wheel.box((.116*cos(angle),.116*sin(angle),0),(.19,.039,.222),trim,.012,roll=-angle)
    tire = wheel.finish("Wheel0")
    for i in range(4):
        obj = tire if i==0 else object_for("Wheel"+str(i),tire.data)
        obj.location = xyz(-.86 if i<2 else .86,.337,axle if i%2 else -axle)
        obj.rotation_euler.z = pi/2
    export(name)


if __name__ == "__main__":
    human()
    car("sedan","e2e5eb")
    car("coupe","ae1d34")
    car("classic","e5ac39")
