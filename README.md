# NEON BREAKERS

Das Projektgerüst ist auf Unreal Engine 5.5 eingestellt. Der C++-Kampfkern lässt sich unabhängig vom Editor prüfen.

```sh
c++ -std=c++17 -Wall -Wextra -Werror -pedantic \
    -I Source/NeonBreakers/Public Tests/CombatLabTest.cpp -o /tmp/neon-combat-test
/tmp/neon-combat-test
```

Der Test spielt Jab → Cross → Launcher → Luft-Light → Dash-Cancel durch. Er prüft außerdem das Eingabepuffern während des Hit-Stops, die volle Recovery eines verfehlten Heavy und den Fall, dass Flow für den Cancel fehlt.

Die künftige UE-Anbindung ruft `CombatLab::Tick` mit 60 Hz auf. Sie liefert Eingaben und das Ergebnis der Trefferprüfung und setzt die simulierten Zustände in Bewegung und Darstellung um. Der aktuelle Luftzustand ist ein Simulationsmarker. Arena, Pawn, Kollisionsprüfung, Kamera und Material folgen mit der Editor-Anbindung.

## Spielbares Combat-Labor in Godot

Das Godot-Projekt liegt in `Godot/`. Mit Godot 4.7 getestet. Im Editor `Godot/project.godot` importieren und F6 für die Arena oder F5 für das Projekt drücken. Über die Kommandozeile, aus dem Repository:

```sh
godot --path Godot
```

WASD bewegt den blauen Kämpfer. Für die Kombo vor dem rosa Trainingsdummy stehen und J, J, I, J jeweils nach dem Treffer drücken. Shift löst den Dash aus. Ohne Richtungsinput geht er zurück. K startet einen Heavy, R setzt das Labor zurück.

In einer Cloud-Shell mit schreibgeschütztem Benutzerverzeichnis lassen sich die Godot-Verzeichnisse ins Repository umleiten:

```sh
export XDG_DATA_HOME="$PWD/.lab-runtime/data"
export XDG_CACHE_HOME="$PWD/.lab-runtime/cache"
export XDG_CONFIG_HOME="$PWD/.lab-runtime/config"
godot --headless --path Godot --script smoke.gd
```

Die Trainingsarena verwendet eine perspektivische Schulterkamera. Tab schaltet die Zielerfassung um. Mit T aktivierst du den Gegenangriff des Dummys. Der orange Bodenring kündigt den Schlag an. Halte L zum Blocken oder drücke L erst in den letzten vier Simulationsframes vor dem Treffer für einen Parry. Die Rampe links vom Start führt auf das Podest.
