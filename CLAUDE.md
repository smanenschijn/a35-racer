# A35 Racer

Arcade-race over de N35/A35 van Raalte naar Enschede, waarin je je tegenstanders de vangrail in beukt.
Design: [DESIGN.md](DESIGN.md). Voortgang: [BACKLOG.md](BACKLOG.md).

## Commands
`godot` is Godot 4.7 (op de Mac: `/Applications/Godot.app/Contents/MacOS/Godot`). Zonder scherm: zet er `xvfb-run -a` voor en
geef `--rendering-driver opengl3` mee.

| Wat | Commando | Draait waar |
|---|---|---|
| Spelen | `godot --path godot` | Mac, Linux |
| Eerst, na nieuwe scripts, shaders of modellen | `godot --headless --path godot --import` | overal |
| Menu's, toetsen en touch testen | `godot --path godot -s res://tests/input_test.gd` (print `ok` / `FAIL`) | met scherm of xvfb |
| Hele etappe door de AI laten rijden | `godot --headless --fixed-fps 30 --path godot -- --autoshot=/tmp/x.png --autoplay --stage=0 --wait=400` | overal |
| Vaste camerastandpunten (vóór/na-foto's) | `godot --path godot --fixed-fps 30 res://tests/look_view.tscn -- --out=/tmp/look --shots="a:chase,0,900;b:car,1,2300,golv,35,5.5"` | met scherm of xvfb |
| Prestaties (ms, draw calls, driehoeken) | `godot --path godot --fixed-fps 30 -- --autoshot=/tmp/p.png --autoplay --stage=4 --wait=6` | met scherm of xvfb |
| Mobile-renderer zonder iPhone | als hierboven met `--rendering-method mobile --rendering-driver vulkan` | Mac, of Linux met lavapipe (`mesa-vulkan-drivers`) |
| Auto's, vrachtwagen, caravan bouwen | `blender -b --factory-startup --python blender/build_cars.py -- golv truck --no-renders`, of met de `bpy`-wheel: `python blender/build_cars.py -- golv` | Blender 5 |
| Gras-, blad-, ruis- en rooktexturen | `python3 tools/textures/gen_textures.py` | Python met numpy en Pillow |
| Web | `godot --headless --path godot --export-release Web build/web/index.html` | met exporttemplates |
| Mac / iPhone | `scripts/macos-build.sh --open` / `scripts/ios-deploy.sh` | alleen Mac |

## Waar staat wat
- `godot/scripts/`: het spel; overzicht per script in [godot/README.md](godot/README.md)
- `godot/shaders/look.gdshaderinc`: gedeelde kleurruimte, etappelicht, lantaarns, koplampen en nep-omgeving voor spiegeling
- `godot/scripts/buildings.gd`: huizen, boerderijen, hallen en flats, gebouwd met `arch.gd`; alles deelt `shaders/building.gdshader`
- `godot/scripts/mood.gd`: licht, lucht, mist en natheid per etappe
- `blender/`: `designs.py` (auto's), `carbuilder.py` (bouwer), `trucks.py` (vrachtwagen, caravan), `landmarks.py`
- Gegenereerd, nooit met de hand aanpassen: `godot/assets/models/*.glb`, `assets/blender/*.blend` (door `blender/`),
  `godot/assets/textures/{noise,leaves,verge,spray}.png` (door `tools/textures/`), `godot/assets/route/` (door `tools/osm/`),
  `godot/assets/sfx/*.wav` (door `scripts/gen_sfx.py`)

## Regels
- Platforms: iPhone, iPad en Mac draaien op de Mobile-renderer, het web op `gl_compatibility`. Bekijk elke shader in allebei.
- De Compatibility-renderer rekent in sRGB, Mobile in lineair licht. Reken in shaders lineair en eindig met `to_space()` (ALBEDO)
  of `to_glow()` (EMISSION); texturen met `source_color` gaan eerst door `to_linear()`. Zonder dat is het web te donker.
- Hexkleuren in vertexkleuren zijn sRGB (bomen, koeien, heuvels); vertexkleuren van auto's zijn al lineair en hun alfa is schaduw (AO).
- Licht en weer horen bij de etappe, niet bij een object: voeg ze toe aan `Mood.STAGES`.
- Materiaalnamen (`Paint`, `Glass`, `BrakeLight`, `Lettering`, ...) zijn het contract tussen Blender en `car_model.gd`.
- Een gebouw is één mesh met één materiaal: kies het oppervlak met een soort (`Arch.BRICK`, `Arch.TILES`, ...), niet met een nieuw
  materiaal. Landmarks uit Blender krijgen hun soort via `Landmarks.LOOKS`.
- Reserveer de plek van een nieuw gebouw met `TrackBuilder.claim()`, anders staan er bomen of huizen doorheen.
- Budget: nieuwe dingen meten met de prestatieregel hierboven. Etappe 5 (nat, met spiegel) is de zwaarste.
- Gebruik de lettertypen met `-A35` in de naam: daar zitten pijlen, sterren en knopsymbolen in. Een symbool erbij: `tools/fonts/add_symbols.py`.
- Namen van merken en plaatsen zijn knipogen (Mazdo, Bouwhaus): geen echte logo's of merknamen.
- Taal: tekst in het spel, documentatie en commits in het Nederlands; code en codecommentaar in het Engels.
- Alleen assets met CC0 of een vermelde vrije licentie; bron in de README.
