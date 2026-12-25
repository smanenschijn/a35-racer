# A35 Racer: Game Design Document

> *Gas geaven, beuken, winnen!* Van Salland naar Twente.

Versie 0.2, 27 oktober 2026. Opgesteld na het intake-interview, bijgewerkt na de glow-up (M6).

---

## 1. Concept

**A35 Racer** is een arcade-racegame voor de browser, iPhone, iPad en macOS (Godot 4). Het combineert het beuken van *Destruction Derby* met het snelweg-racen van *A2 Racer*. Je racet over de N35 en de A35 van Raalte naar Enschede, verdeeld over vijf etappes die naadloos in elkaar overgaan, zoals in *Cruis'n USA*. Plaatsnaamborden markeren de overgangen. Je ontwijkt verkeer en politie en probeert je tegenstanders de vangrail in te duwen.

| | |
|---|---|
| **Genre** | Arcade racing / vehicular combat |
| **Platform** | Godot 4: webbrowser (desktop en mobiel, eigen domein via Dokploy), iPhone, iPad en macOS |
| **Spelers** | Singleplayer tegen 7 AI-tegenstanders |
| **Inspiratie** | Destruction Derby, A2 Racer, Need for Speed 2 SE, Cruis'n USA |
| **Toon** | Nederlands, met Twentse en Sallandse humor |
| **Doel nu** | Speelbaar prototype, te beginnen met de etappe Hengelo → Enschede |

## 2. Etappes en route

Elke etappe loopt punt-naar-punt, van plaatsnaambord tot plaatsnaambord, en duurt **2 tot 3 minuten**. De hele race duurt zo'n 12 tot 15 minuten.

| # | Etappe | Wegtype | Landmarks |
|---|---|---|---|
| 1 | Raalte → Nijverdal | N35, deels enkelbaans met tegenverkeer | Raadhuis Raalte, Tokko Locco (Haarle), Het Ravijn, Combiwet-tunnel, gemeentehuis Nijverdal, Sallandse Heuvelrug |
| 2 | Nijverdal → Wierden | N35 | Koninklijke Stoomweverij (Ten Cate), watertoren Wierden |
| 3 | Wierden → Almelo | N35 → A35 | Heraklus-stadion (Heracles) |
| 4 | Almelo → Hengelo | A35 | Bouwhaus en IKEO op de Westermaat |
| 5 | **Hengelo → Enschede** *(prototype)* | A35 | zie hieronder |

**Routegetrouwheid:** het echte wegverloop uit OpenStreetMap, dus bochten, afritten, viaducten en wegtype (enkelbaans, 2x2, snelweg). Lange rechte stukken zonder interesse worden ingekort.

**Landmarks voor de prototype-etappe Hengelo → Enschede** (precieze volgorde controleren met OSM):

1. **Metropool Hengelo** (Hart van Zuid), bij de start
2. **Twentekanaal-brug**, een spectaculair crashmoment
3. **Universiteit Twente**, de campus naast de snelweg
4. **Grolsj Veste**, het stadion, verlicht bij zonsondergang
5. **Grolsj-brouwerij Boekelo**, de fabriek met grote tanks bij Enschede-West
6. **Hoofdkantoor Thuisbesteld.nl** (De Ruyterlaan 25), in de stad als finish-landmark

## 3. Kern-gameplay

### 3.1 Winnen

- Je racet tegen **7 tegenstanders**, dus 8 auto's in totaal.
- Je haalt **checkpoints op tijd**. Elk checkpoint geeft extra tijd, en als de tijd op is, is het game over.
- Om door te gaan naar de volgende etappe moet je **in de top 3 eindigen**.
- Punten krijg je voor je finishpositie en voor elke uitgeschakelde tegenstander. Die punten tellen mee voor de highscore.

### 3.2 Beuken en rammen

