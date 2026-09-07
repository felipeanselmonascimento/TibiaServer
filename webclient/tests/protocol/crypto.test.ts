import { describe, it, expect } from "vitest";
import { adler32 } from "@/core/protocol/crypto/adler32";
import { rsaEncrypt, rsaSize, ELYSERA_RSA_MODULUS } from "@/core/protocol/crypto/rsa";

const hex = (b: Uint8Array) => Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");

describe("adler32", () => {
  it("bate com o zlib", () => {
    expect(adler32(new TextEncoder().encode("abc"))).toBe(38600999);
    expect(adler32(new Uint8Array(0))).toBe(1);
  });
});

describe("rsa", () => {
  it("modulo do Elysera tem 1024 bits = bloco de 128 bytes", () => {
    expect(rsaSize(ELYSERA_RSA_MODULUS)).toBe(128);
  });

  it("cifra igual ao pow() do Python (vetor gerado fora)", () => {
    const block = new Uint8Array(128);
    for (let i = 1; i < 128; i++) block[i] = (i * 7 + 3) % 256;
    const out = rsaEncrypt(block, ELYSERA_RSA_MODULUS);
    expect(hex(out)).toBe(
      "5c04b38ba14c45251dad7aca8735b57023c2494c27891a975a637007540b40822eaa56d37ab54c44da71d1cc409afee324264796158c1f2f4179a847a92e7b063a504742b2660c25dc3921b0dd1a1616598e63edb4808252dc36cdc53319f7f5164ddd6e7d2d6f3f3ec3561e8cb7254a0479e6b626dfc70a96716cb2984f6e6e",
    );
  });

  it("recusa bloco com 1o byte diferente de 0 (mensagem >= modulo)", () => {
    const block = new Uint8Array(128).fill(0xff);
    expect(() => rsaEncrypt(block, ELYSERA_RSA_MODULUS)).toThrow(RangeError);
  });
});
