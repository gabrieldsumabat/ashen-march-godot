"""Tileable textures made in code: a colour image and the normal map of its relief, as Blender
images. Each maker returns (colour, normal, metres): metres is the size on the body of one tile."""
import os

import bpy
import numpy as np

SIZE = 256


def _grid(size=SIZE):
    axis = (np.arange(size) + 0.5) / size
    return np.meshgrid(axis, axis)


def _noise(size=SIZE, cells=32, seed=1):
    """Smooth tileable noise, 0 to 1."""
    rng = np.random.default_rng(seed)
    coarse = rng.random((cells, cells))
    reps = size // cells
    big = np.kron(coarse, np.ones((reps, reps)))
    for _ in range(3):
        big = (big + np.roll(big, 1, 0) + np.roll(big, -1, 0) + np.roll(big, 1, 1) + np.roll(big, -1, 1)) / 5.0
    return (big - big.min()) / (big.max() - big.min())


def _normal_from(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-dx, -dy, np.ones_like(height)], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def _image(name, rgb, colour_space):
    h, w, _ = rgb.shape
    img = bpy.data.images.new(name, w, h, alpha=False)
    img.colorspace_settings.name = colour_space
    rgba = np.concatenate([np.clip(rgb, 0, 1), np.ones((h, w, 1))], axis=-1)
    img.pixels = rgba.astype(np.float32).ravel()
    img.pack()
    return img


def _pair(name, colour, height, bump):
    return _image(name, colour, "sRGB"), _image(name + "_n", _normal_from(height, bump), "Non-Color")


def mail(name="mail"):
    """Mail drawn to be read at a distance: rows of plain round rings, each lying over the next,
    every other row offset by half a ring, black between them."""
    u, v = _grid()
    rings = 3
    height = np.zeros_like(u)
    for row in range(rings * 2):
        cy = (row + 0.5) / (rings * 2)
        shift = 0.5 / rings if row % 2 else 0.0
        for col in range(-1, rings + 1):
            cx = (col + 0.5) / rings + shift
            dx = (u - cx + 0.5) % 1.0 - 0.5
            dy = (v - cy + 0.5) % 1.0 - 0.5
            r = np.sqrt(dx * dx + dy * dy) * rings
            wire = np.clip(1.0 - np.abs(r - 0.4) / 0.085, 0.0, 1.0) ** 0.6
            lit = 0.8 + 0.2 * (-dy * rings / 0.4)   # each ring a little brighter along its upper edge
            height = np.maximum(height, wire * np.clip(lit, 0.6, 1.0) * (0.8 + 0.2 * (row % 2)))
    steel = np.array([0.6, 0.61, 0.64])
    colour = steel[None, None, :] * (0.03 + 0.97 * height[..., None] ** 1.3) * (0.92 + 0.16 * _noise(seed=3)[..., None])
    return (*_pair(name, colour, height, 3.5), 0.048)


def weave(name, rgb, seed=5, coarse=1.0):
    """Woven cloth: warp and weft, with the unevenness of hand-spun thread."""
    u, v = _grid()
    threads = int(48 * coarse)
    warp = np.sin(u * threads * 2 * np.pi)
    weft = np.sin(v * threads * 2 * np.pi)
    height = 0.5 + 0.25 * warp * weft + 0.15 * (_noise(seed=seed) - 0.5)
    shade = 0.82 + 0.18 * height + 0.12 * (_noise(cells=8, seed=seed + 1) - 0.5)
    colour = np.array(rgb)[None, None, :] * shade[..., None]
    return (*_pair(name, colour, height, 1.2), 0.06)


def striped(name, rgb_a, rgb_b, stripes=2, seed=7):
    """Woollen cloth in lengthwise stripes of two colours (across u), creased as worn cloth is."""
    u, v = _grid()
    threads = 40
    weave_h = 0.5 + 0.2 * np.sin(u * threads * 2 * np.pi) * np.sin(v * threads * 2 * np.pi)
    creases = np.kron(_noise(cells=8, seed=seed), np.ones((1, 1)))
    height = 0.45 * weave_h + 0.55 * creases
    band = (np.floor(u * stripes * 2) % 2)[..., None]
    shade = (0.78 + 0.3 * creases + 0.08 * (weave_h - 0.5))[..., None]
    colour = (np.array(rgb_a)[None, None, :] * band + np.array(rgb_b)[None, None, :] * (1 - band)) * shade
    return (*_pair(name, colour, height, 2.2), 0.14)


