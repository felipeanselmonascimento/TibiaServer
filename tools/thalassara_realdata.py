#!/usr/bin/env python3
"""Aplica dados REAIS (TibiaWiki + Loot Statistics) nos monstros da Thalassara.

Fontes:
  - scratch_wiki/<Nome>.json      -> {{Infobox Creature}} (stats, resistencias, bestiary)
  - scratch_loot/<Nome>.json      -> {{Loot2}} (kills reais da comunidade)

Corrige: experience, health, speed, armor, mitigation, elements (resistencias),
Bestiary (class/race/kills/charm/stars/occurrence/location) e loot.
PRESERVA: outfit, raceId, corpse, attacks (sem fonte publica ainda).

Uso: python tools/thalassara_realdata.py [--apply]
"""
import json, re, sys, os, glob, tempfile, time, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MON  = os.path.join(ROOT, "server/data-otservbr-global/monster/thalassara")
CACHE = os.path.join(tempfile.gettempdir(), "thalassara_wikicache")
APPLY = "--apply" in sys.argv
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/120 Safari/537.36")
API = "https://tibia.fandom.com/api.php?action=parse&prop=wikitext&format=json&redirects=1&page="

def fetch(page):
    """Baixa o wikitext de uma pagina do TibiaWiki (cache em temp). None se nao existe."""
    os.makedirs(CACHE, exist_ok=True)
    fp = os.path.join(CACHE, page.replace(":", "_").replace("/", "_") + ".json")
    if not os.path.exists(fp):
        req = urllib.request.Request(API + urllib.request.quote(page), headers={"User-Agent": UA})
        with urllib.request.urlopen(req, timeout=30) as r:
            open(fp, "wb").write(r.read())
        time.sleep(0.3)
    j = json.load(open(fp, encoding="utf-8"))
    return None if "error" in j else j["parse"]["wikitext"]["*"]

# dificuldade bestiary -> (Stars, toKill, FirstUnlock, SecondUnlock, CharmsPoints)
DIFF = {
    "Harmless":    (1, 250, 10, 100, 5),
    "Trivial":     (1, 250, 10, 100, 5),
    "Easy":        (2, 500, 25, 250, 15),
    "Medium":      (3, 1000, 50, 500, 25),
    "Hard":        (4, 2500, 100, 1000, 50),
    "Challenging": (5, 5000, 200, 2000, 100),
}
OCC = {"Common": 0, "Uncommon": 1, "Rare": 2, "Very Rare": 3}
RACE = {"Plant":"PLANT","Human":"HUMAN","Construct":"CONSTRUCT","Mammal":"MAMMAL",
        "Demon":"DEMON","Elemental":"ELEMENTAL","Undead":"UNDEAD","Reptile":"REPTILE",
        "Aquatic":"AQUATIC","Bird":"BIRD","Giant":"GIANT","Magical":"MAGICAL","Fey":"FEY"}

def wikiname(stem):
    return "_".join(p.capitalize() for p in stem.split("_"))

def infobox(name):
    t = fetch(name)
    if not t: return None
    d = {}
    for part in re.split(r"\n\|", t[t.find("{{Infobox Creature"):]):
        if "=" in part:
            k, v = part.split("=", 1)
            d[k.strip().lstrip("|").strip()] = v.strip()
    return d

def dmgmod(d, key):
    m = re.search(r"-?\d+", d.get(key, ""))
    return int(m.group(0)) if m else 100

def loot_of(name):
    txt = fetch("Loot Statistics:" + name.replace("_", " "))
    if not txt: return None
    kills = None; ent = []
    for line in txt.splitlines():
        line = line.strip().lstrip("|").strip()
        m = re.match(r"kills\s*=\s*(\d+)", line)
        if m: kills = int(m.group(1)); continue
        m = re.match(r"([A-Z][^,]+?),\s*times:(\d+)(?:,\s*amount:([\d\-]+))?", line)
        if m and m.group(1).strip().lower() != "empty":
            ent.append((m.group(1).strip(), int(m.group(2)), m.group(3) or "1"))
    return kills, ent

def loot_table(kills, entries, indent="\t", extra=None):
    rows = []
    data = []
    for itn, times, amt in entries:
        chance = min(100000, round(times / kills * 100000))
        mx = int(amt.split("-")[-1])
        data.append((itn.lower(), chance, mx))
    if extra:
        for itn, chance, mx in extra:
            data.append((itn.lower(), chance, mx))
    data.sort(key=lambda x: -x[1])
    for itn, chance, mx in data:
        s = f'{indent}{{ name = "{itn}", chance = {chance}'
        if mx > 1: s += f", maxCount = {mx}"
        s += " },"
        rows.append(s)
    return "\n".join(rows)

