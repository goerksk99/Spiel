GDD: NEON BREAKERS
Ein vertikales Anime-Nahkampf-Battle-Royale für zwölf Spieler: Du gewinnst durch präzise Defensive, kreative Kombos und kontrollierte Aggression.

Die folgenden Werte bilden eine konkrete erste Balancing-Spezifikation. Sie müssen im Prototyp durch Spieltests und Netzwerkmessungen validiert werden. Der Umfang entspricht einem ambitionierten Premium-Indie-Spiel; die gewünschte Qualität entsteht vor allem durch wenige, hervorragend ausgearbeitete Kämpfer.
1. High-Concept & Core Loop
Die zentrale Spielerfantasie
Du bist ein überzeichneter Straßenkämpfer in einer kollabierenden Neon-Metropole. Du schleuderst Rivalen durch Schaufenster, verlängerst Luftkombos mit deinem Partner und zerbrichst improvisierte Waffen in spektakulären Finishern.

Das Leitprinzip: Jeder spektakuläre Treffer braucht eine lesbare Vorbereitung und eine wirksame Gegenentscheidung.
Eckpunkt	Designziel
Spielerzahl	12
Matchdauer	9–12 Minuten
Perspektive	Third-Person mit optionalem Soft-Lock
Ausgangswerte	1.000 HP, 100 Flow
Siegbedingung	Letzter lebender Spieler beziehungsweise letztes Team
Ausrüstung	Gewählter Kämpfer, eine aufhebbare Waffe, ein Verbrauchsgegenstand
Fortschritt	Kosmetik, Meisterschaft und Rang; keine kaufbaren Kampfwerte
Launch-Ziel	PC und aktuelle Konsolen, stabile 60 FPS
Core Loop
Position wählen → Ausrüstung sichern → Gegner lesen → Eröffnung erzwingen → Kombo anpassen → Belohnung nutzen → vor dem nächsten Eingriff neu positionieren.

Drei Entscheidungen tragen das Spiel:
- Im Sekundenbereich: Angreifen, verzögern, werfen, parieren oder ausweichen?
- Im Gefecht: Schaden maximieren, Flow zurückgewinnen oder eine sichere Position erreichen?
- Im Match: Einen markierten Spitzenreiter jagen, einen Schrein kontrollieren oder rechtzeitig in die nächste Zone wechseln?
Belohnend wird dieser Ablauf durch sichtbaren Kompetenzgewinn: Ein Anfänger landet eine einfache Kombo; ein erfahrener Spieler nutzt dieselbe Eröffnung für einen Wall-Splat, einen Partnerwechsel und einen sicheren Rückzug.
Modi
Modus	Besetzung	Besonderheit
Solo	12 Einzelspieler	Kein Downed-Zustand; Niederlage bei 0 HP
Duo	6 Teams à 2	Tag-Verlängerungen, Downed-Zustand, Wiederbelebung
Trio	4 Teams à 3	Gleiche Grundregeln; zusätzliche gemeinsame Kombo-Limits
Team-Regeln
- Kein Friendly Fire; Verbündete blockieren weder Treffer noch Bewegung.
- Bei 0 HP wird ein Kämpfer für maximal 20 Sekunden niedergeschlagen.
- Downed-Spieler besitzen 200 separate Downed-HP und können langsam kriechen.
- Wiederbelebung: 5 Sekunden, durch gegnerischen Schaden unterbrechbar.
- Schaden eines lebenden Teammitglieds an aktiven Gegnern erzeugt Rettungsfortschritt: je 150 Schaden verkürzt die nächste Wiederbelebung um 0,5 Sekunden, maximal um 2 Sekunden.
- Rettungsfortschritt gilt nur für den aktuellen Downed-Zustand. Schaden an niedergeschlagenen Gegnern zählt nicht.
- Wiederbelebung stellt 300 HP und 40 Flow her. Eine Sekunde Schutz endet bei einer offensiven Aktion.
- Sind alle verbleibenden Mitglieder gleichzeitig niedergeschlagen, scheidet das Team aus.
Tag-Team-Mechanik: Relay

