import bpy
import os

scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_shadows = True
scene.display.shading.show_cavity = True
scene.display.shading.cavity_type = "BOTH"
scene.display.shading.curvature_ridge_factor = 1.5
scene.display.shading.curvature_valley_factor = 1.0
scene.render.image_settings.file_format = "PNG"
scene.render.resolution_percentage = 50
scene.frame_start = 1
scene.frame_end = 54
os.makedirs(bpy.path.abspath("//build/blender-circle"), exist_ok=True)
scene.render.filepath = "//build/blender-circle/frame_"
bpy.ops.render.render(animation=True)
