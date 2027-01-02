# Quaternius – Ultimate Stylized Nature (CC0)

Nature models used for the "Kurogane Grove" arena (trees, bushes, flowers, grass).

Source: Ultimate Stylized Nature by Quaternius (https://quaternius.com), CC0 1.0
public domain (see `LICENSE.txt`). No attribution required.

## Included assets

- Trees: `MapleTree_1..5` (red/orange maple), `BirchTree_1..5` (green birch)
- Bushes: `Bush`, `Bush_Flowers`, `Bush_Large`, `Bush_Large_Flowers`, `Bush_Small`, `Bush_Small_Flowers`
- Flowers: `Flower_1_Clump..Flower_5_Clump`
- Grass: `Grass_Large`, `Grass_Large_Extruded`, `Grass_Small`

The `.gltf`/`.bin` files and albedo textures were copied from the pack's `glTF`
folder. Huge normal maps were replaced by a flat placeholder (`_flat_normal.png`)
because the game applies its own cel lighting; the glTF materials were left intact.

`Godot/royale.gd` places them via `_place_nature()` (auto-scaled by bounding box):
three tree rings (26 + 22 + 26 trees), boundary bushes/rocks, 150 grass tufts, 38
flower clumps and trees on the floating islands.
