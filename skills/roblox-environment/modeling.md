# modeling: topology, edge flow and shading

read when modeling anything curved, round, swept or deforming in blender, when cleaning a sculpt, boolean or generated mesh, or when a model's shading looks dented, wavy or faceted. worked examples: `roblox-plan` reference-examples image10 (boss on a curved panel), image11 (face loops), image12 (swept spiral).

## loops follow the form

- loops run along the shape: around a tube, along a curve, around an eye or a mouth. a mesh whose edges run in every direction cannot be edited by loops, subdivides badly and creases when it moves.
- enough loops that the curve reads round in silhouette at gameplay distance. not more: extra parallel loops add triangles, wobble the highlight and make every later edit slower.
- loop spacing is even across a surface, and a little tighter where the curve is tighter (the inside of a bend, the rim of a hole).
- density goes where the silhouette or the motion needs it. a flat back panel gets big quads; a rim or a face gets small ones.

## round features on curved surfaces

bolts, portholes, hubs, knobs and eyes cut into a curved body:
- a ring of quads around the circle spreads it into the surrounding grid. no long thin triangles fanned to the corners.
- the circle's segment count divides into the surrounding loops (8, 12, 16), so every ring vertex meets a loop.
- poles (vertices with 3 or 5+ edges) sit away from the main highlight, on flat or hidden areas.
- small features on big parts: often a separate small mesh or a normal-map detail is cheaper and cleaner than cutting them in. cut in only on hero props seen up close.

## swept and twisted shapes

coils, pipes, horns, cables, handles, spirals:
- build them as a curve with a bevel or a screw modifier, so the section has one fixed segment count along the whole length.
- 8 to 12 segments around for props at play distance, 16 for hero pieces seen close.
- a sculpt, boolean or remesh result is retopologised or rebuilt as a sweep before import, never shipped as a dense directionless mesh.

## deforming meshes

faces, joints and anything rigged:
- quads only on deforming areas. triangles are fine on rigid, flat parts that never bend.
- faces: concentric loops around each eye and the mouth, a loop from the nose around the mouth corners to the chin. dynamic heads (face animation) move vertices along these loops.
- joints: at least three loops across every elbow, knee, shoulder, wrist and finger joint, so the bend keeps its volume.
- roblox triangulates every mesh on import. quads matter for modeling, rigging and where the triangles end up, not for the file.

## shading

- smoothing decides how the faces read: flat shading for low poly styles, smooth by angle (or weighted normals) for everything else. roblox uses the exported normals.
- try the smoothing angle as a set of variants (flat, smooth 60, smooth 80) on the real model, in studio lighting, on one comparison board (`roblox-verify` comparison boards), and pick per asset. trees, rocks and animals each want a different angle.
- hard edges where the form really turns (a blade edge, a box corner), with a bevel or a split normal, so the highlight catches it.

## checks

- every curved or deforming model ships with a wireframe shot and a glossy shaded shot from the same angle. a shiny material shows the dents, pinches and wobble a wireframe hides.
- triangle count against the per-mesh limit and the piece's budget, noted beside the shots.
- rigged meshes: a frame strip of the extreme poses (full smile, full bend), checked for creasing and collapsing volume.