Ein Partner kann ein sichtbares Launcher- oder Wall-Splat-Fenster nutzen, um eine Kombo zu übernehmen. Dafür muss er selbst in Reichweite sein.
- Relay kostet den einsteigenden Partner 20 Flow.
- Höchstens eine Relay-Verlängerung je Opferkombo.
- Beide Angreifer teilen sich Schadensskalierung und Juggle-Budget.
- Relay setzt weder Hitstun noch Escape-Fortschritt zurück.
Damit ermöglicht Teamplay neue Routen, ohne einen Gegner endlos zwischen drei Spielern festzuhalten.
2. Detaillierte Combat-Mechanik
Eingaben und Bewegung
Grundaktionen: leichte und schwere Attacke, Block/Parry, Dash, Sprung, drei Specials, Overdrive, Interaktion und Zielwechsel.
- Normales Laufen: 6,5 m/s.
- Sprint: 8,5 m/s; offensive Aktionen beenden den Sprint.
- Dash: 4 Meter, 24 Frames Gesamtdauer.
- Ein Luft-Dash pro Sprung; wird erst bei Landung erneuert.
- Mantling bis 2,5 Meter, kurze Wall-Runs auf markierten Flächen.
- Kein automatischer Zielwechsel mitten in einer Attacke.
Soft-Lock unterstützt Orientierung, zieht den Spieler aber nicht durch Hindernisse zum Gegner. Attacken erhalten klar begrenzte Vorwärtsbewegung; Ausweichen aus der Reichweite bleibt wirksam.
Frame-Daten als verbindlicher Vertrag
Die Kampfsimulation läuft mit 60 festen Schritten pro Sekunde. Ein Frame entspricht ungefähr 16,67 ms; Rendering darf schneller laufen.

Eine Attacke besteht aus Startup, aktiven Trefferframes und Recovery. Animationen stellen diesen Ablauf dar, bestimmen ihn aber nicht allein.

Beispiel für einen neutralen Allrounder:
Aktion	Startup	Aktiv	Recovery	Schaden	Auf Block
L1: Jab	7 F	3 F	14 F	45	−3 F
L2: Cross	9 F	3 F	17 F	55	−5 F
L3: Hook	12 F	4 F	22 F	80	−8 F
H: Heavy	20 F	4 F	28 F	120	−12 F
Richtung + H: Launcher	18 F	3 F	27 F	75	−14 F
Luft-L	8 F	3 F	15 F	40	—
Luft-H: Spike	17 F	4 F	24 F	95	—
Wurf	12 F	2 F	30 F	90	Nicht blockbar
„−8 F auf Block“ bedeutet: Der Verteidiger kann acht Frames früher handeln. Ein ausreichend schneller Konter kann die Recovery bestrafen.

Die Tabelle beschreibt ungecancelte Aktionen. Tatsächliche Sicherheit hängt zusätzlich von Reichweite, Pushback und erlaubten Cancels ab.

Eingabequalität
- Input-Buffer: 6 Frames.
- Richtungsabsichten werden bei Aktionsbeginn gespeichert.
- Treffererfassung über gesweepte Volumen zwischen Simulationsschritten.
- Ein Angriff trifft dasselbe Ziel grundsätzlich nur einmal, außer seine Daten definieren explizite Mehrfachtreffer.
Combo-Routen und Cancel-Regeln
Beispielrouten:
- Sicher: L1 → L2 → Rückwärts-Dash.
- Schaden: L1 → L2 → L3 → Special.
- Luftkombo: L1 → L2 → Launcher → Luft-L → Luft-L → Spike.
- Position: Heavy → Wall-Splat → kurzer Follow-up → Abstand gewinnen.
Situation	Erlaubte Cancels
Bestätigter leichter Treffer	Nächster Kettenschlag, freigegebenes Special oder Dash
Leichte Attacke auf Block	Kettenschlag; defensiver Cancel erst im späteren Datenfenster
Leichte Attacke verfehlt	Kein sofortiger Rettungs-Cancel; Dash erst im letzten Recovery-Drittel
Heavy oder Launcher trifft	Nur ausdrücklich hinterlegte Anschlussaktionen
Heavy verfehlt	Volle Recovery
Special	Individuelle Fenster; keine universelle Cancel-Freiheit
Eigener Hitstun	Nur Breakout, falls verfügbar
Dash-Cancel kostet 25 Flow, Block-Cancel 20 Flow. Ein Block-Cancel führt in normalen Block und erzeugt kein neues Perfect-Parry-Fenster.

Ziel: Kreative Routen belohnen, ohne jeden Fehlangriff nachträglich sicher machen zu können.
Flow und Guard
Flow verbindet Offensive und Defensive:
Aktion	Flow
Normaler Dash	−20
Dash-Cancel	−25
Block-Cancel	−20
Special	−20 bis −35
Bestätigter leichter Treffer	+4
Bestätigter schwerer Treffer	+8
Perfect Dodge / Parry	+12
Passive Regeneration	+6/s nach 1 Sekunde ohne Verbrauch
Passive Regeneration pausiert während Sprint und Hitstun. Mehrfachtreffer generieren höchstens 12 Flow pro Attacke. Treffer auf Downed-Spieler geben keinen Flow.

