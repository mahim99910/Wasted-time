# Getting a real 3D model of your magician

Reference art: the "The Fool" tarot illustration (black coat with gold trim,
gloves, ornate staff, gold-embossed book, owl companion).

## Option A: AI image-to-3D (fastest, rougher)
1. Make a clean full-body, front-facing "T-pose" or "A-pose" image of the character
   on a plain background (crop/edit the tarot art, or generate one from it).
2. Use an image-to-3D tool (for example Meshy, Tripo, or Hunyuan3D) and export .glb.
3. Expect to clean up the mesh and textures in Blender.

## Option B: Sculpt/model it yourself in Blender (best control)
1. Block out the body, then the long coat, cape and staff as separate objects.
2. Gold trim and chains work well as separate meshes with a metallic gold material.
3. Keep the coat and cape separate so they can be animated later.

## Option C: Commission a 3D artist
Give them the tarot art plus these needs: humanoid rig, A-pose, game-ready low/mid poly,
separate staff and book, PBR textures, export .glb.

## Rigging and animation (needed for walking, casting, combat)
- Upload the model to Mixamo (free) to auto-rig it and download animations
  (idle, walk, run, jump, attack). Export as .glb or .fbx.
- Magic casting animations usually need to be custom or from asset packs.

## Putting it in Godot
1. Copy the .glb into a `models/` folder in the project.
2. In `main.gd`, after adding the player, call:
   `player.use_custom_model(load("res://models/magician.glb"))`
3. The model should face -Z, stand with its feet at y = 0, and be about 1.8 units tall.
   Adjust scale/rotation on the imported scene if needed.
