#!/usr/bin/env python3
# Draws the signs of the five meanings (sign_*.tga, 32 x 32), the silhouettes of the covers (<id>_face.tga, 128 x 128), the
# picture over the board of the avengers (<id>_board.tga, 64 x 64), the stroke over a caught one's photo (<id>_strike.tga,
# 64 x 64) and the star of its first places (sign_star.tga, 32 x 32):
# white shapes with alpha, tinted in the game. Only Pillow, no picture is read. Deterministic.
# Usage: python3 tests/ui/make_faces.py        (output: DeathNote/Media/, 32 bit RGBA, uncompressed, origin bottom left)
import math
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


# --- the board of the avengers (2.0.0 reach) --------------------------------------------------------------------------
def star(d, cx, cy, r, inner, n=5, fill=255):
    p = []
    for i in range(2 * n):
        a = math.pi * i / n - math.pi / 2
        q = r if i % 2 == 0 else inner
        p.append((cx + q * math.cos(a), cy + q * math.sin(a)))
    d.polygon(pts(*p), fill=fill)
    return p


def sign_star():                                        # a plain star: the first three places
    m, d = canvas(32)
    star(d, 16, 17, 15, 6.6)
    save(m, "sign_star.tga", 32)


def notebook_board():                                   # a list of names, the first one struck out, with a tick
    m, d = canvas(64)
    for y in (14, 32, 50):
        line(d, [(25, y), (57 if y != 50 else 47, y)], 5, 120 if y == 14 else 255)
    line(d, [(21, 19), (62, 8)], 3.6)
    line(d, [(4, 14), (9, 20), (17, 6)], 4.2)
    for y in (32, 50):
        d.ellipse(box(6, y - 5, 16, y + 5), fill=255)
        d.ellipse(box(8.6, y - 2.4, 13.4, y + 2.4), fill=0)
    save(m, "notebook_board.tga", 64)


def cutlass():                                          # blade up to the right, hilt at the bottom left
    m, d = canvas(64)
    d.polygon(pts((17, 44), (30, 33), (43, 19), (50, 9), (56, 3), (57, 13), (53, 25), (43, 37), (30, 47), (22, 50)), fill=255)
    line(d, [(18, 47), (8, 57)], 5)                     # grip
    g, dg = canvas(64)
    dg.ellipse(box(4, 37, 24, 57), fill=255)            # guard: a crescent around the hand
    dg.ellipse(box(9, 42, 29, 62), fill=0)
    m = ImageChops.lighter(m, g)
    d = ImageDraw.Draw(m)
    d.ellipse(box(3, 55, 11, 63), fill=255)
    return m


def harbor_board():                                     # two crossed cutlasses, a gap where one passes under the other
    a = cutlass()
    b = a.transpose(Image.FLIP_LEFT_RIGHT)
    wide = a.filter(ImageFilter.MaxFilter(int(3.4 * S) | 1))
    save(ImageChops.lighter(ImageChops.subtract(b, wide), a), "harbor_board.tga", 64)


def trade_board():                                      # a certificate in a clip, a rosette at its corner
    m, d = canvas(64)
    d.rectangle(box(8, 9, 50, 61), fill=255)
    d.rectangle(box(11.5, 12.5, 46.5, 57.5), fill=0)
    d.rounded_rectangle(box(19, 3, 39, 14), radius=3 * S, fill=255)
    d.ellipse(box(26.5, 5, 31.5, 10), fill=0)
    for y, x1 in ((22, 41), (30, 41), (38, 31)):
        line(d, [(18, y), (x1, y)], 3.4)
    d.ellipse(box(30, 33, 62, 65), fill=0)
    d.polygon(pts((38, 52), (54, 52), (56, 64), (46, 59), (36, 64)), fill=255)
    star(d, 46, 46, 13.5, 11, 10)
    d.ellipse(box(40, 40, 52, 52), fill=0)
    d.ellipse(box(42.5, 42.5, 49.5, 49.5), fill=255)
    save(m, "trade_board.tga", 64)


def parchment_board():                                  # a poster on a nail, a lawman's star over it
    m, d = canvas(64)
    d.polygon(pts((9, 5), (30, 7), (54, 4), (56, 30), (54, 59), (32, 57), (10, 61), (8, 32)), fill=255)
    d.polygon(pts((12.5, 8.8), (30, 10.5), (50.7, 8), (52.4, 30), (50.6, 55.3), (32, 53.5), (13.3, 57), (11.5, 32)), fill=0)
    line(d, [(20, 15.5), (44, 15)], 4)
    line(d, [(24, 51), (40, 50.5)], 3)
    p = star(d, 32, 33, 15.5, 7.6)
    for x, y in p[::2]:
        d.ellipse(box(x - 2.6, y - 2.6, x + 2.6, y + 2.6), fill=255)
    d.ellipse(box(28, 29, 36, 37), fill=0)
    d.ellipse(box(30, 31, 34, 35), fill=255)
    save(m, "parchment_board.tga", 64)


def taper(d, p, w0, w1):                                # a stroke along p whose width runs from w0 over the middle to w1
    n = 60
    for i in range(n):
        t = i / (n - 1)
        x = (1 - t) ** 2 * p[0][0] + 2 * t * (1 - t) * p[1][0] + t * t * p[2][0]
        y = (1 - t) ** 2 * p[0][1] + 2 * t * (1 - t) * p[1][1] + t * t * p[2][1]
        w = (w0 + (w1 - w0) * t) * (0.55 + 0.45 * math.sin(math.pi * t))
        d.ellipse(box(x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)


def strikes():
    m, d = canvas(64)                                   # the black book: one thick stroke of ink with two drops
    taper(d, [(5, 57), (28, 40), (59, 6)], 9, 6)
    d.ellipse(box(9, 44, 13, 48), fill=255)
    d.ellipse(box(48, 24, 50.5, 26.5), fill=255)
    save(m, "notebook_strike.tga", 64)

    m, d = canvas(64)                                   # the privateer: the cut of a sabre, thin at both ends
    d.polygon(pts((2, 62), (22, 34), (62, 2), (36, 38)), fill=255)
    d.polygon(pts((14, 62), (36, 46), (56, 24), (38, 50)), fill=255)
    save(m, "harbor_strike.tga", 64)

    m, d = canvas(64)                                   # the workshop: a ballpoint pen, there and back three times
    line(d, [(4, 50), (56, 7), (9, 58), (60, 14), (17, 61), (61, 24)], 2.6)
    save(m, "trade_strike.tga", 64)

    m, d = canvas(64)                                   # the parchment: a quill, a cross of two swung strokes
    taper(d, [(6, 58), (24, 30), (58, 7)], 3.4, 6.5)
    taper(d, [(8, 9), (36, 26), (57, 57)], 6, 3)
    save(m, "parchment_strike.tga", 64)


signs()
sign_star()
notebook_board()
harbor_board()
trade_board()
parchment_board()
strikes()
notebook()
harbor()
trade()
parchment()