Block nutzt zusätzlich 100 Guard:
- Leichte Treffer verursachen ungefähr 12 Guard-Schaden.
- Schwere Treffer verursachen ungefähr 30 Guard-Schaden.
- Guard beginnt nach 1,5 Sekunden ohne Block mit 25 Punkten/s zu regenerieren.
- Guard-Break: 36 Frames Verwundbarkeit.
- Block wirkt in einem 140°-Frontkegel.
Eine separate Guard-Leiste verhindert, dass ein kurzer Block automatisch sämtliche Ausweichmöglichkeiten vernichtet.
Perfect Dodge, Parry und garantierter Konter
Ein buchstäblich einzelner letzter Frame wäre online zu instabil. Stattdessen:
- Parry ist in den ersten 4 Frames nach Blockbeginn aktiv.
- Wiederholte Parry-Versuche erhalten eine 24-Frame-Sperre.
- Dash-Unverwundbarkeit liegt in Frame 4–11.
- Perfect Dodge wird ausgelöst, wenn ein sonst treffender Angriff während Frame 4–7 die Ausweichfigur überschneidet.
Kontergarantie ist eng definiert:

Ein erfolgreicher Nahkampf-Parry versetzt den Angreifer in 24 Frames Konter-Recovery. Ein innerhalb von 12 Frames ausgelöster Konter startet in 8 Frames und trifft innerhalb seiner festgelegten Reichweite garantiert, sofern kein externer Eingriff erfolgt.

Perfect Dodge gewährt denselben Konter nur, wenn der Spieler in gültiger Nahkampfreichweite endet. Außerhalb erhält er stattdessen einen kurzen kostenlosen Repositionierungs-Dash.
Zeitlupe und Hit-Stop mit zwölf Spielern
Die globale Simulation wird niemals wegen eines einzelnen Duells verlangsamt.
- Parry erzeugt eine kurze lokale Bild-, Audio- und VFX-Dehnung.
- Der tatsächliche Vorteil entsteht durch die serverbestätigte Konter-Recovery.
- Hit-Stop kann als expliziter Zustand nur die beteiligten Kämpfer pausieren: 2 Frames bei leichtem Treffer, 4 bei Heavy, maximal 6 bei Finisher.
- Andere Spieler, Zone und Serverzeit laufen weiter.
- Wiederholte Treffer verlängern den Freeze nicht unbegrenzt.
Kamera-Shake erhält getrennte Regler für Intensität und Rotation. Radiale Unschärfe, Bildblitze und Speedlines sind abschaltbar. Gegnerische Telegraphen bleiben auch bei maximalem Effektaufkommen sichtbar.
Air-Juggling und Schutz vor Endloskombos
Jede Opferkombo besitzt ein gemeinsames Juggle-Budget von 100:
Ereignis	Budgetverbrauch
Launcher	25
Luft-Light	15
Luft-Special	25
Wall-Splat	30
Relay	20
- Bei aufgebrauchtem Budget folgt erzwungene Luft-Erholung.
- Höchstens ein Wall-Splat und ein Ground-Bounce pro Kombo.
- Nach 2,8 Sekunden zusammenhängendem Kontrollverlust wird ebenfalls Erholung erzwungen.
- Wiederholte Launcher erhalten zunehmend stärkere Schwerkraft.
- Nach Erholung: 0,4 Sekunden Schutz, der bei einer Attacke endet.
Schadensskalierung ab dem zweiten Treffer: 90 %, 80 %, 70 %, anschließend pro Treffer minus 5 Prozentpunkte bis zu einem Minimum von 30 %.

Breakout: Eine separate Escape-Leiste füllt sich durch erlittenen Schaden und Kontrollverlust. Bei 100 Punkten kann der Spieler während Hitstun ausbrechen. Breakout verursacht keinen Schaden, stößt Gegner leicht zurück und verbraucht die gesamte Leiste.

Mehrere Angreifer teilen die Skalierung. Ein neu eintreffender Gegner kann keinen frischen unskalierten Launcher auf ein bereits kontrolliertes Opfer starten.
3. Kämpfer-Konzepte
Die erste vollständige Roster-Spezifikation umfasst fünf Charaktere. Für den Prototyp werden zunächst nur zwei umgesetzt.

