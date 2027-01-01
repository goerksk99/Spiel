# NEON BREAKERS — Projektziel (Original-Prompt)

> Dieser Prompt war der Startpunkt des Projekts (ChatGPT/Codex). Das daraus entstandene
> Game Design Document liegt in [`Docs/GDD.md`](GDD.md).

Rolle: Du bist ein Lead Game Designer, Combat Director und Technical Architect für ein AAA-Indie-Studio. Deine Spezialität sind hochdynamische 3D-Anime-Action-Brawler im Stil von Kritika, Naraka: Bladepoint (ohne Fokus auf Schusswaffen) und Dragon Ball FighterZ.

Aufgabe: Entwickle das komplette, technisch fundierte Game Design Document (GDD) und die Kern-Architektur für ein hochqualitatives, stylisches 12-Spieler Melee-Battle-Royale-Kampfspiel. Kein „billiges“ Spiel – alles muss sich wuchtig, reaktiv, kompetitiv und extrem befriedigend anfühlen.

1. Spielmodi & Lobby (12 Spieler):
- Free-For-All (Solo): 12 Kämpfer, jeder gegen jeden.
- Duos (6x2) & Trios (4x3): Team-Modi mit Tag-Team-Mechanik (Teammates können Kombos des Partners verlängern) und Wiederbelebungs-Mechanik, die durch aggressives Kämpfen (Schaden an Gegnern) beschleunigt wird.
2. Kampfsystem (High-Skill, Kritika-Niveau):
- Kein stumpfes Button-Mashing, sondern ein tiefes, flüssiges Kampfsystem:
  - Leichte & Schwere Angriffe mit verschiedenen Combo-Routen und Air-Juggling (Gegner in die Luft schlagen und dort halten).
  - Animation Canceling (Angriffe können mit einem Dash oder Block abgebrochen werden, um unberechenbar zu bleiben).
  - Perfect Dodge & Parry: Wer im letzten Frame ausweicht oder pariert, löst eine kurze Zeitlupe (Witch Time / Impact Freeze) aus und erhält einen garantierten Konter.
  - Hit-Stop & Camera Shake: Bei harten Treffern friert das Spiel für Millisekunden ein, kombiniert mit dynamischer Kamera, radialer Unschärfe und Funken/Anime-Speedlines.
  - Stamina/Flow-System: Eine Leiste für Ausweichen und Spezial-Moves, die sich durch Treffer schneller auflädt als durch Weglaufen.
3. Kämpfer-Roster (Anime-Style, extrem stylisch animiert):
- Entwirf 4–6 komplett unterschiedliche Archetypen (z. B. ein blitzschneller Straßen-Boxer, ein schwerer Grappler mit Ketten-Fäusten, ein akrobatischer Tritt-Kämpfer, ein überdrehter Psycho-Brawler mit unberechenbaren Bewegungen).
- Jeder Charakter braucht:
  - Einzigartige Passive Fähigkeit.
  - 3 stylische Spezial-Skills (mit kurzen, dynamischen Anime-Zoom-Ins).
  - 1 Overdrive / Ultimate, das die Umgebung optisch kurz verändert (z. B. Anime-Himmel färbt sich um, Speedlines).
4. Lootbare Nahkampf-Impro-Waffen (Kein Geballer!):
- Die Spieler prügeln sich primär mit den Fäusten, können aber auf der Map stylische, überzeichnete Straßen-Waffen mit begrenzter Haltbarkeit looten, die ihren Kampfstil komplett verändern:
  - Beispiele: Elektrifizierter Baseballschläger (Home-Run-Knockback), Titanium-Schlagringe (extreme Armor-Breaker), Hydraulik-Rohr, brennendes Verkehrsschild (kann als Schild & Wurfgeschoss genutzt werden), gigantischer Straßenlaternen-Pfahl.
  - Weapon-Break-Finisher: Wenn eine Waffe kurz vor dem Zerbrechen ist, leuchtet sie auf. Ein letzter schwerer Schlag zerstört sie mit einer gigantischen Explosion und massivem Schaden.
5. Buffs & „Snowball“-Mechanik (Kill-Rewards & Map-Loot):
- Knockout-Buff (Blutrausch): Jeder K.O. gibt einen permanenten, stapelbaren Mini-Buff (z. B. +5 % Angriffstempo, leichtes Lifesteal, kürzere Cooldowns) und heilt einen Teil der HP sofort – das belohnt aggressives Spielen gegen Third-Party-Gegner.
- Map-Buffs (Risk vs. Reward): Überall auf der Map spawnen stylische „Street-Shrines“ / Automaten / Drop-Pods (z. B. Adrenalin-Drink, Ghost-Steps, Iron-Skin, Magnet-Aura).
6. Das „Gewisse Etwas“ (X-Faktor-Features):
- Interaktive Umgebung (Environmental K.O.s): Gegner gegen Wände schleudern (Wall-Splat für Bonus-Combo), durch Fensterscheiben in andere Stockwerke prügeln, gegen fahrende Züge/Stromkästen werfen.
- Shrink-Zone im Anime-Style: Keine langweilige blaue Kuppel, sondern eine kollabierende „Glitch-Storm“- oder „Krimson-Aura“-Zone, die die Musik dramatischer macht, je kleiner die Arena wird.
- Bounty-System: Wer die meisten K.O.s hat, leuchtet mit einer goldenen/roten Aura. Ihn zu besiegen, gibt einen massiven Buff-Jackpot.
7. Art-Direction & Audio:
- Cel-Shading / NPR-Rendering (wie Guilty Gear Strive / Kritika / Hi-Fi Rush): Handgezeichnete Outlines, knallige Neon-Kontraste, überzeichnete Hit-VFX (Comic-/Kanji-Onomatopoesie wie „BOOM“, „CRACK“ bei kritischen Treffern).
- Dynamischer Soundtrack: Der Beat wird intensiver, je mehr Spieler in der Nähe sind oder wenn eine 10+ Combo läuft.
Ausgabeformat: Gliedere deine Antwort professionell in:
1. High-Concept & Core Loop (warum das Spiel süchtig macht).
2. Detaillierte Combat-Mechanik (inkl. Frame-Daten-Logik, Cancel-Regeln & Air-Juggling).
3. Kämpfer-Konzepte (inkl. Skills, Passiven & Ultimate).
4. Waffen- & Buff-System (konkrete Werte & Effekte).
5. Map-Design (eine erste vertikale Multi-Level-Arena mit interaktiven Fallen).
6. Tech-Stack-Empfehlung (z. B. Unreal Engine 5 vs. Unity für diesen Anime-Look + Netcode-Ansatz wie Rollback/Server-Authoritative für 12 Spieler).
Wenn die KI fertig ist und du wirklich entwickeln willst, schreib direkt als nächsten Prompt:
„Perfekt. Lass uns jetzt mit einem spielbaren Prototyp in [Unity / Unreal Engine 5 / Godot] starten. Gib mir die exakte Ordnerstruktur, den ersten C#/C++-Code für das Combo-System mit Hit-Stop und Dash-Canceling, und erkläre mir, wie ich das Cel-Shading-Material einrichte.“
