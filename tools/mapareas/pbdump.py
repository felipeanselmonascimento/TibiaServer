import sys, struct

def read_varint(b, i):
    shift = 0
    result = 0
    while True:
        byte = b[i]; i += 1
        result |= (byte & 0x7f) << shift
        if not (byte & 0x80):
            break
        shift += 7
    return result, i

def dump(b, i, end, depth, maxdepth=6):
    out = []
    while i < end:
        start = i
        try:
            tag, i = read_varint(b, i)
        except IndexError:
            break
        field = tag >> 3
        wt = tag & 7
        if wt == 0:
            v, i = read_varint(b, i)
            out.append((depth, f"#{field} varint {v}"))
        elif wt == 1:
            v = struct.unpack_from('<Q', b, i)[0]; i += 8
            out.append((depth, f"#{field} fixed64 {v}"))
        elif wt == 5:
            v = struct.unpack_from('<I', b, i)[0]; i += 4
            out.append((depth, f"#{field} fixed32 {v}"))
        elif wt == 2:
            ln, i = read_varint(b, i)
            sub = b[i:i+ln]; i += ln
            # try nested message
            printable = all(32 <= c < 127 for c in sub) and ln > 0
            if printable:
                out.append((depth, f"#{field} str[{ln}] {sub.decode('latin1')!r}"))
            elif depth < maxdepth and ln > 1:
                try:
                    nested = dump(sub, 0, len(sub), depth+1, maxdepth)
                    out.append((depth, f"#{field} msg[{ln}]"))
                    out.extend(nested)
                except Exception:
                    out.append((depth, f"#{field} bytes[{ln}]"))
            else:
                out.append((depth, f"#{field} bytes[{ln}] {sub[:20].hex()}"))
        else:
            out.append((depth, f"#{field} wt{wt} ??"))
            break
    return out

data = open(sys.argv[1], 'rb').read()
limit = int(sys.argv[2]) if len(sys.argv) > 2 else 200
rows = dump(data, 0, len(data), 0)
for d, s in rows[:limit]:
    print('  '*d + s)
