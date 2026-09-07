/**
 * RSA "cru" do login do Tibia: c = m^e mod n sobre um bloco de 128 bytes tratado
 * como inteiro big-endian, sem padding PKCS (espelho de Crypt::rsaEncrypt com GMP).
 * BigInt nativo; puro (roda em Worker).
 */
export const RSA_PUBLIC_EXPONENT = 65537n;

/** modulo da chave propria do Elysera (client/modules/gamelib/const.lua OTSERV_RSA) */
export const ELYSERA_RSA_MODULUS =
  "1342923028148359364404391086520179055957236962995771455264212735" +
  "1504878691756242049556658978584929396644043754290842010178008173" +
  "4575400508107636933286268434289396008273165309217604439418355933" +
  "9251182109411328459190758342777178447822243730385543038725702495" +
  "02239450527151271050265233284061634995210740630563441";

export function modPow(base: bigint, exp: bigint, mod: bigint): bigint {
  let result = 1n;
  let b = base % mod;
  let e = exp;
  while (e > 0n) {
    if (e & 1n) result = (result * b) % mod;
    e >>= 1n;
    b = (b * b) % mod;
  }
  return result;
}

export function bytesToBigInt(bytes: Uint8Array): bigint {
  let v = 0n;
  for (const byte of bytes) v = (v << 8n) | BigInt(byte);
  return v;
}

export function bigIntToBytes(value: bigint, size: number): Uint8Array {
  const out = new Uint8Array(size);
  let v = value;
  for (let i = size - 1; i >= 0 && v > 0n; i--) {
    out[i] = Number(v & 0xffn);
    v >>= 8n;
  }
  if (v > 0n) throw new RangeError("RSA: valor nao cabe no bloco");
  return out;
}

export function rsaSize(modulusDecimal: string): number {
  const bits = BigInt(modulusDecimal).toString(2).length;
  return Math.floor(Math.floor((bits + 7) / 8) / 128) * 128;
}

/** cifra `block` (exatamente rsaSize bytes; o 1o byte precisa ser 0) e devolve o bloco cifrado */
export function rsaEncrypt(block: Uint8Array, modulusDecimal: string, exponent = RSA_PUBLIC_EXPONENT): Uint8Array {
  const n = BigInt(modulusDecimal);
  const size = rsaSize(modulusDecimal);
  if (block.length !== size) throw new RangeError(`RSA: bloco de ${block.length} bytes, esperado ${size}`);
  const m = bytesToBigInt(block);
  if (m >= n) throw new RangeError("RSA: mensagem maior que o modulo (1o byte deve ser 0)");
  return bigIntToBytes(modPow(m, exponent, n), size);
}
