import { adler32 } from "../crypto/adler32";
import { xteaDecrypt, xteaEncrypt, type XteaKey } from "../crypto/xtea";

/**
 * Framing do protocolo 15.25 (Canary "CurrentModern" / OTClient >= 1405):
 *
 *   [u16 blocos][u32 seq|checksum][ xtea( [u8 pad][payload][pad bytes] ) ]
 *
 * - `blocos` = tamanho da parte cifrada / 8; o receptor le blocos*8+4 bytes.
 * - Antes do login o u32 e' Adler-32 do resto; depois e' um contador de sequencia
 *   (o servidor comeca em 1) e o bit 31 nas mensagens do servidor marca "payload
 *   comprimido com deflate cru" (zlib windowBits -15, um stream por pacote).
 * - O pad byte diz quantos bytes de enchimento ha' no FIM (OTClient writePaddingAmount).
 *
 * Puro: nada de DOM; o inflate e' injetado (fflate em infra/).
 */
export type Inflate = (data: Uint8Array) => Uint8Array;

export interface DecodedFrame {
  payload: Uint8Array;
  sequence: number;
  compressed: boolean;
}

export class FrameEncoder {
  private key: XteaKey | null = null;
  private sequenced = false;
  private nextSequence = 1;

  enableXtea(key: XteaKey): void { this.key = key; }
  enableSequence(): void { this.sequenced = true; }

  encode(payload: Uint8Array): Uint8Array {
    // corpo = [pad][payload][enchimento] com tamanho multiplo de 8
    const padAmount = 8 - (payload.length % 8) - 1;
    const body = new Uint8Array(1 + payload.length + padAmount);
    body[0] = padAmount;
    body.set(payload, 1);
    const cipher = this.key ? xteaEncrypt(body, this.key) : body;

    const out = new Uint8Array(6 + cipher.length);
    const view = new DataView(out.buffer);
    view.setUint16(0, cipher.length / 8, true);
    const header = this.sequenced ? this.nextSequence++ : adler32(cipher);
    view.setUint32(2, header >>> 0, true);
    out.set(cipher, 6);
    return out;
  }
}

export class FrameDecoder {
  private key: XteaKey | null = null;
  private sequenced = false;

  constructor(private readonly inflate: Inflate) {}

  enableXtea(key: XteaKey): void { this.key = key; }
  enableSequence(): void { this.sequenced = true; }

  /** `frame` = um frame completo, do u16 de tamanho ate' o fim (ver FrameReader) */
  decode(frame: Uint8Array): DecodedFrame {
    const view = new DataView(frame.buffer, frame.byteOffset, frame.byteLength);
    const blocks = view.getUint16(0, true);
    const expected = blocks * 8 + 4;
    if (frame.length !== 2 + expected) throw new RangeError(`frame de ${frame.length} bytes, esperado ${2 + expected}`);
    const header = view.getUint32(2, true);
    let body = frame.subarray(6);
    let compressed = false;
    if (this.sequenced) {
      compressed = (header & 0x80000000) !== 0;
    } else if (adler32(body) !== header) {
      throw new Error("checksum invalido no frame");
    }
    if (this.key) body = xteaDecrypt(body, this.key);
    const padAmount = body[0]!;
    if (padAmount + 1 > body.length) throw new RangeError("padding maior que o corpo");
    let payload: Uint8Array = body.subarray(1, body.length - padAmount);
    if (compressed) payload = this.inflate(payload);
    return { payload, sequence: header & 0x7fffffff, compressed };
  }
}

/** Reagrupa os pedacos que chegam do transporte (TCP via WebSocket) em frames inteiros. */
export class FrameReader {
  private buffer: Uint8Array = new Uint8Array(0);

  push(chunk: Uint8Array): Uint8Array[] {
    if (this.buffer.length === 0) this.buffer = chunk;
    else {
      const merged = new Uint8Array(this.buffer.length + chunk.length);
      merged.set(this.buffer);
      merged.set(chunk, this.buffer.length);
      this.buffer = merged;
    }
    const frames: Uint8Array[] = [];
    for (;;) {
      if (this.buffer.length < 2) break;
      const blocks = this.buffer[0]! | (this.buffer[1]! << 8);
      const total = 2 + blocks * 8 + 4;
      if (blocks === 0) throw new Error("frame com tamanho zero");
      if (this.buffer.length < total) break;
      frames.push(this.buffer.slice(0, total));
      this.buffer = this.buffer.subarray(total);
    }
    return frames;
  }

  reset(): void { this.buffer = new Uint8Array(0); }
}