- Je duwt tegenstanders de vangrail in door gewoon te sturen en te botsen.
- **Ram-aanval (Q/E):** een korte, harde zijwaartse ruk naar links of rechts, met een cooldown van ongeveer 2 seconden.
- **Railing-takedown:** een tegenstander die hard tegen de vangrail wordt gedrukt, krijgt extra schade. Bij total loss volgt een takedown-camera met een korte slow-mo.

### 3.3 Schade per zone (Destruction Derby-stijl)

Elke auto heeft vier zones met elk een eigen schadepercentage:

| Zone | Effect bij schade |
|---|---|
| **Voor** (motor) | Lagere topsnelheid en acceleratie, rook uit de motorkap |
| **Achter** | Minder grip achter, dus sneller uitbreken |
| **Links / Rechts** | Auto trekt naar die kant, en de wielen sturen slechter |

- De schade is ook te zien: deuken (vervormde vertices), losse onderdelen, vonken en rook.
- Een auto is **total loss** als een zone of de totale schade de grens bereikt.
- **Total loss van de speler:** er volgt een wrakmoment en daarna een **respawn** op de weg met een opgelapte auto. De checkpointklok tikt intussen door, dus je verliest tijd.
- **Total loss van een tegenstander:** die is uitgeschakeld voor de rest van de etappe.

### 3.4 Nitro

Er is een boostmeter die je vult door:

- **beuken**: schade toebrengen, met een grote bonus voor een takedown;
- **bijna-botsingen**: rakelings langs verkeer of tegenliggers scheren;
- **driften**: lang driften door bochten.

### 3.5 Verkeer

- Een mix van personenauto's, vrachtwagens, busjes, caravans en trekkers. Als easter egg rijden er oranje bezorgscooters van Thuisbesteld door de stad.
- **Tegenverkeer** op de enkelbaans N35-stukken.
- **Al het verkeer is beukbaar.** Het reageert op duwen, botst door en kun je als wapen gebruiken tegen tegenstanders.

### 3.6 Politie

- Een **wanted level** van 1 tot 5 sterren, dat stijgt door chaos: rammen, botsingen met verkeer en te hard langs flitspalen.
- Hoe hoger het level, hoe meer achtervolgers, met **wegblokkades** verderop.
- Als de politie je klemzet, krijg je een tijdstraf (boete) en zakt het wanted level.

### 3.7 AI-tegenstanders: Twentse personages

Elk personage heeft een eigen auto, een eigen rijstijl en korte taunts in dialect. De namen en teksten zijn een voorstel; de dialectteksten moet een Tukker nog controleren.

| Personage | Auto (fictief) | Rijstijl |
|---|---|---|
| **Gerrit Oude Egberink**, boer uit Wierden | Volvi 240 Kombi met trekhaak | Zwaar, defensief, duwt iedereen opzij |
| **Joost**, UT-student | Hondo Civik met grote spoiler | Snel, roekeloos, crasht vaak zelf |
| **Mehmet**, Thuisbesteld-bezorger | Oranje Opal Corso | Agressief, zigzagt door het verkeer |
| **Henk-Jan**, Tukker met tuningdrang | Wolfsburg Golv G60 | Heeft het op de speler gemunt |
| **Tante Riek** uit Almelo | Mitsubushi Space Wagen | Onvoorspelbaar, remt op rare momenten |
| **Bennie**, Heraklus-supporter | Zwart-witte Opal Calibro | Ramt vooral wie voor hem rijdt |
| **Sanne**, Enschedees racetalent | Toyoda Supremo | Snelste rijder, rijdt schoon |

Voorbeelden van taunts: *"Gas geaven!"*, *"Kump wal goed!"*, *"Wat mot dat noe?"*, *"Ik zal di wal kriegen!"*

**Balans:** lichte rubber-banding. Achterblijvers krijgen een beetje hulp, maar goed rijden levert echt een voorsprong op.

### 3.8 Auto's

- Fictieve **90s-klassiekers** met parodienamen, geïnspireerd op de Supra, Calibra, Golf, Civic en 240.
- De speler kiest een auto. Extra auto's speel je vrij door etappes te winnen.