report = []
for fp in sorted(glob.glob(os.path.join(MON, "**/*.lua"), recursive=True)):
    stem = os.path.splitext(os.path.basename(fp))[0]
    wn = wikiname(stem)
    ib = infobox(wn)
    if not ib:
        report.append(f"[SKIP] {stem}: sem infobox"); continue
    src = open(fp, encoding="utf-8").read()
    orig = src
    changes = []

    def setscalar(pat, new, label):
        global src
        m = re.search(pat, src)
        if m and m.group(1) != str(new):
            changes.append(f"  {label}: {m.group(1)} -> {new}")
            src = src[:m.start(1)] + str(new) + src[m.end(1):]

    exp = ib.get("exp", "").strip()
    hp  = ib.get("hp", "").strip()
    spd = ib.get("speed", "").strip()
    arm = ib.get("armor", "").strip()
    mit = ib.get("mitigation", "").strip()
    if exp.isdigit(): setscalar(r"monster\.experience = (\d+)", exp, "experience")
    if hp.isdigit():
        setscalar(r"monster\.health = (\d+)", hp, "health")
        setscalar(r"monster\.maxHealth = (\d+)", hp, "maxHealth")
    if spd.isdigit(): setscalar(r"monster\.speed = (\d+)", spd, "speed")
    if arm.isdigit(): setscalar(r"(?<=\n\tarmor = )(\d+)", arm, "armor")
    if mit: setscalar(r"(?<=\n\tmitigation = )([\d.]+)", mit, "mitigation")

    # Bestiary (exceto Moonstone Miner, sem bestiary)
    lvl = ib.get("bestiarylevel", "").strip()
    bcl = ib.get("bestiaryclass", "").strip()
    if lvl in DIFF and "monster.Bestiary" in src:
        stars, tokill, u1, u2, charm = DIFF[lvl]
        occ = OCC.get(ib.get("occurrence", "Common").strip(), 0)
        setscalar(r'(?<=\n\tclass = ")([^"]*)', bcl, "Bestiary.class")
        if bcl in RACE:
            setscalar(r"(?<=\n\trace = BESTY_RACE_)([A-Z]*)", RACE[bcl], "Bestiary.race")
        setscalar(r"(?<=\n\ttoKill = )(\d+)", tokill, "toKill")
        setscalar(r"(?<=\n\tFirstUnlock = )(\d+)", u1, "FirstUnlock")
        setscalar(r"(?<=\n\tSecondUnlock = )(\d+)", u2, "SecondUnlock")
        setscalar(r"(?<=\n\tCharmsPoints = )(\d+)", charm, "CharmsPoints")
        setscalar(r"(?<=\n\tStars = )(\d+)", stars, "Stars")
        setscalar(r"(?<=\n\tOccurrence = )(\d+)", occ, "Occurrence")
        loc = re.sub(r"\[\[([^\]|]+\|)?([^\]]+)\]\]", r"\2", ib.get("location", "")).strip()
        if loc:
            setscalar(r'(?<=\n\tLocations = ")([^"]*)', loc, "Locations")

    # elements (resistencias) recomputadas do DmgMod
    el = {
        "PHYSICALDAMAGE": 100 - dmgmod(ib, "physicalDmgMod"),
        "ENERGYDAMAGE":   100 - dmgmod(ib, "energyDmgMod"),
        "EARTHDAMAGE":    100 - dmgmod(ib, "earthDmgMod"),
        "FIREDAMAGE":     100 - dmgmod(ib, "fireDmgMod"),
        "LIFEDRAIN":      100 - dmgmod(ib, "hpDrainDmgMod"),
        "MANADRAIN":      0,
        "DROWNDAMAGE":    100 - dmgmod(ib, "drownDmgMod") if ib.get("drownDmgMod","").strip() else 0,
        "ICEDAMAGE":      100 - dmgmod(ib, "iceDmgMod"),
        "HOLYDAMAGE":     100 - dmgmod(ib, "holyDmgMod"),
        "DEATHDAMAGE":    100 - dmgmod(ib, "deathDmgMod"),
    }
    elblock = "monster.elements = {\n" + "\n".join(
        f"\t{{ type = COMBAT_{k}, percent = {v} }}," for k, v in el.items()) + "\n}"
    m = re.search(r"monster\.elements = \{.*?\n\}", src, re.S)
    if m and m.group(0) != elblock:
        changes.append("  elements: recomputadas do wiki")
        src = src[:m.start()] + elblock + src[m.end():]

    # loot real
    lo = loot_of(wn)
    if lo and lo[0]:
        kills, entries = lo
        newloot = "monster.loot = {\n" + loot_table(kills, entries) + "\n}"
        cmt = f"-- loot REAL (TibiaWiki Loot Statistics, {kills} kills)\n"
    else:
        # derivar Devoted a partir do Radiant equivalente + Cloud Familiar
        base = wn.replace("Devoted_Radiant", "Radiant")
        lb = loot_of(base)
        if lb and lb[0]:
            kills, entries = lb
            newloot = "monster.loot = {\n" + loot_table(kills, entries,
                        extra=[("cloud familiar", 1300, 1)]) + "\n}"
            cmt = f"-- loot DERIVADO de {base.replace('_',' ')} + Cloud Familiar (Loot Statistics do Devoted ainda vazia)\n"
        else:
            newloot = None
    if newloot:
        m = re.search(r"(?:--[^\n]*\n)*monster\.loot = \{.*?\n\}", src, re.S)
        if m:
            block = cmt + newloot
            if m.group(0) != block:
                changes.append("  loot: substituido por dados reais")
                src = src[:m.start()] + block + src[m.end():]

    report.append(f"[{'CHG' if changes else 'ok '}] {stem}")
    report.extend(changes)
    if APPLY and src != orig:
        open(fp, "w", encoding="utf-8", newline="\n").write(src)

print("\n".join(report))
print("\n" + ("APLICADO." if APPLY else "DRY-RUN (use --apply para gravar)."))
