# M6.2 – Deutsche Hilfetexte zur Freigabe

**Freigegebene deutsche Texte · iOS Build 18 (0.7.3) · S1–S17, ohne S9 und S15; S9 wartet auf separate Freigabe**

Ziel: Ein Spieler soll ohne Kenntnis der Berechnungsformeln wissen, welchen Wert er im Spiel nachschlagen und in der App eintragen soll. Die Namen in Klammern helfen beim Auffinden in anderen Spielsprachen. Die tatsächlichen deutschen Spielmenünamen und Navigationspfade sind durch die angeforderten Screenshots noch zu bestätigen. Angaben zu Bonuswerten und Berechnungen stammen aus den vorhandenen Web-Rechnern und PalmonCore; dies ist keine unabhängige Bestätigung sämtlicher Spielmechaniken.

Die Nummern dienen nur der gemeinsamen Freigabe; sie werden nicht Teil der App. Die bestehenden 43 Schlüssel bleiben unverändert. Die Texte werden für Deutsch übernommen und die bestehenden sechs weiteren Sprachfassungen anhand der geprüften Screenshots aktualisiert. Die Bildzuordnung steht in help_screenshots/topics.json. Keine Änderungen an Formeln, Layout, vorhandenen Sprachen oder gespeicherten Werten in diesem Entwurf.

## A. Aktueller Fortschritt und Ziel

### 01 – Aktuelles Forschungslevel (`currentResearch`) · Bild S01
Öffne die gewünschte Technologie im Spiel und lies ihre aktuell abgeschlossene Stufe ab. Trage genau diese Stufe ein (0, wenn noch nichts erforscht wurde). Läuft gerade ein Upgrade von Stufe 4 auf 5, ist der aktuelle Wert weiterhin 4. Die App berechnet alle verbleibenden Stufen bis zum Maximum.

### 02 – Aktuelles Gebäudelevel (`currentBuilding`) · Bild S02
Öffne das betreffende Gebäude im Spiel und übernimm seine abgeschlossene Stufe inklusive Unterstufe, z. B. 31.1. Bei mehreren Gebäuden desselben Typs überprüfe jedes einzeln. Eine noch laufende Verbesserung zählt erst nach Abschluss.

### 03 – Ziellevel Gebäude (`targetBuilding`) · Bild S02
Hier legst du fest, bis zu welcher Stufe du dieses Gebäude verbessern möchtest. Das Ziel ist deine Planung und muss nicht aus dem Spiel übernommen werden. Die App zählt nur die Upgrades oberhalb des aktuellen Levels bis einschließlich des Ziels. Liegt das Ziel auf oder unter dem aktuellen Level, sind keine weiteren Kosten oder Bauzeiten nötig.

### 04 – Aktuelle Erfolgsstufe (`currentFate`) · Bild S03
Öffne den entsprechenden Erfolg im Spiel und wähle unter „Upgrade Tiers“ seine derzeitige Stufe. Ist er noch nicht aktiviert, wähle „Nicht aktiviert“ (0). Stufe I kostet bei erfüllten Aktivierungsbedingungen keine Upgrade-Ressourcen; für die Stufen II bis VI berechnet die App den jeweiligen weiteren Bedarf.

## B. Allgemeine Forschungs- und Bauboni

### 05 – Titel (`title`) · Bild S04
Prüfe in der Beschreibung deines aktiven Titels, wie viel Forschungs- oder Baugeschwindigkeit er dir tatsächlich gewährt. Wähle im jeweiligen Rechner die zum Titel und zur aktuellen Ereignisbedingung passende Option. Derselbe Titel kann bei Forschung und Bau unterschiedliche Prozentwerte haben (Beispiel Scientist: 50 % Forschung, 25 % Bau). Ohne wirksamen Titel wähle 0 %.

### 06 – Wüstenamt (`desertOfficial`) · Bild S04
Wenn du in Saison 3 das Wüstenamt „Sage of Oasis“ innehast, wähle +40 % Forschungsgeschwindigkeit. Ohne dieses aktive Amt wähle 0 %. Dieser Wert ist ein zusätzlicher Forschungsbonus und nicht der normale Titelbonus.