def leather(name, rgb, seed=11):
    """Worked leather: a fine grain, creased and scuffed."""
    grain = _noise(cells=64, seed=seed)
    creases = _noise(cells=16, seed=seed + 1)
    height = 0.6 * grain + 0.4 * creases
    shade = 0.75 + 0.35 * creases
    colour = np.array(rgb)[None, None, :] * shade[..., None]
    return (*_pair(name, colour, height, 1.6), 0.08)


def _soft_noise(size=SIZE, grain=8.0, seed=1, long=1.0):
    """Tileable noise with no cells in it, 0 to 1. grain: how many lumps across; long: stretches
    them along u (scratches)."""
    rng = np.random.default_rng(seed)
    wave = np.fft.fft2(rng.standard_normal((size, size)))
    fy = np.fft.fftfreq(size)[:, None] * size
    fx = np.fft.fftfreq(size)[None, :] * size
    wave *= np.exp(-((fx * long) ** 2 + fy ** 2) / (2.0 * grain ** 2))
    field = np.real(np.fft.ifft2(wave))
    return (field - field.min()) / (field.max() - field.min())


def steel(name="steel", seed=13, rgb=(0.6, 0.61, 0.63)):
    """Worked steel: bright, a little uneven from the hammer, dulled in patches, finely scratched."""
    dents = _soft_noise(grain=5.0, seed=seed)
    stains = _soft_noise(grain=2.5, seed=seed + 1)
    scratches = _soft_noise(grain=60.0, seed=seed + 2, long=14.0)
    height = 0.8 * dents + 0.2 * scratches
    colour = np.array(rgb)[None, None, :] * (0.78 + 0.22 * stains[..., None]) * (0.93 + 0.07 * scratches[..., None])
    # wear: rust come up in patches and specks, browner and duller than the steel round it
    rust = np.clip((_soft_noise(grain=6.0, seed=seed + 3) - 0.62) * 5.0, 0.0, 1.0) * (0.5 + 0.5 * _soft_noise(grain=40.0, seed=seed + 4))
    brown = np.array((0.3, 0.17, 0.09)) * float(np.mean(rgb)) / 0.61
    colour = colour * (1.0 - 0.55 * rust[..., None]) + brown[None, None, :] * 0.55 * rust[..., None]
    return (*_pair(name, colour, height, 0.35), 0.3)


def parted_arms(name, left_rgb, right_rgb, charge_rgb, charge):
    """A coat's panel parted down the middle in two colours, with a charge on the breast.
    charge: polygon points in the panel's own space, x 0..1 across, y 0..1 up. Not tiled."""
    size = 512
    axis = (np.arange(size) + 0.5) / size
    u, v = np.meshgrid(axis, axis)
    cloth = 0.85 + 0.15 * np.kron(_noise(cells=32, seed=17), np.ones((2, 2))) + 0.04 * np.sin(u * 300 * 2 * np.pi) * np.sin(v * 300 * 2 * np.pi)
    colour = np.where((u < 0.5)[..., None], np.array(left_rgb)[None, None, :], np.array(right_rgb)[None, None, :])
    inside = _in_polygon(u, v, charge)
    colour = np.where(inside[..., None], np.array(charge_rgb)[None, None, :], colour)
    grime = 1.0 - 0.35 * np.clip(0.35 - v, 0, 1) / 0.35   # dirtier toward the hem
    return _image(name, colour * cloth[..., None] * grime[..., None], "sRGB")


def _in_polygon(u, v, points):
    inside = np.zeros(u.shape, dtype=bool)
    n = len(points)
    for i in range(n):
        x1, y1 = points[i]
        x2, y2 = points[(i + 1) % n]
        crosses = ((y1 > v) != (y2 > v)) & (u < (x2 - x1) * (v - y1) / (y2 - y1 + 1e-12) + x1)
        inside ^= crosses
    return inside


# ------------------------------------------------------------------ photographed materials

PHOTOS = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(__file__))), "assets", "polyhaven", "cloth")
_loaded = {}


def _photo(file):
    """A photographed texture as a (512, 512, 3) array of display values."""
    if file not in _loaded:
        img = bpy.data.images.load(file if os.path.isabs(file) else os.path.join(PHOTOS, file))
        w, h = img.size
        full = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[..., :3]
        rows = (np.arange(512) * h / 512).astype(int)
        cols = (np.arange(512) * w / 512).astype(int)
        _loaded[file] = full[rows][:, cols].copy()
        bpy.data.images.remove(img)
    return _loaded[file]


