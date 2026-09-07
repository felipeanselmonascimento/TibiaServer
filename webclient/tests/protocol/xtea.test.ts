import { describe, it, expect } from "vitest";
import { xteaEncrypt, xteaDecrypt, type XteaKey } from "@/core/protocol/crypto/xtea";

describe("XTEA", () => {
  const key: XteaKey = [0x01234567, 0x89abcdef, 0xfedcba98, 0x76543210];

  it("round-trip em varios blocos", () => {
    const plain = new Uint8Array(32);
    for (let i = 0; i < plain.length; i++) plain[i] = (i * 37) & 0xff;
    const enc = xteaEncrypt(plain, key);
    expect(enc).not.toEqual(plain);
    expect(xteaDecrypt(enc, key)).toEqual(plain);
  });

  it("vetor conhecido (bloco zero, chave zero) — referencia do XTEA de 32 rounds", () => {
    // Vetor classico do XTEA: key=0, plaintext=0 -> DEE9D4D8 F7131ED9 (big-endian por palavra).
    // Aqui as palavras sao little-endian em bytes, entao comparamos as u32 decodificadas.
    const enc = xteaEncrypt(new Uint8Array(8), [0, 0, 0, 0]);
    const v = new DataView(enc.buffer);
    expect(v.getUint32(0, true)).toBe(0xdee9d4d8);
    expect(v.getUint32(4, true)).toBe(0xf7131ed9);
  });

  it("exige multiplo de 8", () => {
    expect(() => xteaEncrypt(new Uint8Array(5), key)).toThrow(RangeError);
  });
});
