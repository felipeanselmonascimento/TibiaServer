/**
 * Leitor do protocolo binario do Tibia (little-endian), espelho do
 * client/src/framework/net/inputmessage.cpp. Sem dependencia de DOM.
 */
export class InputMessage {
  private pos = 0;
  private readonly view: DataView;

  constructor(private readonly bytes: Uint8Array) {
    this.view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  }

  get position(): number { return this.pos; }
  get length(): number { return this.bytes.length; }
  get remaining(): number { return this.bytes.length - this.pos; }
  eof(): boolean { return this.pos >= this.bytes.length; }

  seek(position: number): void {
    if (position < 0 || position > this.bytes.length) throw new RangeError(`seek ${position} fora de [0,${this.bytes.length}]`);
    this.pos = position;
  }
  skip(count: number): void { this.ensure(count); this.pos += count; }

  getU8(): number { this.ensure(1); return this.view.getUint8(this.pos++); }
  getU16(): number { this.ensure(2); const v = this.view.getUint16(this.pos, true); this.pos += 2; return v; }
  getU32(): number { this.ensure(4); const v = this.view.getUint32(this.pos, true); this.pos += 4; return v; }
  getU64(): bigint { this.ensure(8); const v = this.view.getBigUint64(this.pos, true); this.pos += 8; return v; }
  getI8(): number { this.ensure(1); return this.view.getInt8(this.pos++); }
  getI16(): number { this.ensure(2); const v = this.view.getInt16(this.pos, true); this.pos += 2; return v; }
  getI32(): number { this.ensure(4); const v = this.view.getInt32(this.pos, true); this.pos += 4; return v; }
  getF64(): number { this.ensure(8); const v = this.view.getFloat64(this.pos, true); this.pos += 8; return v; }
  /** "double" do Tibia: u8 precisao + u32 (valor*10^precisao + INT_MAX) — NAO e' IEEE (inputmessage.cpp getDouble) */
  getDouble(): number {
    const precision = this.getU8();
    const v = this.getU32() - 0x7fffffff;
    return v / Math.pow(10, precision);
  }

  /** string = u16 tamanho + bytes (latin1/utf8 — o Canary manda utf8) */
  getString(): string {
    const size = this.getU16();
    this.ensure(size);
    const slice = this.bytes.subarray(this.pos, this.pos + size);
    this.pos += size;
    return new TextDecoder("utf-8").decode(slice);
  }

  getBytes(count: number): Uint8Array {
    this.ensure(count);
    const slice = this.bytes.subarray(this.pos, this.pos + count);
    this.pos += count;
    return slice;
  }

  peekU8(): number { this.ensure(1); return this.view.getUint8(this.pos); }
  peekU16(): number { this.ensure(2); return this.view.getUint16(this.pos, true); }

  private ensure(count: number): void {
    if (this.pos + count > this.bytes.length) {
      throw new RangeError(`InputMessage: leitura de ${count} bytes em ${this.pos}/${this.bytes.length}`);
    }
  }
}
