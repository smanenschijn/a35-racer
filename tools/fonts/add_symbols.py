"""Copy the arrows, stars and controller symbols the game shows from DejaVu Sans Bold into the UI fonts.

Godot's font fallback doesn't kick in in the web build, so the glyphs go into the fonts themselves.
The patched fonts get their own family name (as the SIL Open Font License asks for modified fonts).

    pip install fonttools
    python3 tools/fonts/add_symbols.py
"""
import os

from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, '..', '..', 'godot', 'assets', 'fonts')
SYMBOLS = '→←↑↓★☆◀▶▲▼↺♪✓✕○△▢»–·−‹›⌫🔒'
TARGETS = [('RussoOne-Regular.ttf', 'RussoOne-A35.ttf', 'Russo One A35'),
           ('Bangers-Regular.ttf', 'Bangers-A35.ttf', 'Bangers A35'),
           ('LiberationSans-Bold.ttf', 'LiberationSans-Bold-A35.ttf', 'Liberation Sans A35')]

src = TTFont(os.path.join(FONTS, 'DejaVuSans-Bold.ttf'))
src_cmap = src.getBestCmap()
src_glyphs = src.getGlyphSet()
src_upm = src['head'].unitsPerEm

for name, out, family in TARGETS:
    font = TTFont(os.path.join(FONTS, name))
    cmap = font.getBestCmap()
    upm = font['head'].unitsPerEm
    k = upm / src_upm
    glyf = font['glyf']
    hmtx = font['hmtx']
    added = []
    for ch in SYMBOLS:
        cp = ord(ch)
        if cp in cmap or cp not in src_cmap:
            continue
        gname = 'a35sym%04X' % cp
        pen = TTGlyphPen(None)
        src_glyphs[src_cmap[cp]].draw(TransformPen(pen, (k, 0, 0, k, 0, 0)))
        glyph = pen.glyph()
        glyf[gname] = glyph  # (also appends the name to the glyph order)
        adv = round(src['hmtx'][src_cmap[cp]][0] * k)
        glyph.recalcBounds(glyf)
        hmtx[gname] = (adv, getattr(glyph, 'xMin', 0))
        for table in font['cmap'].tables:
            if table.isUnicode():
                table.cmap[cp] = gname
        added.append(ch)
    font.setGlyphOrder(list(glyf.glyphOrder))
    font['maxp'].numGlyphs = len(glyf.glyphOrder)
    for rec in font['name'].names:
        if rec.nameID in (1, 4, 16):
            rec.string = family
        elif rec.nameID == 6:
            rec.string = family.replace(' ', '')
    font.save(os.path.join(FONTS, out))
    print(out, 'added', ''.join(added))
