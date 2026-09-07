import { describe, it, expect } from "vitest";
import { OutputMessage } from "@/core/protocol/OutputMessage";
import { GameParser } from "@/core/protocol/GameParser";
import { encodeForgeHistory, encodeForgeRequest } from "@/core/protocol/ClientMessages";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { Forge } from "@/core/game/Forge";

const things = new ThingTypes({ version: "t", objects: [], outfits: [], effects: [], missiles: [] });

describe("forja: 0x86/0x87/0x88/0x89/0x8A -> 0xBF/0xC0", () => {
  it("parseia config, itens (fusao, convergencia, transferencias), resultado com bonus, historico e fechar", () => {
    const forge = new Forge(); let closed = 0;
    const parser = new GameParser({ map: new GameMap(), player: new LocalPlayer(), things, now: () => 0, otcr: true, events: {
      onForgeConfig: (c) => forge.setConfig(c), onOpenForge: (d) => forge.setData(d), onForgeHistory: (p, l, e) => forge.setHistory(p, l, e),
      onCloseForge: () => closed++, onForgeResult: (r) => forge.setResult(r),
    } });
    const m = new OutputMessage(1024);
    // 0x86: 1 classe com 2 tiers, cores por tier, convergencia (1 fusao, 1 transfer), custos, dust
    m.addU8(0x86).addU8(1).addU8(4).addU8(2).addU8(0).addU64(25000n).addU8(1).addU64(750000n)
      .addU8(2).addU8(1).addU8(1).addU8(2).addU8(2)
      .addU8(1).addU8(0).addU64(60000n).addU8(1).addU8(1).addU64(9000n)
      .addU8(60).addU8(3).addU8(50).addU8(75).addU16(100).addU16(225).addU8(100).addU8(130).addU8(100).addU8(160).addU8(50).addU8(15).addU8(50);
    // 0x87: 1 fusao (2 blades t1), 0 convergencia, 1 transferencia (blade t2 -> cudgel), 0 conv transfer, dust 100
    m.addU8(0x87).addU16(1).addU8(1).addU16(43864).addU8(1).addU16(2).addU16(0)
      .addU8(1).addU16(1).addU16(43864).addU8(2).addU16(1).addU16(1).addU16(43863).addU16(1).addU8(0).addU16(100);
    // 0x8A: fusao ok com bonus 5 (2o item sobrevive: reenvia item/tier)
    m.addU8(0x8a).addU8(0).addU8(0).addU8(1).addU16(43864).addU8(2).addU16(43864).addU8(1).addU8(5).addU16(43864).addU8(1);
    m.addU8(0x88).addU16(0).addU16(1).addU8(1).addU32(1700000000).addU8(0).addString("Fused blade").addU8(1);
    m.addU8(0x89);
    parser.parse(m.toBytes());
    const c = forge.config!;
    expect(c.classes[0]).toEqual({ classId: 4, tiers: [{ tier: 0, price: 25000n }, { tier: 1, price: 750000n }] });
    expect(c.fusionCores).toEqual([{ tier: 1, cores: 1 }, { tier: 2, cores: 2 }]);
    expect(c.convergenceFusion[0]).toEqual({ tier: 0, price: 60000n }); expect(c.convergenceTransfer[0]).toEqual({ tier: 1, price: 9000n });
    expect(c).toMatchObject({ dustToSliverCost: 60, sliverAmount: 3, sliverToCoreCost: 50, dustPercentUpgrade: 75, dustLevel: 100, maxDust: 225, fusionDust: 100, transferDust: 100, baseSuccessRate: 50, bonusSuccessRate: 15, tierLossReduction: 50 });
    const d = forge.data!;
    expect(d.fusion).toEqual([{ id: 43864, tier: 1, count: 2 }]);
    expect(d.transfers[0]).toEqual({ donors: [{ id: 43864, tier: 2, count: 1 }], receivers: [{ id: 43863, tier: 0, count: 1 }] });
    expect(d.dustLevel).toBe(100);
    expect(forge.result).toMatchObject({ action: 0, success: true, leftId: 43864, leftTier: 1, rightTier: 1, bonus: 5 });
    expect(forge.history).toMatchObject({ page: 0, lastPage: 1 }); expect(forge.history!.entries[0]).toMatchObject({ description: "Fused blade", bonus: true });
    expect(closed).toBe(1);
    expect(forge.price(4, 1)).toBe(750000n); expect(forge.coresFor(2)).toBe(2);
  });

  it("pacotes do client", () => {
    expect([...encodeForgeRequest(0, false, 43864, 1, 43864, true, false)]).toEqual([0xbf, 0, 0, 0x58, 0xab, 1, 0x58, 0xab, 1, 0]);
    expect([...encodeForgeRequest(0, true, 43864, 1, 43864)]).toEqual([0xbf, 0, 1, 0x58, 0xab, 1, 0x58, 0xab]);
    expect([...encodeForgeRequest(1, false, 43864, 2, 43863)]).toEqual([0xbf, 1, 0, 0x58, 0xab, 2, 0x57, 0xab]);
    expect([...encodeForgeRequest(2)]).toEqual([0xbf, 2]);
    expect([...encodeForgeHistory(3)]).toEqual([0xc0, 0, 0, 3]);
  });
});