Alle Specials verwenden dieselben Combat-Regeln. Angegebener Schaden ist der unskalierte Basiswert. Overdrive kostet 100 OD; eine volle Leiste benötigt ungefähr zwei bis drei aktive Gefechte.
KAI „SHORT CIRCUIT“ — Straßenboxer
Rolle: Aggressiver Nahkampf mit kurzen Wegen und präzisen Reads.
Schwäche: Kleine Reichweite, wenig vertikale Kontrolle.
- Passiv – Rhythmus: Drei unterschiedliche bestätigte Angriffe innerhalb von 4 Sekunden geben 10 Flow zurück. Interner Cooldown: 6 Sekunden.
- Slipstream: Seitlicher Slip mit anschließendem Körperhaken. 85 Schaden, 20 Flow, 6 s CD. Der Slip ist keine universelle Unverwundbarkeit.
- Volt Upper: Explosiver Uppercut-Launcher. 90 Schaden, 25 Flow, 8 s CD.
- Corner Rush: Drei gerichtete Vorwärtsschläge. 150 Gesamtschaden, 30 Flow, 10 s CD. Schwach gegen seitliches Ausweichen.
- Overdrive – Redline District: Acht Sekunden lang erzeugen saubere Treffer zusätzliche elektrische Nachbilder und +3 Flow. Specials behalten ihre Cooldowns. Eine separate Abschlussattacke verursacht 180 Schaden und beendet den Zustand.
Inszenierung: Rote Leuchtreklamen pulsieren im lokalen Farbstil; der Kampf bleibt vollständig lesbar.
MORA „CHAINSAINT“ — Ketten-Grappler
Rolle: Raumkontrolle, Wurfbedrohung und harte Bestrafung.
Schwäche: Langsame Eröffnungen und riskante Fehlgriffe.
- Passiv – Gegengewicht: Nach einem geblockten Heavy erhält der nächste Wurf innerhalb von 3 Sekunden +0,5 m Reichweite. Nicht stapelbar.
- Chain Snare: Kettenfaust über 6 m, zieht bei Treffer leicht heran. 65 Schaden, 25 Flow, 9 s CD. Blockbar.
- Concrete Embrace: Naher Command-Grab. 145 Schaden, 30 Flow, 11 s CD. 22 Frames Startup; durch Sprung oder Ausweichen vermeidbar.
- Anchor Drop: Kurzer Sprung mit Bodenschlag. 110 Schaden, 25 Flow, 8 s CD. Erzeugt keinen garantierten Wurfanschluss.
- Overdrive – Iron Cathedral: Ein deutlich angekündigter Ring aus Ketten begrenzt für 6 Sekunden seitliche Wege in einem Radius von 7 m. Die Ketten sind überspringbar; ihr einmaliger Kontakt verursacht 40 Schaden. Mora erhält einen verstärkten Wurf mit 220 Schaden.
Inszenierung: Perspektivische Kettenmotive und metallische Konturen; keine undurchsichtige Arena-Wand.
YUNA „SKY RIOT“ — Akrobatische Kick-Kämpferin
Rolle: Luftkontrolle und vertikale Verfolgung.
Schwäche: Vorhersehbare Landepunkte, geringe Guard-Effizienz.
- Passiv – Höhenrausch: Ein bestätigter Lufttreffer erneuert einmal pro Sprung einen verkürzten Luft-Dash. Das Juggle-Budget bleibt unverändert.
- Rising Heel: Zweistufiger Launcher. 80 Schaden, 25 Flow, 8 s CD.
- Comet Step: Gerichteter Divekick. 100 Schaden, 20 Flow, 7 s CD. Im Nahbereich auf Block stark bestrafbar.
- Orbit Break: Kreisender Kick gegen umliegende Gegner. 90 Schaden, 30 Flow, 10 s CD; dient primär der Distanzgewinnung.
- Overdrive – Falling Constellation: Nach 40 Frames Telegraph startet eine steuerbare Luftsequenz. Maximal drei bestätigte Treffer, 260 Gesamtschaden, ohne Zurücksetzen des Juggle-Budgets.
Inszenierung: Helle Sternspuren und ein kurzer violetter Himmelsakzent.
JINX „OFFBEAT“ — Unberechenbarer Trick-Brawler
Rolle: Verzögerungen, Finten und ungewöhnliche Angriffswinkel.
Schwäche: Geringer Schaden ohne erfolgreiche Täuschung.
- Passiv – Taktbruch: Wechsel zwischen zwei klar animierten Standhaltungen verändert die Reichweite des nächsten Finishers, nicht dessen unbekanntes Zufallsverhalten.
- False Start: Angriffsf inte mit seitlichem Schritt. Kein Schaden, 15 Flow, 6 s CD. Kann nicht aus einem bereits aktiven Treffer gecancelt werden.
- Rubberneck: Ausweichende Oberkörperbewegung mit Rückhand. 95 Schaden, 25 Flow, 8 s CD. Schützt gegen hohe, nicht gegen tiefe Attacken.
- Wrong Way: Vorwärtsrolle mit verzögertem Fersenschlag. 120 Schaden, 30 Flow, 10 s CD.
- Overdrive – Broken Panel: Acht Sekunden lang hinterlassen Finten klar als Effekte erkennbare Nachbilder. Ein einmaliger realer Cross-up-Angriff verursacht 200 Schaden und besitzt einen hörbaren Start-Cue.
Inszenierung: Versetzte Comic-Panels. Kein zufälliges Timing, keine versteckten Hitboxen.
REN „AFTERIMAGE“ — Defensiver Konter-Spezialist
Rolle: Gegnerische Fehler erzwingen, Teamkollegen schützen.
Schwäche: Begrenzte Eigeninitiative gegen geduldige Gegner.
- Passiv – Klarer Blick: Perfect Defense gewährt 6 zusätzliche Guard-Punkte und markiert den auslösenden Gegner für Ren für 2 Sekunden.
- Palm Reversal: Kurze Konterhaltung gegen einen frontalen Nahkampftreffer. 110 Schaden bei Erfolg, 25 Flow, 9 s CD. Verliert gegen Würfe.
- Fault Line: Tiefer Vorwärtstritt. 85 Schaden, 20 Flow, 7 s CD; unterbricht bestimmte hohe Anläufe.
- Bodyguard: Maximal 5 m langer Schritt zu einem nahen Verbündeten mit anschließendem normalen Block. 30 Flow, 12 s CD; kein globaler Teleport.
- Overdrive – Silent Frame: Sechs Sekunden erweiterte Konteroptionen. Der erste erfolgreiche Parry erlaubt einen 240-Schaden-Finisher. Ohne erfolgreiche Defensive entsteht kein garantierter Schaden.
Inszenierung: Entsättigte Hintergrundakzente und scharf hervorgehobene Konturen; Gegnerfarben bleiben erhalten.
Animationsregeln für das gesamte Roster
Jeder Angriff braucht erkennbare Silhouette, Gewichtsverlagerung und sauberen Kontaktpunkt. Startup darf stilisiert sein, muss aber konsistent bleiben.

