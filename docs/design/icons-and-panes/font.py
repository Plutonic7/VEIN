"""Makes fonts/VeinSigns.ttf from the drawings in signs, and fonts/agents.png from the logos in agents.

Needs Python with fonttools and skia-pathops, and Microsoft Edge for the logos. Run it only when a drawing changes:
    python docs/design/icons-and-panes/font.py
app/signs.blood says which drawing is which letter.
"""
import pathlib, re, struct, subprocess, tempfile, zlib
import xml.etree.ElementTree as xml
import pathops
from fontTools.fontBuilder import FontBuilder
from fontTools.misc.transform import Transform
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
EDGE = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
EM = 1000
FINE = 64  # the library's curves are only as exact as a unit allows
LOGOS = ('claude-code', 'codex', 'antigravity', 'grok-build', 'cursor', 'opencode')  # the order in app/logos.blood
SIDE = 128


def moved(text):
    """The transform of an element. The drawings only shift and turn."""
    t = Transform()
    for name, args in re.findall(r'(\w+)\(([^)]*)\)', text or ''):
        n = [float(v) for v in re.split(r'[ ,]+', args.strip())]
        if name == 'translate': t = t.translate(*n)
        elif name == 'rotate': t = t.translate(n[1], n[2]).rotate(n[0] * 3.141592653589793 / 180).translate(-n[1], -n[2])
        else: raise ValueError(name)
    return t


def shape(node, t, given, out):
    given = {**given, **{k: v for k, v in node.attrib.items() if k in ('fill', 'stroke', 'stroke-width', 'fill-rule')}}
    t = t.transform(moved(node.get('transform')))
    if node.tag.endswith('path'):
        def drawn():
            p = pathops.Path(fillType=pathops.FillType.EVEN_ODD if given.get('fill-rule') == 'evenodd' else pathops.FillType.WINDING)
            parse_path(node.get('d'), TransformPen(p.getPen(glyphSet=None), Transform(FINE, 0, 0, FINE).transform(t)))
            return p
        if given.get('fill') != 'none': out.append(drawn())
        if given.get('stroke', 'none') != 'none':
            p = drawn()
            p.stroke(float(given['stroke-width']) * FINE, pathops.LineCap.ROUND_CAP, pathops.LineJoin.ROUND_JOIN, 4)
            p.fillType = pathops.FillType.WINDING
            out.append(p)
    for child in node: shape(child, t, given, out)


def letter(file):
    parts = []
    shape(xml.parse(file).getroot(), Transform(), {}, parts)
    whole = pathops.Path()
    for p in parts:
        p.convertConicsToQuads()
        p.simplify(fix_winding=True)
        whole = pathops.op(whole, p, pathops.PathOp.UNION)
    whole.simplify(fix_winding=True, clockwise=True)
    pen = TTGlyphPen(None)
    k = EM / 16 / FINE
    # Letters have y upwards, which also turns the contours round.
    whole.draw(TransformPen(Cu2QuPen(pen, 0.6), (k, 0, 0, -k, 0, EM)))
    return pen.glyph()


def font():
    signs = re.findall(r'^const SIGN_(\w+): str = "\\u\{(\w+)\}"', (ROOT / 'app' / 'signs.blood').read_text(encoding='utf-8'), re.M)
    glyphs, codes = {'.notdef': TTGlyphPen(None).glyph()}, {}
    for name, code in signs:
        key = name.lower().replace('_', '-')
        glyphs[key] = letter(HERE / 'agents' / 'command.svg' if key == 'other-command' else HERE / 'signs' / f'{key}.svg')
        codes[int(code, 16)] = key
    b = FontBuilder(EM, isTTF=True)
    b.setupGlyphOrder(list(glyphs))
    b.setupCharacterMap(codes)
    b.setupGlyf(glyphs)
    b.setupHorizontalMetrics({k: (EM, getattr(b.font['glyf'][k], 'xMin', 0) or 0) for k in glyphs})
    b.setupHorizontalHeader(ascent=EM, descent=0)
    b.setupNameTable({'familyName': 'Vein Signs', 'styleName': 'Regular', 'uniqueFontIdentifier': 'Vein Signs 1', 'fullName': 'Vein Signs', 'psName': 'VeinSigns-Regular', 'version': 'Version 1.000'})
    b.setupOS2(sTypoAscender=EM, sTypoDescender=0, usWinAscent=EM, usWinDescent=0)
    b.setupPost()
    b.font['head'].created = b.font['head'].modified = 3850000000
    b.save(ROOT / 'fonts' / 'VeinSigns.ttf')
    return len(signs)


def rows_of(png):
    """The rows of an RGBA picture."""
    at, data = 8, b''
    while at < len(png):
        size, kind = struct.unpack('>I4s', png[at:at + 8])
        if kind == b'IHDR': w, h, depth, colour = struct.unpack('>IIBB', png[at + 8:at + 18])
        if kind == b'IDAT': data += png[at + 8:at + 8 + size]
        at += size + 12
    assert (depth, colour) == (8, 6)
    raw, rows, last = zlib.decompress(data), [], bytes(w * 4)
    for y in range(h):
        kind, row = raw[y * (w * 4 + 1)], bytearray(raw[y * (w * 4 + 1) + 1:(y + 1) * (w * 4 + 1)])
        for i in range(len(row)):
            a, b, c = row[i - 4] if i > 3 else 0, last[i], last[i - 4] if i > 3 else 0
            p = a + b - c
            near = min((abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c))[2]
            row[i] = (row[i] + (0, a, b, (a + b) // 2, near)[kind]) & 255
        rows.append(bytes(row))
        last = rows[-1]
    return rows


def logos():
    """The logos beside each other, each `SIDE` wide. The window makes them as small as it needs them."""
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page, shot = pathlib.Path(tmp, 'p.html'), pathlib.Path(tmp, 'p.png')
        page.write_text('<body style="margin:0;display:flex">' + ''.join(f'<img src="{(HERE / "agents" / f"{k}.svg").as_uri()}" width={SIDE} height={SIDE} style="display:block">' for k in LOGOS), encoding='utf-8')
        subprocess.run([EDGE, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--default-background-color=00000000', f'--user-data-dir={tmp}\\edge', '--window-size=1200,600', f'--screenshot={shot}', page.as_uri()], check=True, capture_output=True, timeout=60)
        rows = [r[:SIDE * 4 * len(LOGOS)] for r in rows_of(shot.read_bytes())[:SIDE]]
    chunk = lambda k, d: struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d))
    (ROOT / 'fonts' / 'agents.png').write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', SIDE * len(LOGOS), SIDE, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(b''.join(b'\0' + r for r in rows), 9)) + chunk(b'IEND', b''))


if __name__ == '__main__':
    print(font(), 'signs')
    logos()
