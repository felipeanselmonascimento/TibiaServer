"""Exporta todos os sprites do DatSpr custom do RubinOT (things/rubini/Rubinot*.spr)
como PNGs individuais, nome = id global do sprite, em subpastas de 2000.

Uso: python tools/outfits/dump_rubinot_sprites.py [pasta_destino]
Padrao: C:\\Users\\felip\\Desktop\\RubinOT-Sprites
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fetch_rubinot_exe as F

DEST = sys.argv[1] if len(sys.argv) > 1 else r"C:\Users\felip\Desktop\RubinOT-Sprites"
STRIDE = F.SPRITES_PER_FILE  # 100000: addressing de get()

spr = F.Sprites()
os.makedirs(DEST, exist_ok=True)

total = saved = 0
for n in range(1, 14):
    try:
        data, count = spr.part(n)
    except SystemExit:
        break
    except Exception as e:
        print(f"Rubinot{n}.spr: falhou ({e}) — pulando")
        continue
    print(f"Rubinot{n}.spr: {count} sprites")
    for local in range(count):
        gid = (n - 1) * STRIDE + local + 1
        total += 1
        try:
            im = spr.get(gid)
        except Exception:
            continue
        # pula sprite totalmente transparente
        if not im.getbbox():
            continue
        sub = os.path.join(DEST, "%06d" % (gid // 2000 * 2000))
        os.makedirs(sub, exist_ok=True)
        im.save(os.path.join(sub, "sprite_%06d.png" % gid))
        saved += 1
        if saved % 2000 == 0:
            print(f"  ... {saved} PNGs salvos (id atual {gid})")

print(f"PRONTO: {saved} sprites nao-vazios de {total} em {DEST}")