## 4. Besturing en camera

| Actie | Toetsenbord | Gamepad |
|---|---|---|
| Gas / rem | ↑ / ↓ of W / S | R2 / L2 |
| Sturen | ← / → of A / D | Linkerstick |
| Handrem (drift) | Spatie | ✕ / A |
| Nitro | Shift | ○ / B |
| Ram links / rechts | Q / E | L1 / R1 |
| Achterom kijken | V | Rechterstick omlaag |
| Pauze | Esc | Options / Start |

- **Touch (mobiel):** knoppen op het scherm voor sturen, gas/rem, nitro en ram. Kantelbesturing is optioneel.
- **Gamepad:** trillen waar de browser dat ondersteunt.
- **Camera:** een chase cam achter de auto, met een knop om achterom te kijken. Die schudt bij botsingen, en het beeldveld wordt breder bij nitro.

## 5. Presentatie

- **Visuele stijl:** moderne arcade zoals het conceptplaatje. Felle kleuren, bloom, vonken, motion blur en speed lines.
- **Licht:** de avond valt tijdens de race. Van het gouden uur bij Raalte, via een natte weg met regenboog en een oranje avond, de zonsondergang in, tot het blauwe uur bij Enschede (tabel in [DESIGN.md](../DESIGN.md)). Landmarks zoals de Grolsj Veste zijn verlicht.
- **Carbage Run-sfeer:** elke auto heeft gekke uitrusting (fiets op het dak, hooibaal en koeienvanger, koffers met tuinkabouter, stierenhoorns, bazooka-uitlaat met neon), stickers, roest en primer. Alles kan er in een crash af vliegen.
- **Muziek:** eigen nummers in de stijl van 90s Nederlandse eurodance en happy hardcore, met Nederlandstalige zang door een vrouwenstem over de route en het beuken. Gemaakt met een AI-muziekplatform; teksten en stijlomschrijvingen staan in [muziek.md](muziek.md).
- **Geluid:** het motorgeluid wordt gesynthetiseerd met de Web Audio API (toerental-afhankelijk). Verder crashes, metaalgeschraap langs de vangrail, sirenes en een omroeper met Twentse kreten.
- **Taal:** Nederlands met Twentse humor.
- **Merknamen:** **parodienamen** (Grolsj, Heraklus, Thuisbesteld.nl). Dat past bij de humor en is veilig als de game ooit gepubliceerd wordt.
- **HUD:** positie (4/8), etappe (5/5), snelheid in km/u, checkpointtijd, boostmeter, schadediagram met de vier zones, wanted-sterren en een minimap van de route.

## 6. Progressie (op termijn)

- Lokale highscores, met beste tijden en punten per etappe (opgeslagen in de browser).
- Unlockbare auto's.
- Statistieken: aantal tegenstanders in de vangrail, grootste crash, topsnelheid, bijna-botsingen.

Online leaderboards en multiplayer vallen voorlopig buiten de scope.

## 7. Techniek

| Onderdeel | Keuze |
|---|---|
| Engine | Godot 4.7 (GDScript); renderer *mobile* op iPhone/iPad/Mac, *compatibility* (WebGL 2) in de browser |
| Physics | Eigen arcade-physics, geen physics-engine (zie hieronder) |
| Modellen | Auto's en landmarks procedureel gebouwd in Blender (`blender/`), landschap, gebouwen en herkenningspunten procedureel in Godot (`props.gd`, `scenery.gd`) |
| Route-data | OpenStreetMap: de N35/A35 plus kruisingen, verkeerslichten, op- en afritten, spoorlijnen en herkenningspunten (Overpass en Nominatim, zie `tools/osm/`) |
| Audio | Gerenderde synth-samples (`scripts/gen_sfx.py`) met live filters, AI-muziek |
| Uitrol | Web: `Dockerfile` (Godot-export + nginx) voor Dokploy; iPhone/iPad: `scripts/ios-deploy.sh`; Mac: `scripts/macos-build.sh` |