def _light_of(file):
    """A photograph's light and dark, about 1: what its weave or grain does to any colour laid on it."""
    grey = _photo(file).mean(axis=-1)
    return grey / grey.mean()


def cloth_photo(name, file, rgb, metres):
    """Photographed cloth dyed a colour: (colour, normal, metres)."""
    colour = np.array(rgb)[None, None, :] * _light_of(file + "_diff.jpg")[..., None]
    return _image(name, colour, "sRGB"), _image(name + "_n", _photo(file + "_nor_gl.jpg"), "Non-Color"), metres


def striped_photo(name, file, rgb_a, rgb_b, stripes, metres):
    """Photographed cloth woven in lengthwise stripes of two colours (across u)."""
    light = _light_of(file + "_diff.jpg")
    size = light.shape[0]
    u = ((np.arange(size) + 0.5) / size)[None, :]
    band = (np.floor(u * stripes * 2) % 2)[..., None] * np.ones((size, 1, 1))
    colour = (np.array(rgb_a)[None, None, :] * band + np.array(rgb_b)[None, None, :] * (1 - band)) * light[..., None]
    return _image(name, colour, "sRGB"), _image(name + "_n", _photo(file + "_nor_gl.jpg"), "Non-Color"), metres


def leather_photo(name, rgb, metres=0.25):
    """Photographed leather stained a colour."""
    colour = np.array(rgb)[None, None, :] * _light_of("brown_leather_diff.jpg")[..., None] ** 1.5
    return _image(name, colour, "sRGB"), _image(name + "_n", _photo("brown_leather_nor_gl.jpg"), "Non-Color"), metres


def arms_photo(name, file, left_rgb, right_rgb, charge_rgb, charge, tiles=5):
    """A coat's panel parted in two colours with a charge on the breast, on photographed cloth laid
    'tiles' times across it: (colour, normal). Not tiled itself."""
    size = 1024
    axis = (np.arange(size) + 0.5) / size
    u, v = np.meshgrid(axis, axis)
    light = np.tile(_light_of(file + "_diff.jpg")[::2, ::2], (tiles, tiles))[:size, :size]
    light = np.pad(light, ((0, size - light.shape[0]), (0, size - light.shape[1])), mode="wrap")
    colour = np.where((u < 0.5)[..., None], np.array(left_rgb)[None, None, :], np.array(right_rgb)[None, None, :])
    colour = np.where(_in_polygon(u, v, charge)[..., None], np.array(charge_rgb)[None, None, :], colour)
    relief = np.tile(_photo(file + "_nor_gl.jpg")[::2, ::2], (tiles, tiles, 1))[:size, :size]
    relief = np.pad(relief, ((0, size - relief.shape[0]), (0, size - relief.shape[1]), (0, 0)), mode="wrap")
    return _image(name, colour * light[..., None], "sRGB"), _image(name + "_n", relief, "Non-Color")


ASSETS = os.path.dirname(PHOTOS.rstrip("\/"))   # assets/polyhaven
MAIL_PHOTO = os.path.join(os.path.dirname(ASSETS), "ambientcg_src", "chainmail004", "Chainmail004_1K-JPG_")
LION_FILE = os.path.join(os.path.dirname(ASSETS), "heraldry_src", "lion_regardant_rampant.png")


def mail_photo(name="mail", metres=0.1):
    """Photographed riveted mail (ambientCG Chainmail004), black where the photograph is open
    between the rings: (colour, normal, metres)."""
    colour = _photo(MAIL_PHOTO + "Color.jpg") * _photo(MAIL_PHOTO + "Opacity.jpg").mean(axis=-1, keepdims=True)
    return _image(name, colour * 0.85, "sRGB"), _image(name + "_n", _photo(MAIL_PHOTO + "NormalGL.jpg"), "Non-Color"), metres


def lion():
    """A lion rampant as a mask (rows from the bottom up, True on the beast), facing the wearer's
    right: the upper of the two in the Commons drawing, its yellow taken and grown to its outline."""
    img = bpy.data.images.load(LION_FILE)
    w, h = img.size
    full = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(img)
    crop = full[h - 630:h - 70, 245:625]   # the upper lion, clear of the shield edge it holds
    yellow = (crop[..., 3] > 0.5) & (crop[..., 0] > 0.6) & (crop[..., 1] > 0.45) & (crop[..., 2] < 0.45)
    grown = yellow.copy()
    for _ in range(3):
        grown = grown | np.roll(grown, 1, 0) | np.roll(grown, -1, 0) | np.roll(grown, 1, 1) | np.roll(grown, -1, 1)
    return grown[:, ::-1]


