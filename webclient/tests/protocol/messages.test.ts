import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { InputMessage } from "@/core/protocol/InputMessage";

describe("OutputMessage/InputMessage", () => {
  it("escreve e le tipos basicos em little-endian", () => {
    const out = new OutputMessage(4)
      .addU8(0xab).addU16(0x1234).addU32(0xdeadbeef).addU64(0x0102030405060708n)
      .addString("olá mundo").addI32(-5);
    const bytes = out.toBytes();
    expect(bytes[1]).toBe(0x34); // u16 LE
    const inp = new InputMessage(bytes);
    expect(inp.getU8()).toBe(0xab);
    expect(inp.getU16()).toBe(0x1234);
    expect(inp.getU32()).toBe(0xdeadbeef);
    expect(inp.getU64()).toBe(0x0102030405060708n);
    expect(inp.getString()).toBe("olá mundo");
    expect(inp.getI32()).toBe(-5);
    expect(inp.eof()).toBe(true);
  });

  it("recusa ler alem do fim", () => {
    const inp = new InputMessage(new Uint8Array([1]));
    inp.getU8();
    expect(() => inp.getU8()).toThrow(RangeError);
  });

  it("padding para bloco de 8", () => {
    const out = new OutputMessage().addU8(1).addU8(2).addPaddingTo(8);
    expect(out.length).toBe(8);
  });
});