**Physics-aanpak:** de weg is een spline. Auto's rijden in weg-coördinaten: de afstand langs de weg plus de zijwaartse positie. De vangrail is een zijwaartse grens die nauwelijks terugkaatst (geen pingpong) en de neus een paar graden van de rail af draait (geen plakken); bij kruisingen zit er een gat in. Auto-tegen-auto-botsingen zijn georiënteerde rechthoeken (2D-OBB) met impuls en draaiing; na een klap komen racers snel weer recht. Hoogte (heuvels, bruggen) komt uit de spline.

## 8. Mijlpalen

### M1: Rijden + beuken *(afgerond, oktober 2026)*

Een grey-box stuk A35 (2x2 met vangrail, ongeveer 3 km, een paar bochten en een viaduct).

- [x] Projectopzet: Vite, TypeScript, Three.js, git en een GitHub Pages-deploy
- [x] Spelersauto met semi-arcade handling (gewicht, handrem-drift)
- [x] Chase cam met camera-shake
- [x] 3 AI-auto's die racen en terugduwen
- [x] Botsingen tussen auto's onderling en met de vangrail
- [x] Ram-aanval Q/E met cooldown
- [x] Schade per zone, met effect op het rijgedrag en zichtbare deuken, vonken en rook
- [x] Total loss en takedown voor de AI, respawn voor de speler
- [x] Nitro gevuld door beuken, bijna-botsingen en driften
- [x] Besturing met toetsenbord en gamepad
- [x] Debugpaneel voor tuning
- [x] Minimale HUD: snelheid, positie, boost, schade

**Klaar als:** het rijden lekker voelt en iemand de vangrail in duwen bevredigend is.

### M2: Verkeer, politie, het volledige veld en muziek *(afgerond, oktober 2026)*

- [x] 7 tegenstanders met eigen rijstijl (Sanne, Henk-Jan, Joost, Mehmet, Bennie, Gerrit, Tante Riek) en lichte rubber-banding
- [x] Verkeer in jouw richting (personenauto's, bestelbussen, vrachtwagens, auto's met caravan): beukbaar, houdt rechts, haalt in, wijkt uit voor obstakels
- [x] Tegenliggers op de andere rijbaan
- [x] Bijna-botsingen met verkeer vullen nitro
- [x] Politie met wanted level (1 tot 5 sterren), achtervolging met PIT-manoeuvres, wegblokkades vanaf 3 sterren, klemzetten geeft een tijdstraf
- [x] Flitspalen langs de weg
- [x] Muziekspeler: titelloop, twee racenummers, "Nu speelt"-melding, volgend nummer (N), eigen volume (−/+), gedempt bij pauze en slow-motion
- [x] Tegenstanders schelden je uit als ze je rammen

**Nog nodig van buiten:** de drie muzieknummers (zie [muziek.md](muziek.md)).

### M3: De echte etappe Hengelo → Enschede *(afgerond, oktober 2026)*

- [x] Route uit OpenStreetMap: de oostelijke rijbaan van de A35 van Hengelo-West tot Enschede (13,4 km), met echte bochten en ingekorte rechte stukken (8,3 km, ongeveer 2,5 minuut)
- [x] Echte bruggen (waaronder de brug over het Twentekanaal), viaducten en bewegwijzering naar de echte afritten (Hengelo-Zuid 27, Enschede-West 26/26a, Enschede 25)
- [x] Landmarks als Blender-modellen: Metropool met de Stork-hal (Hart van Zuid), Universiteit Twente, Grolsj Veste, Grolsj-brouwerij met reuzenbeugelfles, Thuisbesteld-hoofdkantoor en een binnenvaartschip op het Twentekanaal
- [x] Stadsbebouwing met verlichte ramen rond Hengelo en Enschede, geluidsschermen, zon op zijn echte plek (west-zuidwest)