def arms_charged(name, file, left_rgb, right_rgb, charge_rgb, mask, box, tiles=5, hem=0.03):
    """A coat's panel parted in two colours with a charge laid on it from a mask, on photographed
    cloth: (colour, normal). box: where the charge sits, (left, bottom, right, top) in 0..1 of the
    panel. hem: the share of its height, at the bottom, that is a darker band."""
    size = 1024
    axis = (np.arange(size) + 0.5) / size
    u, v = np.meshgrid(axis, axis)
    light = np.tile(_light_of(file + "_diff.jpg")[::2, ::2], (tiles, tiles))[:size, :size]
    light = np.pad(light, ((0, size - light.shape[0]), (0, size - light.shape[1])), mode="wrap")
    colour = np.where((u < 0.5)[..., None], np.array(left_rgb)[None, None, :], np.array(right_rgb)[None, None, :])
    left, bottom, right, top = box
    mx = ((u - left) / (right - left) * mask.shape[1]).astype(int)
    my = ((v - bottom) / (top - bottom) * mask.shape[0]).astype(int)
    inside = (mx >= 0) & (mx < mask.shape[1]) & (my >= 0) & (my < mask.shape[0])
    on = np.zeros(u.shape, dtype=bool)
    on[inside] = mask[my[inside], mx[inside]]
    colour = np.where(on[..., None], np.array(charge_rgb)[None, None, :], colour)
    colour = colour * np.where(v < hem, 0.55, 1.0)[..., None]
    relief = np.tile(_photo(file + "_nor_gl.jpg")[::2, ::2], (tiles, tiles, 1))[:size, :size]
    relief = np.pad(relief, ((0, size - relief.shape[0]), (0, size - relief.shape[1]), (0, 0)), mode="wrap")
    return _image(name, colour * light[..., None], "sRGB"), _image(name + "_n", relief, "Non-Color")


# ------------------------------------------------------------------ made patterns on photographed cloth

def _grid512():
    axis = (np.arange(512) + 0.5) / 512
    return np.meshgrid(axis, axis)


def quilted(name, rgb, ribs=4, metres=0.2):
    """Padded cloth sewn in channels down its length: photographed linen, the channels raised
    between their seams."""
    u, v = _grid512()
    rib = np.abs(np.sin(u * np.pi * ribs)) ** 0.45
    stitch = np.where((np.abs(np.sin(u * np.pi * ribs)) < 0.12) & (np.sin(v * np.pi * 60) > 0.2), 0.75, 1.0)
    colour = np.array(rgb)[None, None, :] * (_light_of("rough_linen_diff.jpg") * (0.62 + 0.38 * rib) * stitch)[..., None]
    return (*_pair(name, colour, rib, 4.0), metres)


def lamellar(name="lamellar", rgb=(0.44, 0.4, 0.3), metres=0.16):
    """Small plates laced in rows, each row lying over the one below."""
    u, v = _grid512()
    across, rows = 8, 5
    row = np.floor(v * rows)
    shifted = u * across + 0.5 * (row % 2)
    x = shifted - np.floor(shifted)
    y = v * rows - row
    plate = np.clip(np.minimum(x, 1 - x) / 0.12, 0, 1) * np.clip(y / 0.12, 0, 1)
    height = plate * (0.55 + 0.45 * y)   # the top of each plate stands proud of the row under it
    lace = (np.abs(x - 0.5) < 0.06) & (y > 0.55) & (y < 0.8)
    shade = (0.25 + 0.75 * plate) * (0.75 + 0.25 * y) * (0.9 + 0.2 * np.kron(_noise(cells=64, seed=41), np.ones((2, 2))))
    colour = np.where(lace[..., None], np.array([0.3, 0.12, 0.08])[None, None, :], np.array(rgb)[None, None, :] * shade[..., None])
    return (*_pair(name, colour, height, 3.0), metres)


