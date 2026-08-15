import sys, struct, json

def rv(b, i):
    shift = 0; r = 0
    while True:
        c = b[i]; i += 1
        r |= (c & 0x7f) << shift
        if not (c & 0x80): break
        shift += 7
    return r, i

def parse_msg(b):
    """parse one area entry submessage -> dict"""
    i = 0; end = len(b)
    d = {'id': None, 'name': None, 'type': None, 'children': [], 'center': None}
    while i < end:
        tag, i = rv(b, i); f = tag >> 3; wt = tag & 7
        if wt == 0:
            v, i = rv(b, i)
            if f == 1: d['id'] = v
            elif f == 3: d['type'] = v
            elif f == 4: d['children'].append(v)
            elif f == 6: d['flag'] = v
        elif wt == 2:
            ln, i = rv(b, i); sub = b[i:i+ln]; i += ln
            if f == 2:
                d['name'] = sub.decode('latin1')
            elif f == 5:
                # center pos
                j = 0; pos = {}
                while j < len(sub):
                    t2, j = rv(sub, j); ff = t2 >> 3
                    v2, j = rv(sub, j)
                    pos['xyz'[ff-1] if 1 <= ff <= 3 else str(ff)] = v2
                d['center'] = pos
        elif wt == 1: i += 8
        elif wt == 5: i += 4
    return d

data = open(sys.argv[1], 'rb').read()
# top level: repeated field #1 = msg
i = 0; areas = []; sections = {}
while i < len(data):
    tag, i = rv(data, i); f = tag >> 3; wt = tag & 7
    assert wt == 2, (f, wt, i)
    ln, i = rv(data, i); sub = data[i:i+ln]; i += ln
    a = parse_msg(sub); a['section'] = f
    areas.append(a); sections[f] = sections.get(f, 0) + 1
print("sections:", sections)

# keep only named entries with a known type; group by section
named = [a for a in areas if a['name'] and a['type'] in (1, 2)]
bysec = {}
for a in named:
    bysec.setdefault(a['section'], []).append(a)
for sec, lst in sorted(bysec.items()):
    t1 = sum(1 for a in lst if a['type'] == 1)
    t2 = sum(1 for a in lst if a['type'] == 2)
    print(f"section {sec}: {len(lst)} named  (cities {t1}, subareas {t2})")

cities = [a for a in named if a['type'] == 1]
subs   = [a for a in named if a['type'] == 2]
byid = {a['id']: a for a in named}
print(f"\ntotal named: {len(named)}  cities {len(cities)}  subareas {len(subs)}")
print("subarea id range:", min(a['id'] for a in subs), max(a['id'] for a in subs))
print("\nsample cities + their subareas:")
for c in cities[:2]:
    names = [byid[s]['name'] for s in c['children'] if s in byid]
    print(' ', c['id'], c['name'], '->', names[:5])

out = {str(a['id']): {'name': a['name'], 'type': a['type'], 'children': a['children'], 'center': a['center']} for a in named}
json.dump(out, open(sys.argv[2], 'w'), ensure_ascii=False)
print("\nwrote", sys.argv[2], len(out), "entries")