De Veste, de UT, de Metropool en het Thuisbesteld-kantoor liggen in werkelijkheid 2 à 4 km van de A35. In de game staan ze op hun juiste plek langs de route en aan de juiste kant, maar veel dichterbij. Kaartdata © OpenStreetMap-bijdragers (ODbL).

### M4: Verticale slice *(afgerond, oktober 2026)*

- [x] Checkpoint-klok (drie poorten, gemiddeld ~144 km/u nodig), "Tijd op!" en de top-3-regel
- [x] Twentse personages met scheldteksten en een omroeper (Nederlandse spraakstem van de browser)
- [x] Geluidseffecten: claxons bij rakelings passeren (vrachtwagens lager), piepende banden, checkpoint-belletje, sirenes, flitspaal
- [x] Menu's: titelscherm, hoofdmenu, autokeuze met showroom, highscores, besturing, pauze, uitslag
- [x] Lokale highscores met initialen in arcadestijl
- [x] Touch-besturing voor telefoon en tablet, compacte HUD voor liggende telefoons

Opgenomen geluidssamples (in plaats van synthese) en echte stemopnames voor de omroeper zijn nog open; die vragen opnames of een stemacteur.

### M5: De volledige race *(afgerond, oktober 2026)*

- [x] De hele route Raalte → Enschede uit OpenStreetMap (49,7 km echt, 31,5 km in de game: lange rechte stukken zijn ingekort, de bochten zijn echt)
- [x] Vijf etappes met elk een start, drie checkpoints, een finishpoort en plaatsnaamborden; los te rijden of als "hele race" achter elkaar
- [x] De N35 als enkelbaansweg met groene middenstreep en tegenverkeer op je eigen weg. Inhalen kan, maar de AI kijkt eerst of de weg vrij is. Langzaam verkeer wijkt uit naar de berm als er een racer aankomt.
- [x] De Combiwet-tunnel bij Nijverdal, de Sallandse Heuvelrug met heide en dennen, en het kanaal Almelo-De Haandrik
- [x] Nieuwe landmarks uit Blender: het raadhuis van Raalte, Het Ravijn, het gemeentehuis (Huis voor Cultuur en Bestuur) en de Koninklijke Stoomweverij in Nijverdal, de watertoren van Wierden en het Heraklus-stadion in Almelo
- [x] Unlocks: elke gehaalde etappe speelt een auto vrij (Civik, Volvi, Space Wagen, Calibro, Supremo)
- [x] Statistieken over al je races (takedowns, rakelings gepasseerd, topsnelheid, hardste klap, bekeuringen, kilometers)
- [x] Highscores per etappe
- [x] Bullet time: met een knop gaat de wereld ~4 seconden in slow-motion (meter laadt op, takedowns en rakelings passeren vullen bij)
- [x] Sterkere rubberbanding (een weggereden veld wacht, de speler krijgt wat extra vermogen als hij ver achter ligt), slipstream met slingshot, een ↺-knop en hint om weer recht op de weg te komen

Tussen de etappes zit een uitslagscherm met "Volgende etappe". Een echt naadloze overgang, waarbij je doorrijdt zonder laadmoment, is nog open.

### Besturing en balans na de speelreview *(oktober 2026)*

