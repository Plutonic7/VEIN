"""Makes fonts/Vein.ttf and fonts/vein.ico from the drawings in this folder.

Needs Python with fonttools and skia-pathops, and Microsoft Edge to draw the icon. Run it only when a drawing changes:
    python docs/design/logos/chosen/make.py
"""
import pathlib, re, struct, subprocess, tempfile, zlib
import pathops
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.areaPen import AreaPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.recordingPen import RecordingPen
from fontTools.pens.reverseContourPen import ReverseContourPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path

HERE = pathlib.Path(__file__).resolve().parent
FONTS = HERE.parents[3] / 'fonts'
EDGE = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
UNIT, BASE = 3.8, 216  # font units for one of the drawing, and where its letters stand
GEAR, GEAR_TOP = 62.5, 850  # the same for the sign of the settings, which is 16 wide


def glyph(paths, x, scale=UNIT, base=BASE):
    """The paths as a glyph, with the first contour of each one way round and its holes the other."""
    pen = TTGlyphPen(None)
    for path in paths: draw(pen, path, x, scale, base)
    return pen.glyph()


def draw(pen, path, x, scale, base):
    all_ = RecordingPen()
    parse_path(path, TransformPen(all_, (scale, 0, 0, -scale, -x * scale, base * scale)))
    contours, now = [], []
    for step in all_.value:
        now.append(step)
        if step[0] in ('closePath', 'endPath'):
            contours.append(now)
            now = []
    for i, c in enumerate(contours):
        area = AreaPen()
        for name, args in c: getattr(area, name)(*args)
        # Clockwise, which is a negative area, is filled.
        out = Cu2QuPen(pen, 0.6)
        if (area.value > 0) == (i == 0): out = ReverseContourPen(out)
        for name, args in c: getattr(out, name)(*args)


def gear():
    """The sign of the settings: its line as a shape, and the star in it."""
    svg = (HERE.parents[1] / 'settings' / 'vein-settings.svg').read_text(encoding='utf-8')
    ring, star = re.findall(r'\bd="([^"]+)"', svg)
    width = float(re.search(r'stroke-width="([\d.]+)"', svg).group(1))
    shape = pathops.Path()
    # Larger while it is widened, because the library's curves are only as exact as a unit allows.
    parse_path(ring, TransformPen(shape.getPen(), (64, 0, 0, 64, 0, 0)))
    shape.stroke(width * 64, pathops.LineCap.ROUND_CAP, pathops.LineJoin.ROUND_JOIN, 4)
    shape.convertConicsToQuads()
    shape.simplify(fix_winding=True)
    pen = TTGlyphPen(None)
    contours = sorted(shape.contours, key=lambda c: -abs(c.area))
    for i, c in enumerate(contours):
        one = RecordingPen()
        c.draw(TransformPen(one, (GEAR / 64, 0, 0, -GEAR / 64, 0, GEAR_TOP)))
        area = AreaPen()
        one.replay(area)
        # Clockwise is filled, and the hole goes the other way.
        one.replay(ReverseContourPen(Cu2QuPen(pen, 0.6)) if (area.value > 0) == (i == 0) else Cu2QuPen(pen, 0.6))
    draw(pen, star, 0, GEAR, GEAR_TOP / GEAR)
    return pen.glyph()


def font():
    svg = (HERE / 'vein-lockup-dark.svg').read_text(encoding='utf-8')
    bat, v, e, stem, dot, n = re.findall(r'\bd="([^"]+)"', svg)
    glyphs = {
        '.notdef': (TTGlyphPen(None).glyph(), 500),
        'space': (TTGlyphPen(None).glyph(), 250),
        'V': (glyph([v], 0), 172), 'e': (glyph([e], 172), 131), 'i': (glyph([stem, dot], 303), 86), 'n': (glyph([n], 389), 166),
        'star': (glyph([dot], 314, 13, 73), 54 * 13 / UNIT), 'bat': (glyph([bat], 14, 3.57, 226), 228 * 3.57 / UNIT),
        'gear': (gear(), 1000 / UNIT),
    }
    b = FontBuilder(1000, isTTF=True)
    b.setupGlyphOrder(list(glyphs))
    # Without this font the window shows * and ^, which are not far from the star and the bat, and the gear of Windows.
    b.setupCharacterMap({0x20: 'space', ord('V'): 'V', ord('e'): 'e', ord('i'): 'i', ord('n'): 'n', ord('*'): 'star', ord('^'): 'bat', 0x2699: 'gear'})
    b.setupGlyf({k: g for k, (g, _) in glyphs.items()})
    left = lambda k: getattr(b.font['glyf'][k], 'xMin', 0) or 0
    b.setupHorizontalMetrics({k: (round(w if k in ('.notdef', 'space') else w * UNIT), left(k)) for k, (_, w) in glyphs.items()})
    b.setupHorizontalHeader(ascent=900, descent=-200)
    b.setupNameTable({'familyName': 'Vein Mark', 'styleName': 'Regular', 'uniqueFontIdentifier': 'Vein Mark 1', 'fullName': 'Vein Mark', 'psName': 'VeinMark-Regular', 'version': 'Version 1.000'})
    b.setupOS2(sTypoAscender=900, sTypoDescender=-200, usWinAscent=900, usWinDescent=200)
    b.setupPost()
    b.font['head'].created = b.font['head'].modified = 3850000000
    b.save(FONTS / 'Vein.ttf')


def pixels(png):
    """The rows of an RGBA picture, for the icon's small sizes."""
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
    return w, h, rows


def icon():
    images = []
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        for px in (16, 20, 24, 32, 40, 48, 64, 256):
            svg = (HERE / ('vein-icon-small.svg' if px <= 32 else 'vein-icon.svg')).as_uri()
            page, shot = pathlib.Path(tmp, 'p.html'), pathlib.Path(tmp, f'{px}.png')
            page.write_text(f'<body style="margin:0"><img src="{svg}" width={px} height={px} style="display:block">', encoding='utf-8')
            # Edge does not go below a certain size, so the picture is cut out of a larger one.
            subprocess.run([EDGE, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--default-background-color=00000000', f'--user-data-dir={tmp}\\edge', '--window-size=600,600', f'--screenshot={shot}', page.as_uri()], check=True, capture_output=True)
            w, h, rows = pixels(shot.read_bytes())
            rows = [r[:px * 4] for r in rows[:px]]
            if px == 256:
                chunk = lambda k, d: struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d))
                images.append((px, b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', px, px, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(b''.join(b'\0' + r for r in rows), 9)) + chunk(b'IEND', b'')))
                continue
            bgra = b''.join(bytes(r[i + k] for i in range(0, len(r), 4) for k in (2, 1, 0, 3)) for r in reversed(rows))
            mask = bytes(((px + 31) // 32) * 4 * px)
            images.append((px, struct.pack('<IiiHHIIiiII', 40, px, px * 2, 1, 32, 0, len(bgra) + len(mask), 0, 0, 0, 0) + bgra + mask))
    out, at = struct.pack('<HHH', 0, 1, len(images)), 6 + 16 * len(images)
    for px, d in images:
        out += struct.pack('<BBBBHHII', px % 256, px % 256, 0, 0, 1, 32, len(d), at)
        at += len(d)
    (FONTS / 'vein.ico').write_bytes(out + b''.join(d for _, d in images))


font()
icon()
print('made', *(f'{p.name} {p.stat().st_size}' for p in (FONTS / 'Vein.ttf', FONTS / 'vein.ico')))
