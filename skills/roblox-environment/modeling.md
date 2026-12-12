# modeling: topology, edge flow, shading, normals, triangle cost, collision, export

read "normals" and "checks" for every model. read the rest when modeling anything curved, round, swept or deforming in blender, when cleaning a sculpt, boolean or generated mesh, when a model's shading looks dented, wavy or faceted, when faces are missing, see-through or inside out, when setting triangle density and collision for props, or when exporting from blender and importing into studio. worked examples: `roblox-plan` reference-examples image10 (boss on a curved panel), image11 (face loops), image12 (swept spiral).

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
- a sculpt, boolean, remesh or generated mesh (the studio mcp `generate_mesh`, any ai mesh) is a shape reference: retopologise it or rebuild it as a sweep before import. shipped as is, it is a dense directionless mesh.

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

## normals

every model gets this check, simple ones included. roblox draws only the front of a face, so a flipped face is a hole in game. blender draws both sides by default, in the viewport and in renders, so the same broken model looks fine there. only **facing shots** show it.

1. clean first: apply transforms on each piece before joining (joining a mirrored piece that still has negative scale turns it inside out, and so does scaling by -1 in edit mode or with `mesh.transform`), merge by distance, then recalculate normals outside. recalculating guesses on open or non-manifold pieces (panels, cards, shells with holes), so the shots decide, not the operator.
2. take the facing shots in solid shading: front, back, left, right, top and bottom, plus a close one into every opening and hollow (barrels, vents, window frames, interiors). two sets from the same angles:
   - face orientation: `space.overlay.show_face_orientation = True`. red is the back of a face. the front is blue, or plain grey in newer blender.
   - backface culling: `space.shading.show_backface_culling = True`. flipped faces vanish, which is how roblox will show the model.
3. read every shot. it passes with no red and no holes, except the back of a card that will have `DoubleSided` on.
4. flip the faces that fail and take both sets again. fix the face itself: `DoubleSided` on a closed mesh only hides the fault.
5. after import, take the same angles in studio, with `DoubleSided` off on closed meshes. a hole here that blender did not show came from the export.

with the blender mcp: `space` is the 3d viewport's active space. set the two flags with `execute_blender_code`, then `look` with mode `angles` and shading `solid`, bottom given as `[0, 0, -1]`. `look` defaults to `rendered`, and that and the `camera` mode hide the overlay, so a clean picture from those proves nothing. turn both flags back off after. with no viewport (background blender), render with the Workbench engine and `scene.display.shading.show_backface_culling = True`.

## triangle size and render cost

read when a scene is slow with "not that many" triangles, when setting density for props seen at range, or when triangulating caps and n-gons. worked example: `roblox-plan` reference-examples image29 (one circle, three triangulations).

the triangle count is half the story. how big each triangle is on screen is the other half:
- gpus shade pixels in 2x2 blocks. every block a triangle's edge crosses does the work for all four pixels and throws the rest away. thin and tiny triangles are nearly all edge, so most of their work is waste.
- triangles are also set up at a fixed rate (a few per clock), so a flood of tiny ones starves the rest of the gpu however fast it is.
- measured on desktop gpus: above about 16x16 pixels per triangle, size stops mattering. around 8x8 it starts to cost. below that it falls off a cliff (10 to 20 times slower than optimal), and sub-pixel triangles are worse still.
- triangle shape alone, same circle and same count: at about 49k vertices a fan or strip ran near 55 to 62 fps where max area held about 205; with 4x anti-aliasing, about 15 against 185.
- roblox's own docs rank draw calls above triangles: meshes with the same MeshId and the same SurfaceAppearance (or texture, or material) batch into one draw call. import each asset once and duplicate it in studio, since the importer does not de-duplicate.

rules that follow:
- aim for every triangle to cover about 8x8 pixels or more at the distance it is normally seen. on a phone, far things shrink to a few pixels fast, so detail that only reads up close is wasted from the second ring out.
- density by view distance, not by care taken: hero props seen close get the loops, background and skyline pieces get a few big triangles.
- fat triangles, not slivers. keep triangles near equilateral; long thin ones cost like many tiny ones.
- triangulate visible caps and n-gons yourself before export, with blender's triangulate modifier set to beauty (close to max area: fat in the middle, small at the rim). a fan from a center vertex (poke, ear clipping) or a strip across a round face is all slivers. roblox triangulates whatever it is given, its way.
- delete faces nobody sees: bottoms sunk into the ground, backs against walls, insides of merged pieces.
- max area is not "as big as possible": one giant mesh spanning the map is drawn whenever any part of it is on screen, and it streams as one piece. split big environment meshes into chunks of roughly a room or a street, so culling and streaming can drop the parts out of view.
- deforming meshes still need even, small quads at joints (above); this section is about rigid props and scenery.
- far stuff: `RenderFidelity = Automatic` (the default) swaps to generated lower detail past 250 and 500 studs, each about half the triangles. it works best on meshes without textures, so a textured prop seen far still wants its own low version. distant mass (forests, skylines, crowds of props) becomes SLIM models or impostor cards: `roblox-engine` streaming.md "lod and render cost".
- a mesh is capped at 20,000 triangles. that is a ceiling, not a target.

