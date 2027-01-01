# Blender -> Godot Animationspipeline (Kai / VRoid)

`build_kai_anims.py` importiert `Godot/models/vroid/Kai.vrm.glb` (VRM 1.0 als GLB),
baut 11 Action-Clips auf dem 118-Bone-Skelett und exportiert sie als
`Godot/models/vroid/Kai_anims.glb` (nur Armature + Clips, ca. 1,1 MB).

Neu erzeugen:

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' -b --python Tools\blender\build_kai_anims.py
```

Clips: `Idle`, `Run` (33 Frames Loop), `Block`, `Hit`, `Down`, `Dash`, `Jab`,
`Cross`, `Heavy`, `Kick`, `Throw` (jeweils 60 fps, Frames passend zu den
Kampf-Frame-Daten in `Godot/vroid_character.gd`).

- Posen werden in Modellraum (Grad: X = Nicken, Y = Drehen, Z = Neigen) definiert und
  in Blender-Bone-Quaternions umgerechnet (`B^-1 * D * B`).
- Zusätzlich bekommen die 51 Haar-Bones und die Hoodie-Bänder eine träge
  Sekundärbewegung (gegen die Kopfdrehung verzögert + leichtes Flattern).
- `Kai_anims.blend` ist die gespeicherte Szene – in Blender öffnen, im
  Action-Editor/Dope-Sheet die Actions bearbeiten und danach als GLB exportieren
  (oder das Skript anpassen und neu ausführen).
- Godot: `Godot/vroid_character.gd` lädt `Kai_anims.glb`, schreibt die Track-Pfade auf
  `Skeleton3D:<bone>` um und spielt die Clips per `AnimationPlayer` (prozedurale
  Animation bleibt als Fallback, falls die Datei fehlt).