### 07 – Forschungs- und Bauhilfe (`aid`) · Bild S05
Öffne in den Klassenfähigkeiten Research Aid bzw. Construction Aid. Wähle den momentan wirksamen Geschwindigkeitsbonus (0 %, 10 % oder 20 %). Die Fähigkeit wirkt 60 Minuten; „Ready“ allein bedeutet nicht aktiv. Nach Ablauf wieder 0 % wählen. Gemeint ist ein Tempo-Bonus, nicht die Anzahl der Gildenhilfen oder die Minuten, die durch einzelne Hilfen abgezogen werden.

### 08 – VIP-Level (`vip`) · Bild S06
Öffne die VIP-Übersicht im Spiel und wähle dein aktuelles VIP-Level bzw. die passende Stufengruppe in der App. Die App verwendet anhand deiner Auswahl den Forschungs- oder Baubonus. Beispiel: VIP 9+ bietet im Gebäuderechner +50 % Baugeschwindigkeit; der Forschungsbonus folgt einer anderen VIP-Tabelle. Wenn kein passender Bonus aktiv ist, wähle 0 %.

### 09 – Lifetime Pass (`lifetimePass`) · Bild S07
Aktiviere den Schalter, wenn dein Lifetime Pass im Spiel vorhanden und wirksam ist. Die App berücksichtigt dann +30 % Forschungs- bzw. Baugeschwindigkeit im jeweiligen Rechner. Ohne aktiven Pass bleibt der Schalter aus.

### 10 – Monatspass (`monthlyPass`) · Bild S07
Aktiviere den Schalter im Gebäuderechner nur solange dein Monatspass im Spiel aktiv ist und den entsprechenden Baubonus gewährt. Die App rechnet dann +10 % Baugeschwindigkeit hinzu. Ist der Pass abgelaufen, schalte ihn aus.

### 11 – Gildenamt Forschung (`guildResearch`) · Bild S08
Prüfe dein persönliches Gildenamt. Wenn dir das Amt Polymath einen Forschungsbonus von +2 % gewährt, wähle diesen Wert. Bei einem anderen Amt oder wenn du keinen entsprechenden Bonus hast, wähle 0 %.

### 12 – Gildenamt Bau (`guildBuilding`) · Bild S08
Prüfe dein persönliches Gildenamt. Wenn dir das Amt Artisan einen Baubonus von +2 % gewährt, wähle diesen Wert. Bei einem anderen Amt oder ohne entsprechenden Bonus wähle 0 %.

### 13 – Sanctum-Bonus Forschung (`sanctumResearch`) · vorerst ohne Screenshot (S09 wartet auf Freigabe)
Prüfe, ob deine Gilde den Forschungs-Sanctum „Scholar Sacrarium“ (Stufe 6) hält und welche Rolle du dort hast. Wähle als normales Mitglied 20 %, als Governor 21 % oder als Guardian 22 %. Ohne wirksamen Bonus wähle 0 %. Die drei Werte stellen Alternativen dar und werden nicht addiert.

### 14 – Sanctum-Bonus Bau (`sanctumBuilding`) · vorerst ohne Screenshot (S09 wartet auf Freigabe)
Prüfe, ob deine Gilde den Bau-Sanctum „Craftsman Chancel“ (Stufe 6) hält und welche Rolle du dort hast. Wähle als normales Mitglied 20 %, als Governor 21 % oder als Guardian 22 %. Ohne wirksamen Bonus wähle 0 %. Die drei Werte werden nicht addiert.

### 15 – Gildentechnologie Forschung (`guildTechResearch`) · Bild S10
Öffne die Gildentechnologie und prüfe Brainstorm I bis IV. Addiere nur die bereits freigeschalteten Forschungsboni: vollständig erforscht ergeben die vier jeweils 2 %, 2 %, 3 % und 3 %. Trage die Summe ein (maximal 10 %). Diesen Gildenbonus bitte nicht mit deiner persönlichen Forschung verwechseln. Das Bild zeigt als Beispiel Team Building IV neben Brainstorm IV.

### 16 – Gildentechnologie Bau (`guildTechBuilding`) · Bild S10
Öffne die Gildentechnologie und prüfe Team Building I bis IV. Addiere die freigeschalteten Bauboni: vollständig erforscht ergeben die vier jeweils 2 %, 2 %, 3 % und 3 %. Trage die Summe ein (maximal 10 %), nicht die Summe der Stufennummern.

## C. Palmon und Forschungswarteschlangen

