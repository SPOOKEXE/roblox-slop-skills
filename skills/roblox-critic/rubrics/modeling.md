# modeling rubric

| metric | what it checks |
|---|---|
| silhouette | recognisable from its outline alone |
| proportion and scale | right size next to a standard character and other props |
| topology and cleanliness | normals face outward on the facing shots (face orientation and backface culling), no loose verts or holes, sensible triangle count |
| render cost | triangles big enough on screen at play distance, no slivers, caps triangulated max area, hidden faces deleted, collision fidelity chosen on purpose |
| edge flow | loops follow the form, enough to read round and no more, quads where it deforms, clean rings around round features |
| shading | smoothing suits the style, highlights run unbroken on a glossy shot, hard edges only where the form turns |
| materials and textures | pbr reads right in roblox lighting, wear where it belongs |
| edge detail | bevels catch light, no razor-sharp cg edges where real ones are rounded |
| pivot and rig readiness | origin and pivot placed for use, rigs and attachments ready |

## common mistakes

- flipped normals: red on the face orientation shot, holes on the backface culling shot or in studio
- no facing shots, so normals are "not shown". an ordinary blender render draws both sides and proves nothing
- `DoubleSided` on a closed mesh to cover flipped faces
- broken or non-manifold meshes, loose verts
- transforms not applied, so scale or rotation is wrong after import
- pivot in the wrong place (a door not pivoting on its hinge)
- over the per-mesh triangle limit, or far more triangles than the view needs
- judged only in blender, never in roblox lighting or in context
- too many loops on a curve (wavy highlight, wasted triangles) or too few (faceted silhouette, dents)
- long triangles fanned from a hole or boss to the corners of a curved panel
- triangulated faces or joints on a mesh that deforms; no loops around eyes and mouth
- a sculpt, boolean or remesh shipped as a dense directionless mesh
- one smoothing angle for every asset, never compared as variants
- no wireframe or glossy shot, so shading errors are never seen
- detail far finer than the view distance needs: the wireframe at play distance reads as solid color
- round caps fanned from a center vertex or stripped into slivers instead of triangulated max area
- one giant mesh spanning the map, so it never culls or streams out
- PreciseConvexDecomposition on decoration nobody touches; collision left on for props players never reach
- non-collide pieces (plants, grass, wave meshes, gun trinkets, particle carrier parts) on any collision fidelity other than Box
- CanTouch left on (the default) on parts no touch event involves; or turned off on a part another part's `.Touched` must register (both sides need it on)
- distant forests and skylines drawn as full meshes instead of impostors or streaming meshes