## collision

read when importing any mesh, or when a scene lags in physics with few moving parts. worked example: `roblox-plan` reference-examples image28 (one tree, four fidelities).

collision is a second, invisible model, and it costs memory even when nothing touches it. match it to what players touch, not to what they see:
- Box: the bounding box. cheapest. the default for everything that does not collide, and for small anchored props out of reach.
- Hull: one convex wrap. medium props a player bumps into (crates, barrels, rocks, trunks).
- Default: a voxel-based split into several hulls. fast to build, but loses holes, doorways and hollows, so an arch or doorway mesh on Default can block the gap.
- PreciseConvexDecomposition: the closest fit and the most costly. only where players walk on or through the real shape and simple parts cannot stand in.
- Tunable: a decomposition with a precision slider (`CollisionPrecision`, 0 for cheapest to 1 for closest), writable only at plugin level.
- CollisionFidelity is set in edit mode (the properties window, the importer, or edit-mode code). a running game cannot read or change it, so it is decided at import, per piece.
- non-collide pieces: Box, almost always, with `CanCollide`, `CanTouch` and `CanQuery` off. the collision geometry is stored even when collision is off, and Box is the smallest. this covers:
  - bushes, plants, grass, flowers, vines, leaf canopies.
  - non-collide water meshes, such as deforming waves. swimming comes from a separate swim system (zones or volumes), never from the wave mesh's collision.
  - small pieces split off from a main mesh: trinkets and charms on guns, straps, tags, dangling chains. the main mesh or a hidden part carries any collision.
  - invisible particle carrier parts: a hidden part with emitters inside, moved around so the particles follow. an Attachment does the same job with no part at all, so prefer it when the emitter needs no volume shape (`roblox-vfx` particles.md).
- colliding pieces too: `CanTouch` off unless touch events involve that part, either its own `.Touched` or another part's touch that must register on it (both sides need CanTouch on, so a projectile using `.Touched` needs the walls it hits left on). it is on by default. the bigger saving is on non-collide pieces with CanTouch and CanCollide both off.
- big walkable pieces (bridges, stairs, arches, ruins): invisible simple parts as the collision, with the mesh's own collision off. cheaper than Precise and walks better: flat floors, no snag edges.
- a tree: the trunk collides (Hull or a hidden cylinder). the canopy is a separate non-collide mesh on Box.
- check it: turn on Collision fidelity in the viewport's Visualization Options and look at every imported hero piece.
- composite meshes from SLIM and streaming meshes have no collision or raycasts at all; the real parts handle that while streamed in.

## export and import

- one blender object per MeshPart, named for what it is. apply all transforms, apply modifiers, set the origin where the pivot belongs, and pass the facing shots (normals, above) on the final mesh before export.
- geometry roblox accepts: watertight, some thickness everywhere, inside the per-mesh triangle cap (triangle size, above). a single-sided card (leaf, hair, cloth, a decal plane) vanishes from behind unless `MeshPart.DoubleSided` is on, so turn it on for cards and leave it off for closed meshes.
- fbx from blender: Apply Scalings set to FBX Unit Scale (the mesh then imports at the scale it has in blender), Add Leaf Bones off, Bake Animation off unless the file carries an animation, Path Mode Copy with Embed Textures when textures ride along. gltf and glb need no scale setting.
- one unit standard for the whole project, written in the style brief, and a character-height reference object in every .blend, so pieces from different files meet at the same scale.
- textures sized by the piece's size in studs, per roblox's guidance: 256 for about 5x5 studs, 512 for 10x10, 1024 for 20x20. bigger than the piece needs only costs memory.
- pbr goes through a SurfaceAppearance: color, normal, roughness and metalness maps. normal maps in OpenGL format, tangent space; a DirectX normal map reads as dents where bumps should be.
- import with the 3d importer once per asset, then duplicate in studio. importing the same file twice makes two MeshIds that never batch.
- after import, per piece: scale next to a standard character, pivot, CollisionFidelity (collision, above), `CastShadow` off on small pieces, and a shot in the game's lighting.

## checks

- every model ships with its facing shots, face orientation and backface culling, from all six sides (normals, above).
- every curved or deforming model ships with a wireframe shot and a glossy shaded shot from the same angle. a shiny material shows the dents, pinches and wobble a wireframe hides.
- triangle count against the per-mesh limit and the piece's budget, noted beside the shots.
- a wireframe shot from the normal play distance: if the wireframe reads as solid color, the triangles are too small for that distance.
- collision fidelity set on purpose (collision, above), not left on the import default.
- rigged meshes: a frame strip of the extreme poses (full smile, full bend), checked for creasing and collapsing volume.