### 17 – Limudroid: Forschungsgeschwindigkeit (`limudroidSpeed`) · Bild S11
Öffne Limudroid und seine dritte Fähigkeit „Whiz Kid“. Übernimm den aktuellen Prozentwert für Forschungsgeschwindigkeit (links). Nicht den Wert der nächsten Stufe, das Fähigkeitslevel oder die in Minuten angegebene Zeitersparnis eintragen. Dieser Prozentbonus gilt für beide Forschungswarteschlangen; Limudroid muss dafür nicht dem Feldlabor zugewiesen werden.

### 18 – Forschungswarteschlange (`queue`) · Bild S12
Wähle die Warteschlange, mit der du die geplante Forschung durchführen möchtest: Warteschlange 1 verwendet den Bonus von Feldlabor 1, Warteschlange 2 den von Feldlabor 2. Die App rechnet mit dem ausgewählten Labor, nicht mit beiden Geschwindigkeitsboni gleichzeitig. Die Gesamtdauer ist die Summe der Upgrade-Zeiten, kein Kalenderplan für parallele Forschung.

### 19 – Feldlabor 1 / 2: Geschwindigkeit (`fieldLab`) · Bild S12
Öffne das entsprechende Feldlabor im Spiel und lies unter „Building Details“ den Wert „Tech Research Speed Bonus“ ab. Trage nur diesen Prozentwert beim zugehörigen Labor ein, nicht die gesamte Forschungsgeschwindigkeit. Beachte: Der Laborbonus kann im Upgrade-Fenster vor dem Start fehlen, obwohl er beim Start berücksichtigt wird.

### 20 – Palmon-Zeitbonus Forschung (`palmonResearch`) · Bild S13
Öffne die Details (Details) in der Palmon-Zuweisung im Feldlabor der gewählten Warteschlange. Addiere die angezeigte Zeitersparnis unter „Job bonus“ und „Global Palmon Bonuses“. Trage die Summe als Minuten ein: 2 Std. 54 Min. + 1 Std. 32 Min. = 266 Minuten. Den „Tech Bonus“ (Adept Academic) und Scholarly Passion nicht nochmals hinzurechnen – die App erfasst diese separat. Wenn keine Palmon-Zeitersparnis aktiv ist, trage 0 ein.

### 21 – Palmon-Zeitbonus Bau (`palmonBuilding`) · Bild S14
Öffne die Details der Palmon-Zuweisung für den Bau im Hauptquartier (Camp/HQ). Übernimm „Job Bonus“ und addiere „Global Palmon Bonuses“ nur, falls diese Zeile vorhanden ist. Verwende nicht die Gesamtsumme „Building Speed Bonus“. Trage die Summe als Minuten ein: 1 Std. 30 Min. 30 Sek. = 90,5 Minuten. Den „Tech Bonus“ (Master Mason) und Builder’s Passion nicht hinzurechnen – die App berücksichtigt beide separat.

### 22 – Squad 4 / Trupp 4 (`squad4`) · ohne Screenshot
Aktiviere diese Option erst, wenn Squad 4 im Spiel freigeschaltet ist. Dann berücksichtigt die App dessen Forschungsressourcen, Zeiten und Fortschritt in der Gesamtübersicht. Ohne Freischaltung bleibt die Option aus; die Einzelwerte des Forschungsbaums bleiben trotzdem einsehbar.

## D. Builder Class – persönliche Klassenfähigkeiten

### 23 – Thrifty Science (`thriftyScience`) · Bild S16
Öffne den Klassenfähigkeitsbaum der Builder Class und suche Thrifty Science (Knoten bei Klassenlevel 35). Übernimm den tatsächlich freigeschalteten Rabatt von 0 bis 5 %. Er senkt Gold-, Holz-, Stahl- und Elektrizitätskosten in der Forschung, nicht den Bedarf an Triumphabzeichen. Der Entwicklungsrabatt wird separat automatisch berücksichtigt.

### 24 – Scholarly Passion (`scholarlyPassion`) · Bild S16
Suche in der Builder Class Scholarly Passion (Knoten bei Klassenlevel 10). Wähle die zu deinem Fähigkeitslevel passende Zeitersparnis: Stufe 1 = 36 Min., Stufe 2 = 72 Min. bis Stufe 5 = 180 Min.; ohne Freischaltung 0. Die App zieht diese Zeit von jeder einzelnen Forschungsstufe ab.

### 25 – Cost Cutter (`costCutter`) · Bild S16
Suche Cost Cutter im Builder-Class-Fähigkeitsbaum (Knoten bei Klassenlevel 35). Wähle den freigeschalteten Rabatt von 0 bis 5 %. Er reduziert nur Gold, Holz und Stahl beim Bauen. Den Rabatt aus deiner persönlichen Entwicklungsforschung bitte nicht addieren; die App übernimmt ihn automatisch.