Anime-Zooms dauern höchstens 120 ms und verändern hauptsächlich FOV und Bildkomposition. Sie verdecken keine weiteren Angreifer. Ausgedehnte geschnittene Ultimativen bleiben außerhalb des kompetitiven Kernkampfs.
4. Waffen- & Buff-System
Improvisierte Waffen
Waffen ersetzen Boden-Light- und Boden-Heavy-Ketten. Charakter-Specials bleiben erhalten; bereits gestartete Attacken lassen sich nicht durch Waffenwechsel umgehen.

Haltbarkeit sinkt bei Kontakt mit Gegnern oder deren Block. Reines Schwingen verbraucht nichts.
Waffe	Haltbarkeit	Light / Heavy	Besonderheit
Elektro-Baseballschläger	10	60 / 130	Heavy: bis zu 5 m Knockback
Titan-Schlagringe	14	50 / 100	+40 % Guard-Schaden, kurze Reichweite
Hydraulik-Rohr	8	70 / 145	Aufladbarer Heavy mit deutlichem Druckgeräusch
Brennendes Verkehrsschild	10	55 / 115	Größerer Blockwinkel; Wurf verbraucht die Waffe
Straßenlaternen-Pfahl	6	85 / 165	Große Bögen, langsamer Startup, −12 % Lauftempo
Keine Seltenheitsstufen mit bloß höheren Schadenswerten. Waffen sind situationsabhängige Werkzeuge.
Weapon-Break-Finisher
Bei höchstens 25 % Haltbarkeit leuchtet die Waffe sichtbar.
- Ein dedizierter aufgeladener Heavy zerbricht die Waffe auch bei Fehlschlag.
- Startup: 36–48 Frames, abhängig von der Waffe.
- Ein direkter Treffer verursacht insgesamt höchstens 180–240 Schaden.
- Die begleitende Explosion besitzt maximal 2,5 m Radius und verursacht bei anderen Gegnern 60 Schaden.
- Direkttreffer und Explosion addieren sich am Hauptziel nicht.
- Der Finisher bleibt blockbar oder ausweichbar.
- Kein Waffenbruch setzt Combo-Skalierung zurück.
Der Effekt darf riesig aussehen; seine relevante Trefferfläche muss klar erkennbar bleiben.
K.O.-Belohnung: Blutrausch
Unbegrenzte Angriffstempo-Steigerungen würden Telegraphen, Konterfenster und Aufholchancen zerstören. Deshalb bleibt die Belohnung permanent für das laufende Match, aber begrenzt.

Pro bestätigter Eliminierung:
- Sofort +120 HP, ohne Überheilung.
- +20 Flow.
- Ein Blutrausch-Stapel, maximal fünf.
Pro Stapel:
- +2 % verursachter Schaden.
- +2 % Flow-Gewinn durch Treffer.
Maximal also +10 % Schaden und +10 % offensiver Flow-Gewinn. Keine Änderung von Startup oder Recovery.

