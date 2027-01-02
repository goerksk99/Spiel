# VRoid Characters

Characters created in VRoid Studio (Steam, 2.18.1) and exported as VRM 1.0.
All five playable fighters now use VRoid avatars.

| Game character | Files | Look | Export info |
| --- | --- | --- | --- |
| Kai | `Kai.vroid`, `Kai.vrm`, `Kai.vrm.glb` | Teal spiky hair `#2BD9E8`, light-blue hoodie, black shorts | 48,174 tris, 14 materials |
| Mora | `Mora.vroid`, `Mora.vrm`, `mora.glb` | Crimson hair `#C8325A`, red floral shirt, dark trousers | 44,538 tris, 14 materials |
| Yuna | `Yuna.vroid`, `Yuna.vrm`, `yuna.glb` | Purple twin-tails `#9D5CFF`, navy floral shirt, distressed denim shorts | 48,180 tris, 14 materials |
| Jinx | `Jinx.vroid`, `Jinx.vrm`, `jinx.glb` | Hot-pink cat-ear bob `#FF3D9A`, white sailor top, black shorts | 46,535 tris, 14 materials |
| Ren | `Ren.vroid`, `Ren.vrm`, `ren.glb` | Electric-blue hair `#2E9BFF`, red hoodie, black shorts | 44,192 tris, 14 materials |

`*.glb` is a byte-identical copy of the matching `*.vrm` so Godot's glTF importer
picks it up (re-copy after every new VRM export, then run
`godot --headless --import --path Godot`).

## VRM metadata

- Creator: NEON BREAKERS; Version 1.0 for every avatar
- Permissions: commercial use by individuals and organizations allowed;
  redistribution allowed; alterations allowed; attribution not required

## Auto-discovery (weitere VRoid-Charaktere)

`Godot/vroid_character.gd` entdeckt Modelle automatisch: Jede Datei
`<name>.glb` oder `<name>.vrm.glb` in diesem Ordner wird dem Kämpfer mit diesem
Namen zugeordnet (Groß-/Kleinschreibung egal). Für einen weiteren Charakter also
einfach `<name>.glb` (oder `<Name>.vrm.glb`) hier ablegen, `godot --headless --import --path Godot`
ausführen – der Kämpfer nutzt automatisch das VRoid-Modell statt des
KayKit-Fallbacks, inklusive der gebackenen Kai-Animationsclips (VRoid-Standardskelett
vorausgesetzt; der Skeleton-Pfad wird automatisch ermittelt). Fehlt eine Datei,
bleibt der jeweilige Kämpfer beim KayKit-Modell.

## Godot integration

- Godot's glTF importer loads the VRM 1.0 container directly (standard meshes, skin,
  skeleton and textures; VRM-specific extensions are ignored).
- `Godot/vroid_character.gd` builds the fighter: unified cel shader plus inverted-hull
  outline on each material, a team foot ring, `RightGlove`/`LeftGlove` bone attachments
  (`J_Bip_R_Hand`/`J_Bip_L_Hand`) for loot weapons, and the `AnimationTree` state machine
  driven by `Kai_anims.glb` (Idle, Run, Block, Hit, Down, Dash, Jab, Cross, Heavy, Kick, Throw).
- Animation states map from `royale.gd::_rigged_anim_info()`: `idle`, `run`, `block`,
  `hit`, `down` and `move:<MoveName>` (punch, heavy raise/slam, kick, throw, dash).
- Portraits (`Godot/art/portraits/<name>_bust.png` and `<name>_full.png`) are rendered
  from the VRM models in the idle pose with `Tools/render_portraits.gd`:
  `godot --path Godot --script ../Tools/render_portraits.gd -- Kai Mora Yuna Jinx Ren`.
