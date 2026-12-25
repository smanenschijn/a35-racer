# Backlog

## Mee bezig
- [ ] Grafische upgrade: gebouwd en gecontroleerd in beide renderers; nog te spelen op iPhone, iPad en Mac

## Hierna
- [ ] Naadloze overgang tussen de etappes, zonder laadmoment (GDD M4)
- [ ] Voorbeeldrenders in `assets/renders` vernieuwen (zonder `--no-renders`, op een computer met GPU)

## Bekende fouten
- In een smal venster met toetsenbord (minder dan ongeveer 1100 px) ligt de toetsenhulp de eerste seconden over de HUD
- Web: de browser meldt vrijwel elk beeld een WebGL-fout ("feedback loop"), ook al in de versie van vóór de nieuwe gebouwen; oorzaak onbekend

## Besluiten
- 2026-12-25: licht per etappe in plaats van overal zonsondergang, zodat je de avond ziet vallen tijdens de race
- 2026-12-25: spiegelend wegdek met een echte tweede camera; te traag, dan stapt het spel eerst terug op een berekende spiegeling
- 2026-12-25: geen spiegelcamera in telefoonbrowsers

## Klaar
- [x] 2026-12-25: licht, lucht en weer per etappe; nat asfalt met spiegeling, regenboog, nevel, zonnestralen
- [x] 2026-12-25: nieuwe weg-, berm-, water- en bladshaders; gras, riet en bloemen langs de weg
- [x] 2026-12-25: alle auto's opnieuw gebouwd, met bestuurders; vrachtwagen en caravan uit Blender
- [x] 2026-12-25: alle gebouwen vernieuwd: huizen met tuinen, boerderijen, flats, hallen, kerken met een dorp eromheen, molens,
  tankstation, fabrieken, geluidsschermen met klimop; ramen met kamers waar 's avonds licht brandt
- [x] 2026-12-25: de bestuurder van de bestelbus zat onder het dashboard
- [x] 2026-12-25: na de QA: rook niet meer afgesneden door de weg, zwarte vegen op achterkleppen weg, politiestrepen heel, zon niet meer
  door de tunnelwand, berichten verdwijnen bij een herstart en krijgen meer ruimte,
  huizen en bomen staan niet meer op zijwegen en spoor
- [x] 2026-12-25: samengevoegd met glow-up 2 van main: stadhuizen, kerken, museum en Saksion in de nieuwe gebouwenstijl; het weer komt uit `mood.gd` (vervangt `atmosphere.gd`), de natte etappe 2 is gladder
- [x] 2026-12-25: remsporen, spatwater, nieuwe rook, nitrovlammen en beeldeffecten voor nitro, slow motion en klappen
- [x] 2026-12-25: pijltjes en sterren in de HUD kwamen in de browser niet door
