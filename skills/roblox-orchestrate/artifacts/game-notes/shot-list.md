# shot list

one row per fixed camera position. reuse every round so before and after shots match.
get a position in edit mode by placing the camera, then printing `workspace.CurrentCamera.CFrame` with execute_luau.

| name | scene | size | camera position | look at | fov | lighting | notes |
|---|---|---|---|---|---|---|---|
| main-street-eye | downtown | big | 120, 6, -40 | 60, 5, -40 | 70 | dusk | player eye height |
| main-street-top | downtown | big | 80, 180, -40 | 80, 0, -40 | 70 | dusk | top-down layout |
| hospital-door | downtown | small | 32, 5, -12 | 30, 4, -18 | 50 | dusk | close-up on wear and decals |
