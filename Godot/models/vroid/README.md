# VRoid Characters

Characters created in VRoid Studio (Steam, 2.18.1) and exported as VRM 1.0.

| Game character | Files | Notes |
| --- | --- | --- |
| Kai | `Kai.vroid` (VRoid project), `Kai.vrm` (VRM 1.0), `Kai.vrm.glb` (Godot import copy) | Teal spiky hair `#2BD9E8`, light-blue hoodie, black shorts; 48,174 polygons, 14 materials, 118 bones |

## VRM metadata

- Avatar name: Kai; Creator: NEON BREAKERS; Version 1.0
- Permissions: Everyone can use; commercial use by individuals and organizations allowed;
  redistribution and redistribution of altered avatar allowed; attribution not required.

## Batch import (weitere VRoid-Charaktere)

`Godot/vroid_character.gd` entdeckt Modelle automatisch: Jede Datei
`<name>.glb` oder `<name>.vrm.glb` in diesem Ordner wird dem Kämpfer mit diesem
Namen zugeordnet (Groß-/Kleinschreibung egal). Für die restlichen vier Kämpfer
genügt es also, folgende Dateien hier abzulegen:

- `mora.glb` (oder `Mora.vrm.glb`) – Mora
- `yuna.glb` – Yuna
- `jinx.glb` – Jinx
- `ren.glb` – Ren

Danach `godot --headless --import --path Godot` ausführen – die Kämpfer nutzen
automatisch das VRoid-Modell statt des KayKit-Fallbacks, inklusive Kai-Animationsclips
(gleiches VRoid-Standardskelett vorausgesetzt; Skeleton-Pfad wird automatisch
ermittelt, auch bei Blender-GLBs mit `Armature/Skeleton3D`). Fehlt eine Datei,
bleibt der jeweilige Kämpfer beim KayKit-Modell.

## Godot integration

- Godot's glTF importer loads the VRM 1.0 container directly (standard meshes, skin,
  skeleton and unshaded textures; VRM-specific extensions are ignored). Because the
  importer needs a `.glb` extension, `Kai.vrm` is copied to `Kai.vrm.glb`
  (re-copy after every new VRM export, then run `godot --headless --import --path Godot`).
- `Godot/vroid_character.gd` builds the fighter: adds an inverted-hull outline to each
  material (`next_pass`), a team foot ring, `RightGlove`/`LeftGlove` bone attachments
  (`J_Bip_R_Hand`/`J_Bip_L_Hand`) for loot weapons, and procedural skeleton animation
  (VRM exports contain no animation clips).
- Animation states map from `royale.gd::_rigged_anim_info()`: `idle`, `run`, `block`,
  `hit`, `down` and `move:<MoveName>` (punch, heavy raise/slam, kick, throw, dash).
- Portraits (`Godot/art/portraits/kai_bust.png`, `kai_full.png`) are rendered from this
  VRM model in the idle pose.
