"""Render the Face ID confirmation motion used as the visual reference.

Run with Blender 5.x:
    blender -b --python tool/blender_circle_check.py
"""
import bpy
import math
import os
from mathutils import Vector

FPS = 30
FRAMES = 54
OUT = "//build/blender-circle/frame_"
os.makedirs(bpy.path.abspath("//build/blender-circle"), exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 720
scene.render.resolution_y = 720
scene.render.resolution_percentage = 50
scene.render.fps = FPS
scene.frame_start = 1
scene.frame_end = FRAMES
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = OUT
scene.world = bpy.data.worlds.new("Face ID world")
scene.world.color = (0.004, 0.008, 0.025)

def material(name, color, emission=0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = .24
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*color, 1)
        bsdf.inputs["Emission Strength"].default_value = emission
    return mat

green = material("Face ID green", (.17, 1.0, .56), 4.5)
white = material("Check white", (.8, 1.0, .95), 3.0)
dark = material("Check dark", (.005, .025, .04), .3)

def curve(name, points, bevel, mat):
    c = bpy.data.curves.new(name, "CURVE")
    c.dimensions = "3D"
    c.bevel_depth = bevel
    c.bevel_resolution = 3
    spl = c.splines.new("POLY")
    spl.points.add(len(points) - 1)
    for p, co in zip(spl.points, points):
        p.co = (*co, 1)
    obj = bpy.data.objects.new(name, c)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj

ring = bpy.data.curves.new("Face ID ring", "CURVE")
ring.dimensions = "3D"
ring.bevel_depth = .028
ring.bevel_resolution = 4
ring.resolution_u = 64
ring.splines.new("BEZIER")
spl = ring.splines[0]
spl.bezier_points.add(63)
for i, p in enumerate(spl.bezier_points):
    a = math.tau * i / 64
    p.co = (math.cos(a) * 2.25, math.sin(a) * 2.25, 0)
    p.handle_left_type = "AUTO"
    p.handle_right_type = "AUTO"
ring_obj = bpy.data.objects.new("Face ID ring", ring)
bpy.context.collection.objects.link(ring_obj)
ring.materials.append(green)

halo = bpy.data.meshes.new("halo mesh")
halo_obj = bpy.data.objects.new("halo", halo)
bpy.context.collection.objects.link(halo_obj)
bpy.ops.mesh.primitive_torus_add(major_radius=2.25, minor_radius=.045, major_segments=96, minor_segments=10)
halo_obj = bpy.context.object
halo_obj.name = "Halo ring"
halo_obj.data.materials.append(green)

check_a = curve("check shadow", [(-.95, .0, .11), (-.23, -.72, .11), (1.08, .75, .11)], .14, dark)
check_b = curve("check highlight", [(-.95, .0, .14), (-.23, -.72, .14), (1.08, .75, .14)], .075, white)

for obj in [ring_obj, halo_obj, check_a, check_b]:
    obj.scale = (0.90, 0.90, 0.90) if obj in [ring_obj, halo_obj] else (0.01, 0.01, 0.01)
    obj.keyframe_insert("scale", frame=1)
    obj.scale = (1.0, 1.0, 1.0)
    obj.keyframe_insert("scale", frame=14 if obj in [ring_obj, halo_obj] else 16)

for obj in [check_a, check_b]:
    obj.scale = (1, 1, .01)
    obj.keyframe_insert("scale", frame=17)
    obj.scale = (1, 1, 1)
    obj.keyframe_insert("scale", frame=39)

halo_obj.scale = (1, 1, 1)
halo_obj.keyframe_insert("scale", frame=16)
halo_obj.scale = (1.08, 1.08, 1.08)
halo_obj.keyframe_insert("scale", frame=30)
halo_obj.scale = (1, 1, 1)
halo_obj.keyframe_insert("scale", frame=45)

bpy.ops.object.light_add(type="AREA", location=(0, 0, 5))
light = bpy.context.object
light.data.energy = 500
light.data.color = (.25, 1, .62)
light.data.shape = "DISK"
light.data.size = 5

bpy.ops.object.camera_add(location=(0, 0, 9))
camera = bpy.context.object
camera.data.type = "ORTHO"
camera.data.ortho_scale = 7.2
camera.rotation_euler = (0, 0, 0)
scene.camera = camera

bpy.ops.wm.save_as_mainfile(filepath="//docs/face-id-circle-check.blend")
bpy.ops.wm.open_mainfile(filepath="//docs/face-id-circle-check.blend")
bpy.context.scene.render.filepath = OUT
bpy.ops.render.render(animation=True)
