"""Render the saved motion study with its original camera and timeline."""
from pathlib import Path

import bpy

folder = Path(__file__).resolve().parents[1] / "build" / "nawa-reference"
folder.mkdir(exist_ok=True, parents=True)
bpy.context.scene.render.filepath = str(folder / "frame_")
bpy.ops.render.render(animation=True)
