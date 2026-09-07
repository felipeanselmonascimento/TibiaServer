/**
 * XTEA como o Tibia usa (32 rounds, blocos de 8 bytes, chave de 4 x u32,
 * little-endian por u32). Espelho de crypt.cpp/outputmessage.cpp. Puro: roda
 * em Worker. A mensagem PRECISA ter tamanho multiplo de 8 (OutputMessage.addPaddingTo).
 */
const DELTA = 0x9e3779b9;
const ROUNDS = 32;

export type XteaKey = readonly [number, number, number, number];

export function xteaEncrypt(data: Uint8Array, key: XteaKey): Uint8Array {
  if (data.length % 8 !== 0) throw new RangeError("XTEA: tamanho nao e' multiplo de 8");
  const out = new Uint8Array(data);
  const view = new DataView(out.buffer, out.byteOffset, out.byteLength);
  for (let off = 0; off < out.length; off += 8) {
    let v0 = view.getUint32(off, true);
    let v1 = view.getUint32(off + 4, true);
    let sum = 0;
    for (let i = 0; i < ROUNDS; i++) {
      v0 = (v0 + ((((v1 << 4) ^ (v1 >>> 5)) + v1) ^ (sum + key[sum & 3]!))) >>> 0;
      sum = (sum + DELTA) >>> 0;
      v1 = (v1 + ((((v0 << 4) ^ (v0 >>> 5)) + v0) ^ (sum + key[(sum >>> 11) & 3]!))) >>> 0;
    }
    view.setUint32(off, v0, true);
    view.setUint32(off + 4, v1, true);
  }
  return out;
}

export function xteaDecrypt(data: Uint8Array, key: XteaKey): Uint8Array {
  if (data.length % 8 !== 0) throw new RangeError("XTEA: tamanho nao e' multiplo de 8");
  const out = new Uint8Array(data);
  const view = new DataView(out.buffer, out.byteOffset, out.byteLength);
  for (let off = 0; off < out.length; off += 8) {
    let v0 = view.getUint32(off, true);
    let v1 = view.getUint32(off + 4, true);
    let sum = (DELTA * ROUNDS) >>> 0;
    for (let i = 0; i < ROUNDS; i++) {
      v1 = (v1 - ((((v0 << 4) ^ (v0 >>> 5)) + v0) ^ (sum + key[(sum >>> 11) & 3]!))) >>> 0;
      sum = (sum - DELTA) >>> 0;
      v0 = (v0 - ((((v1 << 4) ^ (v1 >>> 5)) + v1) ^ (sum + key[sum & 3]!))) >>> 0;
    }
    view.setUint32(off, v0, true);
    view.setUint32(off + 4, v1, true);
  }
  return out;
}

export function randomXteaKey(): XteaKey {
  const k = new Uint32Array(4);
  crypto.getRandomValues(k);
  return [k[0]!, k[1]!, k[2]!, k[3]!];
}