### 26 – Master Builder (`masterBuilder`) · Bild S16
Suche Master Builder in der Builder Class (Knoten bei Klassenlevel 65, Saison 2/3). Wähle den Prozentwert der freigeschalteten Fähigkeit: 5 % je Fähigkeitslevel bis maximal 25 %. Ist der Knoten nicht freigeschaltet, wähle 0 %.

### 27 – Builder’s Passion (`buildersPassion`) · Bild S16
Suche Builder’s Passion in der Builder Class (Knoten bei Klassenlevel 10). Wähle den freigeschalteten Zeitbonus von 36 Minuten je Fähigkeitslevel (maximal 180 Minuten auf Stufe 5). Die App zieht diese Zeit nach der Tempoanpassung von jeder einzelnen Baustufe ab. Kein eigener Bonus bedeutet 0 Minuten.

## E. Wüstentechnologie (Gebäude)

### 28 – Allgemeine Wüstenbauboni (`desertGeneral`) · Bild S17
Prüfe Advanced Engineering I–III und Building Expansion I–III in der Wüstentechnologie. Trage bei jedem Knoten nur seinen freigeschalteten Baugeschwindigkeitsbonus ein (1 % je Stufe, maximal 5 % je Knoten). Die App summiert alle sechs Werte automatisch (maximal 30 %) und wendet sie nur auf die dafür vorgesehenen Wüstengebäude an. Der automatische Summenwert ist keine weitere Eingabe.

### 29 – Sandcraft (`sandcraft`) · Bild S17
Prüfe die freigeschaltete Stufe von Sandcraft in der Wüstentechnologie. Wähle den entsprechenden Baubonus (0–5 %, 1 % je Stufe). Er gilt zusätzlich zu den allgemeinen Wüstenbauboni, jedoch ausschließlich für das Münz-Zentrum (Minting Center).

### 30 – Prospect Tech (`prospect`) · Bild S17
Prüfe Prospect Tech in der Wüstentechnologie. Wähle den freigeschalteten Baubonus (0–5 %, 1 % je Stufe). Dieser Bonus verkürzt zusätzlich nur die Bauzeit des Archäologie-Camps (Archaeological Camp).

### 31 – Oracle Craftsmanship (`oracle`) · Bild S17
Prüfe Oracle Craftsmanship in der Wüstentechnologie. Wähle den freigeschalteten Baubonus (0–5 %, 1 % je Stufe). Er gilt ausschließlich für den Wächteraltar (Guardian Altar).

### 32 – Colossus Build (`colossus`) · Bild S17
Prüfe Colossus Build in der Wüstentechnologie. Wähle den freigeschalteten Baubonus (0–5 %, 1 % je Stufe). Er gilt ausschließlich für den Kriegs-Koloss (War Colossus).

### 33 – Barracks Fort (`barracks`) · Bild S17
Prüfe Barracks Fort in der Wüstentechnologie. Wähle den freigeschalteten Baubonus (0–5 %, 1 % je Stufe). Er gilt ausschließlich für die Wüsten-Armigo-Hütte (Desert Armigo Hut).

### 34 – Build Calculus (`buildCalculus`) · Bild S17
Prüfe Build Calculus in der Wüstentechnologie. Wähle den freigeschalteten Rabatt auf Pharaonenmünzen (0,5 % je Stufe, maximal 2,5 %). Beispiel: Stufe 3 = 1,5 % Rabatt. Dieser Bonus reduziert ausschließlich Pharaonenmünzen, keine anderen Materialien und keine Bauzeit.

## F. Automatisch berechnete Boni – keine zusätzliche Eingabe

### 35 – Entwicklungsrabatt Forschung (`developmentResearchCost`) · ohne Screenshot
Dieser Wert wird automatisch aus deinen abgeschlossenen Stufen von Effiziente Forschung (Efficient Research) im Entwicklungsbaum berechnet: 0,5 % pro Stufe. Er reduziert Gold, Holz und Stahl, aber nicht Elektrizität oder Triumphabzeichen. Falls der Wert nicht stimmt, korrigiere die Forschungsstufe in der App, nicht den Rabatt unter Thrifty Science.