- [x] Sturen met toetsenbord en touch: zachter en minder ver bij hoge snelheid, sneller terug naar het midden; touch heeft nu dezelfde smoothing
- [x] Herstarten alleen door R / Select vast te houden; Backspace is geen reset meer; bevestigen is even geblokkeerd na de finish (handrem = spatie)
- [x] Toetsen herbindbaar in het menu
- [x] Achterom kijken (V / rechterstick), ram-indicator die oplicht bij een doelwit, pijlen bij rivalen naast je
- [x] Gamepad: bullet time ook op R3
- [x] Touch: duim schuift tussen ◀ en ▶, één RAM-knop die zelf de kant kiest, AUTO GAS
- [x] Touch: AUTO GAS standaard aan; actieknoppen in een controller-ruit rechts (NITRO onder, REM links, RAM rechts, DRIFT boven, SLOW in de hoek), GAS-pedaal alleen zonder AUTO GAS
- [x] Balans: koploper is in te halen (rivalen ver voor je houden eerder in en sparen nitro, sterkere inhaalhulp); politie-PIT doet minder schade, agenten wisselen elkaar af en laten je na een total loss even met rust (−2 sterren)
- [x] Drift-economie: handrem minder abrupt, drift geeft minder gratis snelheid en vult nitro pas na een volgehouden drift
- [x] Rubberbanding milder (een weggereden speler wordt niet meer zo hard ingehaald door wachtende rivalen)
- [x] Total loss kost je nitro; speler iets kwetsbaarder
- [x] Politie: rivalen rammen geeft geen heat meer, een takedown weinig; bekeuring 3 s per ster
- [x] Ruimere checkpointtijd en één "laatste kans" per race (+12 s tijd, 10 s straf)
- [x] Bullet time vertraagt de checkpointklok niet meer
- [x] Automatisch terug op de weg als je vastzit; reset met 80 km/u
- [x] Hints op het moment dat een knop nuttig wordt (rammen, nitro, bullet time, achterom kijken)

### M6: Glow-up *(afgerond, oktober 2026)*

- [x] Eén versie: Godot voor browser, iPhone, iPad en macOS; de Three.js-versie is opgeheven; uitrol via Dokploy
- [x] Bredere weg (rijstroken van 4,2 m, vluchtstrook en redresseerstrook); op de N35 wijken verkeer en tegenliggers uit zodat je er tussendoor kunt
- [x] Vangrail en botsingen: niet meer plakken en niet meer stuiteren tussen de rails
- [x] Kruisingen uit OSM met verkeerslichten (door rood = politie), kruisend verkeer, fietsoversteek, spoorwegovergang met bellen, bomen en trein
- [x] Op- en afritten afgezet met hekken, pionnen en pijlwagen; knooppunt Azelo en Buren met fly-overs; Salland-Twentetunnel
- [x] Herkenningspunten: kerktorens, molens, tankstation, McDuck's, Avonturenpark Hellendoorn, De Waarbeek, Hellendoornse Berg, Wierdense Veld, XL Businesspark, Uranco, Thalus, Storq, Twence, Kristalbad, de kerk in Raalte, de Lambertusbasiliek en het stadhuis in Hengelo, en in Enschede het stadhuis, de Grote Kerk, Rijksmuseum Twenthe en Saksion; waternaam- en toeristische borden
- [x] Landschap: eiken, berken, populieren, dennen, sparren en knotwilgen, Twentse boerderijen, schuren, koeien, balen, maïs, sloten, rijtjeshuizen en bedrijfshallen
- [x] Auto's: meer detail, liveries met stickers, roest en primer, Carbage Run-uitrusting per coureur
- [x] Schade: onderdelen en een voorwiel vliegen eraf, scherven, krassen, gebarsten ruiten, vuil; slijpvonken met rook en vuur, motorbrand, explosies
- [x] Melodietoeter (H / d-pad omhoog / TOET): verkeer gaat opzij; rivalen toeteren ook
- [x] Licht en weer per etappe (middag → regen → blauwe uur → nacht)
- [x] Opstartscherm met het A35 Racer-logo

## 9. Open punten en aannames

- **Dialect:** de Twentse teksten moet iemand uit de regio controleren en aanvullen.
- **GitHub:** publieke repo `a35-racer`; de webversie draait via Dokploy op een eigen domein.
- **Snelheden:** de km/u op de HUD worden overdreven weergegeven (topsnelheid rond 250+ km/u) voor het arcadegevoel.
- **Checkpointtijden** en de **balans van schade en boost** stellen we af tijdens het testen.
- **Muziek:** zelf gemaakt met een AI-muziekplatform. Bij publicatie moeten de gebruiksrechten van dat platform kloppen (zie [muziek.md](muziek.md)).
