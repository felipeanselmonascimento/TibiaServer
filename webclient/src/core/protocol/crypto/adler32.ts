/** Adler-32 como o zlib (stdext::computeChecksum do OTClient). Puro. */
export function adler32(data: Uint8Array): number {
  let a = 1;
  let b = 0;
  const MOD = 65521;
  // blocos de 5552 bytes evitam overflow de b antes do modulo (mesma tecnica do zlib)
  for (let i = 0; i < data.length; ) {
    const end = Math.min(i + 5552, data.length);
    for (; i < end; i++) {
      a += data[i]!;
      b += a;
    }
    a %= MOD;
    b %= MOD;
  }
  return ((b << 16) | a) >>> 0;
}
