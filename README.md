# NEON BREAKERS

Das Projektgerüst ist auf Unreal Engine 5.5 eingestellt. Der C++-Kampfkern lässt sich unabhängig vom Editor prüfen.

```sh
c++ -std=c++17 -Wall -Wextra -Werror -pedantic \
    -I Source/NeonBreakers/Public Tests/CombatLabTest.cpp -o /tmp/neon-combat-test
/tmp/neon-combat-test
```

Der Test spielt Jab → Cross → Launcher → Luft-Light → Dash-Cancel durch. Er prüft außerdem das Eingabepuffern während des Hit-Stops, die volle Recovery eines verfehlten Heavy und den Fall, dass Flow für den Cancel fehlt.

Die künftige UE-Anbindung ruft `CombatLab::Tick` mit 60 Hz auf. Sie liefert Eingaben und das Ergebnis der Trefferprüfung und setzt die simulierten Zustände in Bewegung und Darstellung um. Der aktuelle Luftzustand ist ein Simulationsmarker. Arena, Pawn, Kollisionsprüfung, Kamera und Material folgen mit der Editor-Anbindung.