### 36 – Forschungsgeschwindigkeit Entwicklung (`developmentResearchSpeed`) · ohne Screenshot
Die App addiert automatisch 1 % Forschungsgeschwindigkeit pro abgeschlossener Stufe von Kluge Köpfe I–IV (Quick Minds I–IV). Pflege diese Forschungsstufen in deinem Profil. Der daraus berechnete Bonus muss nicht erneut eingegeben werden.

### 37 – Gilden-Duell: Forschungsbonus (`guildDuel`) · ohne Screenshot
Der Forschungsbaum Gilden-Duell (Guild Duel) gewährt nach vollständigem Abschluss +10 % Forschungsgeschwindigkeit. Die App erkennt dies, wenn du alle Technologien dieses Baums auf ihre Maximalstufe gesetzt hast. Einzelne fertige Technologien allein erzeugen diesen Gesamtbonus noch nicht. Keine manuelle Eingabe nötig.

### 38 – Adept Academic (`adeptAcademic`) · ohne Screenshot
Die App ermittelt die abgeschlossenen Stufen von Gelehrter Akademiker (Adept Academic) aus dem Entwicklungsbaum. Jede Stufe spart 2 Minuten bei jedem Forschungsupgrade. Trage bei Bedarf die richtige Forschungsstufe ein, aber addiere diese Minuten niemals nochmals zum Palmon-Zeitbonus.

### 39 – Entwicklungsrabatt Bau (`developmentBuildingCost`) · ohne Screenshot
Aus Präzisionsingenieurskunst (Precision Engineering) im Entwicklungsbaum übernimmt die App automatisch 0,5 % Rabatt je abgeschlossener Forschungsstufe. Er gilt für Gold, Holz und Stahl bei Gebäude-Upgrades. Korrigiere bei Abweichungen die Forschungsstufe, nicht Cost Cutter.

### 40 – Baugeschwindigkeit Entwicklung (`developmentBuildingSpeed`) · ohne Screenshot
Die App addiert automatisch 1 % Baugeschwindigkeit je abgeschlossener Stufe von Effizienter Bau I–IV (Efficient Construction I–IV). Pflege die entsprechenden Stufen im Forschungsrechner desselben Profils. Der Bonus wird automatisch in die Bauzeit eingerechnet.

### 41 – Master Mason (`masterMason`) · ohne Screenshot
Aus Meister-Maurer (Master Mason) im Entwicklungsbaum übernimmt die App automatisch 2 Minuten Zeitersparnis pro abgeschlossener Forschungsstufe. Stufe 5 entspricht beispielsweise 10 Minuten je Gebäude-Upgrade. Addiere diesen Wert nicht nochmals zum Palmon-Zeitbonus.

### 42 – Gesamte Bau-/Forschungsgeschwindigkeit (`totalSpeed`) · ohne zusätzlichen Screenshot
Hier siehst du die Summe der anwendbaren Prozentboni. +100 % Geschwindigkeit bedeutet beispielsweise, dass die Basiszeit vor weiteren festen Zeitabzügen halbiert wird. Die Bauübersicht zeigt den allgemeinen Bonus; bei passenden Wüstengebäuden enthält die Detailansicht zusätzlich deren Wüstenboni. Du musst hier nichts eingeben.

### 43 – Fester Zeitabzug je Level (`flatTime`) · ohne zusätzlichen Screenshot
Hier siehst du die Summe der festen Zeitersparnisse aus den relevanten Fähigkeiten, Palmon-Boni und der persönlichen Entwicklungsforschung. Die App zieht diesen Betrag nach der Geschwindigkeitsanpassung von jeder einzelnen Upgrade-Stufe ab, nicht einmalig von der gesamten Planung. Eine Stufe kann dadurch höchstens auf 0 verkürzt werden. Du musst hier nichts eingeben.

## Ursprüngliche Screenshot-Checkliste (historisch; S15, S18 und S19 entfallen)

Die S-Nummern kennzeichnen Bildschirmgruppen, **keine exakt vorgegebene Anzahl von Einzelbildern**. Mehrere Themen können mit einem Bild erklärt werden. Menübezeichnungen sind Suchhinweise, keine bestätigten exakten Navigationspfade. Auf jedem Bild muss erkennbar sein, welche Bezeichnung zu welchem Wert gehört. Falls ein Menü unterschiedlich aussieht (z. B. je nach Saison, Sprache, Gildenrolle), reicht zunächst ein repräsentatives Beispiel; fehlende Bonusvarianten nicht künstlich nachstellen.

