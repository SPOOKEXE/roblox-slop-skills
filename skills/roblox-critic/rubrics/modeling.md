# modeling rubric

| metric | what it checks |
|---|---|
| silhouette | recognisable from its outline alone |
| proportion and scale | right size next to a standard character and other props |
| topology and cleanliness | normals, no loose verts or holes, sensible triangle count |
| materials and textures | pbr reads right in roblox lighting, wear where it belongs |
| edge detail | bevels catch light, no razor-sharp cg edges where real ones are rounded |
| pivot and rig readiness | origin and pivot placed for use, rigs and attachments ready |

## common mistakes

- flipped normals, broken or non-manifold meshes, loose verts
- transforms not applied, so scale or rotation is wrong after import
- pivot in the wrong place (a door not pivoting on its hinge)
- over the per-mesh triangle limit, or far more triangles than the view needs
- judged only in blender, never in roblox lighting or in context