Im Team erhält der Eliminierer die volle Heilung; nahe, aktiv beteiligte Partner erhalten 60 HP. Nur endgültige Eliminierungen geben Stapel — wiederholtes Niederschlagen darf nicht farmbar sein.
Map-Buffs
Nur ein temporärer Map-Buff kann gleichzeitig aktiv sein.
Buff	Effekt	Dauer
Adrenalin-Drink	+25 % Flow-Gewinn aus Treffern	20 s
Ghost Steps	Erster Dash alle 5 s kostet 10 weniger Flow	20 s
Iron Skin	−15 % HP-Schaden, keine Wirkung auf Guard-Schaden	15 s
Magnet-Aura	Zieht freie Items im Radius von 6 m an	30 s
Street-Shrines benötigen 3 Sekunden ununterbrochene Interaktion und senden währenddessen ein sichtbares Signal aus. Ihre Belohnung steht vor Beginn fest; das Risiko ist eine informierte Entscheidung.
Bounty-System
Ab drei Eliminierungen wird der führende Spieler zur Bounty. Bei Gleichstand entscheidet zuletzt verursachter Schaden.
- Goldrote Aura im Nahbereich.
- Kartenimpuls alle 15 Sekunden, keine dauerhafte exakte Ortung.
- Beim Teammodus wird nur die konkrete Zielperson markiert.
- Bounty-Eliminierung: zusätzlich 100 HP, ein weiterer Blutrausch-Stapel innerhalb des Caps und ein garantierter Map-Buff-Drop.
- Der Jackpot kann durch das Ausschalten und Wiederbeleben derselben Person nicht mehrfach erzeugt werden.
Das System gibt starken Spielern Aufmerksamkeit und schwächeren Spielern ein gemeinsames taktisches Ziel, ohne künstliche Teamabsprachen vorauszusetzen.
5. Map-Design: „Kurogane Junction“
Aufbau
Eine ungefähr 240 × 240 Meter große Arena mit drei verbundenen Höhenebenen und sechs Spawn-Sektoren:
Ebene	Gebiet	Kampffunktion
−1	Wartungstunnel und unterirdische Arcade	Enge Duelle, kurze Sichtlinien
0	Marktstraße und Bahnhofsvorplatz	Rotationen, breite Teamkämpfe
+1/+2	Hochbahn, Parkdeck und Dächer	Vertikale Angriffe und riskante Lootpunkte
Zwölf Spieler starten nach kurzer Sektorwahl an getrennten Positionen. Jeder Spawn besitzt innerhalb weniger Sekunden eine Waffe und zwei Rotationswege. Im Startsichtfeld liegt kein direkter Gegnerspawn.
Schlüsselorte
Neon Arcade: Kleine Innenräume, Glasfronten, kurze Durchbrüche. Gut für Wall-Splats, schlecht für unvorsichtige lange Specials.

Hochbahn: Ein Zug passiert ungefähr alle 45 Sekunden. Warnlichter und Signal ertönen 3 Sekunden vorher.

Parkdeck: Mittlere Reichweiten, Rampen und begrenzte Deckung. Die offenste Fläche für klar lesbare Teamkämpfe.

Shrine Roof: Wertvoller Buffpunkt mit drei Zugängen. Hohe Sichtbarkeit verhindert sicheres Dauer-Camping.

Wartungshof: Stromkästen und niedrige Mauern als Trainingsraum für Umgebungsinteraktionen.
Interaktive Umgebung
Objekt	Kampfregel	Gegenmittel
Massive Wand	Wall-Splat bei geeignetem Knockback	Winkel verändern, früh ausweichen
Glasfront	Einmaliger Durchbruch, +30 Umweltschaden	Zerbrechbarkeit klar markieren
Stromkasten	70 Schaden, kurzer Stoß; danach 20 s deaktiviert	Vorher zerstören oder umgehen
Fahrender Zug	250 Schaden und seitlicher Auswurf	Akustische und visuelle Warnung
Abgrund	Rücksetzung auf unteren Weg, 150 Schaden	Ledge-Recovery verbraucht 30 Flow
Züge und Abgründe verursachen keinen automatischen Tod bei voller Gesundheit. Environmental K.O.s entstehen durch gute Vorbereitung und verbleibende HP.

Zerstörung nutzt vordefinierte Zustandswechsel. Physikalische Trümmer sind kosmetisch und dürfen keine neuen unvorhersehbaren Kollisionsfallen erzeugen.
Glitch-Storm
Matchzeit	Phase
0:00–2:00	Ganze Karte verfügbar
2:00–4:30	Äußere Sektoren schließen
4:30–7:00	Zwei bis drei Kampfgebiete verbleiben
7:00–9:00	Eine verbundene finale Arena
Ab 9:00	Finalbereich schrumpft kontinuierlich bis Matchende
Außerhalb verursacht die Zone phasenweise 10 / 20 / 40 / 80 HP-Schaden pro Sekunde; spätere Werte steigen weiter. Zonenschaden kann nicht geblockt werden.

Die Zone arbeitet mit einem klaren vertikalen Volumen. Ober- und Untergeschosse teilen dieselbe horizontale Sicherheitsgrenze. Finale Zentren dürfen nur aus vorab geprüften, erreichbaren Flächen gewählt werden.
Art-Direction und Audio
Bildsprache
- Cel-Shading mit zwei bis drei Lichtstufen und gezielten Farbverläufen.
- Stabile Charakter-Outlines; reduzierte Outlines an komplexen Hintergründen.
- Unterschiedliche Silhouetten sind wichtiger als reine Teamfarben.
- Kurze Comic-Schriftzüge bei harten Treffern, seitlich der Zielkontur.
- Farbfehlsichtigkeitsmodi nutzen zusätzlich Formen und Symbole.
- Kritische Kampf-VFX erhalten Vorrang vor kosmetischen Partikeln.
Klang

