import { describe, expect, it } from "vitest";
import { InputMessage } from "@/core/protocol/InputMessage";
import { BUG_CATEGORY_MAP, encodeReportBug } from "@/core/protocol/ClientMessages";

/** 0xE6 como o parseBugReport do Canary le: categoria u8, string (u16 len + bytes), posicao so' no mapa */
describe("reporte de bug (0xE6)", () => {
  it("categoria mapa leva a posicao do jogador depois do texto", () => {
    const bytes = encodeReportBug("escada nao sobe", { x: 32369, y: 32241, z: 7 });
    const m = new InputMessage(bytes);
    expect(m.getU8()).toBe(0xe6);
    expect(m.getU8()).toBe(BUG_CATEGORY_MAP);
    expect(m.getString()).toBe("escada nao sobe");
    expect(m.getU16()).toBe(32369);
    expect(m.getU16()).toBe(32241);
    expect(m.getU8()).toBe(7);
    expect(bytes.length).toBe(1 + 1 + 2 + "escada nao sobe".length + 5);
  });

  it("outra categoria vai sem posicao", () => {
    const bytes = encodeReportBug("typo no npc", { x: 1, y: 2, z: 3 }, 1);
    expect(bytes.length).toBe(1 + 1 + 2 + "typo no npc".length);
    expect(bytes[1]).toBe(1);
  });
});
