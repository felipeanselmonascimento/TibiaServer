# Gera o logo-anim.png (APNG 500x500) da tela de login com o brasao Elysera:
# brilho pulsando no cristal + respiracao dourada + particulas subindo.
# Loop perfeito: toda funcao periodica usa multiplos inteiros do ciclo.
import math
import random
import os
_ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))

import numpy as np
from PIL import Image, ImageFilter

CREST = os.path.join(_ROOT, "tools", "branding", "elysera_crest.png")
OUT_ANIM = os.path.join(_ROOT, "client", "data", "images", "ui", "entergame", "logo-anim.png")
OUT_STATIC = os.path.join(_ROOT, "client", "data", "images", "ui", "entergame", "logo.png")

CANVAS = 500
CONTENT_H = 275          # o rotulo E-MAIL do form cai em ~y310 do canvas do logo;
TOP_Y = 18               # terminar o brasao em ~293 deixa folga (RubinOT ia ate 338,
                         # mas o pe deles era um chevron fino, nao uma faixa larga)
ENTER_FRAMES = 28        # subida + giro 3D + encaixe (~1,3 s)
FLASH_FRAMES = 5         # brilho do engate decaindo
HOLD_FRAMES = 26         # parado com pulso leve no cristal (~6 s)
ENTER_MS, FLASH_MS, HOLD_MS = 45, 90, 240

def posterize(img, bits=5):
    """arredonda os canais para 2^bits niveis — o deflate do PNG agradece"""
    a = np.asarray(img)
    step = 1 << (8 - bits)
    q = (a.astype(np.int16) + step // 2) // step * step
    return Image.fromarray(np.uint8(q.clip(0, 255)), "RGBA")

# ---------------------------------------------------------------- brasao base
crest = Image.open(CREST).convert("RGBA")
w, h = crest.size
scale = CONTENT_H / h
nw, nh = round(w * scale), CONTENT_H

# downscale com alfa pre-multiplicado (senao halo branco)
a = np.asarray(crest, dtype=np.float32)
pre = np.concatenate([a[..., :3] * (a[..., 3:4] / 255.0), a[..., 3:4]], axis=-1)
pre_small = np.asarray(
    Image.fromarray(np.uint8(pre.round()), "RGBA").resize((nw, nh), Image.LANCZOS),
    dtype=np.float32)
al = pre_small[..., 3:4]
un = np.where(al > 0, pre_small[..., :3] / (al / 255.0), 0).clip(0, 255)
crest_small = Image.fromarray(np.uint8(np.concatenate([un, al], axis=-1).round()), "RGBA")

base = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
OX, OY = (CANVAS - nw) // 2, TOP_Y
base.paste(crest_small, (OX, OY), crest_small)
barr = np.asarray(base, dtype=np.int16)

# ------------------------------------------------------------------- mascaras
r, g, b, alp = barr[..., 0], barr[..., 1], barr[..., 2], barr[..., 3]
pink = (alp > 128) & (r > 150) & (b > 150) & (g < r - 40) & (g < b - 40)
pink_mask = Image.fromarray(np.uint8(pink) * 255, "L").filter(ImageFilter.GaussianBlur(10))

sil = Image.fromarray(np.uint8(alp > 32) * 255, "L").filter(ImageFilter.GaussianBlur(16))

def tinted(mask, color, strength):
    """camada RGBA da cor dada com alfa = mask * strength"""
    m = np.asarray(mask, dtype=np.float32) / 255.0 * strength
    out = np.zeros((CANVAS, CANVAS, 4), np.uint8)
    out[..., 0], out[..., 1], out[..., 2] = color
    out[..., 3] = np.uint8((m * 255).clip(0, 255))
    return Image.fromarray(out, "RGBA")

# ------------------------------------------------------- entrada com giro
CX, CY = OX + nw / 2.0, OY + nh / 2.0   # centro final do brasao no canvas

def ease_out_cubic(t):
    return 1 - (1 - t) ** 3

def ease_out_back(t, s=1.35):
    t -= 1
    return 1 + t * t * ((s + 1) * t + s)

def crest_spin(angle_rad, dy, alpha_mul):
    """giro 3D no eixo X (squash vertical pelo cosseno), subindo, com fade.
    De costas (cos<0) mostra o brasao espelhado na vertical, escurecido."""
    c = math.cos(angle_rad)
    img = crest_small if c >= 0 else crest_small.transpose(Image.FLIP_TOP_BOTTOM)
    h2 = max(2, round(nh * max(abs(c), 0.02)))
    a = np.asarray(img.resize((nw, h2), Image.LANCZOS), dtype=np.float32)
    shade = 0.45 + 0.55 * abs(c)                  # de perfil fica escuro
    a[..., :3] *= shade
    a[..., 3] *= alpha_mul
    lay = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    fl = Image.fromarray(np.uint8(a.clip(0, 255).round()), "RGBA")
    lay.paste(fl, (round(CX - nw / 2), round(CY - h2 / 2 + dy)), fl)
    return lay

frames, durs = [], []

# 1) sobe de baixo girando no eixo X (2 voltas desacelerando), fade, encaixa
TURNS = 2
for i in range(ENTER_FRAMES):
    t = (i + 1) / ENTER_FRAMES
    angle = TURNS * 2 * math.pi * (1 - ease_out_cubic(t))  # termina de frente
    dy = 150.0 * (1 - ease_out_cubic(t))                   # vem de 150px abaixo
    alpha = min(1.0, t * 2.2)                              # fade nos primeiros ~45%
    fr = crest_spin(angle, dy, alpha)
    frames.append(posterize(fr))
    durs.append(ENTER_MS)

# 2) flash dourado do engate, decaindo
for i in range(FLASH_FRAMES):
    k = 1 - i / FLASH_FRAMES
    fr = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    fr = Image.alpha_composite(fr, tinted(sil, (255, 216, 130), 0.34 * k))
    fr = Image.alpha_composite(fr, base)
    fr = Image.alpha_composite(fr, tinted(pink_mask, (255, 148, 246), 0.30 + 0.25 * k))
    frames.append(posterize(fr))
    durs.append(FLASH_MS)

# 3) parado, so o cristal respirando de leve; o loop volta para a entrada
for i in range(HOLD_FRAMES):
    t = i / HOLD_FRAMES
    glow_c = 0.26 + 0.10 * math.sin(2 * math.pi * t)
    fr = Image.alpha_composite(base.copy(), tinted(pink_mask, (255, 148, 246), glow_c))
    frames.append(posterize(fr))
    durs.append(HOLD_MS)

frames[0].save(OUT_ANIM, save_all=True, append_images=frames[1:],
               duration=durs, loop=0, default_image=False)

# estatico: brilho medio, sem particulas
st = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
st = Image.alpha_composite(st, tinted(sil, (255, 200, 96), 0.10))
st = Image.alpha_composite(st, base)
st = Image.alpha_composite(st, tinted(pink_mask, (255, 148, 246), 0.38))
st.save(OUT_STATIC)

import os
print("anim:", os.path.getsize(OUT_ANIM), "bytes,", len(frames), "frames")
print("static:", os.path.getsize(OUT_STATIC), "bytes")
