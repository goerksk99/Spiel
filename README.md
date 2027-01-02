# NEON BREAKERS

Das Projekt ist auf Unreal Engine 5.5 eingestellt (`NeonBreakers.uproject`, `Source/NeonBreakers.Target.cs`, `NeonBreakersEditor.Target.cs`, `NeonBreakers.Build.cs`, Modul-CPP). Der C++-Kampfkern und die GDD-Datenbasis lassen sich unabhängig vom Editor prüfen:

```sh
c++ -std=c++17 -Wall -Wextra -Werror -pedantic \
    -I Source/NeonBreakers/Public Tests/CombatLabTest.cpp -o /tmp/neon-combat-test
/tmp/neon-combat-test
c++ -std=c++17 -Wall -Wextra -Werror -pedantic \
    -I Source/NeonBreakers/Public Tests/NeonDataTest.cpp -o /tmp/neon-data-test
/tmp/neon-data-test
```

`CombatLabTest.cpp` spielt Jab → Cross → Launcher → Luft-Light → Dash-Cancel durch und prüft Eingabepuffern während des Hit-Stops, die volle Recovery eines verfehlten Heavy und fehlenden Flow für den Cancel. `NeonDataTest.cpp` prüft die C++-Datenbasis (`NeonData.h`): 5 Kämpfer mit 15 Specials/Overdrives, 5 Waffen, 4 Map-Buffs, 5 Storm-Phasen, Guard-/Parry-/Flow-/Blutrausch-/Bounty-/Relay-/Revive-Konstanten und die Schadensskalierung. Beide Tests laufen zusätzlich in `.github/workflows/ci.yml` (zusammen mit den Godot-Smoke-Tests).

**UE5-Anbindung:** `UCombatLabComponent` (`Source/NeonBreakers/Public/CombatLabComponent.h`, `Private/CombatLabComponent.cpp`) kapselt `Neon::CombatLab` als `UActorComponent` mit festem 60-Hz-Akkumulator (max. 8 Subschritte pro Frame). Blueprints/Pawns rufen `ApplyInput(ENeonCombatInput)` und `SetContact(bool)` aus der Trefferabfrage auf und lesen `DummyHP`, `Flow`, `Combo`, `Frame`, `Freeze`, `bAirborne` und `CurrentMove`. `NeonData.h` stellt die Roster-/Waffen-/Buff-/Storm-Tabellen als `constexpr` für den späteren UE-Dedicated-Server bereit. Noch nicht im UE-Pfad enthalten: Editor-Assets, Pawn/Bewegung, Kollisions-Sweeps, Enhanced-Input-Mapping, Replikation sowie die vollständige Special-/Waffen-Simulation (bisher im Godot-Prototyp umgesetzt). Lokal ist keine Unreal-Build-Umgebung installiert; der C++-Kern wurde mit `zig c++` (Clang) unter Windows kompiliert und getestet.

## Spielbares Godot-Prototyp (Menü, Battle Royale & Combat-Labor)

Das Godot-Projekt liegt in `Godot/`. Mit Godot 4.8 getestet. Im Editor `Godot/project.godot` importieren und F5 für das Startmenü drücken. Über die Kommandozeile, aus dem Repository:

```sh
godot --path Godot
```

### Startmenü (`Godot/menu.tscn`) – „Hero Spotlight" & Cyber-Noir-Theme

F5 öffnet das Hauptmenü im Hero-Spotlight-Layout. Das **globale Farbschema** liegt zentral in `Godot/ui_theme.gd` (Konstanten: Hintergrund `#0B0D14`, Panels `#131722` @ 88–92 % mit 1-px-Rahmen `#262D40`, Text `#E8ECF4`, Nebenschrift `#7D87A3`, Cyan `#1FA6B8`, Gold `#E5A93C`, Krimson `#D93B54`) und als Godot-Theme `Godot/ui_theme.tres` (in `project.godot` als `gui/theme/custom` registriert) für alle Standard-Buttons, Popups und Panels.

