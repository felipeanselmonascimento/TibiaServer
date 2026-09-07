import { describe, it, expect } from "vitest";
import { FrameDecoder, FrameEncoder, FrameReader } from "@/core/protocol/framing/FrameCodec";
import { xteaEncrypt, type XteaKey } from "@/core/protocol/crypto/xtea";
import { fflateInflate } from "@/infra/compression/inflate";
import { buildLoginPacket } from "@/core/protocol/LoginPacket";
import { adler32 } from "@/core/protocol/crypto/adler32";

const KEY: XteaKey = [0x11111111, 0x22222222, 0x33333333, 0x44444444];
const fromHex = (h: string) => new Uint8Array(h.match(/../g)!.map((x) => parseInt(x, 16)));

/** monta um frame como o servidor (Canary encodeOutbound) */
function serverFrame(payload: Uint8Array, key: XteaKey | null, seq: number, compressed = false): Uint8Array {
  const pad = 8 - (payload.length % 8) - 1;
  const body = new Uint8Array(1 + payload.length + pad);
  body[0] = pad;
  body.set(payload, 1);
  const cipher = key ? xteaEncrypt(body, key) : body;
  const out = new Uint8Array(6 + cipher.length);
  const v = new DataView(out.buffer);
  v.setUint16(0, cipher.length / 8, true);
  v.setUint32(2, key ? ((compressed ? 0x80000000 : 0) | seq) >>> 0 : adler32(cipher), true);
  out.set(cipher, 6);
  return out;
}

describe("FrameCodec", () => {
  it("encode -> decode com XTEA e sequencia", () => {
    const enc = new FrameEncoder();
    const dec = new FrameDecoder(fflateInflate);
    enc.enableXtea(KEY); enc.enableSequence();
    dec.enableXtea(KEY); dec.enableSequence();
    for (const len of [1, 7, 8, 9, 100]) {
      const payload = new Uint8Array(len).map((_, i) => i & 0xff);
      const frame = enc.encode(payload);
      expect(frame.length % 8).toBe(6 % 8); // 2 + 4 + blocos*8
      const out = dec.decode(frame);
      expect(Array.from(out.payload)).toEqual(Array.from(payload));
      expect(out.compressed).toBe(false);
    }
  });

  it("primeiro pacote vai com Adler-32 e o contador comeca em 1", () => {
    const enc = new FrameEncoder();
    const login = enc.encode(new Uint8Array([0x0a, 1, 2, 3]));
    const v = new DataView(login.buffer);
    expect(v.getUint16(0, true)).toBe(1); // 1 bloco de 8
    expect(v.getUint32(2, true)).toBe(adler32(login.subarray(6)));
    expect(login[6]).toBe(3); // pad: 8 - (4 % 8) - 1
    expect(login[7]).toBe(0x0a);
    enc.enableSequence();
    const next = enc.encode(new Uint8Array([0x1d]));
    expect(new DataView(next.buffer).getUint32(2, true)).toBe(1);
    const after = enc.encode(new Uint8Array([0x1d]));
    expect(new DataView(after.buffer).getUint32(2, true)).toBe(2);
  });

  it("decodifica frame do servidor sem cifra (challenge) e com cifra", () => {
    const dec = new FrameDecoder(fflateInflate);
    const challenge = new Uint8Array([0x1f, 1, 2, 3, 4, 0x2a, 0x71]);
    const out = dec.decode(serverFrame(challenge, null, 0));
    expect(Array.from(out.payload)).toEqual(Array.from(challenge));
    dec.enableXtea(KEY); dec.enableSequence();
    const payload = new Uint8Array(37).fill(0xab);
    const out2 = dec.decode(serverFrame(payload, KEY, 7));
    expect(out2.sequence).toBe(7);
    expect(Array.from(out2.payload)).toEqual(Array.from(payload));
  });

  it("descomprime payload com o bit 31 (deflate cru por pacote)", () => {
    const dec = new FrameDecoder(fflateInflate);
    dec.enableXtea(KEY); dec.enableSequence();
    // zlib.compressobj(6, DEFLATED, -15) de bytes(range(200))*3
    const deflated = fromHex("6360646266616563e7e0e4e2e6e1e5e3171014121611151397909492969195935750545256515553d7d0d4d2d6d1d5d33730343236313533b7b0b4b2b6b1b5b37770747276717573f7f0f4f2f6f1f5f30f080c0a0e090d0b8f888c8a8e898d8b4f484c4a4e494d4bcfc8cccacec9cdcb2f282c2a2e292d2bafa8acaaaea9adab6f686c6a6e696d6befe8eceaeee9edeb9f3071d2e42953a74d9f3173d6ec3973e7cd5fb070d1e2254b972d5fb172d5ea356bd7addfb071d3e62d5bb76ddfb173d7ee3d7bf7ed3f70f0d0e123478f1d6718f5c7a0f20700");
    const out = dec.decode(serverFrame(deflated, KEY, 3, true));
    expect(out.compressed).toBe(true);
    expect(out.payload.length).toBe(600);
    expect(out.payload[199]).toBe(199);
    expect(out.payload[200]).toBe(0);
  });

  it("FrameReader junta pedacos do TCP em frames inteiros", () => {
    const a = serverFrame(new Uint8Array([1, 2, 3]), null, 0);
    const b = serverFrame(new Uint8Array(20).fill(9), null, 0);
    const all = new Uint8Array(a.length + b.length);
    all.set(a); all.set(b, a.length);
    const reader = new FrameReader();
    expect(reader.push(all.subarray(0, 1))).toEqual([]);
    expect(reader.push(all.subarray(1, a.length + 3)).length).toBe(1);
    const rest = reader.push(all.subarray(a.length + 3));
    expect(rest.length).toBe(1);
    expect(rest[0]!.length).toBe(b.length);
  });
});

describe("buildLoginPacket", () => {
  it("cabecalho em claro + bloco RSA de 128 bytes", () => {
    const p = buildLoginPacket({
      sessionKey: "abc", characterName: "Knight 2", xteaKey: KEY, challengeTimestamp: 1700000000, challengeRandom: 0x2a,
    });
    const v = new DataView(p.buffer);
    expect(p[0]).toBe(0x0a);
    expect(v.getUint16(1, true)).toBe(11); // os (OTClient Windows -> modo OTCR)
    expect(v.getUint16(3, true)).toBe(1525);
    expect(v.getUint32(5, true)).toBe(1525);
    // "1525" + asset id vazio + preview state
    const header = 1 + 2 + 2 + 4 + (2 + 4) + 2 + 1;
    expect(p.length).toBe(header + 128);
    // bloco cifrado nunca comeca com o plaintext (byte 0)
    expect(p.subarray(header).some((b) => b !== 0)).toBe(true);
  });
});
