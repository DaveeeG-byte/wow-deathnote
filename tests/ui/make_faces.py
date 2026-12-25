#!/usr/bin/env python3
# Draws the signs of the five meanings (sign_*.tga, 32 x 32) and the silhouettes of the covers (<id>_face.tga, 128 x 128):
# white shapes with alpha, tinted in the game. Only Pillow, no picture is read. Deterministic.
# Usage: python3 tests/ui/make_faces.py        (output: DeathNote/Media/, 32 bit RGBA, uncompressed, origin bottom left)
import os
import struct
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "DeathNote", "Media")
S = 8  # drawn eight times as large, then reduced


def save(mask, name, size):
    a = mask.resize((size, size), Image.LANCZOS)
    img = Image.merge("RGBA", (Image.new("L", (size, size), 255),) * 3 + (a,))
    r, g, b, al = img.transpose(Image.FLIP_TOP_BOTTOM).split()
    data = Image.merge("RGBA", (b, g, r, al)).tobytes()
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, size, size, 32, 8)
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(head + data)


def canvas(n):
    m = Image.new("L", (n * S, n * S), 0)
    return m, ImageDraw.Draw(m)


def pts(*p):
    return [(x * S, y * S) for x, y in p]


def box(x0, y0, x1, y1):
    return [x0 * S, y0 * S, x1 * S, y1 * S]


def line(d, p, w, fill=255):
    d.line(pts(*p), fill=fill, width=int(w * S), joint="curve")
    for x, y in (p[0], p[-1]):
        d.ellipse(box(x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=fill)


# --- signs -----------------------------------------------------------------------------------------------------------
def signs():
    m, d = canvas(32)                                   # open: an empty circle
    d.ellipse(box(4, 4, 28, 28), fill=255)
    d.ellipse(box(9, 9, 23, 23), fill=0)
    save(m, "sign_open.tga", 32)

    m, d = canvas(32)                                   # done: a tick
    line(d, [(5, 17), (12.5, 25), (27, 7)], 5.5)
    save(m, "sign_done.tga", 32)

    m, d = canvas(32)                                   # gold: a coin with a rim and a bar struck into it
    d.ellipse(box(2.5, 2.5, 29.5, 29.5), fill=255)
    d.ellipse(box(6.5, 6.5, 25.5, 25.5), fill=0)
    d.ellipse(box(8.5, 8.5, 23.5, 23.5), fill=255)
    d.rounded_rectangle(box(14.2, 11.5, 17.8, 20.5), radius=int(1.2 * S), fill=0)
    save(m, "sign_gold.tga", 32)

    m, d = canvas(32)                                   # fresh: an eye
    a, da = canvas(32)
    da.ellipse(box(1, 5.5, 31, 35.5), fill=255)
    b, db = canvas(32)
    db.ellipse(box(1, -3.5, 31, 26.5), fill=255)
    m = ImageChops.multiply(a, b)
    d = ImageDraw.Draw(m)
    d.ellipse(box(9.5, 9.5, 22.5, 22.5), fill=0)
    d.ellipse(box(12.5, 12.5, 19.5, 19.5), fill=255)
    save(m, "sign_fresh.tga", 32)

    m, d = canvas(32)                                   # rest: a stroke
    line(d, [(6, 16), (26, 16)], 5.5)
    save(m, "sign_rest.tga", 32)


# --- silhouettes -----------------------------------------------------------------------------------------------------
def bust(d, fill=255, grow=0.0):
    g = grow
    d.ellipse(box(43 - g, 22 - g, 85 + g, 76 + g), fill=fill)                    # head
    d.rectangle(box(54 - g, 66, 74 + g, 92), fill=fill)                          # neck
    d.pieslice(box(18 - g, 84 - g, 110 + g, 184 + g), 180, 360, fill=fill)       # shoulders


def notebook():                                         # a head in the shadow: soft edge, nothing in it
    m, d = canvas(128)
    bust(d)
    m = m.filter(ImageFilter.GaussianBlur(1.6 * S))
    save(m, "notebook_face.tga", 128)


def harbor():                                           # a head under a tricorn, a pigtail at the neck
    m, d = canvas(128)
    d.ellipse(box(44, 32, 84, 84), fill=255)
    d.rectangle(box(55, 74, 73, 96), fill=255)
    d.pieslice(box(18, 88, 110, 188), 180, 360, fill=255)
    d.polygon(pts((79, 62), (91, 70), (94, 92), (87, 96), (84, 78), (76, 74)), fill=255)
    gap, dg = canvas(128)                               # a thin light line parts hat and head
    brim = [(10, 36), (24, 40), (44, 49), (64, 52), (84, 49), (104, 40), (118, 36)]
    dg.line(pts(*brim), fill=255, width=int(5 * S), joint="curve")
    m = ImageChops.subtract(m, gap)
    d = ImageDraw.Draw(m)
    d.polygon(pts((8, 34), (20, 24), (34, 26), (44, 14), (64, 9), (84, 14), (94, 26), (108, 24), (120, 34), (104, 38),
                  (84, 46), (64, 49), (44, 46), (24, 38)), fill=255)
    save(m, "harbor_face.tga", 128)


def trade():                                            # the head printed on a form: only its outline, dashed frame
    m, d = canvas(128)
    bust(d)
    inner, di = canvas(128)
    bust(di, 255, -4.5)
    m = ImageChops.subtract(m, inner)
    d = ImageDraw.Draw(m)
    d.ellipse(box(48, 27, 80, 71), fill=0)
    d.rectangle(box(58.5, 62, 69.5, 96), fill=0)
    d.rectangle(box(0, 114, 128, 128), fill=0)
    for i in range(8):
        x = 9 + i * 14
        d.rectangle(box(x, 5, x + 8, 8.5), fill=255)
        d.rectangle(box(x, 119.5, x + 8, 123), fill=255)
        d.rectangle(box(5, x, 8.5, x + 8), fill=255)
        d.rectangle(box(119.5, x, 123, x + 8), fill=255)
    save(m, "trade_face.tga", 128)


def parchment():                                        # a profile cut from black paper, looking left
    m, d = canvas(128)
    d.ellipse(box(42, 16, 96, 74), fill=255)                                     # skull
    d.polygon(pts((46, 30), (41, 40), (42, 45), (33, 58), (35, 61), (40, 62), (38, 67), (41, 70), (39, 74), (43, 77),
                  (42, 84), (49, 88), (60, 86), (64, 98), (50, 108), (28, 116), (22, 128), (112, 128), (106, 114),
                  (88, 104), (84, 92), (88, 72), (90, 40)), fill=255)            # face, neck, breast
    m = m.filter(ImageFilter.GaussianBlur(0.5 * S)).point(lambda v: 255 if v > 127 else 0)
    save(m, "parchment_face.tga", 128)


signs()
notebook()
harbor()
trade()
parchment()