Treffer kombinieren Kontakt, Körpergewicht, Material und eine kurze stilisierte Spitze. Perfect Defense besitzt einen unverwechselbaren Cue; Warnsignale und gegnerische Startup-Geräusche werden bei Effektüberlastung priorisiert.

Für einen eigenständig komponierten dynamischen Soundtrack steuern drei Parameter die Intensität:
1. Zahl aktiver Gegner innerhalb von 20 m.
2. Aktuelle Combo-Länge.
3. Zone und verbleibende Teams.
Musikalische Schichten wechseln an Taktgrenzen mit Hysterese, damit der Mix bei wechselnder Gegnerdistanz nicht flattert. Eine 10+-Kombo aktiviert beispielsweise eine zusätzliche Rhythmusschicht. Telegraphen bleiben durch gezieltes Ducking hörbar.
6. Tech-Stack und Kern-Architektur
Engine-Empfehlung
Unreal Engine 5 mit C++ für den Simulationskern und Blueprints für Präsentation und Content-Verknüpfung.
Engine	Stärken	Wesentliche Kosten
Unreal Engine 5	Animation, Niagara, Profiling, Dedicated Server, umfangreiche Content-Werkzeuge	Eigener Combat- und Prediction-Kern bleibt anspruchsvoll
Unity	Flexible C#-Entwicklung, gut anpassbarer NPR-Renderer	Mehr Integrationsarbeit für Animation, Netzwerksimulation und Content-Pipeline
Godot	Schlanker Workflow und große technische Kontrolle	Für diesen Qualitäts- und Multiplayer-Umfang hoher Eigenbauanteil
UE5 liefert weder den gewünschten Anime-Look noch zuverlässigen Rollback automatisch. Ein kleineres Team sollte zuerst zwei Kämpfer und einen Graublock der Arena fertigstellen, bevor es das volle Roster produziert.
Systemaufteilung
Modul	Verantwortung
CombatSimulation	Fester Tick, Zustände, Ressourcen, Attacken, Cancels
CombatMovement	Boden/Luft-Bewegung, Dash, Knockback, begrenzte Angriffstranslation
HitResolver	Trefferprüfung, Block, Parry, Schaden, Juggle-Budget
CombatData	Versionierte Move-, Waffen- und Charakterdefinitionen
CombatPrediction	Eingabehistorie, lokale Vorhersage, Korrektur und Re-Simulation
MatchAuthority	Teams, Eliminierungen, Zone, Bounty, Sieg
WorldInteractions	Türen, Glas, Fallen und replizierte Zustandswechsel
CombatPresentation	Animation, Kamera, Audio und VFX
TelemetryReplay	Ereignisprotokolle, Balancing-Metriken und Fehlerreproduktion
Grundregel: Ein Animation Notify darf einen Sound auslösen, aber nicht allein darüber entscheiden, ob ein kompetitiver Treffer existiert.

Ein Move-Datensatz enthält mindestens:
Move-ID und Datenversion
Startup-, Aktiv- und Recovery-Ticks
Hitbox-Verlauf und Bewegungsverlauf
Kosten und Cooldown
Schaden, Guard-Schaden und Hitstun
Hit-, Block- und Whiff-Cancel-Fenster
Launcher-, Bounce- und Wall-Splat-Eigenschaften
Juggle-Kosten und Skalierungsregeln
Präsentations- und Audio-Referenzen
GAS kann Statuswirkungen, Cooldowns und Attribute verwalten. Frame-genaue Cancels und Trefferentscheidungen benötigen einen klar abgegrenzten Combat-Kern.
Netzwerkmodell
Dedicated Server mit autoritativer Simulation, lokaler Vorhersage und begrenzter Re-Simulation.

Ein vollständiger Peer-to-Peer-Rollback für zwölf Spieler plus Umgebung ist für dieses Projekt kein guter Ausgangspunkt.
- Server simuliert mit 60 Hz.
- Clients senden nummerierte Eingabekommandos, keine selbst behaupteten Treffer.
- Eigene Bewegung und Attacken starten lokal vorhergesagt.
- Server bestätigt Ressourcenverbrauch, Treffer, Schaden und Zustandswechsel.
- Korrekturen führen zur Re-Simulation des eigenen vorhergesagten Zustands.
- Fremde Spieler werden zwischen Snapshots interpoliert.
- Snapshot-Ziel: zunächst 20–30 Hz; relevante Combat-Ereignisse werden zusätzlich zeitnah übertragen.
- Rund 200 ms Positions- und Verteidigungszustands-Historie dienen Diagnose und begrenzter Lag-Kompensation.
Lag-Kompensation braucht einen Prototyp, keinen pauschalen Rewind.

Trefferprüfungen dürfen höchstens innerhalb eines festgelegten Fensters auf historische Zustände zugreifen, initial etwa 100 ms. Historische Position, Blockrichtung und Dodge-Zustand müssen dabei zusammenpassen.

