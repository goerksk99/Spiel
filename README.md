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

Mit T wechselst du zwischen **Kombo**, **Abwehr** und **Duell**. Im Duell läuft Mora heran und wechselt zwischen schnellen Schlägen und langsamer angekündigten schweren Angriffen. Weiche seitlich aus, sobald Mora den Angriff angesetzt hat. Nach einem Parry hast du zwölf Simulationsframes für J als Konter. In der freien Kameraansicht kannst du mit den Pfeiltasten links und rechts um Kai kreisen. U startet Volt Upper für 25 Flow. Nach einem bestätigten Bodentreffer lässt sich das Special auch als Komboanschluss nutzen.

Im vierten Trainingsmodus **Sturmduell** schließt sich der pinke Ring nach zehn Sekunden. Außerhalb verlieren beide Kämpfer 50 HP pro Sekunde. Mit **E** hebst du den Schläger an der Startseite auf oder aktivierst den einmaligen Adrenalin-Schrein auf dem Podest. Schlägertreffer verbrauchen Haltbarkeit. Ein schwerer Treffer stößt Mora zurück und verursacht an der Arenakante einen Wandtreffer. Bei höchstens zwei verbleibenden Treffern löst **O** den Waffenbruch aus. Der Schläger zerbricht auch bei einem Fehlschlag.

Bestätigte Treffer laden Kais Overdrive. Bei 100 Prozent aktiviert **P** acht Sekunden zusätzlichen Flow-Gewinn. Drückst du **P** währenddessen erneut, setzt Kai den Redline-Finisher ein und beendet Overdrive.
Mit T erreichst du außerdem Survival. Vier aufeinanderfolgende Duelle teilen sich Sturmzone, Inventar und Spieler-HP. Nach jeder Zwischenrunde erhält Kai bis zu 120 HP und 20 Flow zurück.

Die Modusauswahl am unteren Bildschirmrand startet die gewählte Variante direkt. **Duell ansehen** oder F2 schaltet den Autopiloten ein und aus. Ein unbeaufsichtigter Start ist mit `godot --path Godot -- --demo` möglich. Der Autopilot spielt über die regulären Bewegungs- und Kampfregeln und startet abgeschlossene Kämpfe nach zwei Sekunden erneut.

Block kostet bei einem leichten Treffer 12 Guard und bei einem schweren 30. Bei leerer Deckung ist Kai 36 Frames verwundbar. Nach 90 Frames ohne Block beginnt die Regeneration. Ein Ausweichmanöver in den Dash-Frames 4 bis 7 gibt 12 Flow und öffnet das Konterfenster.
Im lokalen Free-for-All kämpfen Kai, Mora (pink) und Ren (gold) gleichzeitig. Q wechselt im neutralen Zustand das Angriffsziel. Beide KI-Gegner können einander ausschalten. Nach Kais Ausscheiden läuft das Duell bis zum letzten Kämpfer weiter.

## Projektunterlagen

- [`Docs/PROJECT_GOAL.md`](Docs/PROJECT_GOAL.md) – ursprünglicher Projektauftrag (12-Spieler-Anime-Battle-Royale)
- [`Docs/GDD.md`](Docs/GDD.md) – Game Design Document „NEON BREAKERS“ (High-Concept, Kampfsystem, Roster, Waffen/Buffs, Map „Kurogane Junction“, Tech-Stack)
