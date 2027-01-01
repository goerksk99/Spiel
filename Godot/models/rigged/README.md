# KayKit Character Pack: Adventurers (CC0)

Rigged, animated low-poly character models used for the in-game fighters in Battle Royale.

Source: KayKit – Character Pack: Adventurers by Kay Lousberg (KayKit)
- GitHub: https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0
- itch.io: https://kaylousberg.itch.io/kaykit-adventurers
- Website: https://kaylousberg.com/game-assets/characters-adventurers

License: Creative Commons Zero (CC0 1.0), free for personal, educational and commercial use,
no attribution required. Please do not resell unmodified copies or claim them as your own.
See `LICENSE.txt` in this folder.

## Character mapping

| Game character | Role | Pack model |
| --- | --- | --- |
| Kai | Street boxer | Barbarian |
| Mora | Chain grappler | Knight |
| Yuna | Acrobatic kick fighter | Rogue |
| Jinx | Trick brawler | Rogue_Hooded |
| Ren | Counter specialist | Mage |

## Integration notes

- `Godot/rigged_character.gd` loads the GLB, keeps only body parts (`*_ArmLeft`, `*_ArmRight`,
  `*_Body`, `*_Head`, `*_LegLeft`, `*_LegRight`) and hides pack weapons/shields/hats/capes.
- The shared gradient atlas texture is rendered with `Godot/toon_skinned.gdshader` plus the
  inverted-hull outline (`Godot/outline.gdshader`) for a cel-shaded anime look.
- Models are scaled to ~1.85 m and face +Z (same convention as the procedural lab rigs).
- `AnimationPlayer` provides 76 clips; `royale.gd::_rigged_anim_info()` maps game states to
  clips such as `Unarmed_Idle`, `Running_A`, `Unarmed_Melee_Attack_Punch_A/B`,
  `Unarmed_Melee_Attack_Kick`, `2H_Melee_Attack_Chop/Spin`, `1H_Ranged_Shoot`, `Throw`,
  `Blocking`, `Dodge_Forward/Backward`, `Hit_A` and `Lie_Idle`.
- Loot weapons are attached to `hand.r` via a `BoneAttachment3D` named `RightGlove`.