def riveted(name, rgb, metres=0.14):
    """Cloth or leather over plates, held by rows of rivets in threes."""
    u, v = _grid512()
    cells = 4
    x = u * cells - np.floor(u * cells)
    y = v * cells - np.floor(v * cells)
    rivet = np.zeros_like(u)
    for cx in (0.25, 0.5, 0.75):
        rivet = np.maximum(rivet, np.clip(1.0 - np.hypot(x - cx, y - 0.5) / 0.07, 0.0, 1.0))
    seam = np.clip(1.0 - np.abs(y - 0.05) / 0.03, 0, 1)
    cloth = np.array(rgb)[None, None, :] * (_light_of("caban_diff.jpg") * (1.0 - 0.35 * seam))[..., None]
    colour = np.where((rivet > 0.35)[..., None], np.array([0.62, 0.6, 0.55])[None, None, :] * (0.6 + 0.4 * rivet[..., None]), cloth)
    return (*_pair(name, colour, rivet - 0.4 * seam, 3.5), metres)


def cross():
    """A plain cross as a mask (rows from the bottom up)."""
    axis = (np.arange(100) + 0.5) / 100
    x, y = np.meshgrid(axis, axis)
    return (np.abs(x - 0.5) < 0.13) | ((np.abs(y - 0.6) < 0.1) & (np.abs(x - 0.5) < 0.42))


def hair_strands(name, rgb, cover):
    """Short hair lying close: fine strands running down the tile, their light and dark, and gaps
    cut between them so its edge is ragged and skin shows through a thin beard. cover: how much of
    the tile is hair, 0 to 1. Returns (colour with alpha, normal)."""
    strands = _soft_noise(grain=90.0, seed=31, long=0.08)
    clumps = _soft_noise(grain=7.0, seed=32)
    height = 0.7 * strands + 0.3 * clumps
    colour = np.array(rgb)[None, None, :] * (0.7 + 1.1 * strands[..., None]) * (0.85 + 0.45 * clumps[..., None])
    thick = 0.6 * strands + 0.4 * _soft_noise(grain=18.0, seed=33)
    alpha = np.clip((thick - np.quantile(thick, 1.0 - cover)) * 8.0 + 0.5, 0.0, 1.0)
    img = bpy.data.images.new(name, SIZE, SIZE, alpha=True)
    img.pixels = np.concatenate([np.clip(colour, 0, 1), alpha[..., None]], axis=-1).astype(np.float32).ravel()
    img.pack()
    return img, _image(name + "_n", _normal_from(height, 1.2), "Non-Color")


# ------------------------------------------------------------------ what marks a gang's boss

def _cut_image(name, rgb, alpha):
    """A picture with holes in it (the game cuts them out: a material named *_cut)."""
    h, w, _ = rgb.shape
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.pixels = np.concatenate([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)[..., None]], axis=-1).astype(np.float32).ravel()
    img.pack()
    return img


def bloodied_leather(name, rgb, metres=0.7):
    """A slaughterman's leather: stained dark with old blood in pools and runs, spattered between
    them. One tile is the whole apron, so no stain is seen twice."""
    size = 1024
    light = np.tile(_light_of("brown_leather_diff.jpg"), (2, 2)) ** 1.5
    pools = _soft_noise(size, grain=5.0, seed=41)
    runs = _soft_noise(size, grain=14.0, seed=42, long=3.0).T   # drawn out down the leather
    spatter = _soft_noise(size, grain=70.0, seed=43)
    stain = np.clip((0.65 * pools + 0.35 * runs - 0.5) * 9.0, 0.0, 1.0)
    stain = np.maximum(stain, np.clip((spatter - 0.7) * 12.0, 0.0, 1.0) * np.clip((pools - 0.35) * 4.0, 0.0, 1.0))
    old = np.array((0.16, 0.012, 0.012))[None, None, :] * (0.7 + 0.6 * _soft_noise(size, grain=20.0, seed=44))[..., None]
    colour = (np.array(rgb)[None, None, :] * (1.0 - stain[..., None]) + old * stain[..., None]) * light[..., None]
    relief = np.tile(_photo("brown_leather_nor_gl.jpg"), (2, 2, 1))
    return _image(name, colour, "sRGB"), _image(name + "_n", relief, "Non-Color"), metres


def faded(colour_image, name, by=0.5, seed=51):
    """A picture of cloth long in the sun and the rain: washed toward grey, in patches, and worn
    thin and dark at its hem."""
    w, h = colour_image.size
    rgb = np.array(colour_image.pixels[:], dtype=np.float32).reshape(h, w, 4)[..., :3]
    grey = rgb.mean(axis=-1, keepdims=True)
    patch = _soft_noise(h, grain=6.0, seed=seed)[..., None]
    wash = by * (0.55 + 0.9 * patch)
    out = rgb * (1.0 - wash) + (0.55 * grey + 0.2) * wash
    v = ((np.arange(h) + 0.5) / h)[:, None, None]
    grime = np.clip((0.22 - v) / 0.22, 0.0, 1.0) * (0.4 + 0.6 * _soft_noise(h, grain=12.0, seed=seed + 1)[..., None])
    out = out * (1.0 - 0.55 * grime) + np.array((0.1, 0.08, 0.06))[None, None, :] * 0.55 * grime
    return _image(name, out, "sRGB")