| Gruppe | Was soll erkennbar sein? | Zuordnung (Hilfenummern) | Priorität |
|---|---|---|---|
| S01 | Eine Technologie geöffnet; aktuelle abgeschlossene Stufe und ggf. nächste Stufe | 01 | 1 |
| S02 | Gebäudeinfo mit tatsächlicher Stufe, idealerweise Peak-Unterstufe, und Upgrade-Ziel | 02–03 | 1 |
| S03 | Erfolgsdetail mit aktueller Stufe, ggf. Aktivierungsbedingungen und Upgrade-Kosten | 04 | 1 |
| S04 | Titelübersicht/aktiver Titel samt Forschungs- und Baugeschwindigkeitsbonus; Wüstenamt als eigener Screenshot, sofern verfügbar | 05–06 | 1 |
| S05 | Menüs/Bonusdetail mit den tatsächlich auswählbaren Forschungs-/Bauhilfe-Prozentwerten; ggf. beide getrennt | 07 | 1 |
| S06 | VIP-Level und Bonusdetails Forschung/Bau | 08 | 2 |
| S07 | Passübersicht: Lifetime Pass sowie Monatspass mit Aktivstatus und Prozentbonus | 09–10 | 2 |
| S08 | Gildenämter/Amtsdetails Polymath und Artisan | 11–12 | 2 |
| S09 | Sanctum-Details der Forschungs-/Bau-Sanctums, Stufe und Rollenbonus | 13–14 | 2 |
| S10 | Gildentechnologie: Brainstorm I–IV und Team Building I–IV, Stufen und Bonuswerte | 15–16 | 2 |
| S11 | Limudroid, dritte Fähigkeit Whiz Kid, sichtbarer Prozentbonus (Zeitbonus unterscheidbar) | 17 | 1 |
| S12 | Feldlabor 1/2, ihre Forschungswarteschlangen und der jeweils eigene Forschungs-Geschwindigkeitsbonus (ggf. separate Ansichten) | 18–19 | 1 |
| S13 | Palmon-Zuweisung des gewählten Feldlabors, alle relevanten Bonuszeilen (Job bonus, Global Palmon Bonuses, Tech Bonus) | 20 | 1 |
| S14 | Palmon-Zuweisung Bau/HQ mit denselben getrennten Bonuszeilen | 21 | 1 |
| S15 | Freigeschalteter oder gesperrter Squad-4-Forschungsbaum/Status | 22 | 2 |
| S16 | Builder-Class-Fähigkeitsbaum: Thrifty Science, Scholarly Passion, Cost Cutter, Master Builder, Builder’s Passion; sichtbare Stufen und Boni, ggf. fünf Detailbilder | 23–27 | 1 |
| S17 | Wüstentechnologie: sechs allgemeine Tempoknoten sowie fünf gebäudespezifische Tempoknoten und Build Calculus; Übersichtsbild plus Detailbilder bei Bedarf | 28–34 | 2 |
| S18 | Entwicklungsbaum: Efficient Research, Quick Minds I–IV, Adept Academic, Precision Engineering, Efficient Construction I–IV, Master Mason; möglichst wenige übersichtliche Bilder mit sichtbaren Stufen | 35–36, 38–41 | 2 |
| S19 | Gilden-Duell-Forschungsbaum mit Abschlussbelohnung +10 % Forschungsgeschwindigkeit (falls sichtbar) | 37 | 2 |

**Priorität 1:** Die wichtigsten Eingaben, die sonst schwer zu finden/zu unterscheiden sind. **Priorität 2:** ergänzende Bonus-Nachweise nach dem ersten Paket. Die rein rechnerischen Erklärungen 42–43 brauchen keine weiteren Spielbilder. Bitte Spielername, Server-ID, Chat und sonstige personenbezogene Angaben möglichst nicht erfassen oder vor der Einbindung entfernen. Da die App offline und später öffentlich verteilt werden soll, müssen wir die Weiterverwendungsrechte der Spielabbildungen vor TestFlight klären.

**Freigabe:** Änderungen bitte per Nummer (z. B. „20: Job bonus heißt im deutschen Spiel …“), fehlende Bonusfelder oder falsche Begriffe einzeln kennzeichnen. Titel, Hilfen und Rollenpfade sind besonders prüfbedürftig. Die Hilfetexte sind freigegeben; endgültiger Abgleich mit den Spielsprachen bleibt Teil der manuellen Abnahme.
