"""Blender 5.x. Run from the project root with blender -b -P tool/blender_circle_check.py."""
import math
from pathlib import Path
import bpy
from mathutils import Vector, geometry

root = Path(__file__).resolve().parents[1]
output = root / "build" / "nawa-reference"
output.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.world = bpy.data.worlds.new("Midnight")
scene.world.color = (.006, .012, .085)
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = 'FLAT'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.background_type = 'WORLD'
scene.display.shading.show_specular_highlight = False
scene.display.render_aa = '8'
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x = 600
scene.render.resolution_y = 600
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.fps = 30
scene.frame_start, scene.frame_end = 1, 72
scene.render.filepath = "//../build/nawa-reference/frame_"

def mat(name, rgb):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    return m

mint = mat("Mint", (.105, .94, .37))
ink = mat("Ink", (.003, .009, .026))
navy = mat("Navy", (.006, .012, .085))
white = mat("Pearl", (.98, .99, 1))
colors = [mat(str(i), rgb) for i, rgb in enumerate([
    (.052, .051, .76), (.117, .22, 1), (.08, .83, .99), (.39, .29, 1), (.82, .31, 1)
])]

def obj(name, vertices, faces, materials):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    ob = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(ob)
    for m in materials:
        mesh.materials.append(m)
    return ob

def scale(ob, factor, frame):
    ob.scale = (factor,) * 3
    ob.keyframe_insert("scale", frame=frame)

bpy.ops.object.camera_add(location=(0, 0, 12))
scene.camera = bpy.context.object
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 5.7
bpy.ops.mesh.primitive_plane_add(size=20, location=(0, 0, -1))
bpy.context.object.data.materials.append(navy)
bpy.ops.mesh.primitive_cylinder_add(vertices=160, radius=.56, depth=.06, location=(0,0,.42))
badge = bpy.context.object
badge.name = 'Confirmed'
badge.data.materials.append(mint)
for frame, factor in [(1,.98),(11,1.065),(18,1),(30,1),(43,0)]:
    scale(badge, factor, frame)

# Trim a rounded stroke rather than scaling the entire tick from its centre.
curve = bpy.data.curves.new("Checkmark", "CURVE")
curve.dimensions = '3D'
curve.bevel_depth, curve.bevel_resolution = .043, 5
curve.use_fill_caps = True
curve.bevel_factor_mapping_end = 'SPLINE'
line = curve.splines.new("POLY")
line.points.add(2)
for p, xy in zip(line.points,[(-.26,0),(-.075,-.185),(.28,.20)]):
    p.co = (*xy, .08, 1)
tick = bpy.data.objects.new("Tick",curve)
scene.collection.objects.link(tick)
curve.materials.append(ink)
tick.parent = badge
for frame, value in [(1,0),(3,0),(15,1)]:
    curve.bevel_factor_end = value
    curve.keyframe_insert("bevel_factor_end",frame=frame)

# Each Bezier segment matches the Flutter guide in logical pixels.
guide = [(0,0), (-44,-10),(-150,-71),(-132,-162),
         (-106,-292),(126,-226),(149,-28),(173,179),(-82,198),(-109,70),
         (-125,-12),(-26,-67),(38,-29),(81,2),(20,38),(-29,26),
         (-8,25),(12,5),(30,2)]
path = []
for i in range(0,len(guide)-1,3):
    controls = [Vector((x/100,-y/100,0)) for x,y in guide[i:i+4]]
    path.extend(geometry.interpolate_bezier(*controls,101)[:-1])
path.append(controls[-1])
lengths=[0.]
for a,b in zip(path,path[1:]):
    lengths.append(lengths[-1]+(a-b).length)

def ease(u):
    u = max(0,min(u,1))
    return u*u*(3-2*u)

def strip(t):
    head, tail = ease(t/.88), ease((t-.23)/.77)
    points=[]
    k=1
    for i in range(113):
        u = i/112
        f = tail + (head-tail)*u
        distance = lengths[-1]*f
        while k<len(path)-1 and lengths[k]<distance:
            k+=1
        fraction = (distance-lengths[k-1])/(lengths[k]-lengths[k-1])
        pos = path[k-1].lerp(path[k], fraction)
        direction=(path[k]-path[k-1]).normalized()
        angle=12*f-4*t
        width=.84*math.sin(math.pi*u)**.62*min(1,5*(head-tail))
        axis=Vector((direction.y,-direction.x,0))*(.62+.38*math.cos(angle))
        axis.z = .43*math.sin(angle)
        for j in range(6):
            points.append(tuple(pos + axis*width*(j/5-.5)))
    return points

faces = [(k,k+6,k+7,k+1) for k in range(672) if k%6!=5]
ribbon = obj('Nawa ribbon',strip(0),faces,colors)
for i,p in enumerate(ribbon.data.polygons):
    p.material_index=i%5
ribbon.shape_key_add(name="Rest")
keys=ribbon.data.shape_keys
keys.use_relative=False
for i in range(1,34):
    key=ribbon.shape_key_add(name=f"Ribbon {i:02d}", from_mix=False)
    key.interpolation='KEY_LINEAR'
    for v,p in zip(key.data,strip(i/33)):
        v.co=p
for frame, time in [(1,0), *[(28+i,10*i) for i in range(34)], (72,330)]:
    keys.eval_time=time
    keys.keyframe_insert('eval_time',frame=frame)

# Two curved pieces leave a narrow wave of negative space across the Nawa mark.
for top in [True,False]:
    vertices=[]
    for i in range(121):
        x=(i/60-1)*.56
        edge=math.sqrt(max(0,.56**2-x*x))
        wave=.19*math.sin(3*x)
        for y in ([min(edge,max(-edge,wave+.043)),edge] if top else [-edge,min(edge,max(-edge,wave-.043))]):
            vertices.append((x,y,.26))
    gradient = [mat(f"Water {i:02d}",(.12+.59*i/39,.88-.56*i/39,1)) for i in range(40)] if not top else [white]
    mesh=obj("Crest" if top else "Water",vertices,[(i,i+2,i+3,i+1) for i in range(0,240,2)],gradient)
    if not top:
        for i,p in enumerate(mesh.data.polygons):
            p.material_index=i//3
    for frame, factor in [(1,0),(52,0),(61,1.04),(68,1)]:
        scale(mesh, factor, frame)

for name,frame in [("Confirm",1),("Release",28),("Orbit",43),("Nawa",61)]:
    scene.timeline_markers.new(name, frame=frame)
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(root / 'docs' / 'face-id-circle-check.blend'), compress=True)
scene.render.filepath = str(output / "frame_")
bpy.ops.render.render(animation=True)