def feather(name="feather"):
    """One crow's feather, its quill at the bottom of the picture: black with a blue sheen down the
    vane, the barbs parting here and there at its edge. Returns (colour with holes, normal)."""
    h, w = 512, 256
    u = ((np.arange(w) + 0.5) / w)[None, :] * np.ones((h, 1))
    v = ((np.arange(h) + 0.5) / h)[:, None] * np.ones((1, w))
    off = np.abs(u - 0.5)
    half = 0.44 * np.sin(np.pi * np.clip(v, 0.0, 1.0) ** 0.75) ** 0.7 * np.where(v < 0.12, v / 0.12 * 0.4, 1.0)
    barbs = np.sin((v * 90.0 + off * 110.0) * np.pi) * 0.5 + 0.5   # they sweep back from the quill
    splits = _soft_noise(512, grain=40.0, seed=61)[:, :w]
    half = half * np.where((splits > 0.72) & (off > 0.5 * half), 0.6, 1.0)
    alpha = np.clip((half - off) * 60.0, 0.0, 1.0)
    quill = np.clip((0.022 * (1.1 - v) - off) * 200.0, 0.0, 1.0)
    alpha = np.maximum(alpha, quill * (v < 0.9))
    sheen = np.array((0.02, 0.024, 0.04))[None, None, :] * (0.55 + 0.9 * barbs[..., None]) * (0.7 + 0.6 * (1.0 - off / 0.44)[..., None])
    colour = sheen * (1.0 - quill[..., None]) + np.array((0.2, 0.18, 0.15))[None, None, :] * quill[..., None]
    height = 0.6 * barbs + 0.4 * quill
    return _cut_image(name, colour, alpha), _image(name + "_n", _normal_from(height, 2.0), "Non-Color")


def reeds(name="reeds", rgb=(0.42, 0.37, 0.2)):
    """A thatch of fen reeds hung by their heads: whole at the top of the picture, coming apart
    into single ragged stalks toward the bottom. Returns (colour with holes, normal)."""
    stalks = _soft_noise(512, grain=9.0, seed=71, long=0.11)
    clumps = _soft_noise(512, grain=5.0, seed=72)
    v = ((np.arange(512) + 0.5) / 512)[:, None]
    thick = 0.75 * stalks + 0.25 * _soft_noise(512, grain=16.0, seed=73, long=0.3)
    gone = 0.72 * np.clip(1.0 - v * 1.5, 0.0, 1.0) ** 0.8
    alpha = np.clip((thick - gone) * 14.0 + 0.5, 0.0, 1.0)
    dry = np.array(rgb)[None, None, :] * (0.55 + 0.95 * stalks[..., None]) * (0.8 + 0.4 * clumps[..., None])
    rot = np.array((0.16, 0.15, 0.09))[None, None, :]
    damp = (np.clip(1.0 - v * 2.2, 0.0, 1.0) * 0.6)[..., None]   # dark and wet toward the hem
    return _cut_image(name, dry * (1.0 - damp) + rot * damp, alpha), _image(name + "_n", _normal_from(stalks, 3.0), "Non-Color")


def iron_crude(name="iron_crude"):
    """Iron beaten out cold by a man who is no smith: dark, pitted, rust in its hollows."""
    dents = _soft_noise(512, grain=14.0, seed=81)
    pits = _soft_noise(512, grain=60.0, seed=82)
    rust = np.clip((_soft_noise(512, grain=8.0, seed=83) - 0.5) * 5.0, 0.0, 1.0)[..., None]
    iron = np.array((0.2, 0.19, 0.19))[None, None, :] * (0.6 + 0.8 * dents[..., None])
    colour = iron * (1.0 - 0.6 * rust) + np.array((0.25, 0.1, 0.04))[None, None, :] * 0.6 * rust
    colour = colour * np.where(pits > 0.7, 0.6, 1.0)[..., None]
    return (*_pair(name, colour, 0.7 * dents + 0.3 * pits, 5.0), 0.12)