- **Hintergrund/Rechts:** Die 3D-Arena *Kurogane Grove* läuft im **Showcase-Modus** von `royale.gd` (nur Arena, Kamera, Licht – keine Spiel-Logik) mit warmer Dämmerung, leichtem Nebel und Tiefenunschärfe. Der gewählte Kämpfer steht groß in Idle-Pose auf dem Holzring (Rim-Light in Charakterfarbe; helle Texturen wie Kais Hoodie werden per Shader-`brightness`/`saturation` gedimmt).
- **Links:** dunkles, angeschrägtes Panel mit Logo `NEON BREAKERS` (dezentem Cyan-Unterstrich) + Untertitel `12-SPIELER ANIME MELEE ROYALE` und sieben vertikalen Buttons: **BATTLE ROYALE** (Cyan-CTA, „SOLO / DUO / TRIO"), **COMBAT LAB** (Gold-Akzent), **KOMBO-TRAINER** (`T`, geführte Lektionen), **ONLINE LOBBY** (Hosten `H`, Adressfeld für die IP des Hosts, Beitreten `C`, zeigt die eigene Adresse), **KÄMPFER** (Detail-Panel mit Passiv/Specials/Overdrive/Palette, `K`), **EINSTELLUNGEN** (Lautstärkeregler für Musik und Effekte, Vollbild, Kantenglättung, Grafikdetails, Renderauflösung 100/77/60 % mit FSR, FPS-Anzeige, Leistungstest, Hilfe; alles wird gespeichert), **BEENDEN**.
- **Oben rechts:** kompaktes Profil-Badge (Icon, Level des gewählten Kämpfers, Siege, Matches/K.O.s/Siegquote).
- **Unten Mitte:** Charakter-Leiste mit fünf Porträt-Kacheln (`KAI`, `MORA`, `YUNA`, `JINX`, `REN`), Pfeilen ‹ › und Infozeile `{NAME} — {ROLLE} / {TITEL} | LEVEL {X}`. Aktive Kachel hat einen Gold-Rahmen; das 3D-Modell wechselt sofort mit.
- **Steuerung:** `↑/↓` + `Enter` (Auswahl/Bestätigen), `←/→` oder `1–5` (Kämpfer), `P` (Palette), `M` (Ton an/aus), `H`/`C` (Host/Join), `L` (Lab), `K` (Kämpfer-Details), **`F1`** öffnet die Hilfe-/Steuerungsübersicht (Royale-, Lab- und Menü-Tasten, Waffen & Buffs), `Esc` schließt Overlays bzw. beendet das Spiel.

Im Combat Lab führt `Esc` zurück ins Menü. Im Battle Royale und im Kombo-Trainer öffnet `Esc` das Pause-Menü (`Godot/pause_menu.gd`): Weiter, Einstellungen, Steuerung, Neu starten, Aufgeben. Offline steht das Spiel dabei still, online läuft es weiter.

### Einstellungen (`Godot/settings_panel.gd`, im Hauptmenü und in der Pause)

- **Ton:** Musik, Soundeffekte.
- **Spiel:** Bots (Leicht/Normal/Schwer: Reaktion und Entscheidungen, nie mehr Schaden), HUD-Größe (90/100/115 %), Schadenszahlen, Farbenblind-Modus (Blau/Orange statt Cyan/Rot, dazu Haken, Prozentzahl, Raute und Kreis), FPS-Anzeige, Tipps.
- **Bild:** Vollbild, Grafikdetails, Kantenglättung, Renderauflösung, VSync, FPS-Limit (60/120/144/aus).
- **Leistungstest** (nur Hauptmenü): hohe und niedrige Details in eigener Auflösung, dazu 1440p und 4K hochgerechnet. Godot rendert höchstens mit der doppelten Fensterhöhe; die wirklich gerechneten Zeilen stehen im Ergebnis. Für echte 4K-Werte im Vollbild auf mindestens 1080p testen.

### Meta-Progression & Kosmetik (`Godot/profile.gd`)

- Lokales Profil unter `user://neon_profile.json`: Matches, Siege, Top-3-Platzierungen, K.O.s, Schaden, beste Platzierung sowie Meisterschaft (XP/Level) pro Kämpfer.
- Royale-Matches vergeben XP (Basis, K.O.s, Schaden, Sieg/Platzierung); die Endanzeige zeigt XP-Gewinn und Level-Up. Die Menü-Karten zeigen Level und Profilstatistik.
- Jeder Kämpfer hat drei Neon-Paletten; die dritte schaltet sich ab 250 Meisterschafts-XP (Level 3) frei. Im Menü Karte anklicken = Kämpfer wählen, erneut klicken = Palette wechseln (oder Tasten `1–5`). Die gewählte Palette färbt den Spieler im Battle Royale, Bots tragen zufällige Paletten.

### Battle Royale (`Godot/royale.tscn`, `royale.gd`, `royale_hud.gd`)

12 Kämpfer (1 Spieler + 11 KI-Bots) in der Waldlichtung „Kurogane Grove“, aufgebaut in `Godot/arena_map.gd` (Shader in `Godot/map/`, Texturen in `Godot/art/map/`, Lizenz CC0):

- **Licht:** tiefe Sonne schräg hinter dem Tempel, Lichtbahnen, Nebelbänke, gemalte Wolken über dem HDRI. Mit jeder Sturmphase wird der Himmel dunkler und röter, am Ende mit Wetterleuchten.
- **Boden:** Gras/Moos, Erde, Laub und Steinpflaster werden nach Höhe ineinander geblendet, dazu Pfützen. Bis Radius 21 m ist er eben (`height()`), dahinter Hügel, Tempelberg und Teichmulde.
- **Natur:** dichtes Gras als MultiMesh (weicht Kämpfern aus), Herbstbäume mit Wind, verformte Felsen mit Moos, Nadelwald, drei Bergketten, Wasserfall, Teich mit Bogenbrücke.
- **Bauten:** zweistufiger Tempel mit geschwungenen Ziegeldächern, Freitreppe, Torii, Pagode, Steinlaternen, Banner.
- **Zerstörung (rein optisch):** Wer in Zaun oder Laternen geschleudert wird, zerlegt sie (`strike()`). Dashes und Einschläge wirbeln Laub auf. Eine neue Runde stellt alles wieder her.
- **Grafikstufe:** *Einstellungen → Hohe Grafikdetails* schaltet auf weniger Gras, Laub und ferne Bäume, kürzere Schattenweite und ohne volumetrischen Nebel. Die Wahl bleibt gespeichert.

Regeln und Inhalte:

- **Glitch-Storm** in 5 Phasen (Wartezeit + Schrumpfung, Schaden 10 → 150 DPS außerhalb der Zone). Bots fliehen vor dem Storm.
- **Loot**: alle 5 Waffen aus dem GDD (E-Schläger, Titan-Schlagringe, Hydraulik-Rohr, Verkehrsschild, Laternen-Pfahl) mit Haltbarkeit, Reichweite, Tempo und Sonderregeln (Schläger-Knockback + Wandschaden, Schildwurf mit `G`).
- **Map-Buffs** als Pods: Adrenalin (+25 % Flow), Ghost Steps (Dash −10 Flow, 5 s Abklingzeit), Iron Skin (−15 % Schaden), Magnet-Aura (zieht Items im 6-m-Radius an). Optik: schwebende, rotierende Kristalle (Doppelpyramide + Kern + Splitter) auf Steinsockel mit leuchtendem Ring statt Würfel.
- **Blutrausch**: jeder K.O. gibt +1 Stapel (max. 5, je +2 % Schaden und Flow-Gewinn) und +120 HP; nahe Teammitglieder erhalten +60 HP. Es ist immer nur ein Map-Buff gleichzeitig aktiv.
- **Bounty-Jackpot**: ab 3 K.O.s wird der Führende zur Bounty (goldener Ring). Bounty-K.O.s geben zusätzlich +100 HP, +1 Blutrausch-Stapel und einen Buff-Drop am Ort.
- **Duos/Trios**: Kämpfer gehen zuerst „down“ (25 s Bleedout); ein stehender Verbündeter in der Nähe belebt in 5 s wieder (300 HP, 40 Flow, 1 s Schutz). Schaden lebender Teammitglieder an Gegnern verkürzt die Wiederbelebung um je 0,5 s pro 150 Schaden (max. 2 s). Treffer auf Downed-Gegner beschleunigen das Bleedout. Sind alle Teammitglieder gleichzeitig down, scheidet das Team aus. Assists durch Combos geben Flow.
- **Block/Parry (`L`)**: 140°-Frontkegel, 100 Guard (leichte Treffer −12, schwere −30, K.-o.-Ringe +40 % Guard-Schaden), Regeneration 25/s nach 1,5 s Pause, Guard-Break = 36 Frames Verwundbarkeit. Parry in den ersten 4 Frames nach Blockbeginn (24-Frame-Sperre, +12 Flow, Konterfenster, Angreifer 24 Frames Recovery); Ren erhält Klarer-Blick-Bonus. Mora bekommt nach geblocktem Heavy +0,5 m Wurf-Reichweite.
- **Tag-Relay (`T`)**: Ein Launcher- oder Wall-Splat-Treffer öffnet 1,1 s ein Relay-Fenster. Ein naher Verbündeter übernimmt für 20 Flow die Kombo (`Relay Strike`); Skalierung und Combo-Zähler bleiben erhalten, maximal einmal pro Opferkombo.
- **Roster-Specials & Overdrives** wirken auch im Royale (Launcher, Chain Pull, AoE, Multi-Hits, Konterhaltung, Cross-up, Overdrive-Finisher).
- **Präsentation**: Comic-Schriftzüge (BAM!/POW!/K.O.!) bei harten Treffern, Trefferblitz, Kamera-Shake, Storm-Ring und Bounty-Markierung in 3D.
- Minimalistisches HUD: oben links Porträt, Leben und Flow, oben Mitte der Sturm-Countdown, unten links die Techniken mit eigenem Symbol je Figur (`Godot/art/icons/`; hell = bereit, Zahl = Sekunden), unten rechts die Karte. Lebensleisten der Gegner schweben über ihren Köpfen, das erfasste Ziel bekommt eine größere. Deckung, Waffe, Buffs, Blutrausch und Team erscheinen nur, wenn sie gerade zählen. Das Combat Lab nutzt dieselben Bausteine. **`F1`** zeigt Details zu Techniken, Overdrive und Waffe: halten = solange offen, antippen = 2 Sekunden.
- **Karte und Randanzeigen:** Die Karte zeigt Ring, Wege, Tempel und Teich als Zeichen am Rand, Norden und ein Fadenkreuz am erfassten Ziel; sie zoomt mit dem Sturm heran. Ein Randpfeil weist zum erfassten Ziel, wenn es nicht im Bild ist, rote Winkel zeigen Treffer von außerhalb des Bildes.
- **Auswertung:** Platz, K.O.s, Schaden, beste Kombo, Parries, Überlebenszeit und XP-Balken.
- **Freies Training:** `F2` im Kombo-Trainer. `B` Verhalten des Partners (steht, blockt, greift an, Zufall), `V` Flow und Overdrive immer voll, `R` zurück in die Mitte; dazu Kombo-Schaden und Eingabe-Historie mit Abständen in Ticks.

Steuerung Royale (MMO-/Fortnite-artig): `Tab` öffnet/schließt die Debug-Leiste (Modus, Charakter, Neustart). `WASD` bewegt **relativ zur Kamera** (W läuft von der Kamera weg, S auf sie zu, A/D seitlich); `Rechte Maustaste + Mausziehen` dreht die Kamera, `Mausrad` zoomt, `←/→` dreht ebenfalls. `Shift` Dash, `J` Light, `K` Heavy, `I` Launcher, `1/2/3` Specials, `L` Block/Parry, `T` Relay, `E` Aufheben/Interagieren, `G` Schildwurf, `P` Overdrive/Finisher, `R` Neustart, `Esc` Pause. Neu: `C` halten lädt Flow auf, `Q` wechselt das Ziel, `F` schaltet die Zielerfassung ein/aus.

**Arena-Fighter-Kampfsystem** (Posen in `Godot/combat_clips.gd`, Effekte in `Godot/battle_fx.gd`):

- `J J J J`: Jab, Cross, Roundhouse, Smash. Der letzte Schlag schleudert den Gegner weg; an der Ringgrenze prallt er ab.
- `I`, danach `J`: Launcher mit Luftkombo und Schmetterschlag zum Boden.
- `Shift` nach dem Wegschleudern: Verfolgen per Blitzschritt (15 Flow, höchstens dreimal pro Kombo).
- `J`/`K` auf Distanz (bis 7,5 m): Sprintangriff auf das erfasste Ziel.
- Ausweichen im letzten Moment belohnt mit kurzer Zeitlupe und Konterfenster.
- Duell-Kamera, Auren, Krater, Kampfspuren und Nahaufnahme bei Overdrive/Finisher (Nahaufnahme nur offline).
- **Eigener Kampfstil je Figur** (`Godot/hero_clips.gd`): Haltung, Lauf, Deckung, Dash, Aufladen, alle Angriffe, Specials, Ultimate und Siegerpose. Kai boxt, Mora greift und wirft, Yuna kämpft mit Kicks und Salti, Jinx täuscht und taumelt, Ren kontert mit offener Hand. Eine Bewegung ist eine Liste `[Zeit, Pose]`; Füße setzt der Bäcker in `combat_clips.gd` selbst auf den Boden.
- **Eigene Skill-Effekte** (`Godot/signature.gd`, Shader in `Godot/fx/`): Blitze, Ketten und Anker, Sterne, Störbilder, Schnitte. `CUES` legt je Angriff fest, in welchem Frame was erscheint.
- **Ultimate-Szenen** (`SCENES` in `signature.gd`): eigene Bühne, Kamerafahrt und Choreografie je Figur, offline beim Zünden und beim Finisher-Treffer. `Leertaste`/`Enter` überspringt. Online läuft das Match ohne Pause weiter, dort sind nur die Effekte zu sehen. Schaden und Spielwerte sind unverändert.
- HUD-Schrift: Russo One (SIL OFL, Lizenz in `Godot/art/fonts/OFL.txt`).

KI-Bots nutzen Specials, blocken/parrien gelegentlich und führen Relays aus; die Blockwahrscheinlichkeit ist über `bot_block_chance` einstellbar.

### Online-Multiplayer & Dedicated Server (`Godot/net.gd`, `royale.gd`)

- **Host-authoritativ über ENet** (Port `7777`, bis zu 12 Kämpfer): Der Host simuliert das Match, Clients senden ihre Eingaben (Richtung, Block, Aktionen) und erhalten ca. 20×/s kompakte Zustands-Snapshots (Kämpfer, Loot, Pods, Storm, Feed, Match-Ende). Clients laufen ohne eigene Simulation; Kamera/HUD nutzen den bestätigten Zustand.
- **Im Menü**: `ONLINE HOSTEN` (`H`) startet einen Host und öffnet das Royale; `JOIN` (`C`) verbindet sich mit der eingetragenen Adresse (`IP` oder `IP:Port`). Nicht verbundene Slots bleiben KI-Bots; verbindet sich ein Client, übernimmt er den nächsten freien Kämpfer-Slot (im Duos-Modus z. B. Slot 1 als Teamkollege des Hosts, im Trios-Modus die weiteren Team-Slots), beim Trennen wird der Kämpfer wieder Bot. `Esc` trennt die Verbindung und kehrt ins Menü zurück.
- **Eigene Figur:** Mitspieler bringen ihre gewählte Figur und Farbe mit. Meldungen, Kombozähler, Platzierung und Profilfortschritt gehören jedem selbst.
- **Ultimates online:** Das Match läuft weiter. Angreifer und Ziel sind für die Dauer der Szene eingefroren und unverwundbar und sehen sie beide; alle anderen sehen die Ultimate von außen.
- Nach dem Matchende startet der Host nach zwölf Sekunden von selbst neu. Datenmenge: rund 33 KB/s je Mitspieler (gemessen mit drei Kämpfern; mit zwölf aktiven mehr).
- **Dedicated Server (headless)**: startet das Match mit KI für nicht besetzte Slots, erste Clients übernehmen Slot 0, 1, …:

```sh
godot --headless --path Godot res://royale.tscn -- --dedicated --mode=trios --port=7777
```

- **Client mit eigener IP** (auch ohne Menü):

```sh
godot --path Godot res://royale.tscn -- --join=192.168.1.20 --port=7777
```

- **Verbindung:** Oben links steht der Ping (am Host der schlechteste Mitspieler). Bricht die Verbindung ab, erscheint ein Hinweis und der Mitspieler verbindet sich selbst neu (8 Versuche), bevor es ins Menü geht. Er bekommt möglichst einen Platz, der noch im Spiel ist.
- **Belastungstest** mit echten Prozessen: `Tools/net/stress.sh <godot> [Mitspieler 1-11] [Sekunden]` misst Ticks am Host sowie Stände pro Sekunde, längste Lücke und Ping bei jedem Mitspieler.
- Host ohne Dedicated-Modus per Kommandozeile: `-- --host --mode=duos --port=7777`. Der Modus wird vom Host vorgegeben und per Snapshot an die Clients übertragen. Kein Client-Prediction/Rollback — gedacht für LAN/lokale Verbindungen und als netzwerkfähige Grundlage für den späteren UE5-Dedicated-Server.

### VRoid-Kämpfer (`Godot/vroid_character.gd`, `hero*.gdshader`)

- `hero.gdshader`: eigener Charakter-Shader nach MToon-Vorbild mit Licht-/Schattenfarbe je Material, Normal-Maps, Haar-Glanzband, Stoffstruktur und begrenzter Helligkeit. `hero_face.gdshader` zeichnet Iris, Wimpern und Brauen (mit `depth_bias` 3 cm vor der Haut, damit die VRoid-Gesichtsebenen nicht von der Haut verdeckt werden), `hero_outline.gdshader` die dünne farbige Kontur. In `hero.gdshader` hebt `face_line_boost` (nur Gesichtshaut) Nase, Mund und Brauen aus der VRoid-Gesichtstextur deutlich hervor, ohne die übrige Haut oder den Hals zu verfärben (`face_line_ref` 0.857, Smoothstep ab 2,2 % Abweichung).
- Mimik je Kampfzustand und Blinzeln über die VRoid-Blendshapes (`FACES`), schwingende Haare/Kapuzen über `SpringBoneSimulator3D`.
- 4× MSAA ist Standard und im Menü unter Einstellungen → Kantenglättung abschaltbar (bis zum Beenden).
- Porträts neu rendern: `godot --path Godot --script ../Tools/render_portraits.gd`, danach `--import`.

### Anime-Look (`toon.gdshader`, `outline.gdshader`, `char_rig.gd`, `fx.gd`)

- **Cel-Shading + Anime-Outlines**: Der Toon-Shader hat Rim-Light und Neon-Puls; jedes Material bekommt per `next_pass` eine Inverted-Hull-Outline (`outline.gdshader`) für den typischen Anime-/Comic-Look.
- **Prozedurale Anime-Rigs im Combat Lab** (`Godot/char_rig.gd`): Kai, Mora, Yuna, Jinx und Ren haben eigene Silhouetten (Stachelhaare/Stirnband, Zopf, Zwillingsschwänze, Cap/Kopfhörer, Mantel/Schal), Anime-Gesicht, Jacke, Gürtel, Stiefel, leuchtenden Fußring und Charakterfarben. Arme, Beine und Kopf hängen an Gelenk-Pivots und werden im Lauf-, Schlag- und Idle-Zyklus animiert; im Lab werden Glove-Positionen und Pivots für Guard/Reichweite mitgeführt. Das Royale nutzt stattdessen die geriggten KayKit-Modelle (siehe unten).
- **Anime-Präsentation im Royale**: Overdrive-/Finisher-Cut-in als schräges Banner mit Porträt, Namen, Fähigkeit und Speedline-Streifen; radiale Speedlines (`speedlines.gdshader`) bei Treffern, Dash und Cut-ins; Partikel-Bursts bei Treffern, Parry, Block, K.O., Loot und Overdrive; Kolosseum mit Runenkreis, Bannern, Feuerbecken, Tribünen-Publikum, Tor-Siegel, schwebenden Magiekristallen, flackernden Flammen, Mond/Sternen und Vignette. Die Kamera folgt in einer flacheren 3/4-Ansicht (FOV 62), damit Tribünen und Tor sichtbar bleiben.
- **Menü**: Hero-Spotlight-Layout mit 3D-Arena als Bühne, großem VRoid-Kämpfer, dunklem Seitenpanel, Profil-Badge und Charakter-Leiste (siehe oben); Farbschema zentral in `Godot/ui_theme.gd` / `Godot/ui_theme.tres`.
- **Anime-Charakterporträts**: Die fünf VRoid-Modelle (`Godot/models/vroid/`) werden mit `Tools/render_portraits.gd` als transparente Bust-/Vollbild-Porträts gerendert (`Godot/art/portraits/<name>_bust.png`, `<name>_full.png`). Sie erscheinen auf den Menü-Karten, im Overdrive-/Finisher-Cut-in und auf dem Sieger-/Endbildschirm. (Die früheren CC0-Porträts von mint.gg sind damit ersetzt.)
- **Geriggte 3D-Charaktere im Battle Royale**: Die Kämpfer nutzen die **KayKit Adventurers** (CC0, `Godot/models/rigged/`, Quellen/Lizenz in `Godot/models/rigged/README.md`) mit Skelett und 76 Animationen: Mora = Knight, Yuna = Rogue, Jinx = Rogue Hooded, Ren = Mage. `Godot/rigged_character.gd` bindet Modell, Toon-Textur-Shader (`toon_skinned.gdshader`) mit Outline, Fußring und Waffen-Anker an die Hand-Bones (`hand.r`/`hand.l`, `BoneAttachment3D`); `_rigged_anim_info()` in `royale.gd` mappt Jab/Cross/Heavy/Launcher/Specials/Block/Dash/Hit/Downed auf passende Clips (Punch, Kick, 2H-Chop/Spin, Throw, Blocking, Dodge, Hit, Lie_Idle). Nicht benötigte Pack-Accessoires (Waffen, Schilde, Hüte, Umhänge) werden ausgeblendet. Die Porträt-PNGs bleiben für Menü/Cut-ins/Endscreen erhalten.
- **Alle fünf Kämpfer als VRoid-Avatare** (`Godot/models/vroid/`, VRM 1.0, in VRoid Studio gebaut und exportiert, Projektdateien `*.vroid`):
  - **Kai** (`Kai.vrm`/`Kai.vrm.glb`): petrolfarbene Stachelhaare, hellblauer Hoodie, schwarze Shorts.
  - **Mora** (`Mora.vrm`/`mora.glb`): karmesinrote Haare, rotes Blumenhemd, dunkle Hose.
  - **Yuna** (`Yuna.vrm`/`yuna.glb`): violette Zwillingsschwänze, dunkelblaues Blumenhemd, Jeansshorts.
  - **Jinx** (`Jinx.vrm`/`jinx.glb`): pinke Katzenohren-Frisur, weißes Matrosenoberteil, schwarze Shorts.
  - **Ren** (`Ren.vrm`/`ren.glb`): elektrisch blaue Haare, roter Hoodie, schwarze Shorts.
  `Godot/vroid_character.gd` lädt die VRM direkt als Godot-Szene (Import als `.glb`-Kopie), ergänzt Toon-Shader + Anime-Outline per `next_pass`, Fußring und Hand-Bone-Anker (`J_Bip_R_Hand`/`J_Bip_L_Hand`) und spielt die gebackenen Clips aus `Kai_anims.glb` über eine `AnimationTree`-StateMachine ab. Die Menü-/Cut-in-Porträts (`art/portraits/<name>_bust.png`, `<name>_full.png`) werden mit `Tools/render_portraits.gd` aus den VRoid-Modellen gerendert. Die KayKit-Adventurers-Modelle (`rigged_character.gd`) bleiben als Fallback erhalten, falls ein VRoid-Modell fehlt. **Auto-Discovery:** `vroid_character.gd` entdeckt jede Datei `<name>.glb`/`<name>.vrm.glb` in `Godot/models/vroid/` automatisch und ordnet sie dem Kämpfer gleichen Namens zu (Skeleton-Pfad wird automatisch erkannt).
- **Blender-Animationspipeline für Kai** (`Tools/blender/build_kai_anims.py`, `Tools/blender/Kai_anims.blend`): Die Clips (Idle, Run, Block, Hit, Down, Dash, Jab, Cross, Heavy, Kick, Throw) werden mit 60 fps auf dem VRoid-Skelett gebacken und als `Godot/models/vroid/Kai_anims.glb` exportiert. **Idle, Run, Hit, Jab, Cross und Kick** stammen aus der **Quaternius Universal Animation Library (CC0)** und werden per Knochen-Mapping auf das VRoid-Skelett retargetet (natürlicher Jog-/Gehzyklus mit Gewichtsverlagerung, echte Punch-/Kick-Bewegungen statt Roboter-Lauf); Block, Dash, Down, Heavy und Throw bleiben eigene Keyframe-Clips. Enthalten sind Antizipation, Hüft-/Schulterschwung, Ausfallschritte, Overshoot/Follow-through sowie **Sekundärbewegung** für alle 51 Haar-Bones und die Hoodie-Bänder (träges Nachlaufen gegen Kopfdrehung + leichtes Flattern). `Kai_anims.blend` lässt sich in Blender öffnen, um Posen/Timing von Hand weiter zu verfeinern; danach Skript neu ausführen oder direkt GLB exportieren. `VroidChar` lädt die Clips über einen `AnimationPlayer` (Track-Pfade werden auf `Skeleton3D:<bone>` umgeschrieben) und behält die prozedurale Animation als Fallback, falls `Kai_anims.glb` fehlt. Lunge/Bob kommen weiterhin aus den Clip-Daten in `vroid_character.gd`.
- **Treffer-Inszenierung für alle Kämpfer**: `Fx.slash_arc()` zeichnet bei Schlägen, Spezialangriffen und Finishern einen leuchtenden Anime-Sichel-Bogen (`slash.gdshader`) in Kämpferfarbe, der in 0,18–0,26 s aufskaliert und verblasst; dazu Kamera-FOV-Punch bei Treffern/Cut-ins, Speedlines, Partikel-Bursts und Comic-Popups.
- **Visual-/Animations-/UI-Upgrade (Kritika-Style)**:
  - **Map**: Bäume, Büsche und Blumen aus dem **Quaternius Ultimate Stylized Nature Pack (CC0)** (`Godot/models/nature/`, Lizenz in `Godot/models/nature/README.md`), gezeichnet mit `Godot/map/foliage.gdshader`. Aufbau der Arena siehe Abschnitt Battle Royale.
  - **Charaktere**: einheitlicher Cel-Shader `royale_toon.gdshader` (3 Lichtbänder, Textur optional, Rim-Light in Charakterfarbe, dunkle Inverted-Hull-Outline) für KayKit- **und** VRoid-Kämpfer; dünne, halbtransparente pulsierende Team-Ringe (`foot_ring.gdshader`, `Fx.foot_ring`) statt dicker Neon-Tori.
  - **Animation & Feel**: `AnimationTree`-StateMachine (`Godot/anim_fsm.gd`) mit Blend-Übergängen (0,09–0,12 s) für KayKit und Kai; Treffer-Hitstop (schwere Treffer/Finisher ~60 ms, Parry 60 ms), Schockwellen, Slash-Bögen, Speedlines, Funken, Kamera-FOV-Punch/Shake.
  - **UI**: siehe Battle Royale. Debug-Leiste (`Solo/Duos/Trios`, Charakter, Neustart) ist standardmäßig ausgeblendet und per `Tab` ein-/ausblendbar. Treffer zeigen aufsteigende Schadenszahlen („248“ / „CRITICAL!“). Namensschilder über den Kämpfern haben eine dunkle Hinterlegung/Outline, weichen bei Überlappung vertikal aus und blenden bei großer Entfernung leicht aus; der Minimap-Hinweis ist gekürzt und rechtsbündig, das obere HUD hat überall ≥ 8 px Sicherheitsabstand zum Rand, Skill-Namen unter den Karten sind zentriert und mit Schatten unterlegt.
  - **PBR & HDRI (Poly Haven, CC0)** (`Godot/art/pbr/`, Details in `Godot/art/pbr/README.md`): 2K-PBR-Sets `japanese_wooden_wall` (Diffuse, `nor_gl`, Roughness) und `stone_tiles` (Diffuse, `nor_gl`, Roughness) aus dem lokalen Ordner „Textures 2", konvertiert mit `Tools/convert_pbr.gd` + `Tools/blender/convert_exr_maps.py`. Der Ring nutzt ein daraus komponiertes PBR-Material (`Tools/ring_pbr.py` → `ring_pbr_albedo/normal/rough.png` + `ring_emission.png`), Steinkante, Treppen und Laternen nutzen `stone_tiles` per Welt-Triplanar, Zaunpfosten und Balken `japanese_wooden_wall`. Als Himmel/Reflexionsquelle dient das HDRI `belfast_sunset_2k.exr` (im Combat Lab als `PanoramaSkyMaterial`, in der Arena über `Godot/map/sky.gdshader`); `Fx.add_environment()` nutzt Sky-Ambient, ACES, SSAO, Glow mit Threshold 1,2, Horizontnebel und ein auf die Sonnenrichtung ausgerichtetes `SunsetKey`-DirectionalLight. VRoid-Kämpfer: leicht abgedunkelte, matte Kleidung (Roughness 0,8), glänzende Haare (Roughness 0,35, `gloss` im `royale_toon.gdshader`), kräftigeres Rim-Light.
- **VFX-Paket**: Boden-Schockwellen (`ring.gdshader`) bei schweren Treffern, Spezial-AoE und Finishern; Kettenstrahl bei `Chain Snare` (`Fx.beam`); Dash-Nachbilder (`ghost.gdshader`, `Fx.ghost_afterimage`) und eine große Overdrive-Schockwelle beim Aktivieren; Funken-/Glut-Partikel über allen Feuerbecken; Finisher-Treffer mit Beteiligung des Spielers lösen einen kurzen **Slow-Mo** (≈0,55 s) aus. HUD-Panels sind jetzt abgerundete Glas-Panels mit Rand/Schatten und die Lebensanzeige pulsiert rot bei unter 300 HP.
- **Render-Pipeline (Forward+ / Vulkan)**: `project.godot` nutzt `forward_plus` (nötig für echte Schatten, SSAO, Bloom und volumetrischen Nebel). `toon.gdshader` und `toon_skinned.gdshader` sind jetzt **beleuchtete Cel-Shader** mit `light()`-Stufen (hell/mittel/dunkel) und Schattenempfang; `Fx.add_environment()` richtet den HDRI-Panorama-Sky (Belfast Sunset, gedreht), Sky-Ambient, ACES-Tonemapping, Bloom/Glow mit hohem Threshold (1,2), SSAO, Distanz-/Volumetrik-Nebel sowie das auf die HDRI-Sonne ausgerichtete warme `SunsetKey`-Licht mit Schatten und ein kühles `SkyFill`-Gegenlicht ein. Unter jedem Kämpfer liegt ein weicher Kontaktschatten (`blob.gdshader`). Headless-Tests laufen unverändert ohne GPU.
- Das Combat Lab nutzt dieselben Anime-Rigs, Outlines, Speedlines und Partikel.

### Audio (`Godot/audio.gd`, Autoload)

- Echte Aufnahmen statt Synthesizer: rund 60 Effekte und drei Musikstücke (Menü, Kampf, letzte Sturmphase) unter `Godot/art/audio/`, alle aus CC0-Quellen. Herkunft und Lizenzen stehen in `Godot/art/audio/README.md`, gemischt werden sie mit `Tools/audio/build_audio.py`.
- Jede Signature-Attacke und jede Ultimate hat einen eigenen Klang; Treffer, Schwünge und Schritte wechseln zwischen Varianten. Entfernte Kämpfe sind leiser. Während einer Ultimate geht die Musik kurz zurück.
- Getrennte Lautstärkeregler in den Einstellungen, `M` schaltet im Menü alles stumm. Headless bleibt der Ton aus.

### Einstieg (`Godot/coach.gd`)

- **Tipps im Match:** In den ersten drei Matches erklärt eine kleine Karte Schlagfolge, Luftkombo, Sprintangriff, Verfolgen und Aufladen. `N` blättert weiter, `H` blendet die Tipps dauerhaft aus.
- **Kombo-Trainer:** acht Lektionen gegen einen Übungspartner, ohne Sturm und ohne K.O. Die nächste Taste leuchtet, geschaffte werden grün. Erreichbar im Menü (`T`) und im Combat Lab.

### Leistung messen (`Godot/bench.gd`)

Einstellungen → LEISTUNGSTEST (oder `godot --path Godot res://royale.tscn -- --bench`) lässt zwölf Bots je zehn Sekunden in hohen und niedrigen Details kämpfen und zeigt mittlere Bildrate, langsamstes Prozent und eine Empfehlung.

### Combat-Labor (`Godot/lab.tscn`)

WASD bewegt den blauen Kämpfer. Für die Kombo vor dem rosa Trainingsdummy stehen und J, J, I, J jeweils nach dem Treffer drücken. Shift löst den Dash aus. Ohne Richtungsinput geht er zurück. K startet einen Heavy, R setzt das Labor zurück.

In einer Cloud-Shell mit schreibgeschütztem Benutzerverzeichnis lassen sich die Godot-Verzeichnisse ins Repository umleiten:

```sh
export XDG_DATA_HOME="$PWD/.lab-runtime/data"
export XDG_CACHE_HOME="$PWD/.lab-runtime/cache"
export XDG_CONFIG_HOME="$PWD/.lab-runtime/config"
godot --headless --path Godot --script smoke.gd
godot --headless --path Godot --script smoke_royale.gd
```

`smoke.gd` prüft die bisherigen 25 Labor-Checks plus Roster-, Waffen-, Buff-, Blutrausch- und Gegner-Special-Tests (44 Checks). `smoke_royale.gd` prüft Aufbau (Solo/Duos/Trios), Bewegung, Angriffe, Specials, Loot, Pods, Downed/Revive inkl. Rettungsfortschritt, Block/Parry/Guard-Break/Mora-Gegengewicht, Tag-Relay, K.O./Blutrausch/Bounty/Drop, Storm, Match-Ende, Overdrive, Profil/Persistenz/Paletten, Snapshot-Roundtrip, Remote-Steuerung, geriggte KayKit-Animationen, MMO-Kamera-Bewegung einen längeren Bot-Kampf und das Arena-Fighter-Kampfsystem und die zerstörbare Arena, eigene Bewegungen je Kämpfer und alle Ultimate-Szenen sowie Sounds, Regler, Tipps, alle acht Trainer-Lektionen und die Auswertung des Leistungstests (88 Checks). `Tools/net/net_test.sh <godot>` startet einen Host und zwei Mitspieler als echte Prozesse und prüft Figurenwahl, Ultimate-Szenen, Ergebnis und Neustart (31 Checks). Host/Client und Dedicated-Server wurden zusätzlich als zwei getrennte Headless-Prozesse über ENet verifiziert (Slot-Zuweisung, erster Snapshot, Verlassen → Bot).

Im Combat-Labor wählst du oben deinen Kämpfer (Kai, Mora, Yuna, Jinx, Ren) und den Gegner; alle 18 Specials, Waffen über `E` an den fünf Loot-Spots, Map-Buffs an den Pods sowie Overdrive-Finisher sind verfügbar. In den Duell-Modi nutzt der Gegner-Bot jetzt jeden dritten Angriff ein Charakter-Special seines gewählten Kämpfers (z. B. Moras Chain Snare/Concrete Embrace, Yunas Comet Step, Jinx' Rubberneck); Command-Grabs sind nicht blockbar, der Warnring färbt sich in der Kämpferfarbe.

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
