"""Relatorio da sonda probe_kite.sh: le o log do headless_probe, acha o dump `TL[...]`
(amostras a 100 ms do client do jogador) e imprime as metricas do kiting:
colado (monstro a 1 SQM), parado-e-colado (>= 0,8 s sem sair do lugar com bicho colado),
reversoes (passo que desfaz o anterior em < 1,5 s: o "perdidao"), mortes; e a linha do
tempo a cada segundo.  python tools/webclient/kite_report.py <probe_kite.log> [keep=3]"""
import json, sys

path = sys.argv[1]
keep = int(sys.argv[2]) if len(sys.argv) > 2 else 3
tl = None
terrains = []
for line in open(path, encoding="utf-8", errors="replace"):
    if "[eval@" in line and '"TL[' in line:
        s = json.loads(line[line.index('"TL['):].strip())
        tl = json.loads(s[2:])
    elif "[eval@" in line and '"' in line and "|" in line and ("#" in line or "." in line) and "@" in line.split("]")[-1]:
        try:
            terrains.append(json.loads(line[line.index("]") + 2:].strip()))
        except Exception:
            pass
if tl is None:
    print("sem dump TL no log"); sys.exit(1)

def cheb(m): return max(abs(m[0]), abs(m[1]))

n = len(tl); adjacent = 0; stuck = 0; reversals = 0; deaths = 0; close = 0; moves = 0
still = 0; last_move = None; last_move_t = -1e9; prev = None
for row in tl:
    dmin = min((cheb(m) for m in row["m"]), default=99)
    adj = dmin <= 1
    cl = dmin < keep
    if adj: adjacent += 1
    if cl: close += 1
    if prev is not None:
        moved = (row["x"], row["y"]) != (prev["x"], prev["y"])
        if moved:
            moves += 1
            vec = (row["x"] - prev["x"], row["y"] - prev["y"])
            if last_move is not None and vec == (-last_move[0], -last_move[1]) and row["t"] - last_move_t < 1500:
                reversals += 1
            last_move, last_move_t = vec, row["t"]
            still = 0
        else:
            still += 1
        if adj and still >= 8: stuck += 1
        if prev["hp"] > 0 and row["hp"] <= 0: deaths += 1
    prev = row

secs = (tl[-1]["t"] - tl[0]["t"]) / 1000 if n > 1 else 0
print(f"amostras: {n} ({secs:.0f} s); passos: {moves}")
print(f"com bicho mais perto que {keep}: {close} ({100*close/n:.0f}%)")
print(f"colado (1 SQM): {adjacent} ({100*adjacent/n:.0f}%)  |  PARADO e colado >= 0,8 s: {stuck} ({100*stuck/n:.0f}%)")
print(f"reversoes (vai-e-volta em < 1,5 s): {reversals}  |  mortes: {deaths}")
print("--- linha do tempo (1 s) ---")
last_sec = -1
for row in tl:
    sec = row["t"] // 1000
    if sec == last_sec: continue
    last_sec = sec
    dmin = min((cheb(m) for m in row["m"]), default=99)
    lock = f" lock={row['lock']}" if row.get("lock") else ""
    print(f"{sec:3d}s {row['x']},{row['y']} srv={row['sx']},{row['sy']} hp={row['hp']} mons={len(row['m'])} dmin={dmin if dmin < 99 else '-'} pw={row.get('pw', 0)}{lock} | {row['r']}")
for i, t in enumerate(terrains):
    print(f"--- terreno {'inicio' if i == 0 else 'fim'} (@ = jogador, M = criatura, # = bloqueado, ? = desconhecido) ---")
    for r in t.split("|"): print("   " + r)