Bereits abgeschlossene globale Ereignisse wie Eliminierungen werden nicht rückwirkend beliebig umgeschrieben. Sehr spät eintreffende Eingaben werden begrenzt oder abgelehnt. Die exakten Regeln werden mit 30, 60, 100 und 150 ms RTT getestet.

Clientseitig vorhergesagte kleine Trefferfunken sind korrigierbar; große Finisher, Schadensanzeigen und K.O.-Effekte warten auf Bestätigung.
Zustandsmodell und Synchronisierung
Grounded / Airborne
    └── Neutral
    └── Attack: Startup → Active → Recovery
    └── Guard / Parry
    └── Dodge
    └── Hitstun / Launch / WallSplat
    └── Breakout
    └── Downed / Eliminated
Orthogonale Zustände wie temporäre Buffs werden separat geführt. So entstehen keine hunderten Kombinationen in einer einzigen State Machine.

Replizierte Kampfdaten umfassen Move-ID, Starttick, Position, Bewegungszustand, Ressourcen und eindeutige Ereignis-IDs. Ereignis-IDs verhindern doppelte Audio- oder Schadenseffekte nach einer Korrektur.

Gameplay-relevante Bewegung nutzt explizite, reproduzierbare Kurven. Kosmetische Ragdolls und Trümmer bleiben außerhalb der autoritativen Trefferlogik.
Rendering und Performance
- 16,67 ms Gesamtbudget für 60 FPS auf der gewählten Zielhardware.
- Initial kein Zwang zu Lumen; kontrollierte Beleuchtung unterstützt den Anime-Look.
- Niagara-Effektbudgets nach Bildschirmgröße, Entfernung und Kampfpriorität.
- Höchste Priorität: gegnerische Attacken und Gefahren.
- Kameraeffekte dürfen die Simulationszeit nicht beeinflussen.
- Server-Stresstest mit zwölf gleichzeitig kämpfenden Figuren und maximaler Effekt-/Interaktionsdichte.
CPU-, GPU- und Netzwerkbudgets werden auf realer Zielhardware gemessen. Niedrige Latenz und stabile Frametimes haben Vorrang vor zusätzlicher Partikelmenge.
Produktionsplan mit Abnahmekriterien
Phase	Ergebnis	Abnahme
Combat-Labor	Zwei Kämpfer, flache Arena, Debug-Frameanzeige	Treffer, Cancels, Block und Juggle-Limits reproduzierbar
Netzwerk-Prototyp	Dedicated Server, Prediction, zwölf Teilnehmer	Keine doppelten Treffer; Korrekturen unter getesteter Latenz nachvollziehbar
Vertical Slice	Ein ausgearbeitetes Kartengebiet, drei Waffen, Duos	Ein vollständiges Match einschließlich Revive und Zone
Content-Produktion	Fünf Kämpfer, fünf Waffen, gesamte Arena	Roster- und Kartenregeln in allen Modi belastbar
Competitive Polish	Performance, Lesbarkeit, Matchmaking, Training	Messbare Stabilität und nachvollziehbare Kampfentscheidungen
Die größten Risiken werden zuerst geprüft: Online-Parry, gleichzeitige Angreifer, Combo-Escape und Kameralesbarkeit.

Pflichttests umfassen:
- Grenzframes für Parry, Dodge und Cancel.
- Relay ohne Rücksetzung von Skalierung oder Juggle-Budget.
- Gleichzeitige Treffer und Eliminierungen.
- Wiederbelebung unter Paketverlust und Unterbrechung.
- Waffenbruch bei Treffer, Block und Fehlschlag.
- Matchende bei verbleibenden Spielern auf unterschiedlichen Ebenen.
- Netzwerklast mit Jitter und Paketverlust.
Balance-Telemetrie erfasst unter anderem Schaden pro Eröffnung, Dauer des Kontrollverlusts, Flow-Haushalt, Charakter-Siegquote nach Spielstärke und Todesfälle kurz nach einem gewonnenen Gefecht.

Der erste spielbare Meilenstein sollte Kai gegen Mora enthalten: Bewegung, drei Bodenangriffe, Launcher, Luft-Follow-up, Dash-Cancel, Block/Parry, eine Waffe und autoritativen Online-Kampf. Erst wenn dieser kleine Ausschnitt überzeugend funktioniert, lohnt sich die volle Content-Produktion.
Stand der Cloud-Einrichtung: Die Cloud-Maschine ist erreichbar, und der Git-Lesezugriff auf goerksk99/Spiel funktioniert. Das Repository ist lokal leer; der Remote meldet ebenfalls keine Referenzen. Deshalb gibt es derzeit keine Abhängigkeiten, Builds oder Tests auszuführen. Repository-Dateien wurden nicht verändert; Installations- und Startskripte wurden nicht gespeichert. Eine Unreal-Entwicklungsumgebung wurde damit noch nicht eingerichtet — der beigefügte Auftrag verlangt zunächst dieses GDD.