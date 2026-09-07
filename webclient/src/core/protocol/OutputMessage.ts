/**
 * Escritor do protocolo binario (little-endian), espelho de outputmessage.cpp.
 * Cresce sozinho; `toBytes()` devolve so' o que foi escrito.
 */
export class OutputMessage {
  private buffer: Uint8Array;
  private view: DataView;
  private pos = 0;

  constructor(initialCapacity = 256) {
    this.buffer = new Uint8Array(initialCapacity);
    this.view = new DataView(this.buffer.buffer);
  }

  get length(): number { return this.pos; }

  addU8(v: number): this { this.grow(1); this.view.setUint8(this.pos++, v & 0xff); return this; }
  addU16(v: number): this { this.grow(2); this.view.setUint16(this.pos, v & 0xffff, true); this.pos += 2; return this; }
  addU32(v: number): this { this.grow(4); this.view.setUint32(this.pos, v >>> 0, true); this.pos += 4; return this; }
  addU64(v: bigint): this { this.grow(8); this.view.setBigUint64(this.pos, BigInt.asUintN(64, v), true); this.pos += 8; return this; }
  addI32(v: number): this { this.grow(4); this.view.setInt32(this.pos, v | 0, true); this.pos += 4; return this; }
  addF64(v: number): this { this.grow(8); this.view.setFloat64(this.pos, v, true); this.pos += 8; return this; }
  /** "double" do Tibia (ver InputMessage.getDouble) */
  addDouble(v: number, precision = 3): this {
    this.addU8(precision);
    return this.addU32(Math.round(v * Math.pow(10, precision)) + 0x7fffffff);
  }

  addString(s: string): this {
    const bytes = new TextEncoder().encode(s);
    if (bytes.length > 0xffff) throw new RangeError("string maior que u16");
    this.addU16(bytes.length);
    this.addBytes(bytes);
    return this;
  }

  addBytes(bytes: Uint8Array): this {
    this.grow(bytes.length);
    this.buffer.set(bytes, this.pos);
    this.pos += bytes.length;
    return this;
  }

  /** preenche com zeros ate' um multiplo de `block` (XTEA cifra blocos de 8) */
  addPaddingTo(block: number, fill = 0x33): this {
    while (this.pos % block !== 0) this.addU8(fill);
    return this;
  }

  toBytes(): Uint8Array { return this.buffer.slice(0, this.pos); }

  private grow(extra: number): void {
    if (this.pos + extra <= this.buffer.length) return;
    let cap = this.buffer.length * 2;
    while (cap < this.pos + extra) cap *= 2;
    const next = new Uint8Array(cap);
    next.set(this.buffer.subarray(0, this.pos));
    this.buffer = next;
    this.view = new DataView(next.buffer);
  }
}
